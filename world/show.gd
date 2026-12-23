extends Node3D
const Spectacle=preload("res://world/spectacle.gd")
var polish=Spectacle.new()
var remains=preload("res://world/dissolution.gd").new()
const K=preload("res://world/kit.gd")
const Entity=preload("res://world/entity.gd")
const Bot=preload("res://game/bot.gd")
const Orb=preload("res://game/orb.gd")
const Station=preload("res://world/station.gd")
const E=preload("res://world/experiment.gd")
const C=preload("res://game/catalog.gd")
const Well=preload("res://world/well.gd")
const Exhibit=preload("res://world/exhibit.gd")
const Blaster=preload("res://world/blaster.gd")
const Trinkets=preload("res://world/trinkets.gd")
const Wavefront=preload("res://world/wavefront.gdshader")
const ShotGlass=preload("res://world/shot_glass.gdshader")
const ROUND_KIND=["ball","pulse","ember","spark","gum","split","shard","frost","satellite","crescent"]
const SPINNING=["split","shard","satellite","crescent"]
const MISSILES=["rocket","bomb","cluster","swarm"]
var warnings:Dictionary={}
var rounds={}
var wave_material=ShaderMaterial.new()
var pearl_material=ShaderMaterial.new()

static func clear_cache():
	Entity.Conditions.clear_cache()
	K.clear_cache()

# Each payload is a single instanced draw. Keep the individual transforms
# for rings, split fins, trails and effects when bullets are reflected.
class Rounds:
	var batch:MultiMesh
	var count:=0
	func _init(parent,mesh,material):
		var group=MultiMeshInstance3D.new()
		batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=preload("res://game/combat.gd").MAX_SHOTS
		batch.visible_instance_count=0
		group.multimesh=batch
		group.material_override=material
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(group)
	func emit(t:Transform3D,r:float):
		t.basis=t.basis.scaled(Vector3.ONE*(2.514*r))
		batch.set_instance_transform(count,t)
		count+=1
	func submit():
		batch.visible_instance_count=count
		count=0
const V=Vector3.ZERO
const Y=Vector3.UP
const Z=Vector3.BACK
const PRISM=["ff704b","ffcf62","7effb1","61c6ff","ae80ff"]
var stage
var bots={}
var casting=preload("res://world/formation.gd").new()
var balls={}
var hazards={}
var lines={}
var strands={}
var drops={}
var wells={}
var effects=[]
var tracers={}
var camera
var vm
var g
var clock:=0.0
var quality:=2
var flashes:=true:
	set(value):
		flashes=value
		polish.flashes=value
		for mat in warnings.values():
			mat.set_shader_parameter("gain",1. if value else .717)
var teammate
var partner_shots:=[]
var turret:Node3D
var satellite:Node3D
var sat_version:=-1
var rng=RandomNumberGenerator.new()
var debris_mesh
var particles=[]
var pool
var alive_count=0
var max_parts=256
var camera_space:Transform3D
var slope:Vector2
var guard:Vector2

func setup(combat,cam,view,q:int=2,progress:=Callable()):
	quality=q
	g=combat
	camera=cam
	vm=view
	stage=Station.new()
	# Only present the finished, batched room. Drawing the unbatched walls
	# and all their fixtures during a progress frame can stall the driver.
	if progress.is_valid():stage.hide()
	add_child(stage)
	await stage.build(g,quality,progress)
	stage.show()
	if progress.is_valid():await progress.call("Calibrating instruments",4)
	if g.wing:
		teammate=preload("res://world/teammate.gd").new()
		add_child(teammate)
		teammate.build(g.partner())
	add_child(remains)
	remains.setup(quality)
	add_child(polish)
	polish.setup(g,quality)
	# Prepare shader variants and shared index grids before the first
	# projectile or shockwave. Each live effect owns its own parameters.
	wave_material.shader=Wavefront
	pearl_material.shader=ShotGlass
	K.sphere_mesh(20)
	if quality>0:K.sphere_mesh(38)
	K.ring_mesh(1.,.025,62)
	K.ring_mesh(.811,.019,54)
	if polish.ambient_mat:stage.climate.project(polish.ambient_mat)
	rng.seed=g.run.stage_seed(2281)
	max_parts=120 if q==0 else 300
	var mesh=PrismMesh.new()
	mesh.size=Vector3(0.52,0.89,0.244)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.232
	mat.metallic=0.171
	mat.emission_enabled=true
	mat.emission_energy_multiplier=0.26
	mat.emission=Color("acc8fc")
	pool=MultiMesh.new()
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.use_colors=true
	pool.mesh=mesh
	pool.instance_count=max_parts
	pool.visible_instance_count=0
	debris_mesh=MultiMeshInstance3D.new()
	debris_mesh.multimesh=pool
	debris_mesh.material_override=mat
	debris_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(debris_mesh)

