extends Node3D
# A pooled set of shader-driven effects. Neither the simulation nor its RNG
# is consulted for cosmetic variation. The local clock stops during menus.
const Dissolution=preload("res://world/dissolution.gd")
const Flares=preload("res://world/afterglow.gdshader")
const Dust=preload("res://world/motes.gdshader")
const Wake=preload("res://world/wake.gdshader")
const FlightPath=preload("res://world/flight_path.gdshader")
const K=preload("res://world/kit.gd")
const Orb=preload("res://game/orb.gd")
const Bot=preload("res://game/bot.gd")
const C=preload("res://game/catalog.gd")
const IMPACT=1
const APPEAR=2
const ANNULUS=3
const PLUME=4
const RISER=5
const DEPART=6
const Y=Vector3.UP
const V=Vector3.ZERO
const WHITE="ffeebd"
const MINT="68fff1"
var ambient_mat
var pools={}
var active=[]
var idle=[]
var wake:MultiMesh
var tray
var rng=RandomNumberGenerator.new()
var clock:=0.
var quality=2
var particles=0
var light_pool=[]
var tails:Dictionary[int,Trail3D]={}
var spare_tails:Array[Trail3D]=[]
var ribbon=ShaderMaterial.new()
var trail_limit:=0
var flashes=true:
	set(value):
		if flashes==value:return
		flashes=value
		ribbon.set_shader_parameter("gain",1. if value else .42)
		if not flashes:
			for spec in light_pool:
				spec[1]=0.
				spec[0].visible=false
			for elem in active:
				var material=elem[0].material_override
				var previous=material.get_shader_parameter("intensity")
				material.set_shader_parameter("intensity",minf(.225,previous))
var vigor=1.
var stage
var dust_clock=.0
var latest_dust=-1.
var latest_hit=-1.
var latest_fire=-1.

func mesh_set(amount:int,mode:int,edge:float=17.) -> MultiMesh:
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.use_colors=mode==2
	mesh.mesh=QuadMesh.new()
	mesh.instance_count=amount
	mesh.custom_aabb=AABB(Vector3(-edge-2,-6,-edge-2),Vector3(edge*2+4,26,edge*2+4))
	if mode!=2:
		for i in amount:
			var p=V if mode==1 else Vector3(rng.randf_range(-edge,edge),rng.randf_range(0.0,10.0),rng.randf_range(-edge,edge))
			mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
			mesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	else:mesh.visible_instance_count=0
	return mesh

func node(mat:ShaderMaterial,mesh:MultiMesh):
	var n=MultiMeshInstance3D.new()
	n.multimesh=mesh
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func setup(g,quality_level:int):
	quality=quality_level
	# Save the path history for shots that actually change course. Even at
	# the projectile cap, the remaining streaks still cost one draw.
	trail_limit=[0,5,10][quality]
	ribbon.shader=FlightPath
	ribbon.set_shader_parameter("gain",1. if flashes else .42)
	stage=g.run.zone()
	rng.seed=g.run.stage_seed(228195)
	if quality>0:
		ambient_mat=ShaderMaterial.new()
		ambient_mat.shader=Dust
		ambient_mat.set_shader_parameter("tint",Color(C.ZONES[stage].color))
		ambient_mat.set_shader_parameter("sector",stage)
		var count=660 if quality>1 else 314
		if stage==2:count+=260
		node(ambient_mat,mesh_set(roundi(count*pow(g.arena.edge/17.,1.5)),0,g.arena.edge))
	var wake_mat=ShaderMaterial.new()
	wake_mat.shader=Wake
	wake=mesh_set(1100,2,g.arena.edge)
	tray=node(wake_mat,wake)
	for n in [8,18,42,76]:pools[n]=mesh_set(n,1,7.)
	var flare=ShaderMaterial.new()
	flare.shader=Flares
	var first=node(flare,pools[8])
	first.visible=false
	idle.append(first)
	if quality>0:
		for i in 6:
			var l=OmniLight3D.new()
			add_child(l)
			l.light_volumetric_fog_energy=.13
			l.omni_attenuation=1.25
			l.visible=false
			light_pool.append([l,0.,0.,0.])

func spark(p:Vector3,c,size:float,duration:float,pattern:int=0,amount:int=18,gain:float=1.):
	if active.size()>[9,22,44][quality]:return
	if not flashes and pattern==PLUME:return
	if quality==0:
		if pattern==PLUME:return
		amount=8
	elif quality==1 and amount>18:amount=18
	var n
	if not idle.is_empty():
		n=idle.pop_back()
		n.multimesh=pools[amount]
		n.visible=true
	else:
		var sh=ShaderMaterial.new()
		sh.shader=Flares
		n=node(sh,pools[amount])
	n.position=p
	var mat=n.material_override
	mat.set_shader_parameter("time",0.0)
	mat.set_shader_parameter("duration",duration)
	mat.set_shader_parameter("span",maxf(.17,size))
	mat.set_shader_parameter("tint",K.color(c))
	mat.set_shader_parameter("clock",rng.randf_range(0.,TAU))
	mat.set_shader_parameter("event_id",pattern)
	mat.set_shader_parameter("intensity",gain*vigor*(.93 if flashes else .34))
	active.append([n,0.,duration])

