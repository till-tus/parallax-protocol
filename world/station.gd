extends Node3D
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const Housings=preload("res://world/housings.gd")
const Temperatures=preload("res://world/temperatures.gd")
const Daylight=preload("res://world/daylight.gd")
const Overhead=preload("res://world/overhead.gd")
const Structure=preload("res://world/structure.gd")
const Airlock=preload("res://world/airlock.gd")
const Sector=preload("res://game/sector.gd")
const ArenaStage=preload("res://world/arena_stage.gd")
const LaunchPad=preload("res://world/launchpad.gd")
const Studio=preload("res://world/studio.gd")
const Experiment=preload("res://world/experiment.gd")
const Service=preload("res://world/service.gd")
const Rigs=preload("res://world/instruments.gd")
const Chambers=preload("res://world/chambers.gd")
const Discharge=preload("res://world/discharge.gd")
const Porcelain=preload("res://world/porcelain.gdshader")
const FloorShader=preload("res://world/ceramic.gdshader")
const WHITE="f8eee0"
const GRAPHITE="1f2c46"
const BLACK="101929"
const STEEL="8693a7"
const BRASS="db9e4b"
const ICE="effaff"
const LOCK="ff422e"
const OPEN="56ffe7"
const UP=Vector3.UP
const V=Vector3.ZERO
const COLORS=[
	["ffeadd","7f89a1","334568","346381","c2f4ff"],
	["d0dfeb","515d88","18243c","3971d7","8fcfff"],
	["f5dfc5","777f97","342f4d","ce532f","ffcca2"],
	["e5dfef","696790","29213f","8655cd","b697ff"],
	["e3ede6","668c95","193348","319682","8cffe5"],
	["c8bddc","494569","271e3e","b15542","ffba78"]
]
var g
var run
var arena
var zone:int
var ink
var palette
var env
var fixtures=[]
var doors=[]
var rings=[]
var moving=[]
var pads=[]
var walls:Node3D
var plinth:Node3D
var rng=RandomNumberGenerator.new()
var clock:=0.0
var door_t:=0.0
var revealed:=false
var quality:=2
var brass
var graphite
var ceramic
var steel
var trim
var back
var vent
var rail
var light
var active
var wind
var elapsed_pre:=0
var rigs
var discharges=[]
var loop_stage
var service_desk
var hull=Structure.new()
var overhead=Overhead.new()
var illumination=Daylight.new()
var floor_material
var climate=Temperatures.new()
var flashes:=true
var animation_clock:=.0
# XZ scale, skylight radius in metres, lower rim and window sill.
var section:Vector4

