extends SceneTree

const Encounters=preload("res://game/encounters.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
var failures:=0

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init():
	var run=Run.new()
	run.start(481215,0,0,false,0,{})
	var g=Sim.new(run)
	g.wave=2
	g.pos=Vector3.UP*3
	g.dir=Vector3(0,1,-1).normalized()
	for point in [Vector3.FORWARD*10,Vector3.RIGHT*12,Vector3.BACK*15]:
		check(is_zero_approx(Encounters.spawn_clearance(point,[g])),"boundary "+str(point))
		g.arena.spawns.assign([point.normalized()*9,point*.99,point])
		for i in 20:
			check(Encounters.place(g,"buzz",i,false)==point,"safe socket "+str(point))
	var front=Vector3.FORWARD*9
	var rear=Vector3.BACK*13
	g.arena.spawns.assign([rear,front])
	check(Encounters.place(g,"buzz",0,false)==front,"smallest shortfall")
	g.spawn("buzz",front)
	check(Encounters.place(g,"buzz",1,false)==rear,"avoid stacking")
	g.bots.clear()
	g.pos=Vector3.ZERO
	var wing=Sim.new(run)
	g.pair_with(wing)
	wing.pos=Vector3.BACK*2
	wing.dir=Vector3.BACK
	var near=Vector3.FORWARD*11
	var far=Vector3.FORWARD*14
	g.arena.spawns.assign([near,far])
	check(Encounters.place(g,"buzz",0,false)==far,"farther pilot facing away")
	wing.downed=true
	check(Encounters.spawn_clearance(near,g.pilots())>0,"ignore downed pilot")
	g.wave=1
	check(Encounters.place(g,"buzz",0,true) in [near,far],"opening buffer")
	print("Wave spacing failures=",failures)
	quit(int(failures>0))
