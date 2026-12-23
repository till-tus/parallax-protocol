extends RefCounted

# A shared warning colour across the station, with different brow, cheek and
# shutter forms. This module owns only the rigid parts and hands the eye
# pivots back to the actor for blinking, anticipation and release.
const K=preload("res://world/kit.gd")
const Visor=preload("res://world/visor.gdshader")
const Objective=preload("res://world/objective.gdshader")
const O=Vector3.ZERO
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT

static func outline(kind:String,armoured:bool):
	var points
	match kind:
		"bull":points=[[-.779,.222],[-.642,.492],[-.176,.415],[0,.297],[.176,.415],[.642,.492],[.779,.222],[.628,-.238],[.412,-.362],[-.412,-.362],[-.628,-.238]]
		"guard":points=[[-.64,.399],[0,.532],[.64,.399],[.7,-.034],[.466,-.288],[0,-.55],[-.466,-.288],[-.7,-.034]]
		"hop":points=[[-.673,.173],[-.411,.447],[0,.334],[.411,.447],[.673,.173],[.502,-.27],[0,-.526],[-.502,-.27]]
		"fan":points=[[-.656,.37],[-.345,.461],[0,.391],[.345,.461],[.656,.37],[.638,-.111],[.41,-.412],[0,-.504],[-.41,-.412],[-.638,-.111]]
		"echo":points=[[-.65,.462],[0,.295],[.65,.462],[.621,-.043],[.261,-.42],[0,-.54],[-.261,-.42],[-.621,-.043]]
		"vessel":points=[[-.66,.47],[0,.32],[.66,.47],[.593,-.177],[.139,-.461],[0,-.671],[-.139,-.461],[-.593,-.177]]
		"flux":points=[[-.63,.213],[-.46,.375],[0,.498],[.46,.375],[.63,.213],[.502,-.215],[0,-.47],[-.502,-.215]]
		"rime":points=[[-.672,.31],[-.31,.42],[0,.561],[.31,.42],[.672,.31],[.497,-.213],[0,-.563],[-.497,-.213]]
		"lob","chime":points=[[-.681,.179],[-.487,.43],[0,.528],[.487,.43],[.681,.179],[.638,-.181],[.335,-.34],[-.335,-.34],[-.638,-.181]]
		"wisp":points=[[-.692,.376],[-.432,.294],[0,.431],[.432,.294],[.692,.376],[.51,-.175],[0,-.419],[-.51,-.175]]
		"gyro":points=[[-.789,.13],[-.527,.335],[0,.373],[.527,.335],[.789,.13],[.669,-.21],[0,-.423],[-.669,-.21]]
		_:
			points=[[-.74,.43],[-.54,.47],[0,.24],[.54,.47],[.74,.43],[.58,-.18],[0,-.65],[-.58,-.18]]
			if armoured:points=[[-.72,.29],[-.51,.48],[.51,.48],[.72,.29],[.67,-.21],[.37,-.42],[-.37,-.42],[-.67,-.21]]
	var shape=PackedVector2Array()
	for p in points:shape.append(Vector2(p[0],p[1]))
	if kind in ["hop","lob","fan","flux","gyro","chime"]:
		return K.rounded(K.rounded(shape,.216),.213)
	return K.rounded(shape,.14 if kind in ["vessel","buzz"] else .187)

