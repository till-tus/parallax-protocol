extends Node3D
const K=preload("res://world/kit.gd")
const Bot=preload("res://game/bot.gd")
const C=preload("res://game/catalog.gd")
const E=preload("res://world/experiment.gd")
const Conditions=preload("res://world/conditions.gd")
const Shells=preload("res://world/shells.gd")
const Faces=preload("res://world/faces.gd")
const AttackCue=preload("res://world/attack_cue.gd")
const Guardians=preload("res://world/guardians.gd")
const V=Vector3.ZERO
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const NIGHT="131830"
const VELVET="242b4c"
const BRASS="db9f54"
const BONE="efe9dc"
const ARCTIC="a2dffa"
const CORAL="ff3036"
var bot:Bot
var instrument
var body:Node3D
var pivot:Node3D
var head:Node3D
var shadow:MeshInstance3D
var condition=Conditions.new()
var cue=AttackCue.new()
var freeze_at:=-1.
var strike
var warning
var alert_ring
var elite_mark
var barrier
var color:String
var gem_color
var cold
var metal
var dark
var gold
var bone
var accent
var glass
var rim
var scarlet
var ruby
var glow
var kind:String
var punching:=0.0
var wings=[]
var fins=[]
var feet=[]
var fists=[]
var lenses=[]
var pupils=[]
var floaters=[]
var gyros=[]
var drops=[]
var halo=[]
var phase_parts=[]
var charge_fx=[]
var head_at:=V
var tilt:=0.0
var micro:=0.0
var landing:=0.0
var previous_y:=0.0
var base_scale:=Vector3.ONE
var arrive_time:=0.78
var aura=0.0
var near_fade:=.0

func make(e):
	bot=e
	kind=e.kind
	arrive_time=maxf(e.spawn,0.54)
	color=C.FOES[e.kind].color
	cold=K.mat("5985c9",0.17,0.48)
	metal=K.mat(VELVET,0.204,0.63)
	dark=K.mat(NIGHT,0.25,0.28)
	bone=K.mat(BONE,0.221,0.14)
	gold=K.chrome(BRASS)
	accent=K.mat(color,0.226,0.4)
	glass=E.glass_mat(color,false)
	gem_color=K.light(color,0.51)
	rim=K.light("bff5ff",1.17)
	scarlet=K.light("ff2020",2.1).duplicate()
	ruby=K.light("ff8555",1.56)
	glow=K.light(color,1.27).duplicate()
	pivot=K.node(self)
	body=K.node(pivot)
	head=K.node(body)
	shadow=K.shadow(self,Y*0.024,e.radius*3.4,e.radius*2.35,0.54)
	base_scale=Vector3(e.radius,e.height*0.5,e.radius)
	if e.boss:instrument=Guardians.new()
	match kind:
		"buzz":manta()
		"hop":fleck()
		"dart":glimmer()
		"fan":corona()
		"bull":anvil()
		"guard":bastion()
		"snipe":needle()
		"lob":censer()
		"drum":resonator()
		"flux":ferroform()
		"wisp":helion()
		"well":planetoid()
		"echo":overtone()
		"vessel":void_walker()
		"facet":splitter()
		"dipole":dipole()
		"rime":hoarfrost()
		"gyro":orbiter()
		"chime":carillon()
		"eclipse":penumbra()
		"iris":the_iris()
		"gauss":magnetar()
		"sol":binary_star()
		"atlas":atlas()
		"choir":choir()
		"umbra":umbra()
	if instrument:instrument.build(self)
	Shells.shell(self)
	head_at=head.position
	status()
	# Only batch rigid parts. Articulated pieces have their own transforms.
	var joints=wings+fins+feet+fists+lenses+pupils+floaters+gyros+drops+halo+phase_parts+charge_fx
	for n in joints:
		n[0].set_meta("dynamic",true)
	head.set_meta("dynamic",true)
	if barrier:barrier.set_meta("dynamic",true)
	# Merge within a joint after marking every nested articulation as a boundary.
	for joint in joints:
		var part:Node3D=joint[0]
		if part.get_child_count()>0:K.batch(part,2)
	K.batch(head,2)
	K.batch(body,2)
	condition.setup(self)

func activate(e):
	# A reserve model has never been animated. Bind the real simulation
	# object only when its spawn is committed, including late elite rolls.
	bot=e
	arrive_time=maxf(e.spawn,.54)
	base_scale=Vector3(e.radius,e.height*.5,e.radius)
	condition.coating.set_shader_parameter("height",e.height)
	if (e.elite or e.linked) and not elite_mark:
		insignia()
		cue.marker.position.y=1.583
	visible=true

func status():
	insignia()
	cue.fit(self)

func insignia():
	if bot.elite or bot.linked:
		elite_mark=K.node(pivot,Y*1.29)
		for s in [-1,1]:
			K.box(elite_mark,X*0.141*s,Vector3(0.39,0.086,0.089),K.light("ffd574" if bot.elite else "ec7aff",1.74),0.018).rotation.z=s*0.45
		K.ball(elite_mark,Y*0.164,0.148,K.light("fffbc4",1.61),10)

func mask(parent:Node3D,p:Vector3,s:float=1.,variant:int=0):
	return Faces.mask(self,parent,p,s,variant==1)

func lens(p:Node3D,at:Vector3,r:float):
	return Faces.lens(self,p,at,r)