func build(combat,settings:int=2,progress:=Callable()):
	g=combat
	run=g.run
	arena=g.arena
	zone=run.zone()
	climate.setup(arena)
	quality=settings
	rng.seed=run.stage_seed(109)
	palette=COLORS[zone]
	ink=C.ZONES[zone].color
	if run.is_safe():
		palette=["f5ebdf","78859b","2a3950","367376","b8f5e1"]
		ink=C.REWARDS[run.cell().kind].color
	var scale_xz=arena.edge/17.
	var radius=12.8 if run.layout in [0,4,8] else 11.6
	var sill=8.23 if run.layout in [0,4,8] else (7.4 if run.layout%2==0 else 8.82)
	if run.is_safe():
		radius=9.6
		sill=6.9
	section=Vector4(scale_xz,radius*scale_xz,Overhead.height(run,zone),sill)
	env=Studio.setup(self,zone,false,quality)
	brass=K.mat(BRASS,0.205,0.75)
	graphite=K.mat(GRAPHITE,0.34,0.34)
	ceramic=ShaderMaterial.new()
	ceramic.shader=Porcelain
	ceramic.set_shader_parameter("section",section)
	ceramic.set_shader_parameter("tint",Color(palette[0]))
	ceramic.set_shader_parameter("indirect",Color(palette[4]))
	ceramic.set_shader_parameter("aperture",[1.0,0.21,0.56,0.12,0.69,0.02][zone])
	ceramic.set_shader_parameter("weather",1.0 if climate.units>0 else 0.0)
	climate.project(ceramic)
	steel=K.mat(STEEL,0.32,0.53)
	trim=K.mat(palette[2],0.24,0.44)
	back=K.mat(palette[3],0.36,0.22)
	vent=K.mat("0d162a",0.31,0.48)
	rail=K.chrome("b4beca")
	light=K.light("ffedce",1.82)
	active=K.light(ink,1.3)
	walls=K.node(self)
	walls.scale=Vector3(section.x,1.,section.x)
	plinth=K.node(self)
	hull.prepare(self)
	surface()
	for i in 4:wall(i)
	oculus()
	dress()
	overhead.setup(self)
	if progress.is_valid():await progress.call("Installing equipment",3)
	rigs=Rigs.new()
	add_child(rigs)
	rigs.setup(self)
	if run.is_safe():
		service_desk=Service.new()
		add_child(service_desk)
		service_desk.setup(self)
	for j in arena.blocks.size():
		var b=arena.blocks[j]
		match arena.styles[j]:
			"block":block(b)
			"pillar":
				if service_desk:service_desk.cabinet(b)
				else:pillar(b)
			"bench","bank","gimbal","gallery","tower":rigs.instrument(b,arena.styles[j],j)
			"rack":Chambers.rack(self,b,j)
			"reactor":Chambers.reactor(self,b)
	for p in arena.pads:pad(p)
	var optical=Experiment.Optics.route(arena) if zone==0 else []
	for spec in arena.fixtures:
		var device=Experiment.new()
		add_child(device)
		device.build(spec,zone,quality,optical[spec.index] if spec.index<optical.size() else {})
		fixtures.append(device)
		if arena.new_rigs:
			var display=Discharge.new()
			add_child(display)
			display.setup(self,spec)
			discharges.append(display)
	illumination.setup(self,floor_material)
	if run.endless:
		loop_stage=ArenaStage.new()
		add_child(loop_stage)
		loop_stage.setup(self)
	elif run.is_boss():boss_lab()
	rigs.finish()
	K.batch(walls,2,true)
	K.batch(plinth,2,true)
	if g.cleared:
		door_t=1.0
		update(0,true)

func surface():
	var mat=ShaderMaterial.new()
	mat.shader=FloorShader
	floor_material=mat
	climate.project(mat)
	mat.set_shader_parameter("section",section)
	mat.set_shader_parameter("base_color",Color(palette[1]))
	mat.set_shader_parameter("accent",Color(ink))
	mat.set_shader_parameter("ink",Color("e7eefb"))
	mat.set_shader_parameter("joints",3.15 if not run.is_safe() else 2.45)
	mat.set_shader_parameter("center_radius",8.84 if run.is_boss() or run.endless else (4.8 if run.is_safe() else 6.36))
	mat.set_shader_parameter("gloss",.248 if quality>0 else .42)
	mat.set_shader_parameter("sector",zone)
	mat.set_shader_parameter("aperture",[1.0,0.2,0.56,0.15,0.72,0.08][zone])
	mat.set_shader_parameter("tilt",0.7854 if run.layout in [1,4,6] else 0.0)
	if arena.shape=="bridge":
		Chambers.bridge(self)
	else:
		var mesh=PlaneMesh.new()
		mesh.size=Vector2(35.0,35.0)
		var floor_node=K.inst(walls,mesh,V,mat)
		floor_node.layers|=Discharge.FieldMark.DECK_LAYER
		floor_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if arena.shape=="warehouse":Chambers.aisles(self)
	for i in 4:
		var n=K.node(walls)
		n.rotation.y=i*PI/2
		K.box(n,Vector3(0,0.008,-16.72),Vector3(34,0.015,0.64),steel,0)
		K.box(n,Vector3(0,0.021,-16.41),Vector3(34,0.017,0.034),brass,0)
		for j in [-1,1]:
			for k in 6:
				var p=Vector3((2.54+k*0.26)*j,0.022,-16.74)
				K.box(n,p,Vector3(0.13,0.016,0.55),trim,0).rotation.y=-0.49
			K.box(n,Vector3(10*j,0.023,-16.72),Vector3(7.7,0.022,0.12),vent,0)
			K.box(n,Vector3(10*j,0.027,-16.72),Vector3(5.6,0.017,0.053),active,0)