func event(ev:Dictionary,pilot=null):
	polish.flashes=flashes
	polish.event(ev,pilot if pilot else g)
	match ev.tag:
		"pad":stage.launch(ev.p)
		"grounded":
			burst(ev.p,"6cfff1",.81,31)
			expansion(ev.p,"79e4ff",2.84,.273)
		"gate_arc":
			arc_chain(ev.a,ev.b,"ff3667",0.17,0.24)
			arc_chain(ev.a,ev.b,"ffe7a4",0.064,0.16)
			for p in [ev.a,ev.b]:burst(p,"ff867c",0.58,15)
		"ice_burst":
			burst(ev.p,"9cfcff",0.98,24)
			expansion(ev.p,"74dfff",ev.r,0.28)
		"split":
			burst(ev.p,"ffb67f",0.27,8)
			expansion(ev.p,"ff5267",0.69,0.19)
		"displace":
			for p in [ev.a,ev.b]:
				burst(p,"ffc085",0.81,19)
				expansion(p,"ff7351",1.76,0.38)
			line(ev.a,ev.b,0.059,"f47d59",0.19)
		"turret":burst(ev.p,"98ffea",.26,7)
		"shatter":burst(ev.p,"7bdeff",.836,27)
		"tracer":
			var uv=vm.muzzle_uv()*get_viewport().get_visible_rect().size
			var start=camera.project_position(uv,0.87)
			var gun=C.GUNS[ev.id]
			var r=0.012 if ev.id!="rail" else 0.036
			if ev.copy>0:start+=camera.global_basis.x*0.081
			if ev.id=="tesla":
				arc_chain(start,ev.p,gun.color,0.019,0.094)
			elif ev.id=="syrup":
				line(start,ev.p,0.019,"61f4ff",0.086)
				burst(ev.p,gun.color,0.13,3)
			else:
				line(start,ev.p,r,gun.color,0.063 if ev.id!="rail" else 0.134)
				if ev.pellet==0 and ev.copy==0:line(start,ev.p,r*0.42,"fff6b8",0.055)
		"beam":
			line(ev.a,ev.b,0.124,"ff384f",0.233)
			line(ev.a,ev.b,0.066,"ffedbd",0.14)
		"echo_shot":
			line(ev.a,ev.b,.045,"69ffe1" if g.run.zone()==4 else "ffab67",.14)
			line(ev.a,ev.b,.018,C.GUNS[ev.id].color,.18)
		"chain":
			if ev.electric:arc_chain(ev.a,ev.b,"77eaff",0.046,0.177)
			else:line(ev.a,ev.b,0.052,PRISM[ev.get("index",3)%5],0.176)
		"enemy_shot":
			if bots.has(ev.id):bots[ev.id].punching=1.0
		"pop":
			var parts=0
			if bots.has(ev.get("id",-1)):
				var actor:Entity=bots[ev.id]
				if not actor.visible:actor.position=actor.bot.pos
				parts=remains.scatter(actor,ev,camera)
			burst(ev.p,ev.color,ev.size*(.74 if parts>2 else .93),13 if ev.size>1.3 else 8)
			expansion(ev.p,ev.color,ev.size*1.58,0.31)
		"blast":
			var c="ff4352" if not ev.good else "ffbc67"
			match ev.kind:
				"freeze","cold":c="87e8ff"
				"hot":c="ff6b22"
				"pulse":c="68ffb9"
				"implosion":c="ba95ff"
			expansion(ev.p,c,ev.r,0.45 if ev.r>=5.0 else 0.28)
			burst(ev.p,c,minf(ev.r*0.6,1.93),18)
		"hit","block","splatter":
			var c="ffb459" if ev.get("critical",false) else ("a4efff" if ev.tag=="block" else "fff4c4")
			burst(ev.p,c,0.167,6 if ev.tag=="hit" else 3)
		"deflect","spawn":
			burst(ev.p,ev.get("tint","75deff"),0.405,5 if ev.has("push") else 8)
		"phase":
			if g.boss:expansion(g.boss.center(),"ff7654",5.5,0.48)
		"reaction":
			burst(ev.p,C.ZONES[ev.zone].color,0.76,25)

