extends SceneTree
# Cover the full specialist x firearm x pendant cross product and all pairs
# of findings. These deliberately extreme stacks are possible effects tests.
# Do not include them in the random-draw balance sample.
const C=preload("res://game/catalog.gd")
const G=preload("res://game/combat.gd")
const R=preload("res://game/run.gd")
const Gauntlet=preload("res://tests/gauntlet.gd")
var pairs={}
var rank_seen={}
var active_events={}
var checks:=0
var bad:=0
var worst:=0
var peak:=0
var viable:=0
var total:=0
var dice=RandomNumberGenerator.new()
var context=""

func check(ok,msg):
	checks+=1
	if ok:return
	if bad<12:printerr("FAIL ",context," ",msg)
	bad+=1

func random_order(items:Array):
	var a=items.duplicate()
	for j in range(a.size()-1,0,-1):
		var other=dice.randi_range(0,j)
		var prev=a[j]
		a[j]=a[other]
		a[other]=prev
	return a

func push_finding(r,id:String):
	var desired=C.max_rank(id) if total%2==0 else dice.randi_range(1,C.max_rank(id))
	for j in desired:check(r._install_finding(id),"rank "+id)
	check(r.rank(id)==desired,"rank cap "+id)
	rank_seen[id+"_"+str(desired)]=true

func deck(hero:int,gun:String,charm:String,first:String="",second:String=""):
	var r=R.new()
	r.start(315177+total,hero,0,false,0,{"power":4})
	r.access(C.KEEPSAKES.keys())
	for i in 1+total%3:check(r.equip(charm),"pendant rank")
	if r.gun()!=gun:r._install_gun(gun)
	check(r.gun()==gun and r.keepsake==charm,"equipped")
	if first!="":
		push_finding(r,first)
		push_finding(r,second)
	for id in random_order(C.CHARMS.keys()):
		if r.charms.size()==C.MAX_CHARMS:break
		if not r.charms.has(id):push_finding(r,id)
	for a in r.charms:
		for b in r.charms:
			if a<b:pairs[a+" "+b]=true
	for w in r.weapons:w.ammo=r.capacity(w.id)
	check(r.charms.size()==7,"legal finding limit")
	return r

func exposure(r):
	var g=G.new(r)
	g.emit_fx=false
	g.invuln=300.
	g.begin()
	var triggers=0
	var max_shots=0
	var target=null
	for tick in 292:
		var action=G.FIRE
		if tick in [61,159]:action|=G.DASH
		if tick in [77,192]:action|=G.JUMP
		if tick==86:action|=G.POWER
		if tick==141:action|=G.RELOAD
		if g.reload_left>0. and g.reload_progress()>.552:action|=G.RELOAD
		if target==null or not target.ready():target=g.target(g.eye(),[],65.)
		var aim=g.eye().direction_to(target.weak()) if target else g.dir
		g.step(.02,Vector2(.6 if tick%58<29 else -.6,-.36),aim,action)
		max_shots=maxi(max_shots,g.orbs.size())
		if tick%24==0:
			check(g.pos.is_finite() and g.dir.is_finite() and g.vel.is_finite(),"movement finite")
			check(r.ammo()>=0 and r.ammo()<=r.capacity(),"valid ammo")
			for b in g.bots:check(b.pos.is_finite() and is_finite(b.hp),"enemy finite")
			for b in g.orbs:check(b.pos.is_finite() and b.vel.is_finite() and is_finite(b.damage),"projectile finite")
		if g.cleared:break
	peak=maxi(peak,max_shots)
	check(r.shots>0 and r.hp==r.max_hp and not g.failed,"can fire")
	check(r.hits>=0 and r.hits<=r.shots and r.kills<=16,"sane combat accounting")
	worst=maxi(worst,r.damage)
	for id in r.breakthroughs:active_events[id]=active_events.get(id,0)+r.breakthroughs[id]

func run_case(hero:int,gun:String,charm:String,first:String="",second:String=""):
	context=str(total," ",hero,"/",gun,"/",charm," ",first," ",second)
	var r=deck(hero,gun,charm,first,second)
	var report=Gauntlet.examine(r)
	check(report.boss.dealt>0. and report.crowd.dealt>0.,"effective at range")
	check(report.boss.ratio<=1. and report.crowd.ratio<=1. and is_finite(report.crowd.ratio) and is_finite(report.boss.ratio),"damage capped to targets")
	if report.both:viable+=1
	exposure(r)
	total+=1

func _init():
	dice.seed=448730
	for hero in C.HEROES.size():
		for gun in C.GUNS:
			for charm in C.KEEPSAKES:run_case(hero,gun,charm)
	var ids=C.CHARMS.keys()
	var missing=0
	for i in ids.size():
		for j in range(i+1,ids.size()):
			var key=ids[i]+" "+ids[j] if ids[i]<ids[j] else ids[j]+" "+ids[i]
			if pairs.has(key):continue
			missing+=1
			run_case(i%8,C.GUNS.keys()[j%12],C.KEEPSAKES.keys()[i%C.KEEPSAKES.size()],ids[i],ids[j])
	check(pairs.size()==ids.size()*(ids.size()-1)/2,"all pairs")
	check(rank_seen.size()==(ids.size()-C.PAIRS.size())*3+C.PAIRS.size(),"every legal rank")
	print("Observed triggers ",active_events)
	print("LOADOUTS ",checks-bad,"/",checks," checks, ",total," combinations, ",missing," targeted pairs, ",pairs.size()," unique pairs, ",rank_seen.size()," ranks, ",peak," peak live rounds")
	quit(1 if bad>0 else 0)