func wall(i:int):
	# A local wall always looks into the room along +Z, then rotates into
	# its cardinal bearing. Its matching simulated doorway is at x = 0.
	var wall_root=K.node(walls)
	wall_root.rotation.y=-i*PI/2
	var n=K.node(wall_root,Vector3(0,0,-17.26))
	var h=section.w
	var door=null
	for d in run.choices:
		if d.dir==i:door=d
	var exit_gate=not run.endless and run.is_boss() and i==Sector.REVERSE[run.entry]
	var open_wall=door!=null or exit_gate
	for s in [-1,1]:
		var left=2.49 if open_wall else 0.0
		var amount=3 if open_wall else 4
		var width=(17.3-left)/float(amount)
		var total=17.32-left
		K.box(n,Vector3(s*(left+0.5*total),h*0.5,-0.23),Vector3(total,h,0.28),trim,0)
		for j in amount:
			var x=s*(left+(j+0.5)*width)
			var bottom=1.03
			for r in 3:
				var height=(h-1.03)/3
				var z=0.046 if (j+r)%2==0 else 0.048
				K.box(n,Vector3(x,bottom+height*0.5,z),Vector3(width-0.017,height-0.017,0.32),ceramic,0.032,2)
				bottom+=height
			K.box(n,Vector3(x,0.58,0.052),Vector3(width-0.017,0.9,0.36),trim,0.049,2)
			K.box(n,Vector3(x,0.073,0.13),Vector3(width-0.01,0.16,0.49),steel,0.017,1)
			K.box(n,Vector3(x,1.026,0.22),Vector3(width,0.054,0.054),brass,0.015,1)
			if j==amount-1 or (j==1 and not open_wall):
				var strip=K.node(n,Vector3(x,0,0.22))
				K.box(strip,Vector3(0,h*0.61,0),Vector3(0.39,h*0.78,0.31),steel,0.045,2)
				K.box(strip,Vector3(0,h*0.60,0.16),Vector3(0.26,h*0.71,0.29),trim,0.04,2)
				K.box(strip,Vector3(0,h*0.598,0.32),Vector3(0.058,h*0.61,0.041),light,0.015,1)
			if j==amount-2:
				K.box(n,Vector3(x,0.56,0.244),Vector3(1.86,0.42,0.045),vent,0.018,2)
				for k in 4:
					K.box(n,Vector3(x,0.41+k*0.1,0.273),Vector3(1.76,0.037,0.072),steel,0)
		var medallion=K.node(n,Vector3(s*(6.55 if open_wall else 9.0),h*0.57,0.215))
		hull.seal(medallion,.877)
		K.label(n,Vector3(s*12.01,2.1,0.226),C.ZONES[zone].short+"   /   "+run.cell().code,0.46,palette[2],palette[2],0)
	if open_wall:
		K.box(n,Vector3(0,0.5*(h+4.57),0),Vector3(5.0,h-4.57,0.4),ceramic,0.075,2)
		if exit_gate:
			var next=C.ZONES[run.itinerary[run.sector+1]].name if run.sector<C.SECTORS-1 else "Return"
			door={"kind":"transfer","name":next,"reward":"charm","code":"LIFT","dir":i,"cleared":false,"mutator":""}
		Airlock.build(self,wall_root,i,door)
	elif not run.endless:
		var logo=K.node(n,Vector3(0,5.05,0.22))
		var title=C.ZONES[zone].name if not run.is_safe() else run.room_name()
		K.label(logo,Vector3(0,0.3,0.021),title.to_upper(),1.06,palette[2],palette[2],0)
		K.box(logo,Vector3(0,-0.46,0.02),Vector3(2.56,0.048,0.025),brass,0.008,1)
		K.label(logo,Vector3(0,-0.93,0.032), "MERIDIAN    /    "+run.cell().code,0.35,palette[3],palette[3],0)
	K.box(n,Vector3(0,h,0.06),Vector3(34.56,0.31,0.52),trim,0.07,2)
	K.box(n,Vector3(0,h+0.19,0.15),Vector3(34.51,0.092,0.49),brass,0.02,1)
	# Panoramic windows with brushed mullions. A second band above the
	# glass carries the overhead observation deck and the upper trusses.
	var top=13.3
	for j in range(-4,5):
		var x=j*4.29
		K.box(n,Vector3(x,(h+top)*0.5,0.04),Vector3(0.18,top-h,0.37),trim,0.05,2)
		K.box(n,Vector3(x,(h+top)*0.5,0.235),Vector3(0.073,top-h,0.09),rail,0)
	K.box(n,Vector3(0,top,0.18),Vector3(34.63,0.87,1.02),ceramic,0.12,2)
	K.box(n,Vector3(0,top-0.5,0.25),Vector3(34.64,0.17,0.93),graphite,0.036,1)
	for j in [-2,-1,0,1,2]:
		var x=j*6.86
		K.box(n,Vector3(x,top-0.61,0.42),Vector3(5.38,0.115,0.34),light,0.034,1)
	hull.surround(n,i,h,open_wall)
	# Recessed corner instrument trunks create the faceted silhouette.
	var support=K.node(n,Vector3(16.82,0,0.38))
	support.rotation.y=-PI*0.25
	K.box(support,Vector3(0,6.6,0),Vector3(1.14,13.2,0.96),trim,0.16,2)
	K.box(support,Vector3(0,5.95,0.46),Vector3(0.82,11.9,0.58),ceramic,0.11,2)
	for y in [0.61,5.84,11.06]:
		K.box(support,Vector3(0,y,0.6),Vector3(0.96,0.24,0.44),brass,0.05,2)