func spill(p:Vector3,c,radius:float,energy:float,duration:float):
	if not flashes or quality==0:return
	var spot=light_pool[0]
	for spec in light_pool:
		if spec[1]<=0.0:
			spot=spec
			break
		if spec[1]*spec[2]<spot[1]*spot[2]:spot=spec
	var n=spot[0]
	n.visible=true
	n.position=p
	n.light_color=K.color(c)
	n.omni_range=radius
	n.light_energy=energy
	n.light_specular=.46
	spot[1]=duration
	spot[2]=energy
	spot[3]=duration

func event(e,g):
	match e.tag:
		"hit","block","splatter":
			if clock-latest_hit<.019 and not e.get("critical",false):return
			latest_hit=clock
			var c=WHITE if e.tag=="hit" else "96eaff"
			if e.get("kind","") in ["arc","gravity","ice","light"]:c="7cdbff"
			if e.get("kind","") in ["burn","fire"]:c="ff792f"
			var heavy=e.get("critical",false)
			var p=e.p.lerp(g.eye(),.008)
			spark(p,c,1.27 if heavy else .66,.239,IMPACT,18 if heavy else 8)
			if heavy:spill(p,"ffad51",2.4,1.26,.105)
		"pop":
			var family=Dissolution.family_of(e)
			var hue="96f4ff" if family==Dissolution.Phase.FROST else e.color
			var large=e.size>1.3
			spark(e.p,hue,e.size*2.47,.628 if large else .513,DEPART+family,76 if large else 42,.847)
			spark(e.p,hue,1.217*e.size,.321,PLUME,8,.527)
			spill(e.p,hue,4.13*e.size,1.76,.217)
			if e.size>1.3:
				spark(e.p,"ffd358",3.17*e.size,.853,ANNULUS,42,.618)
				spark(e.p+Y*e.size,"fff2da",2.11*e.size,.684,0,18,.61)
		"blast":
			var c=WHITE if e.good else "ff3948"
			match e.kind:
				"freeze","cold":c="86efff"
				"bomb","hot","rocket","cluster":c="ff8d35"
				"implosion":c="b97dff"
				"pulse":c=MINT
			spark(e.p,c,minf(e.r*.78,6.1),.47,ANNULUS,18 if e.r<3 else 42)
			var local=e.p.distance_squared_to(g.eye())<4.
			if not local:spark(e.p,c,minf(e.r*.43,3.8),.418,PLUME,8)
			spill(e.p,c,minf(11.,e.r*1.77),1.03 if local else 2.6,.234)
		"spawn":
			spark(e.p,C.ZONES[stage].color,.87,.269,3,8)
		"phase":
			if g.boss:
				spark(g.boss.center(),C.FOES[g.boss.kind].color,5.2,.89,APPEAR,76)
				spark(g.boss.center(),"ff8556",4.12,.62,ANNULUS,42)
		"boss":
			if g.boss:
				spark(g.boss.center(),C.FOES[g.boss.kind].color,8.48,1.25,APPEAR,76)
				spark(g.boss.pos+Y*.1,C.FOES[g.boss.kind].color,4.5,1.46,RISER,76)
		"wave":
			for b in g.bots:
				if b.spawn>0:spark(b.center(),C.FOES[b.kind].color,1.86*b.radius,b.spawn,APPEAR,18)
		"reaction","shatter","ice_burst","gate_arc":
			var c=C.ZONES[e.get("zone",stage)].color
			var p=e.a.lerp(e.b,.5) if e.tag=="gate_arc" else e.p
			if e.tag=="reaction" and e.zone==2:c="ff884c" if e.hot else "86efff"
			if e.tag in ["shatter","ice_burst"]:c="adf6ff"
			spark(p,c,3.0,.571,0,42)
			spill(p,c,6.5,1.97,.344)
		"deflect","guard":
			var p=e.get("p",g.body()+g.dir*.94)
			var tint=e.get("tint","51e9fa")
			# A volley can turn around all at once, close to the camera.
			# Thin glints show its direction without a white flash across aim.
			if e.has("counter"):spark(p,tint,.81,.21,ANNULUS,8,.61)
			elif e.has("push"):spark(p,tint,.54,.22,IMPACT,8,.45)
			elif e.has("frost"):spark(p,tint,.76,.26,APPEAR,8,.46)
			elif e.tag=="guard":spark(p,tint,.69,.267,0,18)
			else:spark(p,tint,.72,.224,IMPACT,8,.46)
		"power","revive":
			spark(g.pos+Y*.24,C.HEROES[g.run.hero].color,3.78,.63,RISER,42)
		"dash","pad","land":
			if not g.grounded and e.tag=="dash":return
			spark(g.pos+Y*.16,"7ce7ff",1.17,.27,ANNULUS,18)
		"drop":spark(e.p,"ffa82e",.82,.81,RISER,18)
		"heal":spark(g.body()+g.dir*.86,MINT,1.13,.69,RISER,8)
		"clear":
			for p in g.arena.gates:spark(p+Y*.19,MINT,2.3,.96,RISER,18)
		"enemy_shot":
			if clock-latest_fire>.09:
				spark(e.p,"ff594d",.511,.202,0,8)
				latest_fire=clock