func manta_wing(parent:Node3D,side:int,offset:Vector3,scale_factor:float,shade=null):
	var arm=K.node(parent,offset)
	arm.scale=Vector3.ONE*scale_factor
	var pts=[Vector3(0,0.16,0.16),Vector3(0.55*side,0.47,0.04),Vector3(1.33*side,0.57,-0.22),
		Vector3(2.12*side,0.37,-0.41),Vector3(1.41*side,0.27,-0.21),Vector3(0.922*side,-0.02,-0.02),Vector3(0.26*side,-0.31,0.098),Vector3(0,-0.67,0.11),Vector3(0.69*side,0.19,0.243)]
	var faces=[[0,1,8],[1,2,8],[2,3,4],[2,4,8],[4,5,8],[5,6,8],[6,7,0],[6,0,8]]
	E.solid(arm,pts,faces,glass if shade==null else shade,rim,0.012)
	for i in 3:K.rod(arm,pts[i],pts[i+1],0.027,rim,8)
	wings.append([arm,side])
	return arm

func manta():
	body.position.y=-0.018
	mask(head,Vector3(0,0.18,0.395),0.94)
	E.solid(body,[Vector3(-0.82,0.47,0.33),Vector3(0,0.31,0.49),Vector3(0.82,0.47,0.33),Vector3(0,-0.78,0.25),Vector3(0,0.15,-0.87)],[[0,1,3],[1,2,3],[2,4,3],[4,0,3],[0,4,1],[1,4,2]],glass,rim,0.021)
	for s in [-1,1]:
		manta_wing(body,s,Vector3(0.396*s,0.076,0.102),1.0)
		K.rod(body,Vector3(0,-0.79,0.26),Vector3(s*0.415,0.018,0.233),0.03,glow,8)

func fleck():
	# A squat, hopping angular creature with a spring-loaded jaw.
	var p=E.gem(body,Y*0.051,0.93,1.61,glass,rim,6)
	p.scale.z=.622
	p.rotation.y=0.24
	mask(head,Vector3(0,0.137,0.567),0.96)
	for s in [-1,1]:
		var ear=E.gem(head,Vector3(s*0.566,0.54,-0.12),0.263,1.109,cold,rim,4)
		ear.rotation.z=-s*0.43
		fins.append([ear,s,ear.rotation.z])
		var foot=K.node(body,Vector3(0.49*s,-0.546,0))
		K.ball(foot,V,Vector3(0.54,0.58,0.64),metal,16)
		feet.append([foot,s,foot.position])

func glimmer():
	K.ball(body,V,Vector3(1.55,1.39,1.49),metal,20)
	E.gem(body,Vector3(0,-0.397,-0.16),0.638,1.273,glass,rim,5)
	lens(head,Vector3(0,0.185,0.472),0.63)
	for s in [-1,1]:
		var p=E.gem(body,Vector3(s*0.727,-0.016,-0.012),0.362,1.497,glass,rim,5)
		p.rotation.z=s*0.319
		fins.append([p,s,p.rotation.z])
	K.ring(head,Vector3(0,0.835,-0.22),0.499,0.058,gold,false,22).rotation.x=0.177

func corona():
	K.ball(body,V,Vector3(1.48,1.582,1.41),metal)
	for i in 8:
		var a=TAU*i/8
		var petal=K.node(body)
		petal.rotation.z=a
		E.gem(petal,Y*0.926,0.28,0.894,glass,rim,4)
		K.rod(petal,Y*0.53,Y*0.93,0.06,gold,9)
		fins.append([petal,1,a])
	mask(head,Vector3(0,0.126,0.622),1.12)
	K.ring(body,V,0.88,0.048,glow,true,32)

func anvil():
	K.ball(body,V,Vector3(1.93,1.611,1.84),metal)
	armour()
	mask(head,Vector3(0,0.08,0.816),1.14,1)
	for s in [-1,1]:
		var horn=K.node(head,Vector3(0.66*s,0.37,0.357))
		var pts=[V,Vector3(s*0.339,0.086,0.091),Vector3(s*0.503,0.333,0.41),Vector3(s*0.52,0.59,0.79)]
		for i in 3:
			var a=pts[i];var b=pts[i+1]
			var n=K.cyl(horn,(a+b)*0.5,0.22-0.063*i,a.distance_to(b)+0.044,gold if i==0 else bone,0.025,10,0.162-0.074*i)
			n.quaternion=Quaternion(Y,a.direction_to(b))
		fins.append([horn,s,0.0])
		leg(s)
	K.box(body,Vector3(0,-0.409,0.7),Vector3(1.12,0.222,0.41),dark,0.083)
	for i in 5:K.box(body,Vector3((i-2)*0.14,-0.403,0.907),Vector3(0.062,0.116,0.042),glow,0.017)

func armour():
	for s in [-1,1]:
		var n=K.node(body,Vector3(s*0.74,0.097,-0.153))
		K.ball(n,V,Vector3(0.74,1.3,1.4),accent,20)
		K.ring(n,Y*0.049,0.47,0.061,gold,true,28).rotation.y=PI/2
		for i in 3:
			K.box(n,Vector3(s*0.317,(i-1)*0.156,0.161),Vector3(0.101,0.066,0.487),dark,0.024)
	K.box(body,Vector3(0,0.579,-0.047),Vector3(0.761,0.594,1.288),accent,0.191)
	K.box(body,Vector3(0,0.805,-0.017),Vector3(0.362,0.202,1.036),metal,0.087)

func leg(s:int):
	var n=K.node(body,Vector3(s*0.482,-0.544,0))
	K.cyl(n,V,0.262,0.73,dark,0.046,14)
	K.ring(n,-Y*0.133,0.243,0.048,gold,false,14)
	K.box(n,Vector3(0,-0.308,0.101),Vector3(0.559,0.314,0.76),metal,0.109)
	K.box(n,Vector3(0,-0.241,0.321),Vector3(0.559,0.216,0.476),accent,0.083)
	feet.append([n,s,n.position])

