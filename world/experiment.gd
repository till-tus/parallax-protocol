extends Node3D
const Interlock=preload("res://world/interlock.gd")
const Rig=preload("res://world/rig.gd")
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const Studio=preload("res://world/studio.gd")
const CutGlass=preload("res://world/gemstone.gdshader")
const Dispersion=preload("res://world/dispersion.gdshader")
const Horizon=preload("res://world/horizon.gdshader")
const Frost=preload("res://world/frost.gdshader")
const Corona=preload("res://world/corona.gdshader")
const Laws=preload("res://game/physics_laws.gd")
const Liquid=preload("res://world/liquid.gdshader")
const Optics=preload("res://world/optics.gd")
const Beam=preload("res://world/lightbeam.gdshader")
const GOLD="dca455"
const DARK="283750"
const TRIM="7588a3"
const BONE="f6ece0"
const UP=Vector3.UP
const V=Vector3.ZERO
var makeup=Rig.new()
var f:Dictionary
var zone:int
var ink:String
var core:Node3D
var axis:Node3D
var base:Node3D
var power:OmniLight3D
var base_light:float
var white
var glass
var optical
var coils=[]
var debris=[]
var arcs:MultiMesh
var spikes:MultiMesh
var spike_poses:Array[Basis]=[]
var spike_heights:PackedFloat32Array
var emitters=[]
var rng=RandomNumberGenerator.new()
var clock:=0.0
var last_spark:=-1.0
var active:=1.0
var quality:=2
var corona
var lattice:ShaderMaterial
var fluid_body:ShaderMaterial
var gauges=[]
var latch=Interlock.new()
var tines=[]
var hole
var cooled_debris=[]
var freezing=[]
var flux=.0
var band
var recharge:=1.

static func glass_mat(c="6dcfff",glass_mode:bool=true) -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=Dispersion if glass_mode else CutGlass
	mat.set_shader_parameter("hue",K.color(c))
	return mat

static func fluid(accent="5793ff",amp:float=0.11) -> ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=Liquid
	m.set_shader_parameter("accent",K.color(accent))
	m.set_shader_parameter("amplitude",amp)
	return m

static func black_hole(parent:Node,p:Vector3,s:float,tilt:float=-0.26,rate:float=0.52,c="ff7b32") -> MeshInstance3D:
	var q=QuadMesh.new()
	q.size=Vector2.ONE*s
	var mat=ShaderMaterial.new()
	mat.shader=Horizon
	mat.set_shader_parameter("lean",tilt)
	mat.set_shader_parameter("spin",rate)
	mat.set_shader_parameter("glow",K.color(c))
	var n=K.inst(parent,q,p,mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin=s
	return n

static func light_ribbon(parent:Node,a:Vector3,b:Vector3,w:float,end_w:float,c,power_val:float=1.0,rainbow:bool=false,shaft:bool=false,wide:=Vector3.UP) -> MeshInstance3D:
	var l=wide*w*0.5
	var r=wide*end_w*0.5
	var verts=PackedVector3Array([a+l,a-l,b-r,b+r])
	var nrm=PackedVector3Array([UP,UP,UP,UP])
	var uv=PackedVector2Array([Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)])
	var m=ShaderMaterial.new()
	m.shader=Beam
	m.set_shader_parameter("tint",K.color(c))
	m.set_shader_parameter("power",power_val)
	m.set_shader_parameter("rainbow",rainbow)
	m.set_shader_parameter("shaft",shaft)
	var n=K.inst(parent,K.arrays(verts,nrm,PackedInt32Array([0,2,1,0,3,2]),uv),V,m)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func solid(parent:Node,pts:Array,faces:Array,mat,wire=null,thickness:=0.02) -> MeshInstance3D:
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var i=PackedInt32Array()
	var center=V
	for p in pts:center+=p
	center/=pts.size()
	var edges={}
	for face in faces:
		var a=pts[face[0]]
		var b=pts[face[1]]
		var c=pts[face[2]]
		var out=(b-a).cross(c-a).normalized()
		if out.dot(a-center)<0:out=-out
		var start=v.size()
		for j in face.size():
			var index=face[j]
			var other=face[(j+1)%face.size()]
			v.append(pts[index])
			n.append(out)
			var key=Vector2i(mini(index,other),maxi(index,other))
			if wire!=null and not edges.has(key):
				edges[key]=true
				K.rod(parent,pts[index],pts[other],thickness,wire,8)
		for j in range(1,face.size()-1):
			var cross=(pts[face[j]]-a).cross(pts[face[j+1]]-a)
			if cross.dot(out)<0:i.append_array([start,start+j,start+j+1])
			else:i.append_array([start,start+j+1,start+j])
	return K.inst(parent,K.arrays(v,n,i),V,mat)