static func mask(o,parent:Node3D,p:Vector3,size:float,armoured:bool):
	var n=K.node(parent,p)
	n.scale=Vector3.ONE*size
	var id=o.kind
	var pts=outline(id,armoured)
	K.stamp(n,O,pts,.312,o.metal,.119)
	var trim=K.stamp(n,Z*.106,pts,.199,o.gold if o.bot.boss or id in ["chime","vessel","fan"] else o.accent,.111)
	trim.scale=Vector3(.951,.956,1)
	var visor=ShaderMaterial.new()
	visor.shader=Visor
	o.cue.glass.append(visor)
	visor.set_shader_parameter("edge_color",K.color(o.color))
	visor.set_shader_parameter("round_face",armoured)
	var face=K.stamp(n,Z*.158,pts,.166,visor,.099)
	face.scale=Vector3(.906,.907,1)
	var hot=K.light("ffda82",3.41)
	var style=0
	var attitude=.96
	match id:
		"buzz","vessel","echo","rime":style=1
		"dipole","lob","hop","chime":style=2
		"bull","drum","guard","atlas":style=3
		"flux","gyro":style=4
	match id:
		"bull","vessel","wisp":attitude=1.247
		"chime","hop","rime":attitude=.374
		"gyro","drum","dipole":attitude=.654
		"flux":attitude=.05
		"lob":attitude=-.39
	for side in [-1,1]:
		var iris=K.node(n,Vector3(side*(.24 if style==2 else .272),.032,.257))
		iris.rotation.z=side*attitude*.44
		if style==1:
			# Pinched inside corner, sweeping outer edge and a hot centre.
			var slit=PackedVector2Array([Vector2(-.221,-.022),Vector2(-.136,.045),Vector2(.062,.066),Vector2(.241,.043),Vector2(.111,-.037),Vector2(-.11,-.079)])
			var accent=K.stamp(iris,O,K.rounded(slit,.19),.052,o.scarlet,.057)
			accent.scale.x=side
			K.ball(iris,Vector3(side*-.022,-.005,.028),Vector3(.229,.049,.038),hot,14)
		elif style==2:
			var width=.229 if id=="hop" else .203
			K.ball(iris,O,Vector3(width,.237,.061),o.scarlet,20)
			K.ball(iris,Z*.021,Vector3(.087,.144,.049),hot,14)
			K.ball(iris,Vector3(-.044,.064,.03),.048,o.rim,10)
		elif style==3:
			var points=K.rounded(PackedVector2Array([Vector2(-.202,.061),Vector2(.219,.061),Vector2(.161,-.074),Vector2(-.106,-.074)]),.137)
			K.stamp(iris,O,points,.057,o.scarlet,.068).scale.x=side
			K.box(iris,Vector3(-.008*side,.005,.028),Vector3(.257,.053,.029),hot,.014,2)
		elif style==4:
			K.box(iris,O,Vector3(.343,.153,.064),o.scarlet,.032,3)
			K.box(iris,Vector3(-side*.03,.005,.032),Vector3(.155,.069,.023),hot,.011,2)
		else:
			K.ball(iris,O,Vector3(.393,.125,.072),o.scarlet,16)
			K.ball(iris,Vector3(-.025*side,-.006,.028),Vector3(.254,.062,.044),hot,12)
		o.pupils.append([iris,side*attitude])
		match id:
			"buzz","fan","vessel","rime":
				var start=Vector3(side*.335,-.181,.244)
				K.rod(n,start,start+Vector3(side*.158,.088,.0),.012,o.glow,7,true)
			"dipole","gyro":
				K.box(n,Vector3(.526*side,-.032,.209),Vector3(.078,.173,.087),o.bone,.031,2)
			"chime","hop":
				for j in 2:
					K.box(n,Vector3((.303+j*.065)*side,-.106,.247),Vector3(.026,.062,.02),o.glow,.009,1).rotation.z=side*-.487
			"guard","bull","drum":
				var a=Vector3(.685*side,.146,.1)
				K.box(n,a,Vector3(.118,.312,.238),o.gold,.044,2)
				K.barrel(n,a+Z*.113,.046,.039,o.dark,.006,8)
	if id in ["rime","buzz","fan","vessel","echo","guard"]:
		K.stamp(n,Vector3(0,-.278,.244),PackedVector2Array([Vector2(0,.086),Vector2(.047,0),Vector2(0,-.103),Vector2(-.047,0)]),.029,o.accent,.03)
	if id=="flux":
		for s in [-1,1]:
			K.rod(n,Vector3(.102*s,.177,.239),Vector3(.441*s,.235,.228),.025,o.glow,8)
	if id=="dipole":
		K.box(n,Vector3(-.211,.288,.245),Vector3(.169,.047,.03),K.light("709dff",1.4),.012,2)
		K.box(n,Vector3(.211,.288,.245),Vector3(.169,.047,.03),o.ruby,.012,2)
		K.box(n,Vector3(.211,.288,.245),Vector3(.047,.154,.03),o.ruby,.012,2)
	return n

static func lens(o,parent:Node3D,at:Vector3,r:float):
	var n=K.node(parent,at)
	K.barrel(n,O,r,.43*r,o.metal,.058*r,32)
	K.ring(n,Z*.17*r,r*.947,r*.069,o.gold,true,36)
	K.barrel(n,Z*.21*r,r*.76,.21*r,o.dark,.037*r,30)
	K.ring(n,Z*.33*r,r*.638,r*.056,o.scarlet,true,32)
	K.ring(n,Z*.371*r,r*.555,r*.038,o.gold,true,32)
	var eye=K.node(n,Z*.393*r)
	var glass=ShaderMaterial.new()
	glass.shader=Objective
	o.cue.glass.append(glass)
	glass.set_shader_parameter("secondary",K.color(o.color))
	glass.set_shader_parameter("aspect",{"snipe":2.21,"eclipse":.85,"iris":1.36}.get(o.kind,1.))
	glass.set_shader_parameter("grooves",15. if o.kind=="facet" else 27.)
	K.ball(eye,O,Vector3(1.046,.994,.388)*r,glass,30)
	o.pupils.append([eye,0,1.])
	var count=12 if o.kind in ["well","iris"] else (3 if o.kind=="facet" else 8)
	for i in count:
		var j=K.node(n)
		j.rotation.z=i*TAU/count
		if i%2 or count==3:
			K.box(j,Vector3(0,r*.818,r*.246),Vector3(.064,.119,.062)*r,o.glow,.009,1)
		else:
			K.barrel(j,Vector3(0,.824,.221)*r,.062*r,.054*r,o.gold,.005,8)
			K.barrel(j,Vector3(0,.824,.251)*r,.037*r,.021*r,o.metal,.001,6)
	return n
