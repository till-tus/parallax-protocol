extends RefCounted

# Scientific machinery on the unpressurised side of the chamber. Radius is
# measured in the station's standard 34 m module. Headroom is in world metres.
const K=preload("res://world/kit.gd")
const Impeller=preload("res://world/impeller.gd")
const E=preload("res://world/experiment.gd")
const Laws=preload("res://game/physics_laws.gd")
const Fresnel=preload("res://world/fresnel.gdshader")
const Spark=preload("res://world/inductor.gdshader")
const Vapour=preload("res://world/exhaust.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const RIM=[12.66,14.16,14.42,15.92,14.54,14.06]
const BREAKS=[0,1,7,8,15,16,24,25,26,34,35]

var deck
var roof
var exterior
var zone:int
var radius:float
var gold
var shell
var dark
var black
var rail
var light
var neon
var glow
var shutters=[]
var rotors=[]
var notes=[]
var effects=[]
var debris=[]
var swing
var phase:=.0
var reaction:=.0
var energy:=.0
var live:=.0
var main_lens
var seen_kind:=""

static func height(run,sector:int) -> float:
	if run.is_safe():return 12.62
	return RIM[sector]+(2.77 if run.endless else (1.994 if run.is_boss() else .0))

static func fractured(station,i:int) -> bool:
	return station.zone==5 and not station.run.is_safe() and i in BREAKS

static func rail_run(station,frame,at,r:float,gauge:float,metal):
	if station.zone!=5 or station.run.is_safe():
		K.ring(frame,at,r,gauge,metal,false,96)
		return
	for span in [[1.45,6.52],[8.46,14.52],[16.47,23.54],[26.48,33.52]]:
		var path=[]
		for j in 18:
			var a=lerpf(span[0],span[1],j/17.)*TAU/36.
			path.append(at+Z.rotated(Y,a)*r)
		K.curve(frame,path,gauge,metal,9,true)

func setup(station):
	deck=station
	zone=deck.zone
	gold=deck.brass
	shell=deck.ceramic
	dark=deck.trim
	black=deck.vent
	rail=deck.rail
	light=deck.light
	neon=deck.active
	glow=neon.duplicate()
	radius=deck.section.y/deck.section.x
	roof=K.node(deck,Y*deck.section.z)
	roof.scale=deck.walls.scale
	exterior=K.node(deck)
	exterior.scale=roof.scale
	if deck.run.is_safe():sanctuary(deck.run.cell().kind)
	else:
		match zone:
			0:iris()
			1:solenoids()
			2:exchanger()
			3:astrolabe()
			4:chimes()
			5:rupture()
	for base in [roof,exterior]:
		K.unshadowed(base)
		K.batch(base,2,true)
	advance(0.,0.,false)

func polar(parent,i:float,count:float,r:float=0.,h:float=0.) -> Node3D:
	var arm=K.node(parent,Y*h)
	var a=TAU*i/count
	arm.rotation.y=a
	arm.position+=Z.rotated(Y,a)*r
	return arm

func drive(parent,at,speed) -> Node3D:
	var p=K.node(parent,at)
	p.set_meta("dynamic",true)
	rotors.append([p,speed])
	return p

func pack(n):
	K.unshadowed(n)
	K.batch(n,2,true)

func material(shader):
	var m=ShaderMaterial.new()
	m.shader=shader
	effects.append(m)
	return m

func iris():
	# A sixteen-blade optomechanical iris around a grooved objective.
	# Each pivot is just inside the stationary race. The knife edges
	# overlap at two distinct heights as they would in a real diaphragm.
	var m=material(Fresnel)
	var meridian=[]
	for i in 23:
		var t=i/22.
		meridian.append(Vector2(t,.437*t*t))
	main_lens=K.inst(roof,K.lathe(meridian,96),Y*3.692,m)
	main_lens.scale=Vector3(2.393,1.,2.393)
	for s in [[2.334,3.98,.151,dark],[2.217,4.034,.052,glow],[4.198,3.497,.081,gold],[4.3,3.561,.12,dark]]:
		K.ring(roof,Y*s[1],s[0],s[2],s[3],false,88)
	var blade=K.rounded(PackedVector2Array([Vector2(-.37,.169),Vector2(.684,.45),Vector2(1.184,-.698),Vector2(1.987,-1.794),Vector2(1.836,-2.62),Vector2(.518,-1.756),Vector2(-.312,-.413)]),.137)
	var coating=K.mat("416196",.247,.671)
	var lip=K.mat("f3bb6c",.24,.711)
	for j in 16:
		var n=polar(roof,j,16,4.192,3.496)
		var pin=K.node(n,Y*(-.074-(j%2)*.099))
		pin.set_meta("dynamic",true)
		shutters.append(pin)
		K.stamp(pin,O,blade,.078,coating if j%2==0 else dark,.061).rotation.x=.5*PI
		K.rod(pin,Vector3(.51,-.034,-1.711),Vector3(1.812,-.035,-2.571),.024,lip,8)
		K.cyl(n,-Y*.09,.158,.36,gold,.021,12)
		K.cyl(n,-Y*.278,.084,.063,black,.012,8)
		if j%2==0:
			K.rod(n,O,Vector3(0,.378,radius*.69-4.19),.064,rail,9)
			K.box(n,Z*.994+Y*.133,Vector3(.291,.193,1.083),shell,.046).rotation.x=-.097
	# Prismatic sun shades alternate with unobstructed faces of the glass.
	var fin=K.rounded(PackedVector2Array([Vector2(-1.333,.0),Vector2(1.333,.0),Vector2(.421,-2.166),Vector2(-.657,-2.166)]),.18)
	for i in 9:
		var yoke=polar(roof,i+.5,9,radius-.551,-.029)
		var flag_panel=K.node(yoke)
		flag_panel.rotation=Vector3(1.371,.136,-.051)
		K.stamp(flag_panel,O,fin,.126,K.mat("dedff2",.173,.422),.04)
		for s in [-1,1]:
			K.rod(flag_panel,X*(s*1.231),Vector3(s*.491-.095,-2.001,.0),.052,gold)
		K.rod(flag_panel,X*(-.596)-Y*2.081,X*.365-Y*2.081,.04,glow)
		K.box(yoke,O,Vector3(.915,.487,.736),dark,.089)
		K.cyl(yoke,-Y*.239,.223,.201,gold,.043,18)

func arc_model() -> ArrayMesh:
	# Two separately displaced tubes. All six copies use a single mesh.
	var v=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	for strand in 2:
		for i in 49:
			var t=i/48.
			for j in 7:
				var k=v.size()
				var end=k+1 if j<6 else k-6
				var normal=Y.rotated(X,j*TAU/7.)
				v.append(X*((t-.5)*7.02)+normal*(.069-.038*strand))
				normals.append(normal)
				uv.append(Vector2(t,strand))
				if i>0:indices.append_array(PackedInt32Array([k-7,k,end,k-7,end,end-7]))
	return K.arrays(v,normals,indices,uv)

func solenoids():
	var conductor=K.mat("db7941",.253,.62)
	var porcelain=K.mat("b2d8ff",.21,.257)
	var plasma=K.light("9ecbff",2.5)
	var gap=arc_model()
	var m=material(Spark)
	K.ring(roof,-Y*.155,radius-1.11,.193,dark,false,96)
	K.ring(roof,Y*.134,radius-1.097,.094,conductor,false,96)
	for i in 6:
		# Each arch feeds opposite ends of a transverse spark gap.
		var mount=polar(roof,i,6,radius-2.441,-.817)
		var beam=K.inst(mount,gap,-Y*.294,m)
		beam.extra_cull_margin=1.073
		for s in [-1,1]:
			var p=K.node(mount,X*4.227*s)
			K.box(p,Vector3(.314*s,.693,.961),Vector3(1.302,1.742,1.369),dark,.302)
			K.box(p,Vector3(.314*s,.568,1.034),Vector3(.478,1.979,1.197),shell,.161)
			var coil=K.node(p,Y*-.263)
			coil.rotation.z=s*PI*.5
			K.cyl(coil,-Y*.43,.575,1.971,black,.081,22)
			for j in 8:
				K.ring(coil,Y*(-1.16+j*.181),.623,.087,conductor,false,26)
			K.cyl(coil,Y*.289,.707,.131,glow,.034,24)
			K.cyl(coil,Y*.416,.743,.168,porcelain,.052,26)
			K.cyl(coil,-Y*1.394,.788,.232,rail,.041,26)
			K.cyl(coil,Y*.592,.393,.286,dark,.061,20)
			K.ball(coil,Y*.721,.524,plasma,16)
			K.ring(coil,Y*.556,.412,.071,gold,false,23)
			K.curve(p,[X*1.59*s-Y*.26,X*1.662*s-Y*.26,X*1.865*s-Y*.067,X*1.865*s+Y*.221,X*1.765*s+Y*.45,X*1.423*s+Y*.548,X*.448*s+Y*.548],.127,dark,10)
	# The suspended electromagnet terminates in a tapered iron pole.
	for d in [[4.034,2.351,.727,dark],[3.673,2.406,.156,conductor],[3.333,1.951,.723,black],[2.885,1.81,.246,glow],[2.474,1.591,.617,rail],[2.129,1.122,.151,black]]:
		K.cyl(roof,Y*d[0],d[1],d[2],d[3],.056,58)
	# Return iron, a segmented pole shoe and an exposed winding face.
	K.ring(roof,Y*2.013,1.012,.059,gold,false,32)
	K.ring(roof,Y*2.074,1.323,.053,glow,false,42)
	K.cyl(roof,Y*1.989,.374,.207,rail,.041,20)
	K.ball(roof,Y*1.912,Vector3(.644,.31,.644),plasma,16)
	for i in 16:
		var pole=polar(roof,i,16,.703,2.025)
		K.box(pole,O,Vector3(.171,.173,.463),conductor,.044,2)
		K.box(pole,-Y*.081,Vector3(.081,.046,.273),glow,.017,2)
		K.cyl(pole,Z*.746,.063,.133,gold,.013,6)
	for i in 5:K.ring(roof,Y*(2.792+i*.202),2.006,.095,conductor,false,61)
	for i in 6:
		var n=polar(roof,i+.5,6)
		K.curve(n,[Vector3(0,3.235,2.),Vector3(0,3.235,3.17),Vector3(0,3.068,3.944),Vector3(0,2.136,6.116),Vector3(0,.903,radius-2.32),Vector3(0,-.013,radius-.933)],.19,dark,10)
		K.rod(n,Y*2.991+Z*3.911,Y*2.131+Z*6.047,.062,glow,10)
	# Superconducting returns run outside the chamber and line up with the
	# lower banks inside the pressure glass.
	for i in 4:
		var wall=polar(exterior,i,4,19.117,7.63)
		for s in [-1,1]:
			var p=K.node(wall,X*10.51*s)
			K.cyl(p,Y*1.561,.931,6.093,dark,.122,14)
			for j in 6:K.ring(p,Y*(.49+j*.569),.923,.147,conductor,false,16)
			K.cyl(p,Y*3.924,1.067,.312,glow,.061,18)
			K.cyl(p,Y*4.284,1.125,.43,shell,.087,18)

func exchanger():
	# Two insulated circuits run along opposite sides of the same fan.
	var rotor=drive(roof,Y*3.153,.361)
	K.cyl(roof,Y*3.894,1.215,1.214,dark,.089,28)
	Impeller.assemble(self,rotor)
	var copper=K.mat("db7442",.249,.724)
	for t in [[5.928,.218,dark],[6.265,.107,gold],[5.751,.068,rail]]:
		K.ring(roof,Y*3.16,t[0],t[1],t[2],false,88)
	var cryo=K.mat("baddea",.24,.47)
	var shape=K.lathe([Vector2(.251,.0),Vector2(.318,.157),Vector2(.589,.488),Vector2(.746,.733),Vector2(.889,1.)],18)
	for s in [-1,1]:
		var color="ff7b32" if s==1 else "48e4ff"
		var pipe=copper if s==1 else cryo
		var m=material(Vapour)
		m.set_shader_parameter("tint",K.color(color))
		var heat=K.light(color,2.13)
		var insulator=K.mat("872d22" if s==1 else "173585",.31,.39)
		for j in 12:
			var a=(j+.5)/12.*TAU
			var test=Z.rotated(Y,a)*(deck.section.y-.814)
			if (deck.climate.field(test)>0.)!=(s==1):continue
			var path=[]
			for k in 6:
				path.append(Z.rotated(Y,TAU*(j+k*.2)/12.)*(radius-.61)-Y*.351)
			K.curve(roof,path,.234,pipe,10)
			var p=polar(roof,j+.5,12,radius-.813,-.717)
			K.cyl(p,O,.961,.838,dark,.153,22)
			K.cyl(p,-Y*.177,.977,.212,insulator,.055,20)
			K.cyl(p,-Y*.339,.991,.094,heat,.027,22)
			K.cyl(p,-Y*.563,.785,.369,pipe,.063,24,.969)
			K.cyl(p,-Y*.746,.627,.107,black,.031,20)
			K.ring(p,-Y*.817,.522,.051,heat,false,24)
			var flue=K.node(p,Z*-.454-Y*.359)
			flue.rotation.x=-1.118
			K.cyl(flue,Y*.729,.454,.982,pipe,.071,16,.656)
			K.cyl(flue,Y*1.214,.671,.172,insulator,.058,20)
			K.cyl(flue,Y*1.302,.554,.123,heat,.042,20)
			K.cyl(flue,Y*1.353,.429,.083,black,.027,18)
			var exhaust=K.inst(flue,shape,Y*1.373,m)
			exhaust.scale=Vector3(1.,4.061,1.)
			exhaust.extra_cull_margin=.491
			for side in [-1,1]:
				K.box(p,Vector3(.631*side,.327,.409),Vector3(.399,1.268,.634),shell,.088,2)
				K.rod(p,X*.86*side+Y*.151,Y*1.21+X*.919*side+Z*.418,.112,rail)
		for face in deck.climate.walls:
			if deck.climate.walls[face]!=(s==1):continue
			var wing=polar(exterior,2-face,4,19.864,6.419)
			for j in [0,1,2,3]:
				var tank=K.node(wing,X*(j-1.5)*7.951)
				K.cyl(tank,O,1.612,9.331,insulator,.155,22)
				K.cyl(tank,Y*1.83,1.713,4.66,pipe,.159,22)
				K.ball(tank,Y*4.391,Vector3(3.251,2.12,3.251),rail,20)
				for k in 4:K.cyl(tank,Y*(1.154+k*1.225),1.739,.162,heat,.04,22)
				var cloud=K.inst(tank,shape,Y*5.243,m)
				cloud.scale=Vector3(2.214,6.644,2.214)
				K.ring(tank,Y*5.228,.817,.266,black,false,16)

func astrolabe():
	# Tilting nested bearings, a trapped quadrupole and drifting masses.
	var rack=K.node(roof,Y*1.829)
	swing=K.node(rack)
	swing.set_meta("dynamic",true)
	var pearl=K.mat("704fba",.208,.616,.22)
	var pulse=K.light("c6afff",1.691)
	var carbon=K.mat("30204d",.249,.746)
	K.rod(roof,Y*1.928,Y*4.327,.344,dark)
	K.ring(roof,Y*3.597,3.07,.124,rail,false,72)
	for i in 2:
		var cage=drive(swing,O,.191 if i==0 else -.363)
		var plane=K.node(cage)
		plane.rotation.x=.33 if i==0 else -.361
		var r=4.98-i*1.237
		K.ring(plane,O,r,.181,gold if i==0 else pearl,false,88)
		K.ring(plane,-Y*.248,r,.058,pulse,false,88)
		for j in 4:
			var bearing=polar(plane,j,4,r)
			K.cyl(bearing,O,.428,.552,carbon,.082,21)
			K.cyl(bearing,Y*-.251,.468,.107,gold,.021,18)
			K.ball(bearing,Y*-.318,.633,pearl if j%2 else rail,18)
			if not j%2:
				K.rod(bearing,O,-Z*(r-1.162),.083,gold)
				K.cyl(bearing,O,.567,.197,shell,.052,16)
		pack(cage)
	var core=drive(rack,O,-.253)
	var glass=E.glass_mat("b579ff",false)
	E.gem(core,O,1.59,3.713,glass,pulse,5)
	for j in 5:
		var pebble=polar(core,j+.16,5,2.533,.41*sin(j*6.11))
		K.ball(pebble,O,.467 if j%2==0 else .704,carbon,18)
		K.ring(pebble,O,.273 if j%2==0 else .397,.037,pulse,false,18)
	pack(core)
	# Inverted cargo lifts bracket the open sky. The upper decks face down
	# through the glass and retain their trolleys and floor stripes.
	for j in 4:
		var platform=polar(exterior,j,4,21.527,12.514)
		platform.rotation.z=PI
		platform.rotation.y+=PI
		K.box(platform,O,Vector3(13.371,.662,5.652),dark,.193)
		K.box(platform,Y*.218,Vector3(12.866,.343,5.448),shell,.063)
		K.box(platform,Z*2.822,Vector3(12.753,.127,.097),glow,.037)
		for s in [-1,1]:
			var wall=K.node(platform,X*4.871*s)
			K.box(wall,Y*1.949,Vector3(1.052,3.449,3.738),dark,.149)
			K.box(wall,Y*1.938+Z*1.832,Vector3(.795,3.211,.244),shell,.071)
			K.box(wall,Y*1.898+Z*1.99,Vector3(.134,2.88,.119),light,.027)
			K.rod(wall,Y*3.394,X*s*3.71-Y*3.266-Z*4.442,.163,rail)
			var pallet=K.node(platform,Vector3(s*2.599,1.192,1.397))
			K.box(pallet,O,Vector3(1.68,1.644,1.397),dark,.246)
			K.box(pallet,O,Vector3(1.763,1.327,1.462),shell,.219)
			K.box(pallet,O,Vector3(.194,1.689,1.49),gold,.084)
			for k in 4:K.box(platform,Vector3(s*(1.472+.633*k),.392,2.222),Vector3(.19,.012,.957),gold,0).rotation.y=.36
		K.box(platform,Y*2.364-Z*1.527,Vector3(9.43,4.581,.454),carbon,.217)
		K.box(platform,Y*2.245-Z*1.269,Vector3(3.762,3.821,.264),rail,.08)
		K.box(platform,Y*2.258-Z*1.218,Vector3(3.392,3.789,.299),dark,.075)
		K.label(platform,Y*2.241-Z*1.045,"L - 0"+str(j+1),.719,"d9c1ff","d9c1ff",0)

func chimes():
	# Inward-facing brass horns, with a circular row of pistons matched
	# to the tuning fork below and a sprung diaphragm at the centre.
	var profile=K.lathe([Vector2(1.287,-.852),Vector2(1.357,-.813),Vector2(1.312,-.739),Vector2(.977,-.589),Vector2(.712,-.41),Vector2(.501,-.106),Vector2(.351,.191),Vector2(.311,.611),Vector2(.308,1.041),Vector2(.213,1.041),Vector2(.21,.392),Vector2(.262,.069),Vector2(.342,-.14),Vector2(.49,-.41),Vector2(.751,-.621),Vector2(1.091,-.783),Vector2(1.287,-.852)],34)
	var copper=K.mat("eaac4b",.238,.613)
	var tuning=K.light("84ffcd",1.843)
	for i in 12:
		var mount=polar(roof,i+.5,12,radius-1.081,-.34)
		K.rod(mount,Z*.44+Y*.293,Y*.469+Z*(-.396),.195,dark,10)
		var cone=K.node(mount,Y*-.467-Z*.541)
		cone.rotation.x=.641 if i%2 else .498
		cone.scale=Vector3.ONE*(.679 if i%2 else 1.)
		K.inst(cone,profile,O,copper)
		K.ring(cone,-Y*.873,1.263,.059,tuning,false,32)
		K.cyl(cone,Y*.719,.467,.719,dark,.061,18)
		K.cyl(cone,Y*.41,.481,.127,rail,.032,20)
		K.cyl(cone,O,.331,.089,glow,.018,20)
		K.box(mount,Y*.256+Z*.878,Vector3(.738,1.217,.959),shell,.137)
		for s in [-1,1]:
			K.rod(mount,X*.40*s+Z*1.11+Y*.316,X*.40*s-Z*.509-Y*.41,.059,gold,9)
	K.cyl(roof,Y*3.671,2.61,.919,dark,.164,44)
	for d in [[2.392,3.219,.17,rail],[1.936,3.024,.112,glow],[4.418,2.91,.121,gold],[4.433,2.759,.044,tuning],[7.176,2.41,.181,dark],[7.167,2.187,.066,tuning]]:
		K.ring(roof,Y*d[1],d[0],d[2],d[3],false,68)
	swing=K.node(roof,Y*2.984)
	swing.set_meta("dynamic",true)
	K.cyl(swing,O,1.406,.253,black,.083,32,1.926)
	K.ball(swing,-Y*.071,Vector3(1.605,.512,1.605),copper,24)
	K.ring(swing,-Y*.122,1.091,.056,tuning,false,32)
	for j in 3:K.ring(swing,-Y*(.312-j*.046),.31+.146*j,.022,black,false,32)
	for j in 18:
		var vent=polar(swing,j,18,1.344,-.147)
		K.box(vent,O,Vector3(.276,.069,.214),gold,.028,2)
		K.box(vent,-Y*.027,Vector3(.143,.041,.092),dark,.018,2)
	pack(swing)
	for k in 36:
		var pipe=polar(roof,k,36,7.173,2.413)
		K.cyl(pipe,Y*.366,.291,.93,rail,.05,12)
		K.cyl(pipe,Y*-.144,.289,.136,gold,.031,12)
		var slider=K.node(pipe,Y*-.264)
		slider.set_meta("dynamic",true)
		K.cyl(slider,-Y*.541,.174,1.411,deck.back,.026,12)
		K.cyl(slider,-Y*1.21,.198,.108,glow,.019,12)
		notes.append(slider)
		if k%3==0:K.rod(pipe,Y*.72+Z*.069,Y*1.456+Z*(radius*.69-7.173),.087,gold,8)

func rupture():
	# Every missing bay has a matching piece torn out of the rim. They
	# tumble in the direction of the failed gravity well beyond the roof.
	var scorch=K.mat("452c37",.488,.15)
	var ember=K.light("ff8d44",2.087)
	var coils=K.mat("d67343",.232,.68)
	for i in BREAKS:
		var torn=polar(roof,i,36,radius-1.771-(i%3)*1.449,1.26+(i%4)*1.134)
		torn.set_meta("dynamic",true)
		var wreck=K.node(torn)
		var size=2.*tan(PI/36.)*radius
		K.box(wreck,O,Vector3(size,.737,1.206),shell,.073,2)
		K.box(wreck,-Y*.413,Vector3(size,.317,.958),dark,.041,2)
		K.box(wreck,-Y*.58,Vector3(size*.73,.112,.44),ember if i%2 else scorch,.023)
		for s in [-1,1]:
			K.box(wreck,X*s*size*.482,Vector3(.138,.91,1.245),scorch,.061,2)
			for j in 3:
				var p=Vector3(s*size*.49,-.13,(j-1)*.321)
				var end=p+Vector3(s*(.19+j*.153),.411*sin(i+j),.142*cos(i-j))
				K.rod(wreck,p,end,.053,coils if j==1 else rail,7)
		pack(wreck)
		debris.append([wreck,i,1. if i%2 else -1.])
	for i in [2,6,9,14,17,23,27,33]:
		var edge=polar(roof,i,36,radius)
		var side=1. if i+1 in BREAKS else -1.
		K.box(edge,X*.619*side,Vector3(.492,.986,1.442),scorch,.093,2)
		for j in 3:
			var start=Vector3(.76*side,-.11,(j-1)*.324)
			var path=[start]
			for k in range(1,10):
				var t=k/9.
				path.append(start+Vector3(t*side*(1.576+j*.524),-.844*sin(t*3.13)+t*cos(j*3.17+i)*.431,-t*t*(1.541+j*.239)))
			K.curve(edge,path,.082 if j==0 else .058,dark if j==0 else coils,9)
			K.ball(edge,path[-1],.159,ember if j==1 else rail,10)
	# Tilted, unfinished arcs form the collapsed petals of the telescope.
	var heliostat=drive(roof,Y*4.697,-.035)
	for i in 6:
		var leaf=polar(heliostat,i+.417,6,2.918,.223)
		leaf.rotation.x=-.431-.488*sin(i*.671)
		leaf.rotation.z=.421*sin(7.*i)
		var shroud=K.rounded(PackedVector2Array([Vector2(-1.156,.231),Vector2(.94,.201),Vector2(1.946,1.913),Vector2(1.643,3.717),Vector2(-1.366,3.717),Vector2(-1.881,2.24)]),.137)
		var mirror=K.node(leaf)
		mirror.rotation.x=PI*.5
		K.stamp(mirror,O,shroud,.137,K.mat("633358",.162,.774),.037)
		for s in [-1,1]:K.rod(mirror,X*.842*s,Vector3(1.479*s,3.534,.083),.117,gold)
		K.rod(mirror,Vector3(-1.401,3.621,.083),Vector3(1.415,3.621,.083),.081,ember)
	pack(heliostat)
	# An actual world-space disk, sufficiently far away that the full
	# projector plane stays outside even the expanded Continuum room.
	var stars=K.node(exterior,Y*28.684-Z*49.0)
	main_lens=E.black_hole(stars,O,84.6,-.24,.24)
	for s in [-1,1]:
		var observatory=K.node(stars)
		observatory.rotation=Vector3(.208*s,-.253*s,.454*s)
		for j in 3:
			var first=(j+.042)*TAU/3.
			var path=[]
			for k in 27:
				path.append(X.rotated(Z,first+k/26.*1.861)*(25.91-s*1.73))
			K.curve(observatory,path,.33,dark,12)
			var lip=[]
			for p in path:lip.append(p*.984)
			K.curve(observatory,lip,.098,ember,9)
			for end in [0,-1]:
				K.ball(observatory,path[end],1.091,shell,12)

func sanctuary(kind):
	seen_kind=kind
	var mount=drive(roof,Y*2.581,.083)
	K.cyl(roof,Y*3.587,1.391,1.68,dark,.172,32)
	K.cyl(mount,O,2.696,.702,shell,.173,42)
	K.cyl(mount,-Y*.36,2.521,.234,gold,.056,42)
	K.cyl(mount,-Y*.523,2.441,.225,dark,.072,48)
	K.ring(mount,-Y*.621,2.139,.063,glow,false,48)
	for j in 16:
		var spoke=polar(mount,j,16,2.614)
		K.box(spoke,O,Vector3(.131,.435,.242),gold,.048,2)
		if j%2==0:
			K.rod(spoke,Y*.039,Y*.889+Z*2.029,.073,gold,9)
	var marker=K.node(mount,-Y*.643)
	match kind:
		"clinic":
			for j in 2:K.box(marker,O,Vector3(.821,.174,3.026),neon,.081).rotation.y=j*PI*.5
		"archive":
			for s in [-1,1]:
				var sheet=K.node(marker,X*.614*s)
				sheet.rotation.y=s*.113
				K.box(sheet,O,Vector3(1.138,.173,2.176),neon,.081)
				for k in 3:K.box(sheet,Vector3(0,-.091,(k-1)*.483),Vector3(.693,.064,.115),dark,.032)
		_:
			for i in 6:
				var side=polar(marker,i,6,1.299)
				K.box(side,O,Vector3(1.622,.171,.253),neon,.066)
				if i%2==0:K.rod(side,X*.75,Z*-1.299,.118,neon,9)
	pack(mount)
	for j in 9:
		var anchor=polar(roof,j,9,radius-.936)
		K.rod(anchor,O,Vector3(0,2.964,-2.163),.084,rail,9)
		K.rod(anchor,X*1.074,X*-1.074,.159,dark,10,true)
		var lamp=K.node(anchor,-Y*.318)
		K.box(lamp,O,Vector3(1.922,.619,.836),shell,.158)
		K.box(lamp,-Y*.266,Vector3(1.681,.223,.741),gold,.079)
		K.box(lamp,-Y*.36,Vector3(1.557,.224,.636),light,.094)

func advance(dt:float,motion:float,flashes:bool):
	var strength=.0
	var g=deck.g
	if not deck.run.is_safe():
		for remaining in g.device_timers:
			var since=Laws.PERIODS[zone]-remaining
			if remaining>0.:
				strength=maxf(strength,smoothstep(.0,.11,since)*(1.-smoothstep(.151,1.487,since)))
	if not g.relay.is_empty():
		var r=g.relay
		strength=maxf(strength,.48*clampf(1.-r.timer/r.wind,.0,1.) if r.fired==0 else .52)
	var pulse=strength if flashes else 0.
	reaction=strength
	energy=move_toward(energy,pulse,dt*3.071)
	phase+=dt*motion
	live+=dt*motion*(1.+strength*2.967)
	glow.emission_energy_multiplier=1.166+.941*energy+.33*deck.door_t
	for effect in effects:
		effect.set_shader_parameter("phase",phase)
		effect.set_shader_parameter("reaction",energy)
		if effect.shader!=Fresnel:effect.set_shader_parameter("subdued",0. if flashes else 1.)
	for rotor in rotors:rotor[0].rotation.y=live*rotor[1]
	if seen_kind!="":return
	match zone:
		0:
			var open=.154+.351*deck.door_t+.063*sin(phase*.388)+.253*reaction*motion
			for pin in shutters:pin.rotation.y=-open
		3:
			swing.rotation.x=.27*sin(live*.47)
			swing.rotation.z=.279*cos(live*.29)
		4:
			swing.position.y=2.984-motion*(.037+reaction*.074)*sin(phase*9.169)
			for k in notes.size():
				var height=.5+.5*sin(k*.873+live*1.91)*cos(live*2.72-k*.524)
				notes[k].scale.y=.42+height*(1.082+reaction*motion*.321)
		5:
			main_lens.material_override.set_shader_parameter("phase",phase)
			for item in debris:
				var wreck=item[0]
				var i=item[1]
				wreck.rotation=Vector3(.53*sin(i+live*.167),i*.173+live*.111*item[2],.371*cos(i-live*.207))
				wreck.position.y=.36*sin(i+phase*.651)