func oculus():
	# Segment-by-segment circular clerestory and rotating calibration ring.
	var r=section.y/section.x
	var ledge=section.z
	var count=36
	hull.canopy(walls,r,ledge,count)
	for i in count:
		if Overhead.fractured(self,i):continue
		var arm=K.node(walls,Vector3(0,ledge,0))
		arm.rotation.y=TAU*i/count
		var width=2.0*tan(PI/count)*r
		K.box(arm,Vector3(0,0,r),Vector3(width+0.07,0.73,1.21),ceramic,0.071,2)
		K.box(arm,Vector3(0,-0.47,r),Vector3(width,0.25,0.96),graphite,0.045,2)
		K.box(arm,Vector3(0,-0.635,r),Vector3(width*0.73,0.099,0.46),light,0.023,1)
		if i%2==0:
			K.rod(arm,Vector3(0,0.23,r),Vector3(0,3.98,r*0.69),0.103,steel)
			K.rod(arm,Vector3(0,0.25,r+0.031),Vector3(0,13.47-ledge,17.26/maxf(absf(sin(arm.rotation.y)),absf(cos(arm.rotation.y)))),0.139,graphite)
			K.rod(arm,Vector3(0,0.18,r),Vector3(0,13.26-ledge,17.05/maxf(absf(sin(arm.rotation.y)),absf(cos(arm.rotation.y)))),0.089,brass)
		if i%3==0:
			K.box(arm,Vector3(0,0.41,r),Vector3(0.55,0.52,1.62),brass,0.074,2)
	for t in [[-0.31,r-0.63,0.049,brass],[0.321,r-0.635,0.05,brass],[3.91,r*0.69,0.21,graphite],[3.75,r*0.69,0.063,rail],[3.69,r*0.69,0.047,light]]:
		Overhead.rail_run(self,walls,UP*(ledge+t[0]),t[1],t[2],t[3])
	var wheel=K.node(self,UP*(ledge+4.4))
	wheel.scale=walls.scale
	rings.append([wheel,0.042])
	for i in 12:
		var arm=K.node(wheel)
		arm.rotation.y=TAU*i/12.0
		K.rod(arm,Vector3(0,0,r*0.69),Vector3(0,0,2.4),0.055,rail,8)
		K.box(arm,Vector3(0,-0.11,r*0.56),Vector3(0.19,0.33,1.1),brass,0.034,1)
	K.ring(wheel,V,2.43,0.23,graphite,false,54)
	K.ring(wheel,-UP*0.12,2.21,0.054,light,false,54)
	K.ring(wheel,V,1.93,0.039,brass,false,54)
	K.batch(wheel)