static func gem(parent:Node,p:Vector3,w:float,h:float,mat,wire=null,sides:int=5) -> Node3D:
	var root=K.node(parent,p)
	var pts=[UP*h*0.58,-UP*h*0.46]
	var faces=[]
	for i in sides:
		var a=TAU*i/sides
		pts.append(Vector3(cos(a)*w,h*0.08,sin(a)*w))
		var j=(i+1)%sides+2
		faces.append([0,i+2,j])
		faces.append([1,j,i+2])
	solid(root,pts,faces,mat,wire,0.011*w)
	return root

func build(spec:Dictionary,z:int,level:int=2,route:Dictionary={}):
	f=spec
	zone=z
	quality=level
	position=f.base
	rng.seed=roundi(f.size*30529+17*f.index)
	ink=C.ZONES[zone].color
	if zone==2:ink="ff773b" if f.hot else "63eaff"
	base=K.node(self)
	pedestal()
	axis=K.node(self,f.p-position)
	core=K.node(axis)
	white=K.light("ffefcf",1.38)
	match z:
		0:prism(route)
		1:magnet()
		2:thermal()
		3:graviton()
		4:sonar()
		5:collapse()
	makeup.mount(self)
	latch.fit(self)
	base_light=2.06 if zone!=2 else (1.72 if f.hot else 2.45)
	power=Studio.light(self,f.p-position,ink,base_light,f.size*1.95)
	K.batch(base,2,true)
	for n in coils:n.set_meta("dynamic",true)
	K.batch(core)
	if zone in [1,2]:
		# Group the matching struts across all arms of this device. The
		# suspended core and vents keep their own animation transforms.
		core.set_meta("dynamic",true)
		K.batch(axis,2)
	for n in debris:cooled_debris.append(n.position)

func pedestal():
	var r=f.size*.539
	var y=f.top
	var metal=K.chrome(GOLD)
	var dark=K.mat("172339",.34,.41)
	var trim=K.mat("415470",.246,.58)
	var shell=K.mat(BONE,.236,.21)
	var hi=K.light(ink,1.52).duplicate()
	band=hi
	K.footprint(base,r*2.026,r*2.026,r*1.013)
	K.cyl(base,UP*y*.083,r*1.013,y*.166,dark,.034,56)
	K.cyl(base,UP*y*.37,r,y*.492,K.mat("728099",.32,.529),.039,56)
	K.ring(base,UP*y*.146,r,.017,metal,false,64)
	K.cyl(base,UP*y*.68,r*.935,y*.293,dark,.048,56)
	K.cyl(base,UP*y*.895,r*.945,y*.21,shell,.058,56)
	K.cyl(base,UP*(y+.012),r*.851,.033,K.mat("19253e",.27,.32),.012,48)
	K.ring(base,UP*(y+.031),r*.881,.036,metal,false,68)
	K.ring(base,UP*(y+.037),r*.63,.033,hi,false,64)
	K.ring(base,UP*(y+.03),r*.41,.019,K.light(ink,.78),false,64)
	K.ring(base,UP*y*.697,r*.942,y*.0385,hi,false,64)
	K.ring(base,UP*y*.615,r*.991,y*.023,metal,false,64)
	for i in 16:
		var frame=K.node(base)
		frame.rotation.y=i*PI/8
		K.box(frame,Vector3(0,y*.371,r),Vector3(.013,y*.39,.011),dark,0)
		K.box(frame,Vector3(-.092,y*.477,r-.005),Vector3(.097,.024,.021),metal,0)
		K.box(frame,Vector3(.116,y*.961,r*.942),Vector3(.147,.019,.016),trim,0)
		var rotor=K.node(base)
		rotor.rotation.y=(i+.5)*PI/8.
		for j in 3:
			var slot=K.node(rotor)
			slot.rotation.y=(j-1)*.067
			K.box(slot,Vector3(0,y+.045,r*.752),Vector3(.019,.024,r*(.112 if j==1 else .043)),hi if j==1 else metal,.007,1)
		if i%4==0:
			var mount=K.node(frame,Vector3(0,y*.493,r*.984))
			K.box(mount,V,Vector3(.806,y*.657,.228),trim,.076,3)
			K.box(mount,Vector3(0,y*.011,.105),Vector3(.653,y*.379,.059),dark,.031,3)
			var bar=K.box(mount,Vector3(0,y*.053,.145),Vector3(.509,y*.093,.027),hi,.012,2)
			bar.set_meta("dynamic",true)
			gauges.append(bar)
			for k in 6:
				K.box(mount,Vector3((k-2.5)*.084,-y*.084,.144),Vector3(.058,.027,.02),metal,0)
			for side in [-1,1]:
				K.barrel(mount,Vector3(side*.348,-.203*y,.116),.023,.019,metal,.004,9)

