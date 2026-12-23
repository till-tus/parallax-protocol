extends SceneTree

# The highest legal camera is just under the collision ceiling. Look into
# every skylight from there and verify the actual animated meshes and rings,
# including the full Continuum canopy and the guardian laboratories.
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const Arena=preload("res://game/arena.gd")
const Loop=preload("res://game/continuum.gd")
const Laws=preload("res://game/physics_laws.gd")
const Impeller=preload("res://world/impeller.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
var m
var tag="ceiling"
var capture=false
var checks=0
var failures=0
var floors=0
var sampled=0
var low=999.
var flagged={}
var exact=0
var materials=0
var images=0

func _init():call_deferred("test")

func expect(value,what):
	checks+=1
	if value:return
	failures+=1
	if failures<=11:printerr("FAIL ",what)

func shoot(name):
	if not capture:return
	for i in 5:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	var file=ProjectSettings.globalize_path("res://.work/"+tag+name+".png")
	expect(pic.save_png(file)==OK,name+" write")
	images+=1

func nodes(root_node,groups):
	for n in root_node.get_children():
		if n is MeshInstance3D or n is MultiMeshInstance3D:groups.append(n)
		else:nodes(n,groups)

func bound(n):
	var box=n.global_transform*n.get_aabb()
	var at=box.position.y
	var mat=n.material_override
	if mat is ShaderMaterial:
		if mat.shader==m.world.stage.overhead.Spark:at-=.315
		if mat.shader==m.world.stage.overhead.Vapour:at-=.389
	if at<Arena.CEILING:
		# A tilted torus' corners can be lower than the entire ring.
		# Test actual vertices if this conservative estimate is too low.
		at=999.
		var mm=n is MultiMeshInstance3D
		var mesh=n.multimesh.mesh if mm else n.mesh
		var points=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var count=n.multimesh.instance_count if mm else 1
		for i in count:
			var local=n.global_transform
			if mm:local=local*n.multimesh.get_instance_transform(i)
			for p in points:at=minf(at,(local*p).y)
			exact+=1
	if at<Arena.CEILING and not flagged.has(n):
		flagged[n]=1
		printerr("Breach ",at," in ",n.get_path()," ",n.global_transform.origin)
	low=minf(at,low)
	expect(at>=Arena.CEILING,"headroom "+str(at))
	expect(n.global_transform.is_finite(),"finite mesh")
	sampled+=1

func open(zone,kind):
	m.run=Run.new()
	var r=m.run
	if kind=="loop":
		r.start(285628+zone*131,0,1,false,0,{},"continuum")
		r.endless_wave=zone*5
		r.clears=zone*5
		r.endless_phases[zone]=zone
		Loop.open_arena(r)
	else:
		r.start(342561+zone*234,1,0,false)
		r.itinerary[1]=zone
		r.enter_sector(1)
		if kind=="boss":
			for c in r.cells:
				if c.kind=="boss":
					r.enter_cell(c.index,2)
					break
		elif kind!="main":r.cell().kind=kind
		r.layout=3 if kind=="boss" else [0,2,4,5,7,3][zone]
	m.enter_room()
	m.hud.visible=false
	m.vm.active(false)
	m.saved_in=1000000.
	m.g.started=true
	m.g.cleared=false
	floors+=1

func relay(g,deck):
	Loop.begin_relay(g)
	var r=g.relay
	var display=deck.loop_stage
	expect(display.meters.size()==9,"all steps")
	for j in 9:
		r.timer=r.wind*(1.-(j+.5)/9.)
		deck.update(.016,false,1.)
		expect(display.indicator==j+1 and not display.volley,"wind "+str(j))
		for k in 9:expect((display.meters[k].emission_energy_multiplier>1.)==(k<j+1),"lit banks")
	for k in range(1,r.length):
		r.fired=k
		deck.update(.016,false,0.)
		expect(display.volley and display.indicator==ceili((1.-k/float(r.length))*9.),"remaining "+str(k))
	g.relay.clear()
	deck.update(.016,false,0.)
	expect(display.indicator==0 and not display.volley and not display.project.visible,"retire")

func review(zone,kind):
	open(zone,kind)
	var g=m.g
	var deck=m.world.stage
	var canopy=deck.overhead
	expect(deck.zone==zone,"sector")
	var meshes=[]
	nodes(canopy.roof,meshes)
	for item in deck.rings:nodes(item[0],meshes)
	var pieces=0
	var fittings=0
	for batch in deck.moving:
		nodes(batch,meshes)
		pieces+=batch.rest.size()
		for mm in batch.draws:fittings+=mm.instance_count
	if zone in [3,5] and not deck.run.is_safe():
		expect(pieces==52 and fittings==182,"independent floating containers and plates")
	if deck.loop_stage:
		for n in deck.loop_stage.orbit:nodes(n,meshes)
	expect(meshes.size()>6,"present")
	var title=str(zone)+kind
	m.camera.fov=78.
	m.camera.position=g.arena.start+Y*Arena.EYE
	m.camera.look_at(Vector3(0,deck.section.z-3.119,-3.66))
	for i in 30:deck.update(1./60.,false,1.)
	await shoot(title+"_deck")
	if deck.run.is_safe():
		expect(canopy.seen_kind==kind and canopy.rotors.size()>0,"service icon")
	else:
		expect(g.device_timers.size()>0,"active devices")
		g.device_timers[0]=Laws.PERIODS[zone]-.2
	for j in 12:deck.update(1./60.,false,1.)
	if not deck.run.is_safe():expect(canopy.energy>.51 and canopy.reaction>.96,"receives chamber pulse")
	await shoot(title+"_pulse")
	m.camera.position=Vector3(-.043,Arena.CEILING-Arena.BODY+Arena.EYE,.274)
	m.camera.look_at(Vector3(.073,deck.section.z+4.1,-2.62))
	await shoot(title+"_high")
	for k in 37:
		deck.update(.573,k>=30,1.)
		for n in meshes:bound(n)
	for k in 31:deck.update(.033,false,0.)
	deck.flashes=false
	for k in 31:deck.update(.033,false,.0)
	var poses=meshes.map(func(n):return n.global_transform)
	var phase=canopy.phase
	var live=canopy.live
	await shoot(title+"_rest")
	for k in 60:
		deck.update(1./30.,false,0.)
		expect(canopy.phase==phase and canopy.live==live and canopy.energy==.0,"quiet")
	for i in meshes.size():
		expect(poses[i].is_equal_approx(meshes[i].global_transform),"rest transform")
	for effect in canopy.effects:
		expect(effect.get_shader_parameter("reaction")==.0,"no shimmer burst")
		if effect.shader!=canopy.Fresnel:expect(effect.get_shader_parameter("subdued")==1.,"reduced highlights")
		materials+=1
	if deck.loop_stage:relay(g,deck)
	m.hud.visible=true
	m.vm.active(true)
	await RenderingServer.frame_post_draw

func airfoil():
	var data=Impeller.blade().surface_get_arrays(0)
	var vs=data[Mesh.ARRAY_VERTEX]
	var ns=data[Mesh.ARRAY_NORMAL]
	var idx=data[Mesh.ARRAY_INDEX]
	for i in vs.size():
		expect(vs[i].is_finite() and ns[i].is_normalized(),"airfoil surface")
	for i in range(0,idx.size(),3):
		var a=idx[i]
		var b=idx[i+1]
		var c=idx[i+2]
		var face=(vs[b]-vs[a]).cross(vs[c]-vs[a])
		expect(face.length()>1.e-10,"nondegenerate airfoil")
		if i<6*Impeller.STEPS*Impeller.SIDES:expect(face.dot(ns[a]+ns[b]+ns[c])<0.,"curved face winding")

func test():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	capture="--all" in args
	airfoil()
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.profile.config.quality=2
	m.use_settings()
	m.mode="seed"
	m.seed_text="557920"
	m.deploy()
	for i in 4:await RenderingServer.frame_post_draw
	for kind in ["main","boss","loop"]:
		for z in 6:await review(z,kind)
		print(kind," ",checks-failures,"/",checks," checks, minimum ",low)
	for z in 3:await review(z,["supply","archive","clinic"][z])
	print("Canopies ",checks-failures,"/",checks," chambers ",floors," meshes ",sampled," exact ",exact," minimum ",low," m, ",materials," shader states, ",images," captures")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if failures>0 or floors<21 else 0)
