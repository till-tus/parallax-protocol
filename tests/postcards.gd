extends SceneTree
# Hero stills for the five launch bay routes, composed using gameplay assets.
# Generate with --bake on a 16:9 viewport to update the packaged previews.
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Ring=preload("res://game/continuum.gd")
var m
var g
var args
var tag="post"
var bake=false
var frame=0

func _init():call_deferred("test")

func capture(id,point,focus,fov:float=52.,rotation=.0):
	m.camera.position=point
	m.camera.look_at(focus)
	m.camera.rotate_object_local(Vector3.BACK,rotation)
	m.camera.fov=fov
	for j in 17:
		for b in g.bots:b.age+=.016
		m.world.render(.016,false,.72)
		await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	var path="assets/station/sector_" if "--field" in args else "assets/station/route_"
	if "--display" in args:path="assets/station/display_"
	var file=(path if bake else ".work/"+tag)+id+".png"
	pic.resize(1056,594,Image.INTERPOLATE_LANCZOS)
	var ok=pic.save_png(ProjectSettings.globalize_path("res://"+file))
	print("Saved ",file," ",ok)
	frame+=1

func build(z:int,boss=false,arena=false):
	var r=Run.new()
	r.start(166677+3167*z,0,1,false,0,{},"continuum" if arena else "random")
	if arena:
		r.endless_wave=15
		r.clears=15
		r.endless_phases[3]=z
		Ring.open_arena(r)
	elif z>0:
		r.itinerary[1]=z
		r.enter_sector(1)
		if boss:
			for c in r.cells:
				if c.kind=="boss":
					r.enter_cell(c.index,2)
					break
		else:r.layout=[0,5,1,7,3,6][z]
	m.run=r
	m.enter_room()
	m.vm.active(false)
	m.hud.visible=false
	g=m.g
	g.started=true
	g.cleared=true
	g.invuln=600.
	for j in 143:m.world.render(.016,false,1.)
	for j in 4:await RenderingServer.frame_post_draw

func place(kind:String,p:Vector3,angle=0.,scale=1.):
	var b=g.spawn(kind,p)
	b.spawn=0.
	b.facing=Vector3.BACK.rotated(Vector3.UP,angle)
	b.pos=p
	b.age=3.88
	b.height*=scale
	b.radius*=scale
	b.phase=2 if b.boss else 1
	return b

func sector_studies():
	# One real apparatus and its local hazard per entry in the field guide.
	var natives=["facet","dipole","rime","gyro","chime","eclipse"]
	var heights=[1.55,0.,.84,1.32,0.,.93]
	var spins=[.168,.231,PI-.74,-.24,.20,-.313]
	var aim=[2.42,2.28,1.9,3.07,2.1,2.76]
	for i in 6:
		await build(i)
		var ref=g.arena.fixtures[1 if i==2 else 0].base
		print("Zone ",i," fixtures ",g.arena.fixtures.map(func(f):return f.base))
		var turn=spins[i]
		var side=1. if i%2 else -1.
		var eye=ref+Vector3(.0,[1.745,1.971,1.66,1.28,1.926,2.46][i],10.86).rotated(Vector3.UP,turn)
		var subject=ref+Vector3(2.84*side,heights[i],4.33).rotated(Vector3.UP,turn)
		var b=place(natives[i],subject,turn-.36*side,1.134)
		if i==3:b.age+=1.136
		var target=ref+Vector3(.46*side,aim[i],.8).rotated(Vector3.UP,turn)
		await capture(str(i),eye,target,46.,-.063*side)

func quality_samples():
	# Hold the camera, prop layout and enemy pose. Capture each renderer preset.
	for i in 3:
		m.profile.config.quality=i
		m.use_settings()
		await build(0)
		var ref=g.arena.fixtures[0].base
		place("buzz",ref+Vector3(-2.361,1.016,4.914),.262,1.086)
		place("facet",ref+Vector3(3.128,1.04,3.8),-.538,1.083)
		await capture(str(i),ref+Vector3(.171,1.38,11.1),ref+Vector3(.0,2.104,0),43.,-.023)

func test():
	args=OS.get_cmdline_user_args()
	bake="--bake" in args
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	if "--field" in args or "--display" in args:
		if "--display" in args:await quality_samples()
		else:await sector_studies()
		m.audio.shutdown()
		await m.drain_audio()
		quit(0 if frame==(3 if "--display" in args else 6) else 1)
		return
	await build(0)
	var ref=g.arena.fixtures[0].base
	place("buzz",ref+Vector3(-2.833,1.964,5.641),.228,1.273)
	place("facet",ref+Vector3(3.286,1.21,4.831),-.521,1.147)
	place("buzz",ref+Vector3(2.539,3.54,1.618),-.26,1.)
	await capture("random",ref+Vector3(.064,2.38,12.58),ref+Vector3(.0,2.55,0),46.,-.067)
	await build(4)
	ref=g.arena.fixtures[0].base
	place("chime",ref+Vector3(-2.089,0,4.31),.386,1.45)
	place("echo",ref+Vector3(2.939,.0,2.88),-.416,1.18)
	await capture("seed",ref+Vector3(3.5,2.038,10.6),ref+Vector3(0,2.063,0),46.,.046)
	await build(3)
	ref=g.arena.fixtures[0].base
	place("gyro",ref+Vector3(-3.31,1.715,5.327),.22,1.33)
	place("well",ref+Vector3(3.33,1.069,4.43),-.253,1.224)
	await capture("daily",ref+Vector3(-1.264,1.888,11.3),ref+Vector3(0,3.222,0),51.,-.128)
	await build(2,true)
	var sol=place("sol",Vector3(.0,0.,.0),.196,1.19)
	sol.phase=3
	place("wisp",Vector3(3.991,1.634,2.326),-.7,1.227)
	place("rime",Vector3(-3.937,.923,2.514),.395,1.11)
	g.boss=sol
	m.world.expansion(sol.center(),"ff7551",2.905,.98)
	await capture("redline",Vector3(1.14,1.713,9.934),Vector3(-.111,2.96,0.),49.,.092)
	await build(1,false,true)
	g.wave=1
	g.relay_bursts=0
	g.pos=Vector3(0,0,13.)
	Ring.begin_relay(g)
	var r=g.relay
	r.p=Vector3(0,.978,-3.15)
	r.shape=0
	r.arms=6
	r.length=14
	r.aim=Vector3.BACK
	for i in 12:
		Ring.salvo(g,r)
		for j in 5:g.tick_orbs(.022,.022)
	place("flux",Vector3(-5.141,.088,4.065),.44,1.25)
	place("dipole",Vector3(4.28,.071,4.784),-.266,1.143)
	place("buzz",Vector3(.84,1.441,1.95),.39,1.124)
	await capture("continuum",Vector3(3.141,7.344,13.43),Vector3(-.017,1.156,-.415),46.,-.14)
	m.audio.shutdown()
	await m.drain_audio()
	quit(0 if frame==5 else 1)