func prism(route:Dictionary):
	var r=f.r
	var pts=[]
	for s in [1,-1]:
		pts.append(Vector3(-r,-r*0.78,s*r*0.53))
		pts.append(Vector3(r,-r*0.78,s*r*0.53))
		pts.append(Vector3(0,r*1.04,s*r*0.53))
	glass=glass_mat("77c8ff")
	solid(core,pts,[[0,1,2],[5,4,3],[0,2,5,3],[2,1,4,5],[0,3,4,1]],glass,K.light("fff6df",2.35),0.016)
	glass.set_shader_parameter("aperture",r)
	optical=Optics.new()
	axis.add_child(optical)
	optical.build(f,route,core,quality)

func magnet():
	var r=f.r
	var steel=K.chrome("d7d2ca")
	fluid_body=fluid()
	K.ball(core,V,r*1.18,fluid_body,74)
	for i in 5:
		var dipole=K.node(axis)
		dipole.rotation.y=i*TAU/5.0
		var arm=K.node(dipole,Vector3(0,-r*0.37,r*0.92))
		K.cyl(arm,V,r*0.14,r*1.54,DARK,0.04,18)
		for j in 8:
			K.cyl(arm,UP*(j-3.5)*r*0.15,r*0.228,0.084,K.chrome("bc6540"),0.018,22)
		K.ball(arm,UP*r*0.84,r*0.41,steel)
		K.ring(arm,UP*r*0.64,r*0.15,r*0.04,band,false,18)
		emitters.append(dipole.transform*(arm.position+UP*r*0.84))
	arcs=K.instances(axis,K.cylinder_mesh(.018,1.,0,6),K.light("8eeeff",4.1),emitters.size()*6)
	spikes=K.instances(core,K.cylinder_mesh(r*.137,1.,0,14,.009),K.mat("273974",.157,.732),26)
	for i in spikes.instance_count:
		spike_poses.append(Basis.from_euler(Vector3(i*TAU*.2,i*2.399,0)))
		spike_heights.append(r*rng.randf_range(.24,.59))
	K.ring(axis,UP*r*0.48,r*0.71,r*0.021,K.light("7394ff",1.3))

func icicle(at:Vector3,w:float,h:float,number:int) -> Node3D:
	# Two lateral cleavage planes, a hexagonal shaft and a chipped cap.
	# Each piece is shaped in normalized space so the interior inclusions
	# follow it when the whole cluster revolves or drains.
	var part=K.node(core,at)
	var points=[]
	var faces=[]
	var tip=Vector3(sin(number*1.773),0.,cos(number*2.365))*.276
	var radius=[.36,1.,.817,.149]
	var rise=[-.428,-.266,.256,.517]
	for j in 4:
		for k in 6:
			var a=TAU*k/6.+number*.72
			var offset=Vector3(cos(a),0.,sin(a))*float(radius[j])
			var lift=.072*offset.x+.043*offset.z if j>1 else .018*offset.x
			points.append(offset+UP*(rise[j]+lift)+tip*(.083*j+.615 if j==3 else .076*j))
			if j==0:continue
			var p=6*j+k
			var q=6*j+(k+1)%6
			faces.append([p-6,q-6,q,p])
	faces.append([0,5,4,3,2,1])
	faces.append([18,19,20,21,22,23])
	var shard=solid(part,points,faces,lattice)
	shard.scale=Vector3(w,h,w)
	return part

