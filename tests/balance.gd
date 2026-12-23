extends SceneTree
# Automated players for repeatable balance comparisons, not human clear rates.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
var random=RandomNumberGenerator.new()
var failures:=0
var skill:=2
var log_rooms:=false
var tries:=0
var wins:=0
var tech={}
var bank:=0
var progression:=false
var maxed:=false
var start_seed=301728
var focus_hero=-1
const Prizes=preload("res://game/prizes.gd")
const Profile=preload("res://game/profile.gd")
var profile=Profile.new()
var roster=4
var veteran=false
var redline=false
const Gauntlet=preload("res://tests/gauntlet.gd")
var pilot=false
var range_test=false
var pilot_rng=RandomNumberGenerator.new()
var taste={}
var cause=""
var aid=0
var salvage=0
var refreshes=0
var tank=0
var arrived=[]
var pretest
var start_ranks=0
var alternate=false

func _init():
	var args=OS.get_cmdline_user_args()
	if args.size()==2 and args[0]=="fixed":
		fixed_sector(args[1])
		return
	var count=int(args[0]) if args.size()>0 else 1
	var tier=int(args[1]) if args.size()>1 else 0
	skill=int(args[2]) if args.size()>2 else 2
	var mode=args[3] if args.size()>3 else "fresh"
	profile.memory_only=true
	log_rooms="verbose" in args
	redline="redline" in args
	pilot="pilot" in args
	range_test="range" in args
	alternate="roster" in args
	if "all" in args:roster=C.HEROES.size()
	veteran="unlocked" in args or redline
	maxed=mode=="max"
	progression=mode=="series"
	if maxed:
		for spec in C.RESEARCH:tech[spec.id]=spec.cost.size()
	if args.size()>4 and args[4].is_valid_int():start_seed=int(args[4])
	if args.size()>5 and args[5].is_valid_int():focus_hero=int(args[5])
	if focus_hero>=0:roster=C.HEROES.size()
	for i in count:
		if progression and alternate:
			var team=[]
			for candidate in C.HEROES.size():
				if profile.hero_available(candidate):team.append(candidate)
			test(start_seed+i*731,team[posmod(start_seed+17*i,team.size())],tier)
			continue
		for hero in roster:
			if focus_hero>=0 and hero!=focus_hero:continue
			if progression and focus_hero<0 and i%roster!=hero:continue
			test(start_seed+i*731,hero,tier)
	print("Attempts ",tries," wins ",wins," stalls ",failures)
	quit(0 if failures==0 else 1)

func scavenge(g):
	# A human who explores a bit tends to check some (not all) visible
	# drops. Simulate the trip on foot and require the real pickup test.
	var r=g.run
	for d in g.drops.duplicate():
		if not g.actionable(d):continue
		if d.kind=="gun":
			if pilot_rng.randf()>.482:continue
			if weapon_score(d.id,r.is_boss())<weapon_score(r.gun(),r.is_boss())*.93:continue
		elif pilot_rng.randf()>.72:continue
		var point=d.p+Vector3.UP*.648
		for i in 97:
			var dir=g.eye().direction_to(point)
			g.dir=dir
			if g.nearby_drop()==d and g.time-d.since>=.24:
				var previous=r.hp
				if g.take_drop():
					if d.kind=="gun":salvage+=1
					else:aid+=r.hp-previous
				break
			var waypoint=g.arena.waypoint(g.pos,d.p,.33)
			var goal=Vector3(waypoint.x-g.pos.x,0,waypoint.z-g.pos.z).normalized()
			if Vector3(g.pos.x,0,g.pos.z).distance_squared_to(d.p)<4.:goal=Vector3.ZERO
			var forward=Vector3(dir.x,0,dir.z).normalized()
			var move=Vector2(goal.dot(forward.cross(Vector3.UP)),-goal.dot(forward))
			g.step(.044,move,dir,0)

func weapon_score(id:String,boss=false) -> float:
	var preference=taste.get(id,.5)
	if skill>=2:
		var reliability={"rail":.76,"scatter":.22,"snub":.84,"popper":.57,"fire":.63,"tesla":.68,"spinner":.53,"rocket":.39,"disc":.28,"syrup":.63,"swarm":.36,"bounce":.45}
		preference=lerpf(preference,reliability[id],.64)
	if boss and id in ["snub","spinner","rail","syrup","fire"]:preference+=.182
	if not boss and id in ["bounce","tesla","rocket"]:preference+=.142
	return 4.86+preference*4.25