func bastion():
	K.ball(body,V,Vector3(1.41,1.52,1.52),metal)
	armour()
	for s in [-1,1]:leg(s)
	mask(head,Vector3(0,0.214,0.658),1.02,1)
	barrier=K.node(body,Z*1.076)
	for s in [-1,1]:
		var shield=K.node(barrier,X*s*0.605)
		shield.rotation.y=s*0.32
		var pts=PackedVector2Array([Vector2(-0.622,0.621),Vector2(0,0.91),Vector2(0.622,0.621),Vector2(0.546,-0.762),Vector2(0,-0.917),Vector2(-0.546,-0.762)])
		K.stamp(shield,V,pts,0.051,K.mat(Color(0.14,0.59,0.98,0.37),0.21,0.16,0.33))
		for j in 6:
			var a=pts[j];var b=pts[(j+1)%6]
			K.rod(shield,Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),0.022,glow,7)
		K.ring(shield,V,0.316,0.023,rim,true,22)
	K.barrel(barrier,V,0.244,0.19,gold,0.032,8)
	K.barrel(barrier,Z*0.119,0.15,0.083,glow,0,8)

func needle():
	E.gem(body,Y*0.04,0.694,1.95,metal,glow,5)
	lens(head,Vector3(0,0.277,0.56),0.494)
	for s in [-1,1]:
		var p=K.node(body,Vector3(s*0.558,-0.084,0.466))
		K.barrel(p,V,0.1,1.677,gold,0.018,14)
		K.barrel(p,Z*0.83,0.08,0.244,scarlet,0.02,14)
		var spike=E.gem(p,-Z*0.26,0.262,1.761,glass,rim,4)
		spike.rotation.z=s*0.363
		fins.append([spike,s,spike.rotation.z])
	var ring=K.ring(body,Y*0.223,0.92,0.031,glow,true)
	ring.rotation.y=0.22
	gyros.append([ring,1.37,0.3])

func censer():
	var orb=K.node(body)
	K.ball(orb,V,1.6,dark)
	for i in 4:
		var arm=K.node(orb)
		arm.rotation.y=i*PI*0.5
		K.box(arm,Vector3(0,-0.244,0.584),Vector3(0.919,0.846,0.473),accent,0.163)
		K.box(arm,Vector3(0,-0.323,0.818),Vector3(0.586,0.102,0.037),glow,0.013)
	mask(head,Vector3(0,0.079,0.711),0.88,1)
	var pipe=K.node(body,Vector3(0,0.61,-0.249))
	pipe.rotation.x=0.29
	K.cyl(pipe,V,0.423,0.771,metal,0.057,20)
	K.cyl(pipe,Y*0.252,0.503,0.162,gold,0.023,20)
	K.cyl(pipe,Y*0.409,0.367,0.098,glow,0.024,18)
	charge_fx.append([pipe,pipe.position])
	for s in [-1,1]:leg(s)

func resonator():
	K.cyl(body,Y*0.082,0.764,1.429,metal,0.132,28,0.901)
	for s in [-1,1]:
		K.cyl(body,Y*(0.075+0.535*s),0.927,0.169,accent,0.037,24)
		K.cyl(body,Y*(0.079+0.65*s),0.861,0.071,gold,0.024,24)
		var fist=K.node(body,Vector3(s*0.966,-0.096,0.165))
		K.rod(fist,V,Y*0.51,0.162,metal)
		K.box(fist,V,Vector3(0.54,0.749,0.638),bone,0.138)
		K.box(fist,-Y*0.264,Vector3(0.569,0.27,0.658),accent,0.065)
		fists.append([fist,s,fist.position])
		leg(s)
	mask(head,Vector3(0,0.191,0.794),0.91,1)
	var r=K.ring(body,Y*0.835,0.788,0.048,glow,false,30)
	halo.append([r,0])

func ferroform():
	var oil=E.fluid("6190ff",0.163)
	K.ball(body,Vector3(0,0.054,0),Vector3(1.89,1.91,1.79),oil,32)
	K.ball(body,Vector3(0,-0.56,-0.081),Vector3(1.53,0.78,1.46),oil,22)
	for i in 24:
		var p=K.node(body)
		p.rotation=Vector3(0.245*i,2.4*i,-1.47+fmod(i*1.72,3.0))
		var needle=K.cyl(p,Y*0.863,0.189,0.622,metal,0,8,0.003)
		drops.append([needle,i])
	for s in [-1,1]:
		var a=K.ring(body,V,0.92,0.041,glow,false,28)
		a.rotation=Vector3(0.3,0,s*0.452)
		gyros.append([a,1.01*s,s*1.2])
	mask(head,Vector3(0,0.061,0.798),0.89)

func helion():
	K.ball(body,V,1.48,K.mat("fd572a",0.17,0.03,0.434))
	for i in 7:
		var p=K.node(body)
		p.rotation.y=TAU*i/7.0
		var fin=E.gem(p,Vector3(0,0.41,-0.43),0.238,1.491,gem_color,glow,4)
		fin.rotation.x=-0.56
		fins.append([fin,1,0])
	K.ring(body,-Y*.303-Z*.102,.726,.052,gold,false)
	mask(head,Vector3(0,0.051,0.564),1.02)

func planetoid():
	K.ball(body,V,1.51,K.mat("282244",0.21,0.51),24)
	for i in 3:
		var ring=K.node(body,-Z*.347-Y*.046)
		var r=0.828+i*0.181
		ring.rotation=Vector3(0.359,i*1.14,0.9*i)
		K.ring(ring,V,r,0.063,gold if i%2==0 else glow,false,28)
		K.ball(ring,X*r,0.329,gem_color,12)
		gyros.append([ring,0.83+0.12*i,i*0.821])
	lens(head,Vector3(0,0.129,0.694),0.49)

func overtone():
	E.gem(body,V,0.747,1.857,glass,rim,7).scale.z=.634
	for s in [-1,1]:
		var p=K.node(body,Vector3(0.631*s,0,0.099))
		K.cyl(p,V,0.201,1.481,metal,0.054,16)
		K.cyl(p,Y*0.633,0.221,0.243,gold,0.034,16)
		for i in 3:
			var ring=K.ring(p,Y*(i-1)*0.344,0.359,0.041,glow,false,24)
			halo.append([ring,i])
		fists.append([p,s,p.position])
	mask(head,Vector3(0,0.177,0.424),0.845)

