extends SceneTree
# Fixtures come from tools/preview_fixture.gd executed against each frozen pack.
const Profile=preload("res://game/profile.gd")
const C=preload("res://game/catalog.gd")
const P=preload("res://game/prizes.gd")
const Sim=preload("res://game/combat.gd")
var checks:=0
var bad:=0
var key=""

func expect(ok,msg):
	checks+=1
	if ok:return
	if bad<40:printerr("FAIL ",key," ",msg)
	bad+=1

func _init():
	var fixtures=0
	for version in ["station","lab","field","wave2","balance11"]:
		for scene in ["live","reward","doors","replace","shop","swap","boss"]:
			key=version+"_"+scene
			read_save(version,scene)
			fixtures+=1
	print("Preview migration ",checks-bad,"/",checks," checks, ",fixtures," checkpoint fixtures")
	quit(1 if bad>0 else 0)

func read_save(version,scene):
	var p=Profile.new()
	p.file_name="res://.work/from_"+key+".sav"
	p.read()
	expect(not p.saved.is_empty(),"preview file")
	if p.saved.is_empty():return
	var stats=p.stats.duplicate(true)
	var data_before=p.lab(2).data
	if version in ["wave2","balance11"]:
		expect(p.lab(2).grant_claimed,"a developed career cannot receive a second starter grant")
	var raw=p.saved.duplicate(true)
	expect(stats.wins.size()==8 and stats.wins.slice(0,4)==[1,1,1,1],"migrate hero wins")
	expect(p.open_paints()[6] or version!="station","preserve Eclipse unlock")
	expect(p.hero_available(4) and p.hero_available(6) and p.hero_available(7),"earned hero roster")
	expect(p.variant_open("redline") and p.variant_open("continuum"),"new routes")
	expect(p.config.fov==83. and is_equal_approx(p.config.music,.435) and p.config.hero==2,"settings")
	expect(p.config.has_all(Profile.DEFAULT_SETTINGS.keys()),"default new preferences")
	expect(p.lab(2).tech=={"vital":2,"power":3,"ability":2},"retain research")
	expect(stats.records.size()==4 and stats.attempts==5,"record roster")
	var g=p.restore()
	expect(g!=null,"run restored")
	if not g:return
	var r=g.run
	if version in ["wave2","balance11"]:
		expect(r.data_earned()==p.total_credited.get("data",0),"suspended 1.0 run matches the credited amount")
	expect(r.code==562827 and r.hero==2 and r.difficulty==1 and r.paint==6,"seed, character and skin")
	expect(r.slot==1 and r.gun()=="swarm" and r.weapons[0].id=="spinner","two weapons")
	expect(r.rank("twin")==1 and r.rank("ice")==1,"findings")
	expect(g.arena.free_point(g.pos,.305),"free player capsule")
	expect(g.orbs.size()==raw.orbs.size() and g.bots.size()==raw.bots.size(),"combatants")
	expect(g.rng.state==raw.random_state,"deterministic continuation")
	var offers=P.new(r)
	offers.restore(p.saved.offer)
	for i in 6:p.credit(r)
	expect(p.lab(2).data==data_before and p.stats.kills==stats.kills,"no double credits (%d -> %d)"%[data_before,p.lab(2).data])
	p.file_name="res://.work/round_"+key+".sav"
	p.save_room(g,.371,-.081,offers.state.screen if p.saved.phase!="play" else "play",offers.checkpoint())
	for i in 3:
		p.read()
		g=p.restore()
		r=g.run
		offers=P.new(r)
		offers.restore(p.saved.offer)
		p.save_room(g,.371,-.081,offers.state.screen if p.saved.phase!="play" else "play",offers.checkpoint())
	expect(p.lab(2).data==data_before and p.stats.earned==stats.earned,"restore reward exactly once")
	match scene:
		"live","boss":
			expect(not g.cleared and not g.bots.is_empty() and g.started,"live")
			expect(scene!="boss" or (g.boss!=null and r.is_boss()),"guardian attached")
			g.emit_fx=false
			g.invuln=60.
			for i in 420:
				var aim=g.target(g.eye(),[],55.)
				var dir=g.eye().direction_to(aim.center()) if aim else Vector3.FORWARD
				g.step(.016,Vector2(.6,0),dir,Sim.FIRE if i%10!=0 else Sim.DASH)
			expect(not g.failed and g.time>raw.combat.time+4. and g.pos.is_finite(),"simulation resumes")
		"shop","swap":
			# Sora started this fixture at 134 HP in the previews, 128 in 1.0.
			# The old shop sold the same +10 Biogel in all four builds.
			var starting_hp=128 if version in ["wave2","balance11"] else 134
			expect(3 in offers.state.bought and raw.state.max_hp==starting_hp+10,"Biogel bought in the original build")
			expect(r.max_hp==raw.state.max_hp and r.health_boosts==1,"medical purchase restored exactly once")
			var prev=r.tickets
			if scene=="swap":
				if not r.can_carry(raw.offer.pending):
					expect(offers.state.screen=="shop" and offers.pending=="" and r.tickets==prev,"invalid purchase withdrawn for free")
					expect(r.can_carry(offers.state.shop[1].id) and offers.choose(1)=="swap_gun","legal trade offered")
				else:expect(offers.state.screen=="swap_gun" and offers.pending==raw.offer.pending,"pending purchase")
				var cost=offers.state.shop[1].price
				var next=offers.pending
				expect(offers.replace(0)=="shop" and r.gun()==next,"restore swap")
				expect(offers.choose(1)=="shop" and r.tickets==prev-cost,"single payment")
			else:
				expect(offers.skip()=="doors" and offers.service()=="shop","reenter store")
				expect(not offers.can_buy(3) and r.tickets==prev,"previous stock retained")
		"reward":
			var id=offers.state.options[0]
			expect(offers.state.screen=="reward" and p.saved.phase=="reward","pending reward")
			expect(offers.choose(0)=="doors" and (r.rank(id)>0 or r.keepsake==id),"first pick works")
			var before=r.for_save()
			offers.choose(0)
			offers.skip()
			expect(r.for_save()==before,"no second reward")
		"doors":
			expect(r.cell().cleared and r.cell().claimed,"gates unlocked")
			expect(r.advance(0),"advance from old chamber")
		"replace":
			if version=="station" or not r.finding_allowed(raw.offer.pending):
				expect(offers.state.screen=="reward" and offers.pending=="","reconsider an invalid or unnecessary replacement")
				var pick=offers.state.options.find_custom(func(id):return r.rank(id)==0)
				expect(pick>=0 and offers.state.options.all(func(id):return r.finding_allowed(id)),"live offers respect eligibility")
				var selected=offers.state.options[pick]
				var result=offers.choose(pick)
				if version=="station":
					expect(result=="reward" and r.charms.size()==6,"sixth position available")
				else:
					expect(result=="replace" and offers.replace(0)=="reward" and r.rank(selected)==1,"replacement works")
			else:
				var id=offers.pending
				expect(offers.state.screen=="replace" and id!="","pending replacement")
				expect(offers.replace(0)=="reward" and r.rank(id)==1,"replacement works")
			expect(offers.skip()=="doors","second reward exit")
