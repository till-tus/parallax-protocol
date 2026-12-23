extends SceneTree
# Move each weapon through a strong look input, kick, tilt and reload.
# Contact is checked in weapon space, using the same links as the game.
const C=preload("res://game/catalog.gd")
const K=preload("res://world/kit.gd")
const Chain=preload("res://world/pendulum.gd")
const View=preload("res://world/viewmodel.gd")
const Run=preload("res://game/run.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
var bad=0
var checks=0
var frames=0
var max_gap=0.
var max_tilt=0.
var max_bend=0.
var least=99.
var samples=0
var max_drift=0.
var low_swing=99.
var high_swing=0.

func verify(v:bool,msg:String):
	checks+=1
	if v:return
	bad+=1
	if bad<8:printerr("FAIL ",msg)

func exercise(gun:String,model:String,hz:float,rank:int):
	var holder=Node3D.new()
	var depth=Chain.SOCKETS[gun]
	var eye=K.node(holder,Vector3(-depth,-.029,-.051))
	var chain=Chain.new()
	chain.mount(eye,K.chrome(),model,rank,gun in ["spinner","rocket","disc","swarm"],depth,samples%2==1)
	verify(chain.rings.size()==7 and eye.get_child_count()==8,"only a pin with seven links and one pendant")
	var delta=1./hz
	var initial=chain.weight.position
	var swing=0.
	var old=Vector2.ZERO
	var last=initial
	for i in ceili(2.84*hz):
		var t=i*delta
		var rack=smoothstep(.86,1.12,t)*(1.-smoothstep(1.43,1.717,t))
		var bt=sin(9.68*t)
		var aim=Vector2(.123*sin(t*24.3),-.07*sin(13.71*t))*smoothstep(.2,.48,t)*(1.-smoothstep(.55,.725,t))
		var press=1.16 if i==roundi(.36*hz) or i==roundi(1.75*hz) else 0.
		var rot=Vector3(.046+aim.y+.286*rack,.19+aim.x+.37*rack,-.062+bt*.03-.89*rack)
		var p=Transform3D(Basis.from_euler(rot),Vector3(-.2*aim.x-.08*rack,-.047*rack+bt*.014,-.06*rack))
		var quiet=t>=2.47
		chain.advance(delta,p,aim-old,press,0. if quiet else 1.,not quiet,.22 if t>.5 and t<.69 else .0,rack)
		old=aim
		var loop=chain.weight.transform*(Y*Chain.DROOP)
		var gap=chain.joints[Chain.N].distance_to(loop)
		var lower=chain.weight.position
		least=minf(least,depth-lower.x)
		verify(depth-lower.x>.112,"pendant clears fingers")
		verify(chain.weight.transform.is_finite() and gap<.00001,"eyelet centred")
		var prior=Vector3.DOWN
		for j in Chain.N:
			var u=chain.joints[j]
			var v=chain.joints[j+1]
			var a=(v-u).normalized()
			gap=maxf(gap,absf(v.distance_to(u)-chain.pitch))
			max_tilt=maxf(max_tilt,a.angle_to(Vector3.DOWN))
			if j>0:max_bend=maxf(max_bend,prior.angle_to(a))
			prior=a
			var ring=chain.rings[j]
			var axis=ring.basis.z.normalized()
			verify(axis.dot(a)>.999 and ((u+v)*.5).distance_to(ring.position)<.00001,"link seated")
		max_gap=maxf(max_gap,gap)
		verify(gap<.00001,"constant length")
		if quiet:
			verify(initial.distance_to(lower)<.00001,"no swing when reduced")
		else:
			swing=maxf(swing,initial.distance_to(lower))
			if t>=1.97:max_drift=maxf(max_drift,last.distance_to(lower))
		last=lower
		frames+=1
	verify(swing>.008,"free motion")
	low_swing=minf(low_swing,swing)
	high_swing=maxf(high_swing,swing)
	holder.free()
	samples+=1

# Exercise the two actual attachment points together, including reversed
# socket order and independent flashes. No viewport, real clock or pacing.
func simultaneous():
	var n=0
	var min_gap=INF
	var v=View.new()
	v.pivot=K.node(v)
	for gun in C.GUNS:
		for a in C.KEEPSAKES:
			for b in C.KEEPSAKES:
				if a==b:continue
				var r=Run.new()
				r.equip(a)
				r.equip(b)
				r.equip(b)
				r.access([b])
				var item=View.Instrument.new()
				item.gun=v.B.new()
				v.pivot.add_child(item.gun)
				item.gun.id=gun
				item.gun.big=gun in ["spinner","rocket","disc","swarm"]
				item.gun.bolt=K.chrome()
				item.gun.accent=K.chrome()
				v.build_chain(r,item)
				v.chains=item.pendants
				n+=1
				var first=v.chains[0]
				var second=v.chains[1]
				verify(first.charm_id==a and second.charm_id==b,"model order follows slots")
				v.on_event({"tag":"charm","id":b})
				verify(first.remaining==0. and second.remaining==.42,"charm-specific glow")
				var look=Vector2.ZERO
				for j in 94:
					var f=j/93.
					var rack=sin(PI*f)
					var next=Vector2(.23*sin(TAU*f),.13*cos(TAU*f))
					var pose=Transform3D(Basis.from_euler(Vector3(next.y+.24*rack,next.x+.31*rack,-.9*rack)),Vector3(-.09,-.03,-.05)*rack)
					for chain in v.chains:
						chain.advance(1./60.,pose,next-look,1. if j==12 or j==83 else 0.,1.,true,chain.remaining,rack)
					look=next
					var p=first.pin.transform*first.weight.position
					var q=second.pin.transform*second.weight.position
					# Both silhouettes fit inside 1.3 times the body scale.
					var gap=p.distance_to(q)-1.3*(first.size+second.size)
					verify(gap>0.,"overlapping pendants on "+gun+"/"+a+"/"+b)
					min_gap=minf(min_gap,gap)
				item.gun.free()
	verify(n==240,"all gun and charm orders")
	print("Dual sockets ",n," arrangements, minimum envelope gap ",snappedf(min_gap,.00001))
	v.free()

# A single kick on a stationary weapon must travel through the links,
# swing past equilibrium, then lose energy without further input.
func free_swing(hz:int):
	var holder=Node3D.new()
	var chain=Chain.new()
	chain.mount(holder,K.chrome(),"jar",1,false,.123)
	var forward=0.
	var backward=0.
	var bend=0.
	var residual=0.
	for i in 6*hz:
		var t=float(i)/hz-2.
		chain.advance(1./hz,Transform3D.IDENTITY,Vector2.ZERO,1. if i==2*hz else 0.,1.,true,0.,0.)
		var z=chain.weight.position.z
		if t>=0. and t<.3:
			forward=maxf(forward,z)
			var top=chain.joints[1]-chain.joints[0]
			var bottom=chain.joints[Chain.N]-chain.joints[Chain.N-1]
			bend=maxf(bend,top.angle_to(bottom))
		if t>.3 and t<.7:backward=maxf(backward,-z)
		if t>3.:residual=maxf(residual,absf(z))
	verify(bend>.08,"links flex independently after recoil")
	verify(forward>.015 and backward>.009,"pendant swings through vertical")
	verify(residual<.003,"swing decays at rest")
	holder.free()

func _init():
	for hz in [30,60,144]:free_swing(hz)
	simultaneous()
	for gun in C.GUNS:
		for id in C.KEEPSAKES:
			exercise(gun,id,[30.,48.,60.,90.,144.][samples%5],1+samples%3)
	print("Pendant ",checks-bad,"/",checks," across ",samples," pairs, ",frames," steps. Max error ",max_gap," min clearance ",least," bend ",rad_to_deg(max_bend)," tilt ",rad_to_deg(max_tilt)," swing ",low_swing," to ",high_swing," late drift ",max_drift)
	K.clear_cache()
	quit(1 if bad else 0)
