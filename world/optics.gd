extends Node3D
# Optical bench. Every train is mounted on the two wall sockets chosen from
# the room's real geometry. The entrance, internal ray, exit and gimbals use
# the same pair of contact points on the moving faces of the glass.
const K=preload("res://world/kit.gd")
const Studio=preload("res://world/studio.gd")
const Volume=preload("res://world/optic_volume.gdshader")
const Lens=preload("res://world/optic_lens.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const GOLD="e6b360"
const DARK="243352"
const WHITE="f1e7d5"
const R_IN=.181
const R_OUT=.918
const OFFSETS=[-4.47,4.47,-9.41,9.41,-11.83,11.83]
const WALLS=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
var core
var r:float
var turn:float
var ports:Array=[]
var impacts:Array=[]
var rays:Array=[]
var surfaces:Array=[]
var glow:Array=[]
var endpoints=[]
var points=[]
var facet_points=[]
var quality=2

static func route(arena)->Array:
	# Two independent ports per prism. Keep oversize optics off the door
	# fascias, away from adjacent apertures and clear of gallery windows.
	var chosen=[]
	var used=[]
	var h=8.23 if arena.layout in [0,4,8] else (7.4 if arena.layout%2==0 else 8.82)
	for f in arena.fixtures:
		var options=[]
		for side in WALLS:
			var tangent=side.cross(Y)
			for offset in OFFSETS:
				var pos=side*arena.edge+tangent*(offset*arena.edge/17.)
				if used.any(func(other):return other.distance_squared_to(pos)<6.13):continue
				pos.y=h-1.42
				var heading=(pos-f.p).normalized()
				var alignment=heading.dot(side)
				if alignment<.576:continue
				var cost=0.
				var path=pos-side*.63
				for b in arena.blocks:
					if b.end.y<1.6:continue
					if b.grow(.62).intersects_segment(f.p,path)!=null:cost+=700.
					if b.grow(1.09).intersects_segment(f.p,path)!=null:cost+=45.
				for other in arena.fixtures:
					if other.index==f.index:continue
					var near=Geometry3D.get_closest_point_to_segment(other.p,f.p,path)
					if near.distance_squared_to(other.p)<pow(other.r*1.21+.53,2.):cost+=100.
				cost+=absf(offset)*.142+(1.-alignment)*3.9
				cost+=.051*absf(f.p.distance_to(pos)-arena.edge)
				# Prefer a broad front facet on the central display prism.
				if absf(side.z)>.1:cost+=1.87 if arena.fixtures.size()==1 else .27
				if pos.z>.0 and arena.fixtures.size()==1:cost+=1.28
				options.append({"p":pos,"out":side,"heading":heading,"cost":cost})
		var best=INF
		var solution={}
		for a in options:
			for b in options:
				if a.p==b.p:continue
				var separation=a.heading.dot(b.heading)
				var cost=a.cost+b.cost+(separation+1.)*6.28
				if separation>-.09:cost+=400.
				if b.out.dot(a.out)>-.1:cost+=1.88
				if b.out.x<0 or a.out.x>0:cost+=.74
				if cost>=best:continue
				best=cost
				var d=b.heading-a.heading
				solution={"ports":[a,b],"yaw":atan2(-d.z,d.x),"cost":cost}
		if solution.is_empty():
			push_error("No clear wall apertures. Check experimental chamber geometry.")
			continue
		for p in solution.ports:
			used.append(Vector3(p.p.x,0,p.p.z))
		chosen.append(solution)
	return chosen

static func frame(z:Vector3)->Basis:
	var x=Y.cross(z).normalized()
	return Basis(x,z.cross(x).normalized(),z)

func add_plane(parent,where:Vector3,radius:float,spectrum:bool,spill:bool):
	var q=QuadMesh.new()
	q.size=Vector2.ONE*radius*2.
	var mat=ShaderMaterial.new()
	mat.shader=Lens
	mat.set_shader_parameter("spectral",spectrum)
	mat.set_shader_parameter("spill",spill)
	var n=K.inst(parent,q,where,mat)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surfaces.append(mat)

func port(index:int,spec:Dictionary,centre:Vector3):
	var out=index==1
	var rad=R_OUT if out else .611
	var arm=K.node(self,spec.p-centre)
	arm.basis=frame(-spec.out)
	var brass=K.chrome(GOLD)
	var white=K.mat(WHITE,.269,.192)
	var bezel=K.mat(DARK,.289,.48)
	var silver=K.chrome("a6b0bd")
	add_plane(arm,Z*.056,rad*2.88,out,true)
	K.barrel(arm,Z*.069,rad*1.235,.262,bezel,.065,42)
	K.barrel(arm,Z*.209,rad*1.156,.146,white,.049,42)
	K.ring(arm,Z*.26,rad*1.119,.022,brass,true,52)
	K.barrel(arm,Z*.303,rad*.942,.26,bezel,.083,42)
	for j in 12:
		var pin=K.node(arm,Z*.28)
		pin.rotation.z=j*TAU/12
		K.barrel(pin,Y*rad*1.042,.031,.061,brass if j%3==0 else silver,.007,10)
	for side in [-1,1]:
		var yoke=K.node(arm,X*side*rad*1.109)
		K.box(yoke,Z*.364,Vector3(.167,.428,.578),bezel,.057,3)
		K.box(yoke,Z*.46,Vector3(.191,.25,.486),white,.073,3)
		K.rod(yoke,Z*.581-X*side*.17,Z*.581+X*side*.116,.113,brass,24)
	var gimbal=K.node(self,arm.position+arm.basis.z*.637)
	K.ball(gimbal,O,Vector3(1.898,1.898,.731)*rad,bezel,36)
	K.barrel(gimbal,Z*.102,rad*1.01,.473,bezel,.074,50)
	K.barrel(gimbal,Z*.33,rad*1.052,.107,brass,.028,56)
	K.barrel(gimbal,Z*.393,rad*.999,.032,"121936",.01,52)
	K.ring(gimbal,Z*.413,rad,.024,white,true,64)
	K.ring(gimbal,Z*.419,rad*.968,.009,K.light("fff2c9",1.77),true,64)
	if not out:
		for j in 2:K.ring(gimbal,Z*.414,.242+.12*j,.021,brass,true,44)
		K.ring(gimbal,Z*.423,.19,.015,K.light("ffd390",1.56),true,44)
	for j in 16:
		var tick=K.node(gimbal,Z*.422)
		tick.rotation.z=j*TAU/16.
		K.box(tick,Y*rad*.896,Vector3(.024 if j%4 else .051,.052,.016),K.light("efe2bf",1.38),.007,2)
	add_plane(gimbal,Z*.427,rad*.982 if out else .186,out,false)
	if quality>0:
		if out:
			for j in 3:
				var light=Studio.light(gimbal,Z*.729+Y*(j-1)*.774,["735aff","45ffcd","ff9545"][j],.943,2.673)
				glow.append([light,.943])
		else:glow.append([Studio.light(gimbal,Z*.668,"ffd19b",1.672,2.881),1.672])
	ports.append(gimbal)
	K.batch(arm)
	K.batch(gimbal)

func volume(spectral:bool,a:Vector2,b:Vector2,amount:float):
	var mat=ShaderMaterial.new()
	mat.shader=Volume
	mat.render_priority=1
	mat.set_shader_parameter("spectral",spectral)
	mat.set_shader_parameter("source_radius",a)
	mat.set_shader_parameter("target_radius",b)
	mat.set_shader_parameter("power",amount)
	var mesh=BoxMesh.new()
	mesh.size=Vector3.ONE
	var proxy=K.inst(self,mesh,O,mat)
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	proxy.ignore_occlusion_culling=true
	proxy.set_meta("span",Vector3(maxf(a.x,b.x),maxf(a.y,b.y),0.)*3.614)
	rays.append(proxy)
	surfaces.append(mat)

func build(spec:Dictionary,plan:Dictionary,crystal:Node3D,level:int):
	core=crystal
	r=spec.r
	turn=plan.yaw-.062
	quality=level
	for i in 2:
		var y=-.034 if i==0 else -.121
		# Horizontal section of the real triangle between -0.78r and 1.04r.
		facet_points.append(Vector3((i*2-1)*(1.04-y)/1.82,y,.04)*r)
		port(i,plan.ports[i],spec.p)
		var pin=K.node(self)
		impacts.append(pin)
		K.ball(pin,O,.117,K.light("fff3d4",3.473))
		if quality>0:
			glow.append([Studio.light(pin,O,"ffd79e" if not i else "c3afff",1.534,3.988),1.534])
	volume(false,Vector2(R_IN,R_IN),Vector2(.082,.083),.895)
	volume(false,Vector2(.081,.081),Vector2(.092,.083),.928)
	volume(true,Vector2(.089,.114),Vector2(.486,R_OUT*.957),1.098)
	advance(0.,1.)

func place_ray(id:int,a:Vector3,b:Vector3):
	var body=rays[id]
	var size=body.get_meta("span")
	size.z=a.distance_to(b)
	body.position=(a+b)*.5
	body.basis=frame((b-a).normalized())*Basis.from_scale(size)

func advance(t:float,energy:float):
	core.rotation.y=turn+sin(t*.561)*.061
	points.clear()
	endpoints.clear()
	for i in 2:
		var at=core.transform*facet_points[i]
		var socket=ports[i]
		var sight=(at-socket.position).normalized()
		socket.basis=frame(sight)
		endpoints.append(socket.position+sight*.424)
		impacts[i].position=at
		impacts[i].scale=Vector3.ONE*(.843+energy*.157)
		points.append(at)
	place_ray(0,endpoints[0],points[0])
	place_ray(1,points[0],points[1])
	place_ray(2,points[1],endpoints[1])
	for mat in surfaces:
		mat.set_shader_parameter("flux",energy)
		if mat.shader==Volume:mat.set_shader_parameter("phase",t)
	for pair in glow:pair[0].light_energy=pair[1]*energy
