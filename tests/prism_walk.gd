extends SceneTree
# Move in play, inspect each face and follow the dispersion through the lens.
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Y=Vector3.UP
var m
var g
var camera
var checked=0
var failures=0
var stamp
var snaps=0
var prefix="beam"
var walked=0.
var args=[]
var max_gap=0.
var least=1.

func _init():call_deferred("begin")

func expect(value,tag):
	checked+=1
	if value:return
	failures+=1
	if failures<8:print("Fail ",tag," ",stamp)

func snap(tag:String,n:int=5):
	for i in n:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png(ProjectSettings.globalize_path("res://.work/%s%s_%s.png"%[prefix,stamp,tag]))
	snaps+=1

func validate():
	for ex in m.world.stage.fixtures:
		var t=ex.optical
		for i in 2:
			var ray=t.rays[i*2]
			var wall=ray.position+ray.basis.z*.5*(2*i-1)
			var face=ray.position-ray.basis.z*.5*(2*i-1)
			var inner=t.rays[1].position+t.rays[1].basis.z*.5*(2*i-1)
			var gap=wall.distance_to(t.endpoints[i])
			max_gap=maxf(max_gap,maxf(gap,face.distance_to(inner)))
			expect(gap<.00001,"attachment")
			expect(absf(t.ports[i].basis.z.dot(ray.basis.z.normalized()))>.99999,"beam angle")
			expect(face.distance_to(inner)<.00001,"ray entry")
			var local=ex.core.transform.affine_inverse()*face
			expect(absf(1.82*absf(local.x)+local.y-1.04*ex.f.r)<.00002,"glass junction")
			expect(absf(t.ports[i].to_local(t.to_global(wall)).z-.424)<.00001,"lens depth")
			var aperture=ray.material_override.get_shader_parameter("target_radius" if i else "source_radius")
			var rel=aperture.y/(t.R_OUT if i else t.R_IN)
			expect(rel<=1. and rel>.94,"lens margin")
			least=minf(rel,least)

func walk(t,frames):
	var origin=t.to_global(Vector3.ZERO)
	for i in frames:
		# Steer the player-camera around the display with combat movement.
		var dir=(origin-g.eye()).normalized()
		m.yaw=atan2(-dir.x,-dir.z)
		m.pitch=asin(dir.y)
		var prev=g.pos
		var distance=Vector2(g.pos.x-origin.x,g.pos.z-origin.z).length()
		var lateral=1. if i<frames*.64 else -1.
		m.step_game(1./55,Vector2(lateral,clampf((7.5-distance)*.22,-1.,1.)).normalized(),Sim.JUMP if i==31 else 0)
		walked+=g.pos.distance_to(prev)
		validate()
		if i in [32,65,123]:await snap("walk%d"%i,4)
		elif i%4==0:await RenderingServer.frame_post_draw

func orbit(t):
	m.vm.active(false)
	m.hud.visible=false
	camera.fov=55
	var a=t.to_global(t.points[1])
	var b=t.to_global(t.endpoints[1])
	var heading=a.direction_to(b)
	var side=Y.cross(heading).normalized()
	var mid=(a+b)*.5
	if side.dot(mid)>0:side=-side
	var width=clampf(a.distance_to(b)*.736,5.25,10.)
	for frame in 44:
		var ang=TAU*frame/44.
		var radial=side*cos(ang)+Y*sin(ang)
		var p=mid+radial*width
		p.y=clampf(p.y,1.586,9.361)
		p.x=clampf(p.x,.39-g.arena.edge,g.arena.edge-.39)
		p.z=clampf(p.z,.39-g.arena.edge,g.arena.edge-.39)
		camera.position=p
		camera.look_at(mid,-side if absf(cos(ang))<.007 else Y)
		m.world.render(.025,false,1.)
		validate()
		if frame in [0,6,11,15,22,32]:await snap("arc%d"%frame)
		else:await RenderingServer.frame_post_draw
	a=t.to_global(t.points[1])
	b=t.to_global(t.endpoints[1])
	heading=a.direction_to(b)
	camera.position=b-heading*4.29+side*2.293-Y*.889
	camera.look_at(b)
	await snap("socket")
	camera.position=b-heading*3.35
	camera.look_at(b)
	await snap("head")
	camera.position=b-heading*.68+side*1.14-Y*.32
	camera.look_at(a)
	await snap("source")
	camera.position=a+side*2.98+Y*1.687+heading*1.87
	camera.look_at(a)
	await snap("join")
	var white=t.to_global(t.endpoints[0])
	var inner=t.to_global(t.points[0])
	camera.position=white+white.direction_to(inner)*3.76+side*1.6-Y*.89
	camera.look_at(white)
	await snap("in")
	camera.fov=72
	m.vm.active(true)
	m.hud.visible=true

func room(run):
	m.run=run
	m.vm.version=-1
	m.enter_room()
	m.saved_in=10000.
	g=m.g
	g.started=true
	g.cleared=true
	g.invuln=600.
	stamp=str(roundi(g.arena.edge))+("b" if run.is_boss() else "")
	var t=m.world.stage.fixtures[0].optical
	for i in 8:await RenderingServer.frame_post_draw
	await walk(t,132)
	await orbit(t)
	print("chamber ",stamp," prisms ",g.arena.fixtures.size()," walked ",walked,"m")

func begin():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:prefix=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	camera=m.camera
	m.profile.config.subtitles=false
	m.mode="seed"
	m.seed_text="384735"
	m.deploy()
	for i in 2:await RenderingServer.frame_post_draw
	var samples=[[0,0],[1,1],[2,2],[5,1],[5,3],[8,2],[6,4]]
	for i in samples.size():
		if "--one" in args and i!=0:continue
		if "--quick" in args and i not in [0,3,6]:continue
		var setup=samples[i]
		var r=Run.new()
		r.start(384735+239*i,i%8,0,false)
		r.enter_cell(1 if i else 0,2)
		r.layout=setup[0]
		r.cell().kind=["combat","combat","combat","breach","combat"][setup[1]]
		if i==5:
			for j in r.cells.size():
				if r.cells[j].kind=="boss":r.enter_cell(j,2)
		if i==6:r.endless=true
		await room(r)
	print("PRISM motion checks ",checked-failures,"/",checked," captures ",snaps," max deviation ",max_gap," minimum aperture fill ",least," walked ",walked)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if failures>0 else 0)
