extends RefCounted
# Above the chamber, the gantries, inspection decks and station counterweights
# are separate solids. Nothing here changes the navigable floor or loot stream.
const K=preload("res://world/kit.gd")
const Overhead=preload("res://world/overhead.gd")
const Cells=preload("res://world/cell_array.gdshader")
const Airlock=preload("res://world/airlock.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var deck
var shell
var dark
var black
var gold
var mirror
var lamp
var neon
var cell
var zone
var line
var pane
var layout
var safe
var axis
var copper

func prepare(station):
	deck=station
	shell=deck.ceramic
	dark=deck.trim
	gold=deck.brass
	black=deck.vent
	mirror=deck.rail
	line=deck.steel
	lamp=deck.light
	neon=deck.active
	zone=deck.zone
	axis=deck.arena.orientation
	layout=deck.run.layout
	safe=deck.run.is_safe()
	cell=ShaderMaterial.new()
	cell.shader=Cells
	cell.set_shader_parameter("cells",Color(["1d3879","222a6b","2a264e","292656","12547e","361f54"][zone]))
	pane=Airlock.satin("193353","62d9fb")
	copper=K.mat("c77548",.274,.669)

func heads(parent,where,size,metal,center):
	K.barrel(parent,where,size,size*.328,metal,.071*size,16)
	K.barrel(parent,where+Z*size*.191,size*.524,size*.119,center,.026*size,6)

func seal(n,r):
	# A different enamel insignia for each research discipline.
	n.scale=Vector3.ONE*r
	K.ring(n,O,1.,.026,dark,true,56)
	K.ring(n,Z*.007,.855,.011,deck.back,true,48)
	for i in 12:
		var peg=K.node(n)
		peg.rotation.z=TAU*i/12.
		K.box(peg,Y*1.011,Vector3(.034,.32 if not i%3 else .117,.015),dark,0.)
	var c=deck.back if zone not in [1,3] else dark
	match zone:
		0:
			var a=Y*.626
			var b=Vector3(-.562,-.374,0)
			var d=Vector3(.562,-.374,0)
			K.curve(n,[a,b,d,a],.037,c,8,true)
			K.rod(n,-X*.691+Y*.212,X*.677-Y*.067,.022,dark,7)
			K.rod(n,X*.279+Y*.012,X*.658+Y*.082,.026,gold,6)
		1:
			var shape=PackedVector2Array([Vector2(.137,.691),Vector2(-.467,-.084),Vector2(-.067,-.084),Vector2(-.155,-.689),Vector2(.47,.153),Vector2(.053,.133)])
			K.stamp(n,O,shape,.044,c,.024)
			for s in [-1,1]:
				K.barrel(n,X*.562*s+Y*.345*s,.061,.043,gold,.016,12)
		2:
			K.rod(n,-Y*.469,Y*.561,.044,c,8,true)
			for s in [-1,1]:
				K.curve(n,[X*.137*s+Y*.161,X*.137*s+Y*.463,X*.053*s+Y*.599],.033,c,7)
			K.ring(n,-Y*.359,.198,.039,c,true,20)
			for i in 3:K.rod(n,Vector3(.246,.066+i*.138,0.),Vector3(.439,.066+i*.138,0.),.019,c,7)
			for i in 3:K.rod(n,Vector3(-.364,.164,0.)-Y.rotated(Z,i*PI/3.)*.184,Vector3(-.364,.164,0.)+Y.rotated(Z,i*PI/3.)*.184,.019,c,7)
		3:
			K.barrel(n,O,.20,.033,c,.009,36)
			for s in [-1,1]:
				var ring=K.node(n)
				ring.rotation.z=.737*s
				K.ring(ring,O,.644,.036,c,true,40).scale.z=.42
			K.barrel(n,Vector3(.453,.455,.027),.096,.036,gold,.011,16)
		4:
			for i in 9:
				var h=[.177,.477,.237,.814,1.207,.913,.403,.549,.21][i]
				var x=(i-4)*.141
				K.rod(n,Vector3(x,-h*.5,0),Vector3(x,h*.5,0),.036,c,8,true)
		5:
			K.ring(n,O,.478,.049,c,true,40)
			var orbit=K.node(n)
			orbit.rotation.z=-.279
			K.ring(orbit,Z*.028,.771,.034,dark,true,42).scale.z=.201
			K.barrel(n,Z*.036,.298,.041,c,.018,32)

func surround(n,i,h,open_wall):
	# Window retainers and the pneumatic line below the bottom sill.
	for j in range(-4,5):
		var foot=K.node(n,X*j*4.29+Y*h)
		K.box(foot,Y*.214+Z*.22,Vector3(.412,.402,.426),dark,.057,2)
		K.box(foot,Y*.289+Z*.434,Vector3(.291,.116,.032),gold,.011,1)
		K.box(foot,Y*.574+Z*.149,Vector3(.258,.516,.314),shell,.043,2)
	for s in [-1,1]:
		var sill=K.node(n,X*8.599*s+Y*h)
		K.box(sill,Y*-.265+Z*.241,Vector3(17.16,.128,.204),deck.graphite,.046,2)
		K.box(sill,Y*-.301+Z*.321,Vector3(16.765,.037,.081),mirror,.011,1)
		# Service plugs near the floor are shallow enough for the wall bounds.
		for j in 3:
			var plug=K.node(n,Vector3((4.248+j*4.95)*s,.509,.239))
			K.box(plug,O,Vector3(.642,.339,.067),black,.033,2)
			K.box(plug,Z*.047,Vector3(.482,.071,.047),line,.019,1)
			K.box(plug,Z*.054+X*.191,Vector3(.108,.047,.051),neon,.018,2)
		var lower=K.node(n,Vector3(8.81*s,1.656,.215))
		K.box(lower,O,Vector3(11.997,.033,.019),line,0.)
		for j in 4:
			K.box(lower,Vector3(s*(4.17+j*.174),.093,0),Vector3(.093,.116,.021),deck.back,.006,1).rotation.z=s*.33
		if not safe:
			var offset=7.66 if open_wall else 9.813
			match zone:
				0:
					# Keep the calibrated wall ports free, even in narrow chambers.
					var p=K.node(n,X*offset*s+Y*2.176+Z*.228)
					for j in 6:
						var len_y=.115 if j%2 else .189
						K.box(p,Vector3((j-2.5)*.167,0,0),Vector3(.079,len_y,.032),deck.back,.007,1)
				1:
					var pick=K.node(n,X*10.51*s+Y*7.41+Z*.81)
					field_mount(pick)
				4:
					if i%2==0:
						var rack=K.node(n,Vector3(s*9.39,h-.795,.333))
						baffles(rack,i,s)
				5:
					var seat=K.node(n,X*s*11.03+Y*(h-.531)+Z*.241)
					K.rod(seat,X*1.72*s,Y*-2.017+X*3.71*s,.106,dark)
					K.rod(seat,X*1.54*s,Y*-2.32+X*3.83*s,.048,gold)
					K.box(seat,X*s*.551,Vector3(3.767,.367,.216),dark,.056)
		if (i+axis)%2==0:
			var pod=K.node(n,Vector3(13.962*s,h+1.527,.126))
			pod.rotation.z=s*.561
			K.box(pod,O,Vector3(.317,4.382,.657),dark,.082,2)
			K.box(pod,Z*.333,Vector3(.111,4.255,.039),gold,.019,2)
			K.box(pod,Vector3(0,-1.47,.344),Vector3(.266,.953,.133),shell,.049,2)
	if zone==3 and not safe:
		for j in 3:
			var root=K.node(n,Vector3(-11.+j*11.,14.544,1.56))
			root.rotation.z=PI
			inverted_gallery(root,i,j)
	if zone==2 and deck.climate.walls.has(i) and not safe:
		transfer_lines(n,i)

func field_mount(root):
	for s in [-1,1]:
		var h=K.node(root,X*2.918*s)
		h.rotation.z=PI*.5
		K.cyl(h,-Z*.17,.468,.62,black,.058,20)
		K.ring(h,O,.509,.036,gold,false,22)
		K.cyl(h,-Y*.357*s,.47,.139,mirror,.029,22)
		# Anchor the winding to ceramic standoffs at the wall.
		K.box(h,-Z*.342,Vector3(1.295,.298,.907),dark,.081)
		K.box(h,Z*.116,Vector3(1.241,.244,.768),shell,.059)
		K.box(h,Z*.51,Vector3(.633,.091,.069),gold,.019)
		if s==1:
			var return_pipe=K.node(root,X*3.338)
			K.curve(return_pipe,[O,X*.43,X*.657-Y*.21,X*.657-Y*1.171,X*.818-Y*1.324-Z*.605],.093,copper,9)
			K.curve(return_pipe,[Y*.267,X*.623+Y*.267,X*.904+Y*.106,X*.904-Y*.51,X*1.016-Y*.661-Z*.571],.046,copper,8)

func baffles(root,bearing,s):
	K.box(root,O,Vector3(6.461,.746,.331),dark,.134,2)
	K.box(root,Z*.156,Vector3(6.343,.571,.213),black,.067,2)
	for i in 26:
		var h=.117+.312*absf(sin(i*.449+s*.751+bearing))
		K.box(root,Vector3((i-12.5)*.231,0.,.261),Vector3(.072,h,.068),neon if i%7 else gold,.026,1)

func inverted_gallery(root,i,j):
	# The consoles, windows and support races all hang upside down.
	K.box(root,O,Vector3(8.75,.787,3.892),shell,.143,2)
	K.box(root,Y*.387,Vector3(8.368,.196,3.717),dark,.061,2)
	K.box(root,Y*.582,Vector3(7.99,.203,3.41),gold,.046,2)
	K.box(root,Y*1.448,Vector3(7.823,1.733,3.262),pane,.157,3)
	for s in [-1,1]:
		K.box(root,X*3.309*s+Y*1.422+Z*1.579,Vector3(.223,1.633,.204),shell,.054,2)
		if (i+j)%2==0:
			var chair=K.node(root,Vector3(s*2.868,.897,2.127))
			K.rod(chair,Z*-.454,Z*.233,.19,black)
			K.box(chair,Z*.338,Vector3(1.321,.451,.613),dark,.093)
			K.box(chair,Y*.237+Z*.481,Vector3(1.158,.183,.66),gold,.049,2)
			K.box(chair,Y*.777+Z*.61,Vector3(1.143,1.213,.317),deck.back,.102,2)
			K.box(chair,Y*.882+Z*.782,Vector3(.858,.543,.098),black,.048,2)
	for k in 6:
		var brace=K.node(root,Vector3((k-2.5)*1.103,.855,1.636))
		K.box(brace,Y*.635,Vector3(.069,1.633,.112),mirror,.023,1)
		K.box(brace,Vector3(.391,.257,.018),Vector3(.54,.049,.043),neon,.011,2)
	K.box(root,Y*2.269,Vector3(8.161,.264,3.604),dark,.052)
	K.box(root,Y*2.438,Vector3(7.986,.174,3.51),shell,.063)
	for k in 3:
		K.box(root,Vector3((k-1)*2.381,2.539,.31),Vector3(1.732,.064,.253),lamp,.023,1)

func transfer_lines(n,i):
	var fire=deck.climate.walls[i]
	var neon=K.light("ff672e" if fire else "63ecff",1.24)
	var base=K.mat("722e19" if fire else "164378",.249,.633)
	for s in [-1,1]:
		var duct=K.node(n,Vector3(0,0,.535))
		for j in 3:
			var h=5.81+j*.584
			var x=4.05-j*.315
			K.rod(duct,Vector3(s*x,h,0),Vector3(s*15.96,h,0),.204,base,16)
			K.rod(duct,Vector3(s*x,h,.187),Vector3(s*15.92,h,.187),.061,neon,10)
			var elbow=K.node(duct,Vector3(s*x,h,0))
			var bend=[O,Vector3(-.106*s,.0,-.021),Vector3(-.172*s,0.,-.084),Vector3(-.239*s,.0,-.189),Vector3(-.248*s,0,-.449)]
			K.curve(elbow,bend,.207,mirror,11)
			K.barrel(elbow,-Z*.206-X*.25*s,.256,.139,dark,.027,16)
			for k in 4:
				var collar=K.node(duct,Vector3(s*(4.672+k*3.59),h,0))
				collar.rotation.z=PI*.5
				K.cyl(collar,O,.264,.217,mirror,.038,16)
				K.cyl(collar,O,.271,.077,gold,.021,16)
		for k in 4:
			var plate=K.node(duct,Vector3(s*(4.672+k*3.59),6.394,-.175))
			K.box(plate,O,Vector3(.483,1.98,.431),dark,.081)
			K.box(plate,Z*.204,Vector3(.278,1.932,.339),line,.068,2)

func canopy(walls,r,ledge,count):
	# A lower bearing and pivoting shutters under the circular skylight.
	var frame=K.node(walls,Y*ledge)
	Overhead.rail_run(deck,frame,Y*-.79,r+.237,.097,mirror)
	Overhead.rail_run(deck,frame,Y*-.792,r+.405,.047,gold)
	Overhead.rail_run(deck,frame,Y*.828,r-.511,.091,dark)
	Overhead.rail_run(deck,frame,Y*.84,r-.588,.042,gold)
	var broad=layout in [1,3,7] or deck.run.is_boss()
	for i in count/2:
		if Overhead.fractured(deck,i*2):continue
		var arm=K.node(frame)
		arm.rotation.y=2.*TAU*i/count
		var m=K.node(arm,Z*r)
		K.box(m,Y*-.476,Vector3(.346,.591,1.217),dark,.06,2)
		K.box(m,Y*-.756,Vector3(.277,.068,1.367),gold,.033,2)
		var face=K.node(m,Vector3(0,-.509,-.639))
		face.rotation.y=PI
		heads(face,O,.126,line,gold)
		var adapter=K.node(arm,Y*3.912+Z*r*.69)
		K.box(adapter,O,Vector3(.463,.439,.613),gold,.051,2)
		K.box(adapter,-Y*.231,Vector3(.311,.111,.463),dark,.037,2)
		if i%2==0 and not safe:
			var slope=Vector3(0,3.98,-r*.31)
			var h=K.node(m,slope*.227)
			h.quaternion=Quaternion(Y,slope.normalized())
			K.cyl(h,O,.206,1.246,dark,.043,12)
			for s in [-1,1]:K.cyl(h,Y*.53*s,.229,.129,mirror,.02,16)
		if broad:
			var length=17.32/maxf(absf(sin(arm.rotation.y)),absf(cos(arm.rotation.y)))-r
			var brace=K.node(m,Y*.124)
			var tip=Z*length+Y*(13.31-ledge)
			var inner=K.node(brace,tip*.5)
			K.box(inner,O,Vector3(.819,.331,tip.length()+.095),shell,.131,2)
			inner.rotation.x=-atan2(tip.y,length)
			K.box(inner,-Y*.163,Vector3(.474,.151,tip.length()-.118),dark,.071,2)
			if not i%3:K.box(inner,-Y*.231,Vector3(.079,.063,tip.length()-.493),neon,.019,1)
	var cap=K.node(walls,Y*(ledge+4.4))
	K.ring(cap,Y*-.14,2.573,.118,gold,false,68)
	K.ring(cap,Y*-.07,2.929,.091,dark,false,68)
	for j in 24:
		var bracket=K.node(cap)
		bracket.rotation.y=TAU*(j+.5)/24.
		K.box(bracket,Z*2.761-Y*.116,Vector3(.143,.283,.539),gold if j%2==0 else shell,.051,2)
	if zone==5 and not safe:
		for j in 6:
			var rail=K.node(cap)
			rail.rotation.y=j*PI/3.
			K.rod(rail,Z*2.811+Y*.206,Z*5.389+Y*2.572,.134,dark)
			K.rod(rail,Z*2.843+Y*.471,Z*5.389+Y*2.729,.052,gold)
		K.ring(cap,Y*2.613,5.337,.189,mirror,false,76)
	if zone==4 and not safe:
		for i in 3:K.ring(cap,Y*(-.305+i*.415),3.782+i*1.295,.038,neon if i==0 else gold,false,72)

func shuttle(p,s):
	# Outboard laboratory wing with lit viewing galleries, an adapter
	# collar and an array of individual photovoltaic cells.
	var wing=K.node(p,Vector3(s*4.29,0,0))
	if s<0:wing.rotation.y=PI
	K.cyl(wing,O,1.817,4.421,shell,.181,20).rotation.z=PI*.5
	for i in [-1,1]:
		var ring=K.node(wing,X*i*1.38)
		ring.rotation.z=PI*.5
		K.cyl(ring,O,1.955,.397,dark,.095,24)
		K.ring(ring,Y*.231,1.917,.095,gold,false,24)
		K.ring(ring,-Y*.229,1.923,.061,neon,false,24)
	K.cyl(wing,X*.128,1.85,.916,pane,.117,22).rotation.z=PI*.5
	K.rod(wing,X*1.926,X*23.56,.237,dark,10)
	for j in 4:
		var span=K.node(wing,Vector3(4.794+j*4.739,0,0))
		span.rotation.x=-.14*s
		K.box(span,O,Vector3(4.694,8.097,.337),gold,.117,2)
		K.box(span,O,Vector3(4.451,7.871,.553),cell,0)
		K.box(span,O,Vector3(.097,7.907,.622),mirror,0)
		for k in [-1,0,1]:
			K.box(span,Y*1.987*k,Vector3(4.723,.069,.627),mirror,0)

func centrifuge(p,i):
	if i%2==0:
		K.rod(p,Y*5.74,Y*9.826,1.121,line,16)
		K.ring(p,Y*9.183,2.55,.167,dark,false,24)
		K.ring(p,Y*9.473,2.524,.113,neon,false,24)
		K.ring(p,Y*9.786,2.528,.063,gold,false,24)
	for s in [-1,1]:
		shuttle(p,s)
		for j in 2:
			var boom=K.node(p,Y*9.338)
			boom.rotation.y=(j+.5)*PI*.5
			K.rod(boom,X*s*2.255,X*3.253*s+Y*.597,.181,gold,9)
			K.rod(boom,X*s*3.252+Y*.597,X*s*3.252+Y*(1.72+j*1.735),.104,dark,8)
	for y in [6.9,-4.2]:
		var holder=K.node(p,Y*y)
		for j in 12:
			var rib=K.node(holder)
			rib.rotation.y=j*PI/6
			var pod=K.node(rib,Z*8.679)
			K.box(pod,O,Vector3(.442,1.652,1.829),dark,.132,2)
			K.box(pod,Vector3(0,.141,.771),Vector3(.302,.613,.369),mirror,.071,2)
			if j%3==0:
				K.box(pod,-Y*.065,Vector3(2.824,2.155,2.207),shell,.235,2)
				K.box(pod,-Y*.046,Vector3(2.883,1.044,2.319),pane,.141,2)
				K.box(pod,-Y*.197,Vector3(2.906,.136,2.342),neon,.045,2)

# Each floating shape shares its fittings across the chamber. The saved
# initial poses let each copy spin independently without walking a tree
# of 182 unshadowed mesh nodes every frame.
class Drift extends Node3D:
	var rest:Array[Transform3D]=[]
	var rates:Array[Vector2]=[]
	var draws:Array[MultiMesh]=[]
	var offsets:Array[Transform3D]=[]
	func build(template:Node3D):
		for mesh:MeshInstance3D in template.get_children():
			offsets.append(mesh.transform)
			draws.append(K.instances(self,mesh.mesh,mesh.material_override,rest.size(),GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
		template.free()
		advance(0.)
	func advance(t:float):
		for i in rest.size():
			var frame=rest[i]
			frame.origin.y+=sin(t*rates[i].x+frame.origin.x)*.31
			frame.basis=Basis(Y,t*rates[i].y)*frame.basis
			for j in draws.size():
				draws[j].set_instance_transform(i,frame*offsets[j])

func debris(rng:RandomNumberGenerator) -> Array:
	var groups={}
	for i in 52:
		var a=rng.randf()*TAU
		var h=rng.randf_range(12.991,18.42)
		var pos=Vector3(cos(a),0,sin(a))*rng.randf_range(5.7,21.8)+Y*h
		var size=1. if i%4==0 else rng.randf_range(.13,.88)
		var variant=i%4 if i%2==0 else (3 if i%3==0 else 1)
		if not groups.has(variant):groups[variant]=Drift.new()
		var batch:Drift=groups[variant]
		batch.rest.append(Transform3D(Basis.from_euler(Vector3(i,i*.3,i*2.39))*size,pos))
		batch.rates.append(Vector2(rng.randf_range(.25,1.12),rng.randf_range(-.76,.71)))
	for variant in groups:
		var template=Node3D.new()
		salvage(template,variant)
		groups[variant].build(template)
		deck.add_child(groups[variant])
	return groups.values()

func salvage(n:Node3D,i:int):
	# Unmoored sample containers and deck plates.
	if i==0:
		K.cyl(n,O,.394,.898,shell,.057,12)
		K.cyl(n,O,.403,.266,dark,.039,12)
		for s in [-1,1]:
			K.cyl(n,Y*.31*s,.419,.087,gold,.021,12)
			K.cyl(n,Y*.443*s,.277,.121,black,.026,10)
		K.cyl(n,Y*.517,.184,.049,neon,.014,10)
	elif i==2:
		K.box(n,O,Vector3(1.,.317,.771),shell,.083,2)
		K.box(n,O,Vector3(.977,.421,.398),dark,.061,2)
		K.box(n,O,Vector3(.224,.467,.513),gold,.059,2)
	else:
		var s=Vector3(.91,.611,.607) if i==3 else Vector3(.66,.38,1.686)
		K.box(n,O,s,dark,.072,2)
		K.box(n,O,s*Vector3(.794,1.11,1.043),line,.067,2)