func thermal():
	var r=f.r
	if not f.hot:
		lattice=ShaderMaterial.new()
		lattice.shader=Frost
		for i in 9:
			var a=i*2.399
			var p=Vector3(cos(a),0,sin(a))*r*(0.26 if i<4 else 0.63)
			var height=(1.847 if i<4 else 1.16)+cos(i*1.927)*.225
			var spike=icicle(p-Vector3.UP*r*(.053 if i<4 else .374),(.327 if i<4 else .259)*r,height*r,i)
			spike.rotation=Vector3(.326*sin(a),0,-.335*cos(a))
			spike.set_meta("dynamic",true)
			freezing.append([spike,spike.position,spike.rotation])
	else:
		corona=ShaderMaterial.new()
		corona.shader=Corona
		K.ball(core,V,r*1.34,corona,54)
		for i in 4:
			var orbit=K.node(core)
			orbit.rotation=Vector3(i*1.68,i*2.4,i*0.81)
			K.ring(orbit,V,r*(.733+i*.093),.017,K.light("ffb24c",1.24),false,52)
			K.ball(orbit,Vector3.RIGHT*r*(.733+i*.093),r*.113,K.light("ffd681",1.52))
			coils.append(orbit)
	for i in 3:
		var p=K.node(axis)
		p.rotation.y=TAU*i/3
		var cape=K.node(p,Vector3(0,-0.38*r,r*1.05))
		cape.rotation.x=0.11
		K.box(cape,V,Vector3(0.46,r*1.46,0.36),BONE,0.098)
		K.box(cape,Vector3(0,0,0.184),Vector3(0.23,r*1.22,0.048),DARK,0.042)
		K.box(cape,Vector3(0,0,0.21),Vector3(0.082,r*0.87,0.046),band,0.019)
		for s in [-1,1]:
			K.box(cape,UP*s*r*.625,Vector3(.478,r*.059,.377),K.chrome(GOLD),.021)
			K.barrel(cape,Vector3(0,s*r*.544,.206),.053,.06,K.chrome("8796ad"),.007)
			for k in 3:
				K.box(cape,Vector3(s*.23,r*(k-1)*.096,0),Vector3(.024,.043,.169),DARK,.012,1)

func graviton():
	var r=f.r
	var gold=K.chrome(GOLD)
	gem(core,V,r*0.56,r*1.12,glass_mat("a66cff",false),K.light("fedefa",1.21),4)
	for i in 4:
		var pivot=K.node(core)
		pivot.rotation=Vector3(i*0.75,i*1.35,0)
		var a=r*(0.65+i*0.174)
		K.ring(pivot,V,a,r*0.045,gold,false,64)
		K.ring(pivot,V,a-r*0.08,r*0.012,K.light(ink,1.2),false,64)
		for j in 2:
			K.ball(pivot,Vector3.RIGHT*a*(j*2-1),r*0.27,K.chrome(BONE))
		coils.append(pivot)
	for i in 17:
		var orbit=K.node(axis)
		orbit.rotation=Vector3(0.18*sin(i),i*2.399,0.24)
		var n=K.box(orbit,Vector3(r*1.27,rng.randf_range(-r,r),0),Vector3.ONE*rng.randf_range(0.13,0.38),BONE if i%2==0 else DARK,0.015,1)
		n.rotation=Vector3(i,0,i)
		debris.append(n)

func sonar():
	var r=f.r
	for s in [-1,1]:
		var anchor=K.node(core,Vector3(s*r*.48,-r*.86,0))
		anchor.set_meta("dynamic",true)
		var arm=K.node(anchor,UP*r*.86)
		tines.append([anchor,arm,s])
		K.box(arm,V,Vector3(0.24*r,r*1.94,r*0.52),K.chrome("ddd5be"),0.125)
		K.cyl(arm,UP*r*0.83,0.343*r,r*0.37,K.chrome(GOLD),0.05,30)
	K.box(core,Vector3(0,-r*0.86,0),Vector3(1.196*r,0.247*r,0.52*r),K.chrome("ddd5be"),0.116)
	for i in 10:
		var n=K.ring(axis,V,r*1.06,0.022,band,false,42)
		n.position.y=(i-4.5)*r*0.2
		coils.append(n)

func collapse():
	var r=f.r
	hole=black_hole(core,V,4.84*r)
	for i in 3:
		var orbit=K.node(axis)
		orbit.rotation=Vector3(-0.21,i*2.094,0.3)
		K.ring(orbit,V,r*(1.15+i*0.27),0.021,K.chrome(GOLD),false,64)
		for k in 6:
			var tri=K.node(orbit)
			tri.rotation.y=k*TAU/6.0
			K.box(tri,Vector3.RIGHT*r*(1.15+i*0.27),Vector3(0.22,0.24,0.43),K.chrome(TRIM),0.04,2)
			K.ball(tri,Vector3.RIGHT*r*(1.15+i*0.27)+UP*0.14,0.1,K.light("ffbd69",2.48))
		coils.append(orbit)

func zap():
	for i in emitters.size():
		var a=emitters[i]
		var end=core.position+Vector3(rng.randf_range(-0.56,0.56),rng.randf_range(-0.3,0.52),rng.randf_range(-0.5,0.5))
		for j in 6:
			var b=emitters[i].lerp(end,(j+1)/6.0)
			if j!=5:b+=Vector3(rng.randf_range(-0.18,0.18),rng.randf_range(-0.22,0.22),rng.randf_range(-0.14,0.14))
			var basis=Basis(Quaternion(UP,a.direction_to(b)))
			basis.y*=maxf(.001,a.distance_to(b))
			arcs.set_instance_transform(i*6+j,Transform3D(basis,(a+b)*.5))
			a=b