func void_walker():
	var suit=K.mat("16132b",0.216,0.47)
	E.gem(body,-Y*0.14,0.81,1.769,suit,accent,6).scale.z=.685
	mask(head,Vector3(0,0.307,0.484),0.857)
	for s in [-1,1]:
		var wing=manta_wing(body,s,Vector3(s*0.414,0.23,-0.078),0.669,suit)
		var tip=E.gem(wing,Vector3(s*1.297,0.078,-0.196),0.256,1.737,glass,rim,4)
		tip.rotation.z=s*0.68
	K.ring(body,Vector3(0,0.274,-0.28),0.934,0.061,glow,true)

func splitter():
	# Folds two tinted diffraction gratings toward its pupil, then opens
	# them like a camera shutter on release.
	var colors=["7cc3ff","a986ff","73fbf3","ff91a7"]
	K.ball(body,V,Vector3(1.09,1.24,1.09),metal)
	var shutter=K.node(head,Vector3(0,0.12,0.183))
	for i in 3:
		var tine=K.node(shutter)
		tine.rotation.z=TAU*i/3
		var c=K.mat(colors[i],0.133,0.48)
		E.gem(tine,Y*0.662,0.28,1.124,E.glass_mat(colors[i],false),rim,4)
		K.rod(tine,Vector3(0.081,0.48,0.195),Vector3(-0.02,0.977,0.062),0.035,c)
		K.ball(tine,Y*1.194,0.119,K.light(colors[i],1.2),10)
	gyros.append([shutter,0.39,0,true])
	for s in [-1,1]:
		var blade=K.node(body,Vector3(0.51*s,0,0))
		var a=Vector3(0.43*s,-0.87,0.01)
		var b=Vector3(0.74*s,0.68,-0.13)
		var c=Vector3(-0.08*s,0.476,-0.11)
		var d=Vector3(0.316*s,0.184,0.26)
		E.solid(blade,[a,b,c,d,Vector3(0.11*s,-0.34,-0.31)],[[0,1,3],[1,2,3],[2,0,3],[1,0,4],[0,2,4],[2,1,4]],glass,rim,0.016)
		K.rod(blade,a,b,0.035,gold,9)
		K.rod(blade,a+Y*0.176,b-Y*0.164,0.031,glow,10)
		blade.rotation.z=-s*0.16
		fins.append([blade,s,blade.rotation.z])
	lens(head,Vector3(0,0.11,0.586),0.531)
	K.ring(head,Z*0.585+Y*0.11,0.60,0.033,glow,true,27)

func dipole():
	var red=K.mat("e34444",0.183,0.46)
	var blue=K.mat("375ccb",0.216,0.53)
	K.ball(body,V,Vector3(1.45,1.43,1.25),K.chrome("93a1c0"))
	K.cyl(body,Y*-0.38,0.546,0.46,metal,0.127,24)
	K.ring(body,-Y*0.49,0.524,0.039,glow)
	mask(head,Vector3(0,0.176,0.541),0.827,1)
	for s in [-1,1]:
		leg(s)
		var pole=K.node(body,Vector3(0.89*s,0,0.028))
		var coil=blue if s<0 else red
		var neon=K.light("6adfff" if s<0 else "ff886e",1.94)
		K.cyl(pole,V,0.225,1.225,metal,0.085,20)
		for j in 5:K.ring(pole,Y*(j-2)*0.119,0.254,0.046,K.chrome("e88148"),false,20)
		for j in [-1,1]:
			K.cyl(pole,Y*0.495*j,0.335,0.394,coil,0.086,20)
			K.cyl(pole,Y*0.711*j,0.266,0.109,bone,0.034,20)
			K.cyl(pole,Y*0.781*j,0.207,0.06,neon,0.018,16)
			K.box(pole,Y*0.495*j+Z*0.332,Vector3(0.221,0.058,0.035),rim,0.01)
			if s>0:K.box(pole,Y*0.495*j+Z*0.332,Vector3(0.058,0.213,0.035),rim,0.01)
		K.ball(pole,Y*0.84,0.142,neon,12)
		fists.append([pole,s,pole.position])
		var link=K.node(body,X*0.37*s)
		link.rotation.z=-0.86*s
		K.cyl(link,Y*0.276,0.21,0.53,coil,0.064,16)
		K.ring(link,Y*0.252,0.207,0.035,gold,false,16)

func hoarfrost():
	var pale=K.mat("d2f3ff",0.186,0.32)
	var ice=E.glass_mat("99e3ff",false)
	E.gem(body,-Y*0.195,0.85,1.95,ice,rim,6).scale.z=.72
	K.ring(body,-Y*.112-Z*.137,.673,.069,pale,false,24)
	K.ball(head,Y*0.176,Vector3(1.391,1.262,1.261),pale)
	K.ring(head,Y*0.189+Z*0.336,0.622,0.132,cold,true)
	mask(head,Y*0.192+Z*0.517,0.865)
	for i in 6:
		var stem=K.node(body,Vector3(0,0.054,-0.251))
		stem.rotation.z=i*PI/3.0
		K.rod(stem,Y*0.429,Y*1.232,0.056,glow,8)
		for s in [-1,1]:
			var tip=Vector3(0.245*s,1.161,0)
			K.rod(stem,Y*0.867,tip,0.047,pale,8)
			E.gem(stem,tip,0.087,0.307,ice,rim,4).rotation.z=-0.61*s
		E.gem(stem,Y*1.248,0.13,0.452,ice,rim,4)
		fins.append([stem,-1 if i%2 else 1,stem.rotation.z])
	for s in [-1,1]:
		var claw=E.gem(body,Vector3(0.482*s,-0.342,0.219),0.201,1.279,glass,rim,4)
		claw.rotation.z=0.25*s
		charge_fx.append([claw,claw.position])

