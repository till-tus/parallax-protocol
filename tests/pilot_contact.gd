extends SceneTree

const Coop=preload("res://game/coop.gd")
const Sim=preload("res://game/combat.gd")
const Contact=preload("res://game/pilot_contact.gd")
const A={"code":472751,"hero":0,"tier":0,"paint":0,"tech":{}}
const B={"code":472751,"hero":1,"tier":0,"paint":0,"tech":{}}
const SIZE=Sim.Arena.RADIUS*2.
var failures:=0
var checks:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15:printerr("FAIL ",label)

func input_for(move:=Vector2.ZERO,buttons:=0):
	return {"move":move,"look":Vector3.FORWARD,"focus":false,"buttons":buttons,
		"paused":false,"action":0,"arg":0,"room":1}

func pair():
	var team=Coop.new([A,B])
	var arena=Sim.Arena.new()
	for p in team.players:
		p.arena=arena
		p.cleared=true
		p.started=true
		p.pos=Vector3.RIGHT*(p.pilot*2.-1.)
	return team

func apart(a,b):
	var d:Vector3=a.pos-b.pos
	return absf(d.y)>=Sim.Arena.BODY or Vector2(d.x,d.z).length()>=SIZE-.00005

func _init():
	for mask in [0,Sim.DASH]:
		for moving in [0,1,2]:
			var team=pair()
			var a=team.players[0]
			var b=team.players[1]
			for i in 45:
				var button=mask if i==0 else 0
				team.tick([input_for(Vector2.RIGHT,button) if moving!=1 else input_for(),
					input_for(Vector2.LEFT,button) if moving!=0 else input_for()])
				check(apart(a,b) and a.pos.x<b.pos.x,"opposing pilots remain separated")
			check(absf(a.pos.distance_to(b.pos)-SIZE)<.001,"body radii")
			if moving==0:check(b.pos==Vector3.RIGHT,"stationary guest")
			if moving==1:check(a.pos==Vector3.LEFT,"stationary host")
			check(maxf(absf(a.vel.x),absf(b.vel.x))<.01,"no stored collision speed")
	var t=pair()
	var a=t.players[0]
	var b=t.players[1]
	a.pos=Vector3(-.84,0,.1)
	b.pos=Vector3.ZERO
	for i in 18:
		t.tick([input_for(Vector2(.8,.6)),input_for()])
		check(apart(a,b),"oblique slide")
	check(a.pos.z>1. and b.pos.length()<.001,"slide retains tangent %s / %s"%[a.pos,b.pos])
	a.pos=Vector3(0,0,0)
	b.pos=a.pos
	Contact.resolve(a,b,a.pos,b.pos)
	check(apart(a,b) and a.pos.is_finite(),"coincident centers")
	b.pos=Vector3.RIGHT*(a.arena.edge-Sim.Arena.RADIUS)
	a.pos=b.pos
	Contact.resolve(a,b,a.pos,b.pos)
	check(apart(a,b) and maxf(a.pos.x,b.pos.x)<=a.arena.edge-Sim.Arena.RADIUS+.0001,"against room edge")
	a.arena.cover(0,0,2.,3.,5.)
	b.pos=Vector3(1.+Sim.Arena.RADIUS,0,0)
	a.pos=b.pos+Vector3.RIGHT*.1
	Contact.resolve(a,b,a.pos,b.pos)
	check(apart(a,b) and b.pos.x>1.3899,"against cover")
	a.pos=Vector3(3.,Sim.Arena.BODY+.01,0)
	b.pos=Vector3(3.,0,0)
	Contact.resolve(a,b,a.pos,b.pos)
	check(a.pos.x==b.pos.x,"passing overhead")
	var start=a.pos
	a.pos.y=Sim.Arena.BODY-.01
	Contact.resolve(a,b,start,b.pos)
	check(apart(a,b) and b.pos.x==3.,"landing beside a stationary partner")
	a.pos=b.pos+Vector3(.1,0,0)
	b.downed=true
	Contact.resolve(a,b,a.pos,b.pos)
	check(apart(a,b) and b.pos.x==3.,"downed pilot stays put")
	var corridor=pair()
	a=corridor.players[0]
	b=corridor.players[1]
	a.arena.cover(.96,0,1.,8.,3.)
	a.arena.cover(-.96,0,1.,8.,3.)
	a.pos=Vector3.ZERO
	b.pos=Vector3.ZERO
	Contact.resolve(a,b,a.pos,b.pos)
	check(apart(a,b) and absf(a.pos.x)<.071 and absf(b.pos.x)<.071,"tight corridor landing")
	# Both simulations must resolve rapid changes and repeated contacts
	# identically, even with no rendered frames between network ticks.
	var left=pair()
	var right=pair()
	var rng=RandomNumberGenerator.new()
	rng.seed=1779
	for i in 1500:
		var frame=[]
		for p in left.players:
			var diff=p.partner().pos-p.pos
			var toward=Vector2(diff.x,diff.z).normalized()
			var step=toward.rotated(rng.randf_range(-.84,.84))
			frame.append(input_for(step,[Sim.DASH,Sim.JUMP,0,0,0][rng.randi()%5]))
		right.tick(frame.duplicate(true))
		left.tick(frame)
		check(apart(left.players[0],left.players[1]),"contact stress "+str(i))
		for j in 2:
			check(left.players[j].pos==right.players[j].pos and left.players[j].vel==right.players[j].vel,"lockstep "+str(i))
	print("Pilot contact ",checks-failures,"/",checks)
	quit(int(failures>0))