func advance(dt:float,cooldown:float,motion:float=1.,flashes:bool=true):
	var interval=dt*motion
	clock+=interval
	var t=clock+f.index*.76
	active=move_toward(active,1. if cooldown<=0 else .16,dt*4.4)
	var prior=recharge
	recharge=clampf(1.-cooldown/Laws.PERIODS[zone],0.,1.)
	latch.state(dt,t,cooldown,Laws.PERIODS[zone],active,recharge,motion,flashes)
	var pulse=latch.pulse
	var impulse=latch.release
	var down=(1.-active)*motion
	makeup.refresh(active,recharge,t,impulse,pulse,flashes)
	if prior!=recharge:
		for bar in gauges:
			bar.scale.x=maxf(.006,recharge)
			bar.position.x=(recharge-1.)*.2545
	band.emission_energy_multiplier=.139+1.35*active+.784*pulse
	band.albedo_color=Color("2d4161").lerp(latch.color,active)
	if corona:
		corona.set_shader_parameter("charge",active)
		corona.set_shader_parameter("phase",t)
	if lattice:lattice.set_shader_parameter("charge",active)
	if fluid_body:
		fluid_body.set_shader_parameter("charge",active)
		fluid_body.set_shader_parameter("phase",t)
	power.light_energy=base_light*(active*(1.0+sin(t*3)*.07)+pulse*.48)
	flux=pulse
	if zone==0:
		core.position.y=sin(t*1.62)*.086
		optical.advance(t,active)
		glass.set_shader_parameter("strength",.4+active*.6)
	else:
		core.rotation.y+=interval*(.38 if zone!=1 else .62)*(.53+.47*active+impulse*2.83)
		core.position.y=.09*sin(t*1.81)-impulse*f.r*.067
		core.scale=Vector3.ONE*(1.-.21*down-.077*impulse)
		match zone:
			1:
				if last_spark<0. or (clock-last_spark>.071 and active>.85):
					last_spark=clock
					zap()
				var visible_arcs=-1 if active>.85 else 0
				if arcs.visible_instance_count!=visible_arcs:arcs.visible_instance_count=visible_arcs
				for i in spike_poses.size():
					var pose=spike_poses[i]
					var tension=1.+sin(t*4.0+i*.78)*.41
					var origin=pose.y*(f.r*(.64-.24*down))
					pose.y*=spike_heights[i]*(tension*(1.-down*.879)+impulse*.39)
					spikes.set_instance_transform(i,Transform3D(pose,origin))
			2,3,5:
				for i in coils.size():
					var wheel=coils[i]
					wheel.rotate_y(interval*(.41+i*.19)*(.141+.859*active+impulse*3.13))
					if zone!=5:wheel.rotate_z(interval*(.4+i*.12)*(active+impulse*3.79))
					else:wheel.scale=Vector3.ONE*(1.-down*.271-impulse*.059)
				for i in debris.size():
					var n=debris[i]
					n.rotation.z+=interval*(active+impulse*4.)
					n.get_parent().rotation.y+=interval*(.14+impulse*1.046)
					n.position=cooled_debris[i]*(1.-.403*down-.251*impulse)
					n.scale=Vector3.ONE*(1.-.29*down)
				for i in freezing.size():
					var setpiece=freezing[i]
					var n=setpiece[0]
					n.scale.y=1.-.235*down-.121*impulse
					n.rotation=setpiece[2]*(1.-.617*down+impulse*1.213)
					n.position=setpiece[1]*(1.-down*.183)
					n.position.y-=f.r*(.239*down+.049*impulse)*(.5+.5*absf(sin(i*3.246)))
				if hole:
					hole.material_override.set_shader_parameter("phase",t)
					hole.material_override.set_shader_parameter("flux",.33+.67*active+.37*pulse)
			4:
				var vibration=(sin(t*53.)*impulse*.149+sin(t*8.01)*active*.009)*motion
				for setpiece in tines:
					setpiece[0].rotation.z=(vibration+.142*down)*setpiece[2]
				for i in coils.size():
					var a=(.7+.34*absf(sin(t*3-i*.8)))*(.021+.979*active)
					coils[i].scale=Vector3(a,1,a)*(1.+impulse*.573)
					coils[i].position.y=(i-4.5)*f.r*.2*(1.-down*.547)
