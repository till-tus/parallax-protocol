extends "res://tests/collection.gd"
# Run the same Assault routines as a live attack, on an otherwise empty
# deck. Stop the sequence before a second windup. No enemies are damaged.
var chains=0
var count=0
var active=0
var releases=0
var healed=0
var checks_at=0
var styles={}
var q=""
var quiet_steps=0

func advance(b,dt):
	var g=m.g
	g.time+=dt
	g.world_time+=dt
	Sim.Assault.tick(g,b,dt)
	g.tick_orbs(dt,dt)
	g.tick_hazards(dt)
	for ev in g.events:m.world.event(ev)
	g.events.clear()
	m.world.render(dt,false,motion)
	frames+=1
	return m.world.bots[b.uid]

func stage(z,id):
	var g=m.g
	var boss=id in C.BOSS_IDS
	var normal=not quiet
	g.bots.clear()
	g.boss=null
	g.hazards.clear()
	g.orbs.clear()
	g.events.clear()
	g.cleared=false
	g.invuln=600.
	g.pos=Vector3(0,0.,13.366)
	var dist=8.381 if boss else (4.363 if id=="hop" else 6.113)
	var point=Vector3(0,0,g.pos.z-dist)
	var valid=false
	for i in 36:
		var rot=TAU*i/36.
		var dir=Vector3.BACK.rotated(Vector3.UP,rot)
		var starts=dir*(13.366 if i<18 else 11.341)
		var candidate=starts-dir*dist
		if not g.arena.free_point(starts,.4) or not g.arena.free_point(candidate,C.FOES[id].r+.12):continue
		if not g.arena.clear(candidate+Vector3.UP*1.1,starts+Vector3.UP*1.5,.1):continue
		g.pos=starts
		point=candidate
		valid=true
		break
	expect(valid,"clear sight line "+id)
	var b=g.spawn(id,point)
	b.spawn=.0
	b.cd=5.
	b.aux_cd=99.
	b.age=2.103
	b.facing=point.direction_to(g.pos)
	b.vel=Vector3.ZERO
	if boss:g.boss=b
	m.vm.active(false)
	m.hud.visible=false
	m.camera.position=g.eye()
	m.camera.fov=64.
	m.camera.look_at(b.center())
	m.world.flashes=normal
	m.world.render(.001,false,motion)
	var actor=m.world.bots[b.uid]
	actor.rotation.y=atan2(b.facing.x,b.facing.z)
	var cue=actor.cue
	var dt=1./72.
	expect(not cue.root.visible and not cue.marker.visible,"calm "+id)
	Sim.Assault.windup(g,b,true)
	var wind=b.wind
	var sampled=false
	var prefix=q+id+"_"
	var last_ratio=0.
	var waited=.0
	while b.wind>0.:
		var old=b.wind
		actor=advance(b,dt)
		waited+=dt
		expect(actor.pivot.global_transform.is_finite(),id+" transform")
		if b.wind>.0:
			active+=1
			expect(cue.loaded>=last_ratio and absf(cue.loaded-b.wind_ratio())<.001,id+" charge")
			last_ratio=cue.loaded
			if b.wind_ratio()>.346:expect(actor.alert_ring.visible and cue.root.visible,id+" legible")
			if b.wind_ratio()>.768 and not boss:expect(actor.warning.visible,id+" late alarm")
			if not sampled and b.wind_ratio()>.835:
				sampled=true
				styles[cue.gesture]=true
				if "--capture" in args and (normal or id in ["bull","snipe","iris","umbra"]):await picture(prefix+"primed",4)
			expect(old>b.wind,"wind decreases")
		if frames%6==0 and normal:await RenderingServer.frame_post_draw
		if frames-checks_at>380:break
	expect(sampled and absf(waited-wind)<dt*1.01,id+" real duration")
	if b.spawn<=0.:
		expect(cue.release>.923,id+" on release")
		releases+=1
	expect(not actor.warning.visible,id+" clear alarm")
	if "--capture" in args and normal:
		await picture(prefix+"fired",3)
	var guard=0
	var rest=false
	var burst_seen=false
	b.cd=5.
	while guard<260 and (b.burst>0 or b.charge>.0 or b.jumping>.0 or b.recover>0. or guard<21):
		guard+=1
		actor=advance(b,dt)
		if b.burst>0:
			chains+=1
			expect(cue.loaded>.19 and cue.rested<.047,id+" additional attack follows")
			if not burst_seen and "--capture" in args and normal and guard>=5:
				await picture(prefix+"followup",3)
				burst_seen=true
		elif b.recover>0. and b.charge<=0. and b.jumping<=.0 and b.spawn<=0.:
			if cue.rested>.52 and not rest:
				rest=true
				healed+=1
				if "--capture" in args and normal:await picture(prefix+"cool",3)
		expect(not actor.warning.visible and b.wind<=0.,id+" no duplicate warning")
		if guard%8==0:await RenderingServer.frame_post_draw
	expect(guard<260,id+" settles in time")
	for i in 25:actor=advance(b,dt)
	expect(not cue.root.visible and not cue.marker.visible and not actor.alert_ring.visible and cue.loaded==0. and cue.rested<.09,id+" reset "+str(cue.rested))
	if quiet:quiet_steps+=1
	checks_at=frames
	count+=1

func start():
	args=OS.get_cmdline_user_args()
	tag="tells_"
	if "--tag" in args:tag=args[args.find("--tag")+1]
	ledger=FileAccess.open("res://.work/%sviews.csv"%tag,FileAccess.WRITE)
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.profile.config.subtitles=false
	m.use_settings()
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	for z in CASES.size():
		await chamber(z)
		for reduced in [false,true]:
			if reduced and "--quick" in args:break
			quiet=reduced
			q="quiet_" if quiet else ""
			motion=0. if quiet else 1.
			m.profile.config.motion=motion
			m.profile.config.flashes=not quiet
			m.use_settings()
			for id in CASES[z]:
				if id in C.BOSS_IDS:await chamber(z,true)
				await stage(z,id)
			if not reduced:await chamber(z)
		print("Attack group ",z,"  ",checks-fail,"/",checks)
	ledger.close()
	expect(styles.size()==6,"six attack silhouettes")
	expect(count==26+quiet_steps and count==releases+count/26,"all releases except a teleport")
	expect(chains>84,"volleys")
	print("Attack cues ",checks-fail,"/",checks," sequences ",count," reduced ",quiet_steps," lead frames ",active," follow-ups ",chains," recovery ",healed," frames ",frames," images ",shots)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