func streak(index:int,a:Vector3,b:Vector3,width:float,c:Color):
	var to=b-a
	if index>=wake.instance_count:return
	wake.set_instance_transform(index,Transform3D(Basis.IDENTITY,a))
	wake.set_instance_color(index,c)
	wake.set_instance_custom_data(index,Color(to.x,to.y,to.z,width))

func follow(b:Orb,p:Vector3,c:Color) -> bool:
	var trail:Trail3D=tails.get(b.uid)
	if not trail:
		if tails.size()>=trail_limit:return false
		if spare_tails.is_empty():
			trail=Trail3D.new()
			trail.limit_mode=Trail3D.LIMIT_MODE_MAX_LENGTH
			trail.min_section_length=.16
			trail.tiling_mode=LineBase3D.TILING_MODE_STRETCH
			trail.material_mode=LineBase3D.MATERIAL_MODE_CUSTOM
			trail.material=ribbon
			trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trail.position=p
			add_child(trail)
		else:
			trail=spare_tails.pop_back()
			trail.clear()
			trail.position=p
			trail.show()
		tails[b.uid]=trail
		trail.width=b.radius*(1.35 if b.kind=="disc" else 1.85)
		trail.max_length=3.6 if b.kind in ["disc","rocket"] else 2.35
	# A portal moves the head instantly. Never draw across the room to it.
	elif trail.position.distance_squared_to(p)>16.:
		trail.clear()
	trail.position=p
	if trail.color!=c:trail.color=c
	return true

func advance(dt:float,g,motion:float,orbs:Dictionary={}):
	clock+=dt
	vigor=.67+.33*motion
	if ambient_mat:
		dust_clock+=dt*motion
		ambient_mat.set_shader_parameter("time",dust_clock)
		ambient_mat.set_shader_parameter("strength",vigor*(.97 if flashes else .41))
	for e in light_pool:
		if e[1]<=0.0:continue
		e[1]=maxf(0.,e[1]-dt)
		e[0].visible=e[1]>0.0
		e[0].light_energy=e[2]*pow(e[1]/e[3],2.)
	for i in range(active.size()-1,-1,-1):
		var elem=active[i]
		elem[1]+=dt
		if elem[1]>=elem[2]:
			elem[0].visible=false
			idle.append(elem[0])
			active.remove_at(i)
		else:
			elem[0].material_override.set_shader_parameter("time",elem[1])
	var ix=0
	for uid in tails.keys():
		if motion>0. and orbs.has(uid) and orbs[uid].visible:continue
		var trail=tails[uid]
		trail.hide()
		spare_tails.append(trail)
		tails.erase(uid)
	for b:Orb in g.orbs:
		var len=clampf(b.vel.length()*.078,.3,2.1)*minf(1.,b.age*16.)
		if b.kind in ["rocket","disc","ember","crescent"]:len*=1.6
		if len<.036:continue
		var c=Color("78eaff" if b.friendly else "ff344b")
		if b.friendly and b.source in C.GUNS:c=Color(C.GUNS[b.source].color)
		if b.kind in ["rocket","ember","cluster","bomb"]:c=Color("ff8735")
		if b.countershot:c=Color("fff1a8")
		if b.kind in ["split","shard","satellite"]:c=Color("ff59a6")
		c.a=(.61 if b.friendly else .58)*vigor
		var p=b.pos
		var size=1.
		if orbs.has(b.uid):
			var projectile:Node3D=orbs[b.uid]
			if not projectile.visible:continue
			p=projectile.position
			size=projectile.scale.x
			len*=size
			if trail_limit and motion>0. and b.friendly and b.kind in ["return","rocket","disc","swarm","bomb","cluster","drone"]:
				if b.kind=="return":c=Color("4bffe2",c.a)
				if follow(b,p,c):continue
		var destination=p-b.vel.normalized()*len
		streak(ix,p,destination,b.radius*2.13*size,c)
		ix+=1
	for e:Bot in g.bots:
		if not e.ready():continue
		if e.burn>0 and clock-latest_dust>.106:
			spark(e.center()-Y*e.height*.37,"ff8d29",e.height*.57,.391,RISER,8)
		if e.charged>0 and clock-latest_dust>.106:
			spark(e.center(),"77ddff",e.radius,.217,IMPACT,8)
		if e.charge>0.0 or e.jumping>0.0:
			var aside=e.facing.cross(Y)*e.radius*.6
			for side in [-1,1]:
				var p=e.center()+aside*side
				streak(ix,p,p-e.facing*2.11,e.radius*.63,Color("ff785fcc"))
				ix+=1
	if clock-latest_dust>.106:latest_dust=clock
	wake.visible_instance_count=mini(ix,wake.instance_count)