func playstyle(code:int,hero:int):
	pilot_rng.seed=code*5483+73*hero
	for id in C.GUNS:taste[id]=pilot_rng.randf()
	cause="none"
	aid=0
	salvage=0
	refreshes=0
	arrived=[]
	pretest=null
	tank=0
	start_ranks=tech.values().reduce(func(x,y):return x+y,0)

func prep(run):
	if run.at==0:
		arrived.append(run.hp)
		if range_test and run.sector==4 and not pretest:
			pretest=Gauntlet.examine(run)
	if pilot and run.weapons.size()>1 and (run.is_boss() or pilot_rng.randf()<.26):
		var other=run.weapons[1-run.slot].id
		if weapon_score(other,run.is_boss())>weapon_score(run.gun(),run.is_boss()):run.switch()

func use_instrument(g,aim):
	# Occasionally divert a volley to a visible apparatus close to the
	# current line of fire. A held beam still costs ammunition.
	if g.bots.size()<3:return null
	if g.run.gun() in ["disc","rocket","swarm"]:return null
	for fixture in g.arena.fixtures:
		if g.device_timers[fixture.index]>0:continue
		var facing=g.eye().direction_to(fixture.p)
		if facing.dot(aim)<.848 or not g.arena.clear(g.eye(),fixture.p):continue
		return facing
	return null

func shop_items(shop,run):
	for i in 2:
		if shop.can_buy(0) and (not run.needs_swap(shop.state.shop[0].id)):shop.choose(0)
		if shop.can_buy(1) and weapon_score(shop.state.shop[1].id)>weapon_score(run.gun())+.22:
			if shop.choose(1)=="swap_gun":shop.replace(1-run.slot)
		if i!=0 or run.tickets<shop.stock_price()+shop.state.shop[0].price or pilot_rng.randf()>.645 or not shop.refresh_stock():break
		refreshes+=1

# A crossover test of real endgame builds. Every pair gets the same
# character, gun, starting conditions, layout and decision policy per block.
# Hold equipment fixed to measure survival separately from draft preferences.
func fixed_sector(path:String):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:
		printerr("FAIL missing loadouts ",path)
		quit(1)
		return
	pilot=true
	skill=1
	profile.memory_only=true
	tech=preload("res://tests/build_route.gd").TECH.duplicate()
	while file.get_position()<file.get_length():
		var line=file.get_line()
		if line.is_empty():continue
		var row=JSON.parse_string(line)
		assert(row is Dictionary)
		test(int(row.route),int(row.hero),0,row)
	print("Attempts ",tries," wins ",wins," stalls ",failures)
	quit(0 if failures==0 and tries>0 else 1)

func starting_equipment(r,build):
	r.weapons.clear()
	for i in 4:
		r.bosses.append(C.ZONES[r.itinerary[i]].boss)
		r.heart()
	r.clears=32
	r.enter_sector(4)
	assert(r.add_gun(build.weapon))
	for id in build.mods:
		for n in int(build.mods[id]):assert(r.fit(r.gun(),id))
	for n in int(build.rank):assert(r.equip(build.id))
	for n in int(build.second_rank):assert(r.equip(build.second))
	for id in build.research:
		for n in int(build.research[id]):assert(r.add_charm(id))
	assert(r.pair()==build.pair and r.gun()==build.weapon and r.hp==r.max_hp)

