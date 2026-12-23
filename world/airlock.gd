extends RefCounted

# Pressurised gate. The arched casing is a single sweep and the two inset
# leaves retract into the wall thickness before sliding outwards.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const Brushed=preload("res://world/anodized.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const WALL=-17.332
const BOLT="ff422e"
const INK="101929"

static func satin(color,silk="afc7f7"):
	var m=ShaderMaterial.new()
	m.shader=Brushed
	m.set_shader_parameter("tint",K.color(color))
	m.set_shader_parameter("silk",K.color(silk))
	return m

static func edge(width:float,top:float,radius:float):
	var points=PackedVector2Array([Vector2(-width,0.)])
	for sign_x in [-1,1]:
		var steps=11
		var origin=Vector2(sign_x*(width-radius),top-radius)
		for j in steps:
			var a=PI*.5*(float(j)/(steps-1)+(0 if sign_x<0 else 1))
			points.append(origin+Vector2(-cos(a),sin(a))*radius)
	points.append(Vector2(width,0.))
	return points

static func moulding(n:Node3D,z:float,width:float,span:float,depth:float,m):
	var shape=edge(width,width+2.142,width-1.433)
	var inner=edge(width-span,width+2.142-span,width-span-1.433)
	inner.reverse()
	shape.append_array(inner)
	return K.stamp(n,Z*z,shape,depth,m,minf(span*.155,depth*.211))

static func portal(deck,n,tint):
	moulding(n,.166,2.822,.918,.538,deck.trim)
	moulding(n,.378,2.733,.751,.226,deck.brass)
	moulding(n,.441,2.686,.654,.208,deck.vent)
	moulding(n,.494,2.628,.529,.172,deck.ceramic)
	moulding(n,.567,2.216,.056,.053,deck.brass)
	moulding(n,.338,2.046,.137,.286,deck.rail)
	moulding(n,.311,1.951,.057,.168,K.light(tint,1.51))
	for s in [-1,1]:
		var rail=K.node(n,X*2.412*s)
		for j in [0,1]:
			var y=.281 if not j else 3.559
			K.box(rail,Vector3(0,y,.541),Vector3(.581,.562 if j==0 else .224,.198),deck.graphite,.053,3)
			K.box(rail,Vector3(0,y,.636),Vector3(.493,.121 if j==0 else .058,.033),deck.brass,.011,2)
		K.box(rail,Vector3(0,1.922,.573),Vector3(.154,1.83,.061),deck.graphite,.023)
		K.box(rail,Vector3(0,1.922,.605),Vector3(.054,1.646,.037),deck.rail,.018)
		for y in [.768,3.126]:
			K.barrel(rail,Vector3(0,y,.577),.088,.077,deck.brass,.014,16)
			K.barrel(rail,Vector3(0,y,.619),.054,.031,deck.graphite,.008,8)
		var jaw=K.node(n,Vector3(s*1.95,4.291,.57))
		jaw.rotation.z=-s*.527
		for i in 3:K.box(jaw,X*(i-1)*.119,Vector3(.043,.144,.045),deck.trim,.012,1)
	var span=K.node(n,Vector3(0,4.516,.532))
	K.box(span,O,Vector3(3.116,.485,.236),deck.brass,.116)
	K.box(span,Z*.102,Vector3(3.023,.417,.168),deck.vent,.082)
	for i in 2:
		var s=2*i-1
		for j in 3:
			K.box(span,Vector3(s*(1.105+j*.093),0,.193),Vector3(.041,.177,.019),deck.rail,.008,2).rotation.z=s*.316

static func leaf(deck,n,side:int,steel):
	var panel=K.node(n,Vector3(side*1.038,2.126,-.035))
	K.box(panel,-Z*.074,Vector3(2.069,4.256,.239),deck.graphite,.071)
	K.box(panel,Z*.044,Vector3(2.022,4.158,.085),steel,.041)
	K.box(panel,Vector3(-.973*side,0,.082),Vector3(.057,4.147,.044),deck.rail,.009,1)
	var inset=K.rounded(PackedVector2Array([Vector2(-.713,-1.314),Vector2(.458,-1.314),Vector2(.736,-1.005),Vector2(.736,1.037),Vector2(.476,1.324),Vector2(-.713,1.324),Vector2(-.713,.59),Vector2(-.359,.273),Vector2(-.359,-.253),Vector2(-.713,-.604)]),.053)
	K.stamp(panel,Z*.072,inset,.046,deck.vent,.017).scale.x=side
	K.stamp(panel,Z*.089,inset,.041,steel,.016).scale=Vector3(.941*side,.966,1)
	K.box(panel,Vector3(.416*side,0,.102),Vector3(.113,1.633,.04),deck.trim,.017,2)
	K.box(panel,Vector3(.416*side,0,.126),Vector3(.029,1.571,.012),deck.rail,.005,1)
	for s in [-1,1]:
		var y=1.647*s
		K.box(panel,Vector3(-.118*side,y,.085),Vector3(1.491,.053,.041),deck.rail,.016)
		for i in 4:
			K.box(panel,Vector3(side*(-.566+i*.133),y-s*.139,.081),Vector3(.064,.112,.037),deck.brass,.012,1).rotation.z=.514*side
		K.barrel(panel,Vector3(side*.513,y-s*.731,.119),.035,.034,deck.brass,.004,10)
		var arrow=K.box(panel,Vector3(-.146*side,.111*s,.114),Vector3(.299,.06,.021),deck.rail,.009,2)
		arrow.rotation.z=side*s*.796
	K.unshadowed(n)
	K.batch(n)

