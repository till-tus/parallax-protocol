extends SceneTree
# Drive the full wave and award life cycle, including every saved interlude.
# Forced kills isolate progression from the separate skill and DPS tests.
const Profile=preload("res://game/profile.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const C=preload("res://game/catalog.gd")
const Prizes=preload("res://game/prizes.gd")
const Ring=preload("res://game/continuum.gd")
var profile=Profile.new()
var checks=0
var failures=0
var where=""
var bosses={}
var pulses={}
var shots=0
var peak=0
var g
var r
var perfect_rank=0
var cashier=0

func check(p,why):
	checks+=1
	if p:return
	if failures<12:printerr("FAIL ",where," ",why)
	failures+=1

func validate_unlocks():
	check(not profile.variant_open("redline") and not profile.variant_open("continuum"),"modes must start locked")
	var story=Run.new()
	story.start(443031,1,1,false)
	profile.begin_run()
	story.bosses=["iris","sol","gauss","atlas","umbra"]
	story.kills=380
	story.room=43
	story.clears=43
	story.score=265702
	story.elapsed=1420.
	profile.finish(story,true,"Singularity contained")
	check(profile.variant_open("redline") and profile.variant_open("continuum"),"open after win")
	for award in ["Continuum","Redline",C.HEROES[7].name,C.KEEPSAKES.micro.name+" • Gold clasp"]:
		check(award in profile.new_awards,"post-clear reward "+award)
	for code in 80:
		var s=Run.new()
		s.start(222229+code*31,0,0,false,2,{"reserve":3,"ability":2},"redline")
		check(s.mode()=="redline" and s.difficulty==1 and s.tech("reserve")==0 and s.tech("ability")==2,"hard contract")
		check(s.itinerary[0] in [1,2,3,4] and s.itinerary.slice(3,5)==[0,5],"reverse route")
		for i in 5:
			s.enter_sector(i)
			for cell in s.cells:
				check(cell.mutator in s.Sector.MODS if cell.kind not in s.Sector.SAFE else cell.mutator=="","unstable chambers")
			var copy=Run.new()
			check(copy.load_save(s.for_save()) and copy.mode()=="redline" and copy.itinerary==s.itinerary,"redline save")
		var h=Sim.new(s)
		h.hurt(999,Vector3.ZERO,"fall")
		check(h.failed and not s.revived,"single life")
	var red=Run.new()
	red.start(808525,3,2,false,4,{},"redline")
	red.elapsed=1861.
	profile.begin_run()
	profile.finish(red,true,"Singularity contained")
	check(profile.stats.redline_wins==1 and profile.open_paints()[7],"redline finish")
	check(profile.stats.records[0].mode=="random" and profile.stats.records[1].mode=="redline","campaign board")

func checkpoint(p=null):
	var data={} if not p else p.checkpoint()
	var screen="play" if not p else p.state.screen
	profile.save_room(g,.02,-.149,screen,data)
	var expected=profile.stats.duplicate(true)
	var save=profile.saved.duplicate(true)
	var copy=profile.restore()
	check(copy!=null,"save readable")
	if not copy:return
	check(copy.run.for_save()==r.for_save(),"run roundtrip")
	check(copy.run.zone()==r.zone() and copy.run.is_boss()==r.is_boss(),"room identity")
	check(copy.wave==g.wave and copy.wave_count==g.wave_count and copy.wave_wait==g.wave_wait,"cadence")
	check(copy.relay==g.relay and copy.relay_wait==g.relay_wait and copy.relay_bursts==g.relay_bursts,"relay status")
	check(copy.rng.state==g.rng.state and copy.orbs.size()==g.orbs.size(),"random stream and bullets")
	check(copy.arena.styles==g.arena.styles and copy.arena.blocks==g.arena.blocks,"geometry")
	if p:
		var duplicate=Prizes.new(copy.run)
		duplicate.restore(profile.saved.offer)
		check(duplicate.checkpoint()==p.checkpoint(),"unspent reward")
	profile.save_room(copy,.02,-.149,screen,data)
	check(profile.stats==expected,"no duplicate awards")
	copy=profile.restore()
	if not g.cleared:
		copy.events.clear()
		g.events.clear()
		for i in 37:
			g.step(.012,Vector2(.6,.11),Vector3.FORWARD,0)
			copy.step(.012,Vector2(.6,.11),Vector3.FORWARD,0)
		check(copy.pos.is_equal_approx(g.pos) and copy.bots.size()==g.bots.size() and copy.orbs.size()==g.orbs.size(),"mid-wave determinism")
		check(copy.relay==g.relay and copy.rng.state==g.rng.state,"pattern replay")
		check(profile.saved==save,"no shallow mutable checkpoint")
	g=copy
	r=g.run
	if p:p.run=r

func draft(w:int):
	var p=Prizes.new(r)
	var ev=null
	for e in g.events:
		if e.tag=="clear":ev=e
	check(ev!=null,"missing award")
	if ev==null:return
	var next=p.finish_room(ev)
	check(next=="reward","reward interlude")
	var charm=w==1 or w%5==0
	check(p.state.kind==("keepsake" if charm else "charm"),"choice type")
	checkpoint(p)
	var count=0
	while next!="doors" and count<9:
		count+=1
		if next=="shop":
			check(w%5==0 and p.state.shop.size()==4,"shop after guardian")
			if p.can_buy(0):
				next=p.choose(0)
				if next=="replace":next=p.replace(1)
				check(next=="shop" and not p.can_buy(0),"no double purchase")
			checkpoint(p)
			next=p.skip()
			cashier+=1
		elif next=="reward":
			check(p.state.options.size()==3,"all three choices")
			var index=0
			if w%5==3 and count==2:
				check(p.state.kind=="gun" and p.option(0).kind=="gun","mid-cycle arsenal")
				check(p.option(1).kind=="mod" and p.option(2).kind=="mod","two fittings in the arena")
				checkpoint(p)
				if w%10==3:index=1
			if p.state.kind=="charm":
				for i in 3:
					if r.charms.has(p.state.options[i]):index=i
			next=p.choose(index)
			if next=="replace":next=p.replace(1)
			if next in ["swap_gun","swap_charm"]:next=p.replace(0)
		else:
			check(false,"unexpected offer chain "+next)
			break
	check(count in [1,2,3] and next=="doors","draft ends")
	var prev=r.endless_wave
	if Ring.resume(g):
		check(r.endless_wave==prev and w%5==0,"advance at guardian")
		g=Sim.new(r)
		g.begin()
	check(not g.cleared and g.wave_wait>0,"ready to resume combat")
	g.invuln=100.
	checkpoint()

func run_wave(w:int):
	where="w%d"%w
	g.events.clear()
	g.invuln=100.
	for j in 212:
		if g.wave_wait<=0:break
		g.step(.018,Vector2.ZERO,Vector3.FORWARD,0)
	check(g.wave==posmod(w-1,5)+1 and r.room==w,"local and absolute index")
	check(g.bots.size()>0 and g.arena.gates.is_empty() and g.nearby_door()==-1,"sealed arena")
	check(g.arena.edge==25 and g.arena.fixtures.size()==2 and g.arena.pads.size()==4,"arena capacity")
	check(g.arena.fixtures[0].hot!=g.arena.fixtures[1].hot,"both thermal polarities")
	check(r.is_boss()==(w%5==0) and (g.boss!=null)==(w%5==0),"guardian interval")
	if g.boss:bosses[g.boss.kind]=true
	for b in g.bots:
		check(g.arena.free_point(b.pos,b.radius),"spawn "+b.kind)
	var did_check=false
	var grounded=false
	var full=false
	var fired=false
	for i in 390:
		var k=i%182
		g.step(1./60.,Vector2(sin(k*.02),cos(k*.02))*.68,Vector3.FORWARD,0)
		if not g.relay.is_empty():
			pulses[g.relay.shape]=true
			if w%4==0 and not grounded:
				var apparatus=g.arena.fixtures[0]
				var prev_score=r.score
				g.Laws.trigger(g,apparatus)
				check(g.relay.is_empty() and r.score>=prev_score+250,"relay grounding")
				grounded=true
			elif not did_check:
				checkpoint()
				did_check=true
		for b in g.orbs:
			if b.kind!="pulse":continue
			check(b.vel.is_finite() and b.damage>0 and b.ttl>0. and not b.friendly,"live pulse")
			if b.age<.016 and b.ttl>0:shots+=1
			fired=true
		peak=maxi(peak,g.orbs.size())
		if fired and (g.relay.is_empty() or i>286):
			full=true
			break
	check(full,"barrage launched")
	check(not g.failed,"protected progression")
	g.events.clear()
	var prev=r.endless_wave
	for i in 30:
		for b in g.bots:
			b.hp=0.
		g.step(.012,Vector2.ZERO,Vector3.FORWARD,0)
		if g.cleared or g.wave_wait>0:break
	check(r.endless_wave==prev+1 and r.endless_wave==w,"wave completion")
	check(r.bosses.size()==w/5 and not r.finished(),"no final wave")
	if w==1 or w%5 in [3,0]:
		check(g.cleared,"earned break")
		draft(w)
	else:
		check(not g.cleared and g.wave_wait>.1,"flowing directly to next wave")
		checkpoint()
	profile.credit(r)
	check(profile.stats.best_wave==w and profile.stats.arena_best==r.score,"rank updated")
	check("micro" in profile.mastered_charms() and profile.open_paints()[8]==(w>=20),"mileposts")

func _init():
	profile.memory_only=true
	validate_unlocks()
	var old=profile.stats.duplicate(true)
	r=Run.new()
	profile.begin_run(true)
	r.start(131277,1,0,false,3,{"vital":2,"sustain":1},"continuum")
	r.access(profile.mastered_charms())
	g=Sim.new(r)
	g.begin()
	var count=36
	var args=OS.get_cmdline_user_args()
	if args.size():count=clampi(int(args[0]),1,512)
	for w in range(1,count+1):
		run_wave(w)
		if failures>=10:break
	if count>=30:check(bosses.size()==6 and pulses.size()==6,"all guardians and patterns")
	check(cashier==count/5,"resupply count")
	profile.finish(r,false,"Endurance")
	check(profile.stats.records==old.records and profile.stats.best_score==old.best_score,"separate board")
	for key in ["attempts","victories","defeats","streak","best_sector","best_room","fastest","wins","hard_wins","redline_wins"]:
		check(profile.stats[key]==old[key],"campaign isolation "+key)
	check(profile.stats.arena_runs==1 and profile.stats.arena_records[0].wave==count and profile.saved.is_empty(),"endless record")
	print("Continuum + Redline ",checks-failures,"/",checks," checks, ",r.endless_wave," waves, ",bosses.size()," guardians, ",pulses.size()," relay patterns, ",shots," observed pulses, peak projectiles ",peak,", ",cashier," supply breaks")
	quit(1 if failures>0 else 0)