func dress():
	# The distant centrifuge, solar wings, service bridges and antennae
	# sit beyond the pressure windows, with real parallax while moving.
	for i in 4:
		var w=K.node(walls)
		w.rotation.y=i*PI/2
		var at=rng.randf_range(14,32)*(1 if i%2==0 else -1)
		var d=rng.randf_range(42.0,66.0)
		var h=rng.randf_range(8.7,23.1)
		var p=K.node(w,Vector3(at,h,-d))
		p.rotation.z=rng.randf_range(-0.2,0.2)
		K.cyl(p,V,1.4,23.0,steel,0,20)
		K.cyl(p,UP*9,2.55,4,ceramic,0.1,20)
		K.cyl(p,UP*8.15,2.71,0.44,brass,0,20)
		K.rod(p,UP*9,UP*21,0.19,trim)
		K.ball(p,UP*21,0.52,K.light("ff5a37",2.3))
		for y in [6.9,-4.2]:
			var f=K.node(p,UP*y)
			K.ring(f,V,8.7,0.65,ceramic,false,44)
			K.ring(f,UP*0.46,8.7,0.18,brass,false,44)
			K.ring(f,-UP*0.51,8.7,0.11,active,false,44)
			for k in 6:
				K.rod(f,V,Vector3.RIGHT.rotated(UP,k*PI/3.0)*8.7,0.215,graphite,6)
		hull.centrifuge(p,i)
		K.unshadowed(w)
	if zone in [3,5] and not run.is_safe():
		moving=hull.debris(rng)
	if zone==2 and not run.is_safe():
		for i in climate.walls:
			var p=Vector3(-1.89,3.92,-arena.edge*.737).rotated(UP,-i*PI*.5)
			Studio.light(self,p,"ff662d" if climate.walls[i] else "60deff",3.46,14)
	if zone==1 and not run.is_safe():
		for i in 4:
			var p=K.node(walls)
			p.rotation.y=PI/2*i
			for s in [-1,1]:
				var coil=K.node(p,Vector3(s*10.51,7.41,-16.46))
				coil.rotation.z=PI/2
				K.cyl(coil,V,0.56,6.1,trim,0.08,16)
				for j in 12:
					K.ring(coil,UP*(j-5.5)*0.43,0.61,0.095,K.chrome("bb6e46"),false,20)
				for j in [-1,1]:
					K.cyl(coil,UP*j*2.8,0.67,0.24,active,0.027,16)
	if zone==4 and not run.is_safe():
		for i in range(-5,6):
			for s in [-1,1]:
				var h=2.31+1.35*sin(0.81*i)
				K.cyl(walls,Vector3(16.73*s,6.21,i*0.65+9),0.27,h,brass,0.04,18)
				K.cyl(walls,Vector3(16.73*s,6.22-h*0.45,i*0.65+9),0.278,0.1,active,0,18)

func block(box:AABB):
	var root=K.node(plinth,Vector3(box.get_center().x,0,box.get_center().z))
	var w=box.size.x
	var d=box.size.z
	var h=box.size.y
	var r=minf(0.27,h*0.152)
	K.footprint(root,w,d,.076,.912)
	K.box(root,UP*0.123,Vector3(w,0.246,d),trim,0.06,2)
	K.box(root,UP*0.28,Vector3(w*0.995,0.103,d*0.995),brass,0.042,2)
	K.box(root,UP*(h*0.5+0.14),Vector3(w,h-0.28,d),ceramic,r,4)
	Housings.chest(self,root,w,d,h)

