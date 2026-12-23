extends SceneTree
# Input tests at the simulation boundary, including brief presses and
# resource costs. No enemy director RNG is consumed by a visual operation.
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Z=Vector3.FORWARD
var checks=0
var failures={}
var context=""
var g
var r
var dt=.01

func check(test:bool,label:String):
	checks+=1
	if test:return
	if failures.get(label,0)<2:print("Fail ",label," ",context)
	failures[label]=failures.get(label,0)+1

func game(hero=0):
	r=Run.new()
	r.start(282967,hero,0,false)
	g=Sim.new(r)
	g.emit_fx=false
	g.cleared=true
	g.started=true
	g.time=1.

func tick(buttons=0,move=Vector2.ZERO):
	g.step(dt,move,Z,buttons)

func for_time(seconds,buttons=0,move=Vector2.ZERO):
	for i in ceili(seconds/dt):tick(buttons,move)

func hands(id):
	game()
	context=id+" "+str(dt)
	r._install_gun(id)
	g.fire_cd=.067
	tick(Sim.TRIGGER|Sim.FIRE)
	check(r.shots==0,"early tap")
	for_time(.2)
	var expected=3 if id=="fire" else 1
	check(r.shots==expected,"one tap")
	g.fire_cd=.14
	tick(Sim.TRIGGER|Sim.FIRE)
	for_time(.16)
	check(r.shots==expected,"expired tap")
	g.fire_cd=.055
	tick(Sim.FIRE)
	for_time(.14)
	check(r.shots==expected,"stop on release")
	tick(Sim.RELOAD)
	check(g.reload_left>0,"reload")
	g.reload_left=.079
	tick(Sim.TRIGGER|Sim.FIRE)
	for_time(.182)
	check(r.shots>expected,"late tap through reload")
	tick(Sim.SWAP)
	check(g.burst==0 and g.reload_left==0 and g.swap_left<.28 and g.swap_left>.12,"swap time")
	r.weapons[r.slot].ammo-=2
	var near=g.swap_left-.07
	for_time(near)
	tick(Sim.RELOAD)
	for_time(.09)
	check(g.reload_left>0,"reload after switch")
	for_time(.48*g.reload_length)
	while not g.ready_to_reload() and g.reload_left>0:tick()
	tick(Sim.RELOAD)
	check(r.perfects==1 and g.reload_left==0 and r.ammo()==r.capacity(),"perfect reload")
	tick(Sim.SWAP)
	for_time(.29)
	r.weapons[r.slot].ammo=0
	tick()
	check(g.reload_left>0,"automatic reload")
	tick(Sim.RELOAD)
	check(g.missed_reload,"missed window")
	for_time(g.reload_length+.056)
	check(r.ammo()==r.capacity() and r.perfects==1,"ordinary reload")

func movement(hero):
	game(hero)
	context="move "+str(hero)+" dt "+str(dt)
	var start=g.pos
	for_time(.196,0,Vector2.UP)
	check(g.pos.distance_to(start)>.72,"acceleration")
	for_time(.146,0,Vector2.DOWN)
	check(g.vel.z>0,"counterstrafe")
	for_time(.2)
	check(g.vel.length()<.001,"braking")
	tick(Sim.JUMP)
	check(not g.grounded and g.vel.y>0.0,"jump")
	for_time(.181,0,Vector2.RIGHT)
	check(g.vel.x>3.1,"air control")
	for_time(.224,0,Vector2.LEFT)
	check(g.vel.x<0,"air reversal")
	if hero==1:
		tick(Sim.JUMP)
		check(g.vel.y>8.,"air jump")
	g.grounded=false
	g.jumps=0
	g.pos.y=.27
	g.vel=Vector3.DOWN*4
	tick(Sim.JUMP)
	for_time(.092)
	check(g.vel.y>6.,"jump buffer")
	g.vel=Vector3.ZERO
	g.pos=start
	g.grounded=true
	g.chilled=1.2
	g.dash_charges=0
	g.dash_recharge=.064
	tick(Sim.DASH,Vector2.LEFT)
	for_time(.224,0,Vector2.LEFT)
	check(g.dashes_used==1 and g.invuln>0.,"buffered invulnerability")
	check(g.chilled==0 and g.pos.x<-3.52,"dash thaws")
	g.cleared=false
	g.wave_wait=5.
	g.power_cd=.064
	tick(Sim.POWER)
	for_time(.103)
	check(g.power_cd>1.0,"power buffer")

func launch(hero,rank):
	game(hero)
	context="launch hero %d Airfoil %d"%[hero,rank]
	r.charms["wing"]=rank
	g.pos=g.arena.pads[0]
	tick()
	var available=1+int(hero==1)+rank
	check(g.vel.y>15. and g.jumps==available,"free launch")
	for_time(.64)
	for i in available:
		tick(Sim.JUMP)
		check(g.vel.y>9. and g.jumps==available-i-1,"jump after launch")
		for_time(.39)
	tick(Sim.JUMP)
	check(g.vel.y<1. and g.jumps==0,"no spare jump")

func pickups():
	game()
	var p=g.pos
	g.drops=[{"uid":122,"kind":"heal","p":p+Z,"since":.01},{"uid":125,"kind":"gun","p":p+Z*2,"id":"rail","since":.01}]
	check(g.nearby_drop().uid==125,"full health does not obstruct gun")
	check(g.take_drop() and r.gun()=="rail" and r.weapons.size()==2,"first gun")
	r.weapons[r.slot].ammo=2
	g.drops[0].id="fire"
	g.drops[0].kind="gun"
	check(g.take_drop() and r.gun()=="fire" and g.drops[0].id=="rail" and g.drops[0].ammo==2,"trade")
	check(not g.take_drop(),"pickup debounce")
	g.time+=.27
	check(g.take_drop() and r.gun()=="rail" and r.ammo()==2,"preserve ammo")
	g.drops[0].id=r.weapons[1-r.slot].id
	g.time+=.36
	check(not g.take_drop(),"duplicate")
	g.drops[0].kind="heal"
	r.hp=r.max_hp-22
	check(g.take_drop() and r.hp==r.max_hp-6,"heal")
	for s in [-1,1]:
		g.drops.append({"uid":152+s,"kind":"gun","p":p+Vector3(s,0,-1.31),"id":"bounce" if s==1 else "fire","since":.01})
	for s in [-1,1]:
		g.dir=(Z+Vector3.RIGHT*s).normalized()
		check(g.nearby_drop().uid==152+s,"choose with aim")

func _initialize():
	for each in [90.,110.,144.,240.]:
		dt=1./each
		for id in C.GUNS:hands(id)
		for p in C.HEROES.size():movement(p)
		for hero in [0,1]:
			for rank in range(4):launch(hero,rank)
	pickups()
	print("HANDLING ",checks," checks, failures ",failures)
	quit(0 if failures.is_empty() else 1)