static func build(deck,parent:Node3D,index:int,door:Dictionary):
	var n=K.node(parent,Z*WALL)
	var carrier=K.node(deck)
	carrier.scale=deck.walls.scale
	carrier.rotation.y=-index*PI*.5
	var motion=K.node(carrier,Z*WALL)
	var plates=[]
	var color=C.ROOM_CLEARED if door.cleared else C.ROOM_PENDING
	if door.kind=="transfer":color="fff8be"
	var metal=satin(deck.palette[2],deck.palette[4])
	# Vestibule and a lit landing beyond the pressure boundary.
	K.box(n,Vector3(0,2.249,-2.62),Vector3(5.02,4.594,.46),deck.vent,.08)
	K.box(n,Vector3(0,.012,-.969),Vector3(5.38,.059,3.91),deck.steel,.025)
	K.box(n,Vector3(0,4.572,-1.323),Vector3(5.136,.439,2.85),deck.ceramic,.053)
	K.box(n,Vector3(0,.044,-1.247),Vector3(4.,.027,3.278),deck.trim,.011)
	for s in [-1,1]:
		K.box(n,Vector3(s*2.34,2.288,-1.132),Vector3(.582,4.62,2.642),deck.graphite,.08)
		K.box(n,Vector3(1.84*s,.064,-1.057),Vector3(.066,.031,2.727),K.light(color,1.267),.011)
		for j in 3:
			var z=-.52-j*.851
			if s==1:K.box(n,Vector3(0,.062,z),Vector3(3.16,.031,.072),deck.rail,.006)
			K.box(n,Vector3(1.891*s,2.467,z),Vector3(.12,3.822,.186),deck.brass,.046)
			K.box(n,Vector3(1.84*s,2.414,z+.033),Vector3(.082,3.661,.097),K.light(color,1.835),.021)
		var plate=K.node(motion)
		leaf(deck,plate,s,metal)
		plates.append(plate)
	portal(deck,n,color)
	var lamp=K.box(motion,Vector3(0,4.516,.711),Vector3(1.923,.145,.091),K.light(BOLT,2.2),.044)
	var lock_root=K.node(motion,Vector3(0,2.13,.124))
	var red=K.light(BOLT,2.416)
	K.barrel(lock_root,O,.565,.084,deck.brass,.025,52)
	K.barrel(lock_root,Z*.045,.527,.082,deck.vent,.023,50)
	K.ring(lock_root,Z*.092,.47,.018,red,true,48)
	K.ring(lock_root,Vector3(0,.114,.095),.142,.039,red,true)
	K.box(lock_root,Vector3(0,-.077,.129),Vector3(.433,.303,.112),red,.049)
	K.barrel(lock_root,Vector3(0,-.062,.194),.056,.026,INK,.01,16)
	K.box(lock_root,Vector3(0,-.116,.195),Vector3(.043,.116,.025),INK,.008)
	for j in 4:
		var p=K.node(lock_root)
		p.rotation.z=(j+.5)*PI*.5
		K.barrel(p,Y*.511+Z*.089,.033,.031,deck.brass,.005,8)
	K.unshadowed(lock_root)
	K.batch(lock_root,2)
	var heading=door.name.to_upper()
	if door.kind!="transfer":heading=door.code+"   /   "+heading
	var text=K.label(n,Vector3(0,5.571,.314),heading,.762,deck.palette[2],deck.palette[2],0)
	text.pixel_size*=minf(1,16./maxi(heading.length(),1))
	var backward=door.cleared
	if backward:
		var mark=K.light(color,1.77)
		K.box(n,Vector3(-.413,1.55,-2.344),Vector3(.76,.167,.11),mark,.047).rotation.z=-.785
		K.box(n,Vector3(.272,1.719,-2.344),Vector3(1.34,.167,.11),mark,.047).rotation.z=.785
	else:
		for j in 3:
			for sign_x in [-1,1]:
				K.box(n,Vector3(.225*sign_x,1.831-j*.298,-2.344),Vector3(.53,.104,.104),K.light(color,1.77),.033).rotation.z=-sign_x*.457
	deck.doors.append({"plates":plates,"lamp":lamp,"lock":lock_root,"color":color,"sign":door})