func orbiter():
	var violet=K.mat("6740ac",0.15,0.65)
	K.ball(body,V,Vector3(1.48,1.46,1.33),violet,22)
	K.cyl(body,Y*-0.335,0.214,0.81,gold,0.087,16,0.71)
	K.cyl(body,Y*-0.711,0.184,0.235,glow,0.062,20)
	K.ring(body,V,0.739,0.073,gold,false)
	for s in [-1,1]:
		var crank=K.node(body,-Z*.61-Y*.169)
		crank.rotation.x=0.544*s
		K.ring(crank,V,1.085,0.081,metal,false,30)
		K.ring(crank,V,1.193,0.022,glow,false,30)
		for j in [-1,1]:
			var moon=K.node(crank,X*j*1.117)
			K.ball(moon,V,0.461,gold if j>0 else violet,16)
			K.ring(moon,V,0.224,0.034,glow,false,16)
			halo.append([moon,0.63*j*s])
		gyros.append([crank,1.76*s,s])
	K.ball(head,Y*0.372,Vector3(1.105,0.919,1.047),bone)
	K.ring(head,Y*0.353,0.535,0.077,metal,false,24)
	mask(head,Vector3(0,0.349,0.553),0.787,1)

func carillon():
	var enamel=K.mat("196562",0.174,0.37)
	# Bell profile with a freely swinging clapper and sounding forks.
	K.inst(body,K.lathe([Vector2(0.004,-0.582),Vector2(0.794,-0.582),Vector2(0.9,-0.461),Vector2(0.91,-0.407),Vector2(0.718,-0.197),Vector2(0.589,0.14),Vector2(0.58,0.45),Vector2(0.526,0.598),Vector2(0.34,0.762),Vector2(0.008,0.846)],28),V,enamel)
	K.ring(body,-Y*0.429,0.894,0.065,gold,false,32)
	K.ring(body,-Y*0.244,0.737,0.037,glow,false,32)
	K.ring(body,Y*0.586,0.509,0.054,gold,false,24)
	K.ring(body,Y*0.898,0.188,0.061,gold,true,18)
	var clapper=K.node(body,-Y*0.38)
	K.rod(clapper,V,-Y*0.38,0.068,gold)
	K.ball(clapper,-Y*0.382,0.423,glow,16)
	fins.append([clapper,1,0])
	mask(head,Vector3(0,0.221,0.477),0.941,1)
	for s in [-1,1]:
		var fork=K.node(body,Vector3(0.885*s,0.018,0))
		K.cyl(fork,-Y*0.183,0.114,0.606,metal,0.041,12)
		K.box(fork,V,Vector3(0.477,0.129,0.224),gold,0.06)
		for j in [-1,1]:
			K.box(fork,X*j*0.175+Y*0.411,Vector3(0.128,0.854,0.229),bone,0.049,2)
			K.box(fork,X*j*0.175+Y*0.807,Vector3(0.151,0.217,0.238),glow,0.056,2)
		K.ball(fork,-Y*0.44,0.259,gold,14)
		var pulse=K.ring(fork,Y*0.511,0.356,0.03,glow,false,20)
		halo.append([pulse,s])
		fists.append([fork,s,fork.position])

func penumbra():
	var sun=K.light("ff7838",2.0)
	var night=K.mat("120e20",0.262,0.64)
	K.ball(body,V,Vector3(1.59,1.64,1.51),night,28)
	var disc=K.node(body,-Z*0.061)
	K.ring(disc,V,0.906,0.136,sun,true)
	K.ring(disc,V,1.064,0.033,K.light("fff2a1",1.58),true)
	for i in 12:
		var tine=K.node(disc)
		tine.rotation.z=i*PI/6
		E.gem(tine,Y*1.016,0.152,0.637 if i%2 else 1.083,gold if i%2 else night,sun,4).rotation.z=0.43
	gyros.append([disc,-0.7,0.0,true])
	var crescent=K.node(head,Vector3(0,0.151,0.42))
	K.barrel(crescent,V,0.7,0.286,metal,0.096,28)
	K.ring(crescent,Z*0.133,0.608,0.062,sun,true,32)
	K.ball(crescent,Vector3(-0.109,0.062,0.17),Vector3(1.215,1.27,0.509),night,24)
	lens(crescent,Vector3(-0.083,0.046,0.434),0.317)
	for j in [-1,1]:
		var tail=K.node(body,Vector3(0.474*j,-0.431,0.11))
		E.gem(tail,-Y*0.266,0.246,1.158,metal,gold,5)
		fins.append([tail,j,0.162*j])

func the_iris():
	# A many-winged refracting lens, carried by a crown of glass blades.
	E.gem(body,V,1.052,1.65,glass,rim,7).scale.z=.54
	K.ring(body,Vector3(0,0.06,0.31),0.819,0.079,gold,true,46)
	lens(head,Vector3(0,0.084,0.581),0.62)
	for j in 2:
		var wheel=K.node(body,Vector3(0,0.079,-0.27-j*0.2))
		K.ring(wheel,V,1.03+j*0.193,0.04,gold,true,44)
		for i in 12:
			var blade=K.node(wheel)
			blade.rotation.z=TAU*(i+0.5*j)/12
			var tip=E.gem(blade,Vector3(0,1.073+j*0.19,0),0.205-j*0.061,0.696,glass,rim,4)
			tip.rotation.z=0.391
		gyros.append([wheel,0.19+j*0.134,0.0,true])
		K.batch(wheel)
	for s in [-1,1]:
		manta_wing(body,s,Vector3(s*0.655,0.14,0),0.973)
		var lower=manta_wing(body,s,Vector3(s*0.487,-0.221,-0.138),0.716)
		lower.rotation.x=PI
		phase_parts.append([lower,2])