func pillar(box:AABB):
	var p=K.node(plinth,Vector3(box.get_center().x,0,box.get_center().z))
	var w=box.size.x
	var d=box.size.z
	var h=box.size.y
	K.footprint(p,w-.09,d-.09,.29)
	K.box(p,UP*h*0.5,Vector3(w-0.09,h,d-0.09),trim,0.29,3)
	K.box(p,UP*h*0.51,Vector3(w+0.012,h*0.72,d+0.012),ceramic,0.234,4)
	for j in [0.136,0.89]:
		K.box(p,UP*h*j,Vector3(w+0.034,0.061,d+0.034),brass,0.029,2)
	for i in 4:
		var n=K.node(p)
		n.rotation.y=i*PI/2
		var depth=(d if i%2==0 else w)*0.5
		K.box(n,Vector3(0,h*0.5,depth),Vector3(0.45,h*0.63,0.09),trim,0.043,2)
		K.box(n,Vector3(0,h*0.5,depth+0.054),Vector3(0.127,h*0.52,0.027),active,0.013,1)
		for j in 3:
			K.box(n,Vector3(0,h*0.044+j*0.108,depth+0.002),Vector3(0.94,0.04,0.038),vent,0)
	Housings.column(self,p,w,d,h)

func pad(p:Vector3):
	var n=LaunchPad.new()
	add_child(n)
	n.setup(self,p)
	pads.append(n)

func launch(from:Vector3):
	for n in pads:
		if from.distance_squared_to(n.position)<2.37:
			n.age=.0
			return

func boss_lab():
	for j in 4:
		var p=K.node(walls)
		p.rotation.y=j*PI*0.5
		for s in [-1,1]:
			K.box(p,Vector3(s*4.39,3.5,-16.92),Vector3(0.54,6.6,0.19),trim,0.066)
			K.box(p,Vector3(s*4.39,3.5,-16.78),Vector3(0.146,5.46,0.12),K.light("ff7e4c",1.8),0.044)
	for j in 3:
		var h=K.node(self,UP*(12.043+0.52*j))
		var radius=6.7+j*1.1
		K.ring(h,V,radius,0.117,trim,false,84)
		K.ring(h,-UP*0.124,radius,0.039,active,false,84)
		for i in 12:
			var p=K.node(h)
			p.rotation.y=TAU*i/12
			K.box(p,Vector3(0,0,radius),Vector3(0.97,0.35,0.39),brass,0.056,2)
		K.batch(h)
		rings.append([h,(j*0.071+0.15)*(-1 if j%2==1 else 1)])

func update(dt:float,open:bool,motion:float=1.):
	clock+=dt
	animation_clock+=dt*motion
	if loop_stage:loop_stage.animate(clock,dt,motion)
	rigs.animate(animation_clock,dt*motion)
	if service_desk:service_desk.animate(animation_clock,dt,motion,flashes)
	var previous=door_t
	door_t=move_toward(door_t,1.0 if open else 0.0,dt*1.16)
	overhead.advance(dt,motion,flashes)
	var changed=open!=revealed
	if changed:
		revealed=open
		for d in doors:
			d.lamp.material_override=K.light(d.color if open else LOCK,2.13)
			d.lock.visible=not open
	# Release pressure and slide into the wall pocket behind the porcelain.
	# At full extension neither leaf should be visible beside the frame.
	if previous!=door_t or changed:
		var retreat=-.54*smoothstep(.0,.229,door_t)
		var slide=2.13*smoothstep(.145,.988,door_t)
		for d in doors:
			d.plates[0].position=Vector3(-slide,0.,retreat)
			d.plates[1].position=Vector3(slide,0.,retreat)
	for ring in rings:ring[0].rotation.y+=dt*motion*ring[1]
	for f in fixtures:
		f.advance(dt,g.device_timers[f.f.index],motion,flashes)
	for display in discharges:
		display.advance(g.active_rigs.get(display.index),animation_clock,motion,flashes)
	illumination.refresh()
	for n in pads:n.advance(dt,animation_clock,g.pad_lock,motion,flashes)
	if dt*motion>0:
		for batch in moving:batch.advance(animation_clock)
