extends "res://tests/collection.gd"
# Kills delivered by the damage handler. Isolate a last hit at fixed range,
# then move the camera into the breakup to check its effect on close combat.
var encounters=0
var close_frames=0
var types={}
var tallest=0.
var total=0
var peak=0
var before=false
var capture=false
var earliest=INF

func exit_pose(id):
	var g=m.g
	var boss=id in C.BOSS_IDS
	var w=m.world
	g.bots.clear()
	g.boss=null
	g.events.clear()
	g.orbs.clear()
	g.cleared=false
	g.time_scale=1.
	g.invuln=600.
	g.pos=Vector3(0,0.,13.366)
	var dist=10.21 if boss else 5.84
	var b=g.spawn(id,g.pos+Vector3.FORWARD*dist)
	b.spawn=0.
	b.facing=Vector3.BACK
	b.age=1.6
	b.cd=90.
	b.phase=3
	if boss:g.boss=b
	m.vm.active(false)
	m.hud.visible=false
	m.camera.fov=64.
	m.camera.position=g.eye()
	m.camera.look_at(b.center())
	for j in 17:
		w.render(1./60.,false,motion)
		b.age+=1./60.
		if j%5==1:await RenderingServer.frame_post_draw
	var from=m.camera.position
	var point=b.center()
	var serial=b.uid
	var eye=from.direction_to(point)
	var save=capture and (not quiet or id in ["flux","umbra"])
	var prefix=("still_" if quiet else "")+id+"_"
	if save:await picture(prefix+"full",4)
	var actor=w.bots[serial]
	var signals=[actor.scarlet,actor.ruby]+actor.cue.glass
	g.hit(b,90000.,point-eye*b.radius*.73,true)
	expect(b.hp<=0.,id+" final hit")
	var results=0
	for ev in g.events:
		if ev.tag=="pop":results+=1
		w.event(ev)
	g.bots.clear()
	g.boss=null
	g.events.clear()
	expect(results==1,id+" single defeat")
	var dt=1./72.
	var style=-1
	var parts=0
	for i in range(1,85):
		if i>=30:m.camera.position=from.lerp(point+eye*.54,smoothstep(30.,48.,float(i)))
		w.render(dt,false,motion)
		expect(not w.bots.has(serial),id+" retired")
		frames+=1
		if not before:
			var sys=w.remains
			if i==1:
				parts=sys.active.size()
				total+=parts
				peak=maxi(peak,parts)
				expect((parts==0) if quiet else (parts>=2),id+" piece count "+str(parts))
				if parts:
					for part in sys.active:expect(part.mesh.material_override not in signals,id+" no residual warning lights")
					style=sys.active[0].family
					types[style]=true
			expect(sys.active.size()<=sys.limit,id+" pool bound")
			if i==83:expect(sys.active.is_empty(),id+" finish")
			for part in sys.active:
				var n=part.mesh
				expect(n.global_transform.is_finite() and part.family==style,id+" stable transforms")
				if not n.visible:continue
				var x=n.global_transform*part.offset
				var d=-m.camera.global_basis.z.dot(x-m.camera.position)
				var extent=part.size*part.scale_left
				earliest=minf(d,earliest)
				tallest=maxf(tallest,extent/d)
				expect(d>.35 and extent<.168*d,id+" screen size")
				expect(x.y>=.004,id+" floor")
				if i>=32:close_frames+=1
			if i==84:
				for n in sys.idle:expect(not n.visible and n.mesh==null and n.material_override==null,id+" pooled")
		if i%6==0 and i<=55:await RenderingServer.frame_post_draw
		if save and i in ([9,17,29] if boss else [5,13,22]):await picture(prefix+str(i),4)
	g.cleared=true
	m.hud.visible=true
	m.vm.active(true)
	encounters+=1

func start():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	before="--reference" in args
	capture="--capture" in args
	if "--only" in args:only=Array(args[args.find("--only")+1].split(","))
	ledger=FileAccess.open("res://.work/%sviews.csv"%tag,FileAccess.WRITE)
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	m.use_settings()
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	for z in CASES.size():
		for reduced in [false,true]:
			if reduced and "--quick" in args:break
			quiet=reduced
			motion=0. if quiet else 1.
			m.profile.config.motion=motion
			m.profile.config.flashes=not quiet
			m.use_settings()
			var first=true
			for id in CASES[z]:
				if not selected(id):continue
				if first or id in C.BOSS_IDS:await chamber(z,id in C.BOSS_IDS)
				first=false
				await exit_pose(id)
		print("Departure group ",z,"  ",checks-fail,"/",checks)
	ledger.close()
	if not before and only.is_empty():
		expect(types.size()==7,"all physical departures")
		expect(close_frames>0,"on camera")
	print("Departures ",checks-fail,"/",checks," exits ",encounters," families ",types.keys()," total ",total," peak ",peak," frames ",frames," near ",close_frames," depth ",earliest," relative extent ",tallest," captures ",shots)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