func magnetar():
	var fluid=E.fluid("477bfe",0.206)
	K.ball(body,V,Vector3(1.979,1.8,1.849),fluid,56)
	for i in 41:
		var a=K.node(body)
		a.rotation=Vector3(i*0.78,i*2.39,i*0.047)
		var point=K.cyl(a,Y*0.942,0.153,0.651,metal,0,9,0.017)
		drops.append([point,i])
	for s in [-1,1]:
		var arm=K.node(body,Vector3(s*1.026,0.03,0.027))
		arm.rotation.z=s*0.29
		K.cyl(arm,V,0.218,1.42,metal,0.076,20)
		for i in 7:K.cyl(arm,Y*(i-3)*0.141,0.292,0.081,gold,0.017,16)
		K.ball(arm,Y*0.667,0.673,steel())
		K.ball(arm,Y*-0.627,0.63,fluid,24)
		K.ring(arm,Y*0.568,0.293,0.044,glow,false,22)
		fists.append([arm,s,arm.position])
		var halo_2=K.node(body)
		halo_2.rotation=Vector3(0.14,s*0.343,s*0.386)
		K.ring(halo_2,V,1.22,0.022,glow)
		for i in 3:
			var p=K.node(halo_2)
			p.rotation.y=TAU*i/3
			K.ball(p,X*1.22,0.192,metal,12)
		gyros.append([halo_2,s*1.26,s*0.72])
	K.ring(body,Vector3(0,0.15,0),1.076,0.061,gold,true,42)

func steel():
	return K.chrome("a6c5dc")

func binary_star():
	var frost=E.glass_mat("52dfff",false)
	var fire=K.mat("ff4822",0.21,0.16,0.38)
	var hot=K.light("ff7925",2.0)
	var ice=K.light("72eeff",1.94)
	K.ball(body,V,1.61,dark)
	var wheel=K.node(body)
	for s in [-1,1]:
		var ball=K.node(wheel,Vector3(s*0.684,0,0.071))
		K.ball(ball,V,1.19,frost if s<0 else fire,28)
		for i in range(-2,3):
			var fin=K.node(ball)
			fin.rotation.z=-s*PI*0.5+i*0.451
			var tip=E.gem(fin,Y*0.638,0.206,1.127,frost if s<0 else fire,ice if s<0 else hot,5)
			tip.rotation.z=s*0.49
		K.ring(ball,V,0.588,0.049,ice if s<0 else hot,true,30)
	K.batch(wheel)
	gyros.append([wheel,0.402,0.0,true])
	K.ring(body,V,0.914,0.067,gold,true)
	instrument.rotors.append(wheel)

func atlas():
	armour()
	for s in [-1,1]:
		leg(s)
		var n=K.node(body,Vector3(s*1.021,-0.183,0.062))
		K.rod(n,Y*0.459,Y*-0.032,0.222,gold)
		K.box(n,Y*0.451,Vector3(0.79,0.733,0.827),bone,0.17)
		K.box(n,Y*-0.19,Vector3(0.714,0.798,0.869),metal,0.136)
		K.ring(n,Y*-0.24,0.521,0.061,glow)
		for j in 3:
			K.box(n,Vector3((j-1)*0.22,-0.34,0.398),Vector3(0.209,0.43,0.216),gold,0.063)
		fists.append([n,s,n.position])
	K.ball(body,V,1.617,metal)
	var frame=K.node(body,Y*1.09-Z*.391)
	for i in 6:
		var a=K.node(frame)
		a.rotation.y=TAU*i/6.0
		var satellite=K.node(a,X*1.528)
		K.cyl(satellite,V,.233,.361,bone,.057,8)
		K.cyl(satellite,V,.254,.178,metal,.031,8)
		for s in [-1,1]:
			K.ring(satellite,Y*.086*s,.227,.029,gold,false,16)
			K.cyl(satellite,Y*.185*s,.152,.037,metal,.008,10)
			K.cyl(satellite,Y*.207*s,.099,.022,glow,.008,10)
		K.ring(satellite,V,.239,.014,glow,false,16)
	K.ring(frame,V,1.528,0.041,glow,false,56)
	K.batch(frame)
	frame.rotation.z=0.364
	gyros.append([frame,0.62,0.0])

func choir():
	var circle=K.node(body)
	E.gem(body,V,0.861,1.79,glass,rim,6)
	for i in 7:
		var n=K.node(circle)
		n.rotation.z=i*TAU/7.
		var p=K.node(n,Y*1.101)
		K.barrel(p,V,0.351,0.53,metal,0.06,20)
		K.ring(p,Z*0.229,0.29,0.059,gold,true,26)
		K.ring(p,Z*0.252,0.193,0.031,glow,true,21)
		K.ball(p,Z*0.21,0.24,scarlet,14)
		K.rod(p,-Y*0.243,-Y*0.672,0.084,gold,12)
	gyros.append([circle,0.25,0.0,true])
	K.batch(circle)
	for j in 3:
		var n=K.ring(body,Vector3(0,0.28-j*0.25,-0.34),1.431,0.037,glow,true,48)
		halo.append([n,j*2])