func test(code:int,hero:int,tier:int,build:Dictionary={}):
	if progression:tech=profile.lab(hero).tech
	playstyle(code,hero)
	var run=Run.new()
	if progression:profile.begin_run()
	run.start(code,hero,tier,false,0,tech,"redline" if redline else "random")
	if not build.is_empty():starting_equipment(run,build)
	if veteran or maxed:run.access(C.KEEPSAKES.keys())
	elif progression:run.access(profile.mastered_charms())
	random.seed=code+hero*83
	tries+=1
	for room in 60:
		prep(run)
		var g=Sim.new(run)
		g.emit_fx=false
		g.begin()
		var aim=g.dir
		var preferred_move=Vector3.RIGHT
		var desired=g.dir
		var shooting=false
		var next_decision=0.0
		var strafe_sign=1
		var next_turn=1.6
		var target=null
		var last_pos=g.pos
		var elapsed=0.0
		var rounds=0
		var reload_t=0.57+random.randf()*0.1
		var last_jump=0.0
		var end=50*150
		var dt=1.0/50
		for i in end:
			var buttons=0
			elapsed+=dt
			next_decision-=dt
			next_turn-=dt
			if next_decision<=0:
				next_decision=0.145 if skill<2 else (0.085 if skill==2 else 0.048)
				target=null
				var best=-INF
				for e in g.bots:
					if not e.ready():
						continue
					var d=e.center().distance_to(g.eye())
					var cost=32-d+int(e.linked)*19+aim.dot(g.eye().direction_to(e.center()))*6.2 + (3.0 if e.kind in ["hop","bull","buzz"] else 0.0)
					var point=e.weak() if skill>=2 else e.center()
					if not g.arena.clear(g.eye(),point):
						cost-=75.0
					if cost>best:
						target=e
						best=cost
				shooting=false
				if target:
					var accuracy=0.034 if skill<2 else (0.012 if skill==2 else 0.005)
					var focus=target.weak() if skill>=2 else target.center()
					if run.gun() in ["disc","rocket","swarm"]:focus=target.center()+target.vel*clampf(g.eye().distance_to(focus)/32.0,0.0,0.35)
					desired=g.eye().direction_to(focus)
					desired=desired.rotated(Vector3.UP,random.randfn(0,accuracy)).normalized()
					desired.y+=random.randfn(0,accuracy)
					desired=desired.normalized()
					shooting=best> -15
				if pilot and shooting and g.time>1.3 and pilot_rng.randf()<(0.084 if skill>1 else .043):
					var instrument=use_instrument(g,aim)
					if instrument!=null:desired=instrument
				if next_turn<=0 or last_pos.distance_to(g.pos)<0.08:
					strafe_sign*=-1
					next_turn=random.randf_range(1.0,2.4)
				last_pos=g.pos
				var h=Vector3(aim.x,0,aim.z).normalized()
				var s=h.cross(Vector3.UP)
				preferred_move=s*strafe_sign
				if target:
					var d=g.pos.distance_to(target.pos)
					if not shooting:
						preferred_move=g.arena.waypoint(g.pos,target.pos,0.42)-g.pos
						preferred_move.y=0
					else:
						var ideal=5.0 if run.gun()=="scatter" else 10.0
						preferred_move+=h*clampf((d-ideal)*0.28,-1.7,1.9)
				if absf(g.pos.x)>13:
					preferred_move.x=-signf(g.pos.x)
				if absf(g.pos.z)>13:
					preferred_move.z=-signf(g.pos.z)
				if skill>=2:
					var v=preferred_move.normalized()
					var bpos=Vector3(g.pos.x,0,g.pos.z)
					if not g.arena.free_point(bpos+v*1.35,0.41):
						if g.arena.free_point(bpos-v*1.13,0.4):
							strafe_sign*=-1
							preferred_move=-preferred_move
						else:
							preferred_move=v.cross(Vector3.UP)
				if skill==0:
					preferred_move=Vector3.ZERO
				if skill>0:
					if g.power_cd<=0 and target and shooting and aim.dot(desired)>0.88:
						buttons|=Sim.POWER
					var risk=false
					for b in g.orbs:
						if not b.friendly and b.pos.distance_to(g.body())<3.15 and b.vel.normalized().dot(b.pos.direction_to(g.body()))>0.68:
							risk=true
					for e in g.bots:
						if (e.charge>0 or e.wind>0) and e.pos.distance_to(g.pos)<4.0:
							risk=true
					for m in g.hazards:
						if m.kind in ["ring","return"] and absf(m.r-m.p.distance_to(g.pos))<3.5:
							buttons|=Sim.JUMP
						if m.kind in ["laser","dipole"] and m.time<0.31 and Vector3(g.pos.x,0.78,g.pos.z).distance_to(Geometry3D.get_closest_point_to_segment(g.pos,m.a,m.b))<2.8:
							buttons|=Sim.JUMP
						if m.kind=="tide" and m.time<0.47 and m.p.distance_to(g.pos)<m.r:risk=true
						if m.kind in ["mark","frost"] and m.time>0 and m.p.distance_to(g.pos)<m.r+0.6:
							risk=true
					if risk and g.dash_charges>0 and (skill>=2 or random.randf()<0.45):
						buttons|=Sim.DASH
					if elapsed-last_jump>1.3 and (random.randf()<0.135 or (hero==1 and shooting)):
						buttons|=Sim.JUMP
						last_jump=elapsed
					if g.reload_left>0 and g.reload_progress()>=reload_t and (skill>=2 or random.randf()<0.33):
						buttons|=Sim.RELOAD
					if g.reload_left<=0 and run.ammo()<run.capacity()*0.5 and g.wave_wait>0.3:
						buttons|=Sim.RELOAD
			var turn=aim.angle_to(desired)
			aim=aim.slerp(desired,minf(1,dt*(3.65 if skill<2 else (6.65 if skill==2 else 11.5))/maxf(0.001,turn))).normalized()
			if shooting and aim.dot(desired)>0.989:
				buttons|=Sim.FIRE
			var heading=Vector3(aim.x,0,aim.z).normalized()
			var move=Vector2(preferred_move.dot(heading.cross(Vector3.UP)), -preferred_move.dot(heading)).normalized()
			g.step(dt,move,aim,buttons)
			rounds=i
			if g.cleared or g.failed:
				break
		tank+=g.hurt_total
		if log_rooms:
			print("  Room ",room+1," ",g.run.mutator," time ",snapped(elapsed,0.01)," dmg taken ",g.hurt_total," left ",run.hp," bots ",run.kills-g.kills_start," weapon ",run.gun())
		if rounds>=end-1:
			print("STALLED ",code," stage ",room+1," pos ",g.pos," wave ",g.wave," bots ",g.bots.size()," target ",target.kind if target else "--", " at ",target.pos if target else Vector3.ZERO)
			failures+=1
			break
		if g.failed:
			cause=g.death_cause.replace(" ","_")
			break
		if run.finished():
			wins+=1
			break
		if not build.is_empty():
			var forward=-1
			for i in run.choices.size():
				if run.choices[i].target==run.at+1:forward=i
			assert(run.advance(forward))
			continue
		if pilot:scavenge(g)
		var p=Prizes.new(run)
		var stage=p.finish_room({"tickets":0,"perfect":g.hurt_total==0})
		while stage=="reward":
			if p.state.kind=="keepsake":
				var chosen=random.randi_range(0,p.state.options.size()-1)
				if run.secondary and run.charm_rank(p.state.options[0]) and random.randf()<.84:chosen=0
				stage=p.choose(chosen)
				if stage=="swap_charm":
					var penalties=[]
					for key in run.pendants():
						var value=run.charm_rank(key)-1
						for id in run.lost_findings(key):value+=run.rank(id)
						penalties.append(value)
					if penalties.min()>1 or (penalties.min()>0 and pilot_rng.randf()>.22):
						p.cancel()
						stage=p.skip()
					else:stage=p.replace(penalties.find(penalties.min()))
				continue
			if p.state.kind=="gun":
				var offered=p.state.options[0]
				var delta=rating(run,offered,true)-rating(run,run.gun(),true)
				if delta>.5 or (run.weapons.size()==1 and pilot_rng.randf()<.38):
					stage=p.choose(0)
					if stage=="swap_gun":stage=p.replace(1-run.slot)
				else:
					var pick=-1
					var top=-1.
					for j in range(1,p.state.options.size()):
						var part=p.option(j)
						var score=pilot_rng.randf()+float(part.weapon==run.gun())*.52+(.28 if part.id=="drive" else .0)
						if score>top:pick=j;top=score
					stage=p.choose(pick) if pick>=0 else p.skip()
				continue
			var best_score=-100.0
			var ix=-1
			for i in p.state.options.size():
				var id=p.state.options[i]
				var q=rating(run,id,false)
				if q>best_score:best_score=q;ix=i
			var chosen=p.state.options[ix]
			if run.needs_swap(chosen):
				var low=10000.0
				var who=-1
				for j in run.charms.size():
					var id=run.charms.keys()[j]
					var q=rating(run,id,false)*run.rank(id)*0.82
					if q<low:who=j;low=q
				if best_score>low:
					stage=p.choose(ix)
					if stage=="replace":stage=p.replace(who)
				elif p.roll():stage="reward"
				else:stage=p.skip()
			else:stage=p.choose(ix)
		if run.is_boss():
			run.advance_sector()
			continue
		var point=run.at
		var index=-1
		for j in run.choices.size():
			var pick=run.choices[j]
			if pick.target==point+1:index=j
			if pick.kind=="supply" and run.tickets>=49:
				run.advance(j)
				var shop=Prizes.new(run)
				shop.service()
				if run.hp<run.max_hp-12:shop.choose(2)
				if shop.can_buy(3):shop.choose(3)
				if pilot:shop_items(shop,run)
				run.advance(0)
			elif pick.kind=="clinic" and run.hp<run.max_hp:
				run.advance(j)
				Prizes.new(run).service()
				run.advance(0)
			elif pick.kind=="archive":
				run.advance(j)
				Prizes.new(run).service()
				run.advance(0)
		if not run.advance(index):
			print("TRAVEL FAILED ",run.cell().code)
			failures+=1
			break
	if progression:
		profile.finish(run,run.finished(),"Simulation")
		bank=profile.lab(hero).data
		for _i in 12:
			var best=-1
			var lowest=INF
			for idx in C.RESEARCH.size():
				var item=C.RESEARCH[idx]
				var rank=tech.get(item.id,0)
				if rank>=item.cost.size():continue
				var cost=item.cost[rank]
				var price=cost*[1.0,0.8,1.3,0.54,1.5,2.1,0.38,2.0][idx]
				if price<lowest:
					lowest=price
					best=idx
			if best<0:break
			if not profile.invest(best,hero):break
			tech=profile.lab(hero).tech
			bank=profile.lab(hero).data
	var records=["pair",run.pair() if run.secondary else "-","other",run.secondary if run.secondary else "-","stier",run.secondary_rank,"mods",run.weapons[run.slot].mods.values().reduce(func(x,y):return x+y,0),"death",cause if cause!="" else "none","heal",aid,"salvage",salvage,"spent",run.purchases,"refresh",refreshes,"activated",run.apparatus,"damage",tank,"money",run.tickets,"labs",start_ranks,"peak",int(pretest.both) if pretest else -1,"revive",int(run.revived)]
	print("Seed ",code," ",C.HEROES[hero].name," / ",C.DIFFICULTIES[tier].name," skill ",skill," cleared ",run.clears," hp ",run.hp," kills ",run.kills," play ",roundi(run.elapsed),"s", " bosses ",run.bosses.size()," data ",run.data_earned()," won ",int(run.finished())," gear ",run.gun()," ",run.charms," pendant ",run.keepsake if run.keepsake else "-"," tier ",run.keepsake_rank," difficulty ",tier," funds ",bank," upgrades ",tech.values().reduce(func(x,y):return x+y,0)," "," ".join(records))

func rating(run,id:String,gun:bool) -> float:
	if gun and pilot:return weapon_score(id)
	if skill<2 and random.randf()<0.7:return random.randf()*10
	if gun:return {"rail":9,"scatter":6.6,"snub":9.2,"popper":6,"fire":8,"tesla":7,"spinner":6.9,"rocket":5,"disc":5.4,"syrup":7.5,"swarm":6.4,"bounce":6.2}[id]
	return {"shield":12 if run.rank("shield")==0 else 3,"ice":8,"pepper":5,"star":9,"twin":11,"mint":9,"clover":10,"egg":7,"wing":8,"tooth":6,"fuse":5,"magnet":5,"bolt":6,"donut":7,"ufo":6,"ghost":7,"time":6,"shoe":6}.get(id,4.0)+int(run.rank(id)>0)+int(run.Draft.fits(id,run.Draft.capability(run)))*1.5+int(id in C.PROTOTYPES)*6.0
