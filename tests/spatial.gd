extends SceneTree

# The shot broad phase must preserve the earliest contact, including
# cases with props on grid boundaries and starts outside the room.
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")

func _init():
	var dice=RandomNumberGenerator.new()
	dice.seed=307753
	var count=0
	var missed=0
	for scene in 70:
		var r=Run.new()
		var arena=scene%7==6
		r.start(133597+scene*51,0,1,false,0,{},"continuum" if arena else "seed")
		if not arena:
			r.enter_sector(scene%5)
			r.layout=scene%8
		var a=Sim.new(r).arena
		for i in 1500:
			var p=Vector3(dice.randf_range(-26.,26.),dice.randf_range(.01,7.),dice.randf_range(-26.,26.))
			if i%3==0:
				var b=a.blocks[i%a.blocks.size()]
				p=b.get_center()+b.size*Vector3(.5,dice.randf_range(-.5,.5),dice.randf_range(-.5,.5))
			if i%7==0:p.z=4.*roundf(p.z/4.)
			var d=Vector3(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),dice.randf_range(-1.,1.)).normalized()
			var length=dice.randf_range(.01,2.4) if i%5!=0 else 75.
			var radius=dice.randf_range(.0,.548)
			var fast=a.trace(p,d,length,radius)
			var floor_fast=a.floor_at(p,radius)
			a.indexed_count=-1
			if a.trace(p,d,length,radius)!=fast or a.floor_at(p,radius)!=floor_fast:missed+=1
			a.indexed_count=a.blocks.size()
			count+=1
	print("Sweeps and floor queries ",count-missed,"/",count)
	quit(0 if not missed else 1)