func arc_chain(a:Vector3,b:Vector3,c:String,r:float,life:float):
	var count=clampi(int(a.distance_to(b)*1.75),3,18)
	var last=a
	for i in count:
		var at=a.lerp(b,(i+1.0)/count)
		if i<count-1:at+=Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))*0.154
		line(last,at,r,c,life)
		last=at

func line(a:Vector3,b:Vector3,r:float,c:String,life:float):
	if a.distance_squared_to(b)<0.00001:return
	if not tracers.has(c):tracers[c]=Tracers.new(self,c)
	tracers[c].emit(a,b,r,life)

# A charged arc may emit eighteen segments at once. Keep their original
# lengths, colours and fade times without creating nodes on every shot.
class Tracers:
	var batch:MultiMesh
	var lines=[]

	func _init(root:Node,color:String):
		batch=K.instances(root,K.cylinder_mesh(1.,1.,0,6),K.light(color,1.72),16,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		batch.visible_instance_count=0

	func emit(a:Vector3,b:Vector3,r:float,life:float):
		var axes=Basis(Quaternion(Y,a.direction_to(b)))
		axes.x*=r
		axes.z*=r
		axes.y*=a.distance_to(b)
		lines.append([Transform3D(axes,(a+b)*.5),life,life])

	func advance(dt:float):
		if lines.is_empty():return
		if lines.size()>batch.instance_count:batch.instance_count=nearest_po2(lines.size())
		var write=0
		for segment in lines:
			segment[1]-=dt
			if segment[1]<=0.:continue
			var ratio=segment[1]/segment[2]
			var pose:Transform3D=segment[0]
			pose.basis.x*=ratio
			pose.basis.z*=ratio
			batch.set_instance_transform(write,pose)
			lines[write]=segment
			write+=1
		lines.resize(write)
		batch.visible_instance_count=write

func burst(p:Vector3,c,size:float,count:int):
	var start=K.color(c)
	if quality==0:count=ceili(count*0.55)
	for i in count:
		if particles.size()>=max_parts:break
		var d=Vector3(rng.randf_range(-1,1),rng.randf_range(-0.49,1.31),rng.randf_range(-1,1)).normalized()
		var v=d*rng.randf_range(0.54,1.45)*(size*4.29+1.42)
		var scale0=maxf(0.041,rng.randf_range(0.084,0.37)*size)
		var duration=rng.randf_range(0.199,0.514)+minf(0.36,size*0.193)
		var color=start if i%3==0 else (Color("fff3db") if i%3==1 else Color("678ebc"))
		particles.append([p,v,d,duration,duration,color,scale0])

func expansion(p:Vector3,c,r:float,d:float):
	var n=K.node(self,p)
	var line_glow=wave_material.duplicate()
	line_glow.set_shader_parameter("tint",K.color(c))
	line_glow.set_shader_parameter("gain",1. if flashes else .361)
	var s=K.ring(n,V,r,clampf(r*.012,.025,.064),line_glow,false,62)
	s.rotation.x=.19
	var h=K.ring(n,V,r*.811,clampf(r*.008,.019,.039),line_glow,true,54)
	h.rotation.y=atan2(camera.position.x-p.x,camera.position.z-p.z)
	var front
	if flashes and quality>0 and p.distance_squared_to(camera.position)>3.24:
		front=line_glow.duplicate()
		front.set_shader_parameter("shell",true)
		K.ball(n,V,r*1.404,front,38)
	K.unshadowed(n)
	effects.append([n,d,Vector3.ONE,d,true,line_glow,front])
	n.scale=Vector3.ONE*.083

func orient(n:Node3D,a:Vector3,b:Vector3):
	n.position=(a+b)*0.5
	if a.distance_squared_to(b)<0.00001:
		n.visible=false
		return
	n.visible=true
	n.quaternion=Quaternion(Y,a.direction_to(b))
	n.scale=Vector3(1,a.distance_to(b),1)

func clean(dict,live):
	for id in dict.keys():
		if not live.has(id):
			dict[id].queue_free()
			dict.erase(id)

func in_view(point:Vector3,radius:float) -> bool:
	var local=camera_space*point
	return local.z<radius and absf(local.x)<radius*guard.x-local.z*slope.x and absf(local.y)<radius*guard.y-local.z*slope.y

func render(dt:float,open:bool,motion:float):
	stage.flashes=flashes
	stage.update(dt*g.time_scale,open,motion)
	# Test spheres in camera space. Inflating each plane by its normal
	# length keeps the margin accurate at wide FOVs and on ultrawide screens.
	camera_space=camera.global_transform.inverse()
	var size=get_viewport().get_visible_rect().size
	slope.y=tan(deg_to_rad(camera.fov)*.5)
	slope.x=slope.y*size.x/maxf(1.,size.y)
	guard=Vector2(sqrt(1.+slope.x*slope.x),sqrt(1.+slope.y*slope.y))
	if teammate:
		var other=g.partner()
		teammate.visible=in_view(other.pos,4.2+maxf(0.,other.pos.y))
		if teammate.visible or teammate.version!=other.run.loadout_version:
			teammate.update_pose(other,dt,motion,flashes)
		for shot in partner_shots:
			var start=teammate.weapon.muzzle.global_position if teammate.visible else other.eye()
			line(start,shot.p,.016,C.GUNS[shot.id].color,.075)
		partner_shots.clear()
	if dt>.001 and not g.cleared:casting.prepare(self,g)
	var live={}
	var aiming={}
	var links={}
	for e:Bot in g.bots:
		if not bots.has(e.uid):
			bots[e.uid]=casting.take(self,e)
		live[e.uid]=1
		# Skip skeletal animation safely outside the view. Include the
		# entire silhouette, projected shadow and floor marker in the
		# allowance. Targeting beams and link lines still update below.
		var actor:Entity=bots[e.uid]
		var draw=e.boss or in_view(e.pos,4.8+3.4*e.radius+maxf(.0,e.pos.y))
		if draw:
			if not actor.visible:
				actor.visible=true
				actor.rotation.y=atan2(e.facing.x,e.facing.z)
			actor.render(dt*g.time_scale,g,motion,flashes)
		else:
			# Avoid pushing transforms down a hidden rig. Visible actors and
			# departure fragments explicitly take their current position.
			if actor.visible:actor.visible=false
			actor.punching=move_toward(actor.punching,0,dt*g.time_scale*5.45)
		if e.linked and g.boss and g.boss.ready():
			links[e.uid]=1
			if not strands.has(e.uid):
				strands[e.uid]=K.cyl(self,V,0.041,1.0,K.light("d975ff",1.82),0,8)
			var n=strands[e.uid]
			orient(n,e.center(),g.boss.center())
		if e.wind>0 and e.attack in ["beam","ram","pounce","jump"]:
			aiming[e.uid]=1
			if not lines.has(e.uid):
				lines[e.uid]=K.node(self)
				if e.attack=="jump":
					K.ring(lines[e.uid],Vector3.ZERO,3.55,0.08,K.light("ff2443",1.3))
				else:
					K.cyl(lines[e.uid],Vector3.ZERO,0.027 if e.attack=="beam" else 0.076,1,K.light("ff2443",1.26),0,8)
			var n=lines[e.uid]
			if e.attack=="jump":
				n.position=e.aim+Vector3.UP*0.14
			else:
				var a=e.center() if e.attack=="beam" else e.pos+Vector3.UP*0.17
				var d=e.locked_dir if e.attack=="beam" else e.facing
				var len=g.arena.trace(a,d,70.0 if e.attack=="beam" else (5.8 if e.kind=="hop" else 17.0))
				n.position=a+d*len*0.5
				n.quaternion=Quaternion(Vector3.UP,d)
				n.scale=Vector3(1,maxf(0.01,len),1)
	clean(strands,links)
	clean(bots,live)
	clean(lines,aiming)
	clock+=dt
	draw_allies()
	draw_orbs()
	polish.advance(dt*g.time_scale,g,motion,balls)
	remains.advance(dt*g.time_scale,camera,motion)
	draw_hazards()
	draw_drops(dt,motion)
	draw_fields(motion)
	draw_fx(dt)

func draw_allies():
	if g.run.hero==5 and g.power_left>0:
		if not turret:
			turret=K.node(self,g.turret_pos)
			var metal=K.chrome("e8af58")
			var shell=K.mat("f3eddc",.226,.32)
			var gold=K.mat("b4d553",.18,.44)
			var core=K.light("8ffff0",1.72)
			var joint=K.mat("1c2943",.39,.31)
			K.ball(turret,V,Vector3(1.3,1.02,1.3),shell)
			K.ring(turret,-Y*.247,.646,.06,metal)
			K.ring(turret,-Y*.387,.462,.035,core)
			K.barrel(turret,Z*.536,.293,.311,joint,.05,24)
			K.ring(turret,Z*.665,.27,.046,metal,true)
			K.ball(turret,Z*.691,.363,core)
			for i in 3:
				var p=K.node(turret)
				p.rotation.y=TAU*i/3+PI
				K.rod(p,Y*.048+Z*.38,Y*.45+Z*.76,.086,joint,10,true)
				K.cyl(p,Y*.468+Z*.732,.156,.52,gold,.06,14)
				K.ball(p,Y*.73+Z*.732,.225,core)
				for k in 3:K.ring(p,Y*(.37+k*.11)+Z*.732,.179,.037,metal)
			K.cyl(turret,-Y*.5,.34,.18,joint,.05,14)
			K.cyl(turret,-Y*.63,.24,.135,core,.029,14)
			K.ring(turret,Y*.617,.396,.028,core)
			K.batch(turret)
		var t=g.target(g.turret_pos,[],26.)
		if t:
			var dir=t.center()-g.turret_pos
			turret.rotation.y=lerp_angle(turret.rotation.y,atan2(dir.x,dir.z),.22)
		turret.position=g.turret_pos+Y*(.115*sin(clock*4.8)-.085*maxf(0.,(g.turret_cd-.27)*5.))
		turret.scale=Vector3.ONE*smoothstep(0,.27,minf(g.power_left,7.-g.power_left)+.012)
	elif turret:
		burst(turret.position,"94ffdb",.531,16)
		turret.queue_free()
		turret=null

func threat(n:Node3D,b):
	var key=b.kind
	if not warnings.has(key):
		var pearl=pearl_material.duplicate()
		pearl.set_shader_parameter("payload",maxi(0,ROUND_KIND.find(key)))
		pearl.set_shader_parameter("gain",1. if flashes else .717)
		warnings[key]=pearl
		rounds[key]=Rounds.new(self,K.sphere_mesh(20),pearl)
	var r=b.radius
	if key=="satellite":
		K.ring(n,V,r*1.52,r*.124,K.light("ff819e",1.24),false,19).rotation.x=.354
	elif key in ["split","shard","frost"]:
		var forks=3 if key=="split" else 2
		for j in forks:
			var pivot=K.node(n)
			pivot.rotation.z=j*TAU/forks
			K.cyl(pivot,Y*r*1.314,r*.371,r*.931,K.light("ff334d",1.14),0,6,.007)
			K.ball(pivot,Y*r*1.689,r*.271,K.light("fffacd",1.49),8)

func make_orb(b:Orb) -> Node3D:
	var n=K.node(self)
	var r=b.radius
	if not b.friendly:
		threat(n,b)
	elif b.countershot:
		K.ball(n,V,r*1.35,K.light("fff1bd",2.18),12)
		var halo=K.light("ffb357",1.56)
		for s in [-1,1]:
			var bead=K.ring(n,V,r*1.21,.113*r,halo,true,16)
			bead.rotation.x=s*.91
		n.set_meta("parallel",true)
	elif b.kind=="disc":
		var blade=K.chrome("b9a2ff")
		K.ring(n,V,r*.683,r*.143,blade,false,32)
		K.ring(n,V,r*.981,r*.061,K.light("ce8eff",1.82),false,32)
		K.ring(n,V,r*.406,r*.062,K.light("fff1fe",1.42),false,22)
		for i in 4:
			var spin_arm=K.node(n)
			spin_arm.rotation.y=i*PI/2
			K.box(spin_arm,Z*r*.647,Vector3(.61,.161,.313)*r,blade,r*.061,2).rotation.y=.827
	elif b.kind in MISSILES:
		# The motor points back down-range towards the player.
		var micro=b.kind=="swarm"
		var coat=K.mat("f3eddc",.331,.32)
		var fire=K.light("b9ff9d" if micro else "ffb35a",1.832)
		var dark=K.mat("243557",.224,.502)
		var gold=K.chrome("fcb15c")
		K.barrel(n,V,r*.797,r*2.35,coat,r*.09,14)
		K.cyl(n,Z*r*1.526,r*.78,r*.779,dark,0,14,r*.244).rotation.x=.5*PI
		K.barrel(n,Z*r*1.862,r*.317,r*.263,fire,r*.105,12)
		K.barrel(n,-Z*r*.97,r*.858,r*.592,dark,r*.074,14)
		K.barrel(n,-Z*r*1.243,r*.704,r*.271,gold,r*.045,14)
		K.barrel(n,-Z*r*1.36,r*.59,r*.182,fire,r*.034,12)
		for i in 3:
			var aft=K.node(n)
			aft.rotation.z=TAU*i/3
			K.box(aft,Vector3(0,.841,-.636)*r,Vector3(.216,.609,1.31)*r,gold,r*.067,1).rotation.x=.431
		K.ball(n,-Z*r*1.82,Vector3(.834,.834,2.13)*r,fire,12)
		K.ball(n,-Z*r*2.39,Vector3(.467,.467,1.672)*r,K.light("fff4df",2.4),10)
	else:
		K.ball(n,V,r*1.93,K.light("59f6ff",1.28),12)
		K.ring(n,V,r*1.07,r*0.119,K.light("76f9ff",1.47),true,14)
		K.ball(n,Z*r*0.739,r*0.97,K.light("fffbcf",2.69),10)
	K.unshadowed(n)
	n.set_meta("good",b.friendly)
	return n

func draw_orbs():
	var live={}
	var eye:Vector3=camera.position
	var backward:Vector3=camera.global_basis.z
	var invulnerable=g.invuln>0.
	var limit=.092 if flashes else .081
	for b:Orb in g.orbs:
		live[b.uid]=true
		var n:Node3D=balls.get(b.uid)
		if n and n.get_meta("good")!=b.friendly:
			n.queue_free()
			n=null
		if not n:
			n=make_orb(b)
			balls[b.uid]=n
		if not b.friendly:
			# One transform drives the threat, its fins and its trail. Keep
			# invisible rounds at the simulated point for later reflections.
			var to_eye=eye-b.pos
			var depth=backward.dot(to_eye)
			n.visible=depth>.064 and (not invulnerable or to_eye.length_squared()>=.09)
			if not n.visible:
				n.position=b.pos
				continue
			var turn=Quaternion(Z,to_eye.normalized())
			if b.kind in SPINNING:turn*=Quaternion(Z,b.age*5.2)
			var radius=clampf(limit*depth/maxf(.001,b.radius),.003,1.)
			var frame=Transform3D(Basis(turn).scaled(Vector3.ONE*radius),b.pos)
			n.transform=frame
			rounds[b.kind].emit(frame,b.radius)
			continue
		n.position=b.pos
		if n.has_meta("parallel"):
			# The rings go out once this shot has deflected a projectile.
			n.get_child(1).visible=b.countershot
			n.get_child(2).visible=b.countershot
			if eye.distance_squared_to(b.pos)>.0001:
				n.quaternion=Quaternion(Z,b.pos.direction_to(eye))*Quaternion(Z,b.age*12.)
		elif b.kind=="disc":
			n.rotation=Vector3(0.12,b.age*12,0.26)
		elif b.kind in MISSILES:
			if b.vel.length()>0.001:n.quaternion=Quaternion(Z,b.vel.normalized())
		elif eye.distance_squared_to(b.pos)>0.001:
			var orientation=Quaternion(Z,b.pos.direction_to(eye))
			if b.kind in SPINNING:orientation*=Quaternion(Z,b.age*5.2)
			n.quaternion=orientation
		# Friendly projectiles are simulated from the eye for correct aim.
		# Put their first visible moment on the barrel and converge with
		# the simulation over the first few metres. Also limit angular
		# size on return, when a disc can fly through the camera again.
		if b.age<.146 and b.kind in ["bomb","disc","rocket","swarm"] and not b.returning:
			if not n.has_meta("launch"):
				var uv=vm.muzzle_uv() if vm else Vector2(.64,.608)
				var departure=camera.project_position(uv*get_viewport().get_visible_rect().size,.856)
				n.set_meta("launch",departure-camera.position)
			n.position+=n.get_meta("launch")*(1.-smoothstep(.0,.146,b.age))
		var view_depth=backward.dot(eye-n.position)
		var radius_limit=.053 if b.kind=="disc" else .032
		n.visible=view_depth>.067
		n.scale=Vector3.ONE*clampf(radius_limit*maxf(0.,view_depth)/maxf(.001,b.radius),.003,1.)
	for batch in rounds.values():batch.submit()
	clean(balls,live)

func hazard_node(h) -> Node3D:
	var n=K.node(self)
	var red=K.light("ff3548",1.58)
	var bright=K.light("ffcd77",1.55)
	if h.kind in ["crush","horizon"]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://world/guardian_field.gdshader")
		mat.set_shader_parameter("gap",h.get("gap",0.))
		mat.set_shader_parameter("gravity",h.source=="atlas")
		var wall=CylinderMesh.new()
		wall.top_radius=1.
		wall.bottom_radius=1.
		wall.height=11.6
		wall.radial_segments=96
		wall.rings=0
		wall.cap_top=false
		wall.cap_bottom=false
		K.inst(n,wall,Y*5.8,mat).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if h.kind=="crush":
			K.cyl(n,Y*.065,1.,.026,K.flat(Color("c259ff33" if h.source=="atlas" else "ff373533")))
			K.ring(n,Y*.1,1.,.022,bright,false,64)
		return n
	if h.kind in ["laser","dipole"]:
		if h.has("pull"):bright=K.light("70dbff",1.55)
		K.rod(n,h.a,h.b,0.023,red,8)
		K.rod(n,h.a-Y*0.63,h.b-Y*0.63,0.034,K.light("ff775d",1.21),8)
		for p in [h.a,h.b]:
			K.cyl(n,p,0.052,1.42,red,0,10)
			K.ball(n,p,0.333,K.light("ff879a",1.48),14)
			K.ring(n,p-Y*0.62,0.51,0.033,red,false,24)
		for i in 2:
			K.cyl(n,V,0.069,1.0,bright,0,10)
		return n
	var col="ed689b" if h.kind=="tide" else "ff314a"
	K.ring(n,V,1.0,0.019,K.light(col,1.86),false,62)
	if h.kind in ["ring","return"]:
		K.ring(n,Y*0.022,0.985,0.013,K.light("ffb64a",1.45),false,60)
		if h.kind=="return":
			for i in 12:
				var p=K.node(n)
				p.rotation.y=TAU*i/12.0
				for s in [-1,1]:
					K.box(p,Vector3(s*0.029,0.006,0.916),Vector3(0.013,0.013,0.082),bright,0).rotation.y=-0.74*s
	else:
		var frost=h.kind=="frost"
		K.cyl(n,V,0.99,0.017,K.flat(Color("63d9ff55" if frost else "ff365035")),0,32)
		K.ring(n,V,0.65,0.015,K.light("e3fffc" if frost else "ff7856",1.17),false,40)
		var tick=Node3D.new()
		K.box(tick,Z*0.926,Vector3(0.061,0.022,0.19),K.light("ff9f87",1.11),0)
		if frost:
			var ice=K.light("84f4ff",1.13)
			K.rod(tick,V,Z*0.86,0.012,ice,6)
			for s in [-1,1]:K.rod(tick,Z*0.44,Vector3(s*0.192,0,0.638),0.012,ice,6)
			E.gem(tick,Z*0.88,0.064,0.48,E.glass_mat("a2edff",false),ice,4)
		K.radial(n,tick,6)
	return n

func draw_hazards():
	var live={}
	var next_wall=g.Guardians.next_wall(g) if g.boss and g.boss.kind=="umbra" else -1
	for h in g.hazards:
		live[h.id]=true
		if not hazards.has(h.id):hazards[h.id]=hazard_node(h)
		var n=hazards[h.id]
		if h.kind in ["crush","horizon"]:
			n.position=h.p
			n.scale=Vector3(h.r,1.,h.r)
			var mat=n.get_child(0).material_override
			var gain=1. if flashes else .8
			if h.kind=="horizon":
				n.rotation.y=h.angle
				gain*=1.-smoothstep(.59,.83,h.time)
				if h.id!=next_wall:gain*=.24
			else:
				var remaining=clampf(h.time/h.duration,0.,1.)
				mat.set_shader_parameter("remaining",remaining)
				n.get_child(2).scale=Vector3.ONE*maxf(.015,remaining)
			mat.set_shader_parameter("gain",gain)
		elif h.kind in ["laser","dipole"]:
			var time=clampf(1.0-h.time/h.duration,0.001,1.0)
			var mid=h.a.lerp(h.b,0.5)
			orient(n.get_child(-1),h.a,h.a.lerp(mid,time))
			orient(n.get_child(-2),h.b,h.b.lerp(mid,time))
			n.get_child(0).visible=not flashes or h.time>0.452 or sin(clock*27)>-0.64
		elif h.kind in ["ring","return"]:
			n.position=h.p+Y*0.133
			n.scale=Vector3(h.r,3.55,h.r)
			if h.kind=="return":
				n.rotation.y=clock*0.31
				for j in range(2,n.get_child_count()):
					var symbol=n.get_child(j)
					symbol.scale.z=1.0 if h.speed<0 else -1.0
					symbol.rotation.y=TAU*j/12.0
					symbol.position=Vector3.ZERO if h.speed>0 else Z.rotated(Y,symbol.rotation.y)*1.99
		else:
			n.position=h.p+Y*0.052
			n.scale=Vector3(h.r,3.55,h.r)
			n.rotation.y=clock*2.5
			n.get_child(2).scale=Vector3.ONE*(0.02+1.43*maxf(0.0,h.time)/h.duration)
			if h.kind=="frost":
				n.rotation.y=clock*0.29 if h.time>0.0 else 0.0
				n.scale.y=0.1+2.9*smoothstep(-2.35,-1.84,h.time)*smoothstep(0.0,0.17,-h.time)
				if h.used:
					n.get_child(0).material_override=K.light("65d9ff",1.34)
					n.get_child(2).visible=false
	clean(hazards,live)

func draw_drops(dt:float,motion:float):
	var live={}
	var nearby=g.nearby_drop() if not g.drops.is_empty() else null
	for d in g.drops:
		live[d.uid]=1
		if not drops.has(d.uid):
			var n=Exhibit.new()
			add_child(n)
			n.setup(d)
			drops[d.uid]=n
		drops[d.uid].tick(dt,d==nearby,camera.position,motion,g.actionable(d))
	clean(drops,live)

func draw_fields(motion:float):
	var live={}
	for f in g.fields:
		live[f.id]=1
		if not wells.has(f.id):
			var n=Well.new()
			add_child(n)
			n.setup(f,stage)
			wells[f.id]=n
		wells[f.id].tick(f,stage.animation_clock,motion,flashes)
	clean(wells,live)

func draw_fx(dt:float):
	for group:Tracers in tracers.values():group.advance(dt)
	for i in range(effects.size()-1,-1,-1):
		var f=effects[i]
		f[1]-=dt
		if f[1]<=0:
			f[0].queue_free()
			effects.remove_at(i)
		else:
			var frac=f[1]/f[3]
			if f[4]:
				f[0].scale=Vector3.ONE*maxf(.013,1.-pow(frac,3))
				f[5].set_shader_parameter("age",1.-frac)
				f[5].set_shader_parameter("gain",1. if flashes else .361)
				if f[6]:
					f[6].set_shader_parameter("age",1.-frac)
					f[6].set_shader_parameter("gain",1. if flashes else .0)
	for i in range(particles.size()-1,-1,-1):
		var p=particles[i]
		p[3]-=dt
		if p[3]<=0:
			particles.remove_at(i)
			continue
		p[1].y-=dt*12.98
		p[0]+=p[1]*dt
		if p[0].y<0.064 and p[1].y<0:
			p[0].y=0.064
			p[1].y*=-0.42
	# Limit the apparent size of debris. A burst emitted from the player's
	# suit used to send a solid triangular shard across the entire sight.
	var view=camera.global_transform
	var write=0
	for p in particles:
		var depth=view.basis.z.dot(view.origin-p[0])
		if depth<=.19:continue
		var edge=depth*(.036 if flashes else .023)
		var s=minf(p[6]*clampf(p[3]*4.1,0,1),edge)*smoothstep(.19,.89,depth)
		if s<.0005:continue
		var basis=Basis(p[2],p[3]*7.6).scaled(Vector3(s,s*1.46,s))
		pool.set_instance_transform(write,Transform3D(basis,p[0]))
		pool.set_instance_color(write,p[5])
		write+=1
	pool.visible_instance_count=write
