extends RefCounted

# A seven-link chain in receiver space. Its only fixed point is the pin
# in the receiver. The last joint supports the much heavier enamel sample.
# None of these presentation-only positions enter the combat simulation.
const K=preload("res://world/kit.gd")
const T=preload("res://world/trinkets.gd")
const N=7
const CENTER=N+1
const PASSES=6
const SOCKETS={"popper":.091,"scatter":.123,"spinner":.155,"bounce":.113,"tesla":.121,
		"rail":.113,"rocket":.151,"syrup":.116,"fire":.131,"disc":.152,
		"snub":.101,"swarm":.152}
const DROOP=.944
const SCALE=.034
const X=Vector3.RIGHT
const Y=Vector3.UP
const D=Vector3.DOWN
const O=Vector3.ZERO
var pin:Node3D
var weight:Node3D
var body:Node3D
var rings=[]
var joints=PackedVector3Array()
var speeds=PackedVector3Array()
var particles=PackedVector3Array()
var before=PackedVector3Array()
var lengths=PackedFloat32Array()
var shares=PackedFloat32Array()
var last_basis=Basis.IDENTITY
var pitch=.012
var contact_x=PackedFloat32Array()
var rest=Vector3(-.246,-.966,.085)
var dye
var last_base=Vector3.ZERO
var pin_speed=Vector3.ZERO
var initialized=false
var twist_v=0.
var twist=-.35
var flare_level=0.
var inertia=1.
var charm_id:=""
var remaining:=0.
var size:=SCALE

func mount(eye:Node3D,finish,id:String,rank:int,wide:bool,depth:float,dual:bool=false):
	pin=eye
	charm_id=id
	if dual:size=.028
	pitch=((.118 if wide else .115)-SCALE*DROOP)/N
	# Keep the clasp clear of the pad of the trigger hand. The Lumen and
	# Quasar have narrower receivers and need a slightly more open angle.
	var clearance=clampf((.121-depth)/(.115 if not wide else .118),.055,.33)
	rest=Vector3(-maxf(.157,clearance+.064),-.984,.088).normalized()
	inertia={"vial":.87,"micro":.94,"jar":1.12,"glass":1.17,"moth":.77}.get(id,1.)
	for j in CENTER+1:
		var length=size*DROOP if j==CENTER else pitch
		lengths.append(length)
		# Fraction of the distance correction taken by the parent joint.
		shares.append(0. if j<=1 else (1.-1./(1.+6.*inertia) if j==CENTER else .5))
		var distance=pitch*N+length if j==CENTER else pitch*j
		contact_x.append(-clearance*distance)
		joints.append(rest*distance)
		particles.append(joints[j])
		speeds.append(O)
		before.append(O)
		if j>0 and j<=N:rings.append(K.ring(pin,O,.00614,.00152,finish,false,18))
	weight=K.node(pin)
	body=T.build(weight,id,rank)
	dye=body.get_meta("inlay")
	arrange()

func arrange():
	# Seat meshes exactly. Only stop a bend when adjacent rings would
	# fold through each other. Leave smaller angles unconstrained.
	var upper=D
	for i in range(1,CENTER+1):
		var dir=(particles[i]-particles[i-1]).normalized()
		if dir.is_zero_approx():dir=upper
		var bend=upper.angle_to(dir)
		var limit=1.42 if i==1 else 1.04
		if bend>limit:dir=upper.slerp(dir,limit/bend)
		joints[i]=joints[i-1]+dir*lengths[i]
		upper=dir
	var tip=upper

	for i in N:
		var dir=(joints[i+1]-joints[i]).normalized()
		var roll=-.798+PI*.5*(i%2)+.32*(twist+.35)*(i+1)/N
		# Torus meshes live in XZ. Stretch the actual long axis of each
		# link and alternate their planes to thread one through the next.
		var align=Basis(Quaternion(D,dir))*Basis(Y,roll)*Basis(X,PI*.5)
		var b=align*Basis.from_scale(Vector3(1.,1.,1.362))
		rings[i].transform=Transform3D(b,(joints[i]+joints[i+1])*.5)
	weight.basis=(Basis(Quaternion(D,tip))*Basis(Y,twist)).scaled(Vector3.ONE*size)
	weight.position=joints[CENTER]

func constrain(dt:float):
	# Solve distances from the heavy charm back to the fixed swivel.
	# Modest over-relaxation reduces stretch under the pendant's load.
	# Contact acts on positions, so a link can swing back toward the
	# receiver when its neighbour has already swung away from it.
	for iteration in PASSES:
		for i in range(CENTER,0,-1):
			var d=particles[i]-particles[i-1]
			var correction=(d-d.normalized()*lengths[i])*1.4
			particles[i-1]+=correction*shares[i]
			particles[i]-=correction*(1.-shares[i])
			particles[i].x=minf(particles[i].x,contact_x[i])

	for i in range(1,CENTER+1):
		speeds[i]=((particles[i]-before[i])/dt).limit_length(2.4)

func advance(dt:float,pivot:Transform3D,delta_aim:Vector2,impulse:float,motion:float,flashes:bool,flare:float,rack:float):
	var now=pivot*pin.position
	var duration=maxf(.0001,minf(dt,.068))
	var inverse=pivot.basis.inverse()
	# Retain the chain's orientation and velocity in view space as the
	# receiver rotates under it. Translation enters as pin acceleration.
	var frame=inverse*last_basis if initialized else Basis.IDENTITY
	last_basis=pivot.basis
	var velocity=(now-last_base)/duration if initialized else O
	var change=(velocity-pin_speed).limit_length(1.876)
	var base_delta=change*(1.-exp(-duration*24.))
	last_base=now
	initialized=true
	pin_speed+=base_delta
	var reaction=sin(PI*clampf(flare/.42,0.,1.))
	if flare_level!=reaction:
		flare_level=reaction
		dye.set_shader_parameter("power",.89+reaction*(1.053 if flashes else .117))
	if motion<=.001:
		pin_speed=O
		for i in range(1,CENTER+1):
			joints[i]=joints[i-1]+rest*lengths[i]
			particles[i]=joints[i]
			speeds[i]=O
		twist=-.35
		twist_v=0.
		arrange()
		return
	var down=(inverse*D).normalized()
	# Angular flicks, kick and the actual motion of the mounting point
	# feed velocity once per rendered frame, independent of substep count.
	var flick=Vector3(delta_aim.x*.963,delta_aim.y*.156,-delta_aim.y*1.25)
	var push=(flick-inverse*base_delta*.75+Vector3(-.14,.021,.235)*impulse).limit_length(.84)*motion
	for i in range(1,CENTER+1):
		particles[i]=frame*particles[i]
		speeds[i]=frame*speeds[i]+push
	twist_v+=clampf(push.x*-4.3+push.z*2.7,-2.14,2.14)
	var slices=maxi(1,ceili(duration*180.))
	var tick=duration/slices
	var drag=exp(-tick*1.65)
	for j in slices:
		for i in range(1,CENTER+1):
			before[i]=particles[i]
			speeds[i]=(speeds[i]+down*9.81*tick)*drag
			particles[i]+=speeds[i]*tick
		constrain(tick)
		var lower=(particles[CENTER]-particles[N]).normalized()
		var facing=-.36+(.23*lower.z-.372*rack+reaction*.862)*motion
		twist_v+=((facing-twist)*73./inertia-twist_v*6.66)*tick
		twist=clampf(twist+twist_v*tick,-1.05,.72)
	arrange()