func umbra():
	# Destroying the phase anchors opens out the inner petals.
	K.ball(body,V,1.458,K.mat("140f28",0.17,0.58),32)
	var well=E.black_hole(body,Y*.048,3.994,-.37,1.36,"ff653c")
	well.material_override.set_shader_parameter("lens_shift",.841)
	well.material_override.set_shader_parameter("flux",.786)
	var halo_lip=K.node(body,Y*.048)
	K.ring(halo_lip,V,.815,.066,metal,true,54)
	K.ring(halo_lip,Z*.038,.857,.024,gold,true,56)
	for s in [-1,1]:
		var rib=K.node(halo_lip)
		rib.rotation.y=s*.512
		K.ring(rib,V,.839,.032,glow,true,44)
	var orbit=K.node(body,Vector3(0,0.06,0.0))
	K.ring(orbit,V,1.073,0.059,gold,true,58)
	K.ring(orbit,V,1.29,0.022,glow,true,52)
	for i in 10:
		var n=K.node(orbit)
		n.rotation.z=i*TAU/10
		var petal=E.gem(n,Y*1.253,0.214,0.897,metal,glow,4)
		petal.rotation.z=0.22
		K.ball(n,Vector3(0,1.192,0.224),0.136,scarlet,12)
	K.batch(orbit)
	gyros.append([orbit,0.406,0.0,true])
	for s in [-1,1]:
		for i in 3:
			var n=K.node(body,Vector3(0.709*s,0.16-i*0.22,-0.31-i*0.14))
			n.rotation.z=s*(0.68-i*0.707)
			var wing=manta_wing(n,s,V,0.85-0.09*i,metal)
			K.ball(wing,Vector3(0.65*s,0.251,0.242),0.224,glow,16)
			if i>0:phase_parts.append([n,i+1])
	for i in 3:
		var p=K.node(body,-Z*.721)
		p.rotation.x=1.293+(i-1)*.349
		K.ring(p,V,1.217+0.137*i,0.021,gold,false,44)
		gyros.append([p,0.23+i*0.15,0.63*i,true])

func fade_near_camera(node:Node,amount:float):
	if node is GeometryInstance3D:node.transparency=amount
	for child in node.get_children():fade_near_camera(child,amount)

func render(dt:float,g,anim_scale:float,allow_flashes:bool=true):
	var e=bot
	var frozen=e.locked_ice>0. and not e.boss
	if frozen and freeze_at<0.:freeze_at=e.age
	if not frozen:freeze_at=-1.
	var t=(freeze_at if frozen else e.age)+e.uid*.864
	var raw_wind=e.wind_ratio() if e.wind>0 else 0.0
	var walk=clampf(e.vel.length()/maxf(0.1,e.speed),0.0,1.0)
	var ground=g.arena.floor_at(e.pos)
	if ground>e.pos.y+0.26:ground=0.0
	var height=maxf(0,e.pos.y-ground)
	position=e.pos
	shadow.position.y=0.024-height+0.001*(e.uid%6)
	var shadow_size=e.radius*clampf(1-height*0.081,0.53,1.0)
	shadow.scale=Vector3(shadow_size*3.2,1,shadow_size*2.74)
	var arrive=clampf(1.-e.spawn/arrive_time,0.0,1.0)
	var appear=smoothstep(0.0,0.85,arrive)+0.128*sin(PI*arrive)*sin(2.5*PI*arrive)
	# Bodies can cross the camera during a dodge, a guardian leap or
	# a gravity pull. Fade the interior while keeping floor warnings.
	var dist=(g.eye()-e.center()).length()
	var shell=e.radius*(1.223 if e.kind=="bull" else 1.)
	var amount=1.-smoothstep(shell*.91,shell*1.52,dist)
	if not is_equal_approx(near_fade,amount):
		near_fade=amount
		fade_near_camera(pivot,amount)
	pivot.visible=arrive>0.065 and near_fade<.997
	var angle=atan2(e.facing.x,e.facing.z)
	if e.spawn>0:rotation.y=angle
	rotation.y=lerp_angle(rotation.y,angle,1.-exp(-dt*(9.0 if e.boss else 16.8)))
	var feet_speed=9.8 if not e.boss else 6.4
	var bobby=0.048*sin(t*3.7)
	var bouncing=absf(sin(t*feet_speed))*walk
	if not feet.is_empty():bobby+=bouncing*0.165-0.041
	elif not e.flier:bobby+=0.19+sin(t*3.96)*0.093
	else:bobby+=sin(t*4.49)*0.039
	if e.kind=="flux":bobby*=0.29
	punching=move_toward(punching,0,dt*5.45)
	cue.update(dt,e,raw_wind,punching,arrive,height,anim_scale,allow_flashes,self)
	var idle=anim_scale if not frozen else 0.
	var impulse=cue.release*anim_scale
	var slump=cue.rested*(.46+.54*anim_scale)
	var wind=(raw_wind if e.wind>0 else .44*cue.loaded)*(.42+.58*anim_scale)
	var ram=wind if cue.gesture==AttackCue.Style.RAM else 0.
	var focus=smoothstep(.04,.72,raw_wind) if e.wind>0 else 0.
	var hurt=clampf(e.flash*12,0,1)*anim_scale
	var phase_force=sin(e.phase_lock/1.27*PI)
	var charge=clampf(e.charge*10,0,1)
	var lift=sin(PI*arrive)*(1.-arrive)
	var xz=1.+wind*wind*.13-.122*impulse+hurt*.089+phase_force*.11+slump*.043
	var y=1.-wind*wind*.193+.153*impulse-hurt*.19+lift*.24-.11*slump-.056*ram
	var factor=clampf(appear,0.014,1.16)
	if e.boss:
		var unfold=smoothstep(.04,.571,arrive)
		factor=maxf(.014,unfold*(1.+.242*anim_scale*(1.-smoothstep(.481,.981,arrive))))
		pivot.rotation.y=.679*PI*(1.-smoothstep(.091,.664,arrive))*anim_scale
	pivot.position.y=e.height*0.5+e.height*0.5*(bobby*(.15+.85*idle)-.168*wind+.12*impulse+lift*.573-.095*slump-.043*ram)
	pivot.scale=base_scale*Vector3(xz,y,xz)*factor
	tilt=lerpf(tilt,clampf(e.vel.dot(e.facing.cross(Y))*0.038,-0.24,0.24),1.-exp(-dt*12.0))
	pivot.rotation=Vector3(walk*.115+.31*charge-.25*impulse+hurt*.177+.181*ram+.103*slump,pivot.rotation.y,(tilt+0.042*sin(t*2.62))*anim_scale)
	if e.stagger>0:pivot.rotation.z+=sin(t*21)*0.139*anim_scale
	head.position=head_at+Y*((sin(t*3.17)*.047-.021)*idle+.04*wind-.057*slump)+Z*(.071*wind-.124*impulse-.102*ram)
	head.rotation.x=clampf(-e.center().direction_to(g.body()).y,-0.61,0.52)*0.44
	head.rotation.z=slump*(.072 if e.uid%2 else -.072)
	for entry in pupils:
		var n=entry[0]
		var blink=.044 if fmod(t*1.17,4.2)<.093 and maxf(cue.loaded,impulse)<.001 and idle>.3 else 1.
		blink*=1.-.327*slump-.118*impulse
		if entry.size()>2:
			n.scale=Vector3(1.+.129*wind,(.983+wind*.128+.028*sin(t*4.)*idle)*blink,1.+wind*.54)
		else:
			var open=1.+(.63 if kind in ["chime","dipole","lob","hop"] else 1.21)*wind+.079*sin(t*5.)*idle
			n.scale.y=open*blink
		if entry[1]!=0:n.rotation.z=entry[1]*(.44+wind*.171-.196*impulse-.092*slump)
	for i in wings.size():
		var entry=wings[i]
		var flutter=4.6 if e.boss else 7.68
		var glide=sin(t*flutter-.29*(i/2))*.247*(1.-focus*.79)*idle
		var fold=wind*(.543 if kind!="umbra" else .306)-impulse*.639-.24*slump
		entry[0].rotation.z=entry[1]*(glide+fold)
		entry[0].rotation.y=entry[1]*(.17*wind-.29*impulse-.093*slump)
	for j in fins.size():
		var entry=fins[j]
		var n=entry[0]
		var waving=.129*sin(t*4.2+.63*(j/2))*idle
		var lift_fin=wind*.357-impulse*.24
		match kind:
			"hop":
				lift_fin=.54*ram-.36*impulse-.39*slump
				n.rotation.x=-.431*ram+.189*slump
			"bull":
				lift_fin=.194*wind+.284*charge-.14*slump
				n.rotation.x=.355*ram+.188*charge-.229*slump
			"wisp":
				n.scale.y=1.+.242*wind-.271*slump
			"fan","rime":
				waving=.074*sin(t*4.)*idle
				n.scale.y=1.+wind*(.251 if kind=="fan" else .176)-.205*impulse-.081*slump
			"facet":
				n.rotation.y=entry[1]*(-.531*wind+.183*impulse)
			"dart","snipe","eclipse":
				lift_fin=wind*.639-impulse*.316-.241*slump
		n.rotation.z=entry[2]+entry[1]*(waving+lift_fin)
	for entry in feet:
		var leg=entry[0]
		var step=sin(t*feet_speed)*entry[1]
		var spring=ram*.159 if kind=="hop" else ram*.052
		leg.position=entry[2]+Vector3(entry[1]*spring,maxf(0,step)*.318*walk,cos(t*feet_speed)*entry[1]*walk*.287-spring)
		leg.rotation.x=entry[1]*walk*cos(t*feet_speed)*.42
	for entry in fists:
		var hand=entry[0]
		var side=entry[1]
		var thrown=Vector3(side*.13*wind,.61*wind,.38*impulse)
		var rot=wind*.69
		match kind:
			"echo","chime":
				thrown+=Vector3(side*(.239*wind-.261*impulse),-.113*slump,.066*wind)
				rot+=.149*wind-.252*impulse
			"dipole":
				thrown=Vector3(-side*.196*wind,.26*wind+.293*impulse,.28*wind-.143*slump)
				rot=-.803*wind+.476*impulse
			"drum":
				thrown.y+=.148*wind-.496*impulse
				rot+=.257*wind-.088*impulse
			"gauss","atlas":
				thrown+=Vector3(.171*side*ram,-.242*ram,.437*charge+.218*impulse)
				rot-=.21*ram+.106*slump
		hand.position=entry[2]+Vector3(side*.046*sin(t*5)*idle,.146*sin(t*3.3+side)*idle-.156*slump,0)+thrown
		hand.rotation.z=side*(.14+.18*sin(t*2.86)*idle+rot)
	for entry in gyros:
		var node=entry[0]
		var change=entry[1]*dt*(1.+.83*e.phase+2.25*wind+1.79*impulse-.791*slump)*idle
		if entry.size()>3:node.rotation.z+=change
		else:
			node.rotate_y(change)
			node.rotation.z=sin(t*.89+entry[2])*.47
		if kind in ["well","gyro","eclipse","facet"]:
			node.scale=Vector3.ONE*(1.-.106*wind+.177*impulse+.072*slump)
	for entry in drops:entry[0].scale.y=1.+.483*sin(t*5.38+entry[1])*idle+wind*.741-.382*slump
	for entry in charge_fx:entry[0].position=entry[1]+Y*(.285*wind-.348*impulse-.083*slump)
	for entry in halo:entry[0].scale=Vector3.ONE*(1.+.17*sin(t*5.9+entry[1])*idle+.309*wind-.151*impulse)
	for entry in phase_parts:entry[0].visible=e.phase>=entry[1]
	if instrument:instrument.advance(t,e,wind,impulse,anim_scale,dt)
	if barrier:
		barrier.visible=e.shielded
		barrier.scale=Vector3.ONE*(0.98+sin(t*4.62)*0.024)
	condition.render(dt,e,allow_flashes,anim_scale,arrive,height)
	if elite_mark:elite_mark.rotation.y=sin(t*2.4)*.536*idle
