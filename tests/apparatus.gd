extends "res://tests/lab_views.gd"

# Exercise the live display chain from the simulation through the room,
# including one last-hit discharge and a paid transaction on a service deck.
var capture=false
var triggered=0
var rest=0
var samples=0
var well_checks=0
var trades=0
var launches=0

func photograph(id):
	if capture:await shoot(id)

func ready(z,style,seed_number=166677,category="combat"):
	m.profile.config.motion=1.
	m.profile.config.flashes=true
	m.world.flashes=true
	m.yaw=.0
	m.pitch=.0
	await setup(z,style,seed_number,category)
	m.hud.visible=false
	m.vm.active(false)
	m.world.flashes=true

func device(device_node,z,quiet):
	var stage=m.world.stage
	var d=device_node
	var latch=d.latch
	var index=d.f.index
	var name=str(z)+("hot" if z==2 and d.f.hot else "")
	var t=g.Laws.PERIODS[z]
	var motion=.0 if quiet else 1.
	m.world.flashes=not quiet
	g.cleared=false
	g.started=true
	g.wave_wait=60.
	for frame in 44:m.world.render(1./60.,false,motion)
	var start_time=d.clock
	var world_time=stage.animation_clock
	var hit=g.Laws.intersect(g,d.f.p+Z*d.f.r*1.04,d.f.p)
	expect(hit!=null and hit.index==index,"device collision")
	g.Laws.trigger(g,d.f)
	m.consume_events()
	expect(g.device_timers[index]==t,"timer armed")
	if quiet:rest+=1
	else:triggered+=1
	var max_lift=.0
	var max_output=.0
	var max_gain=.0
	var last_charge=.0
	var vented=false
	for k in 199:
		var dt=t/181.
		g.Laws.tick(g,dt)
		m.world.render(dt,false,motion)
		samples+=1
		var charge=clampf(1.-g.device_timers[index]/t,.0,1.)
		expect(d.recharge>=last_charge and is_equal_approx(charge,d.recharge),"monotonic")
		expect(latch.sealed==(g.device_timers[index]>0.),"interlock")
		expect(is_equal_approx(d.recharge,latch.line.get_shader_parameter("charge")),"front meters")
		expect(is_equal_approx(d.recharge,d.makeup.dial.get_shader_parameter("charge")),"top dial")
		for mat in stage.rigs.material:expect(is_equal_approx(d.recharge,mat.get_shader_parameter("charge")),"wall traces")
		for mat in stage.rigs.capillaries:expect(is_equal_approx(d.recharge,mat.get_shader_parameter("charge")),"capillary")
		for leaf in latch.shutters:
			expect(leaf.global_transform.is_finite(),"servo transform")
			expect(leaf.rotation.x>-.23 and leaf.rotation.x<1.46,"stay within hinge travel")
		if z==2:
			for n in d.makeup.clouds:vented=vented or n.visible
		if z in [3,5] and not g.fields.is_empty():
			var f=g.fields[0]
			var well=m.world.wells[f.id]
			expect(well.mounted and not well.projection,"no second superimposed aperture")
			well_checks+=1
		if quiet:
			expect(d.clock==start_time and stage.animation_clock==world_time,"zero motion")
			expect(d.flux==.0 and latch.lift==.0 and latch.release==.0,"quiet actuator")
		max_lift=maxf(max_lift,latch.lift)
		max_output=maxf(max_output,latch.release)
		max_gain=maxf(max_gain,d.flux)
		last_charge=charge
		if k%19==0:await RenderingServer.frame_post_draw
		if k in [6,41,95,193] and not quiet:await photograph(name+"_"+str(k))
		if quiet and k==79:await photograph(name+"_quiet")
	expect(latch.ready_time>.28 and latch.lift<.01 and d.active>.98,"recovered")
	expect(d.recharge==1. and g.device_timers[index]==.0,"charged")
	if not quiet:
		expect(max_lift>1. and max_output>.6 and max_gain>.5,"kick, overshoot, settle")
		if z==2:expect(vented,"vents on release")
	else:expect(not vented,"no idle vents")
	g.cleared=true

func end_of_room(d):
	g.cleared=false
	g.started=true
	g.Laws.trigger(g,d.f)
	g.clear_room()
	expect(g.cleared and g.device_timers[0]>.0,"discharge clears room")
	var count=g.run.reactions
	for k in 133:
		g.step(.041,Vector2.ZERO,Vector3.FORWARD,0)
		m.world.render(.041,true,1.)
		if k%13==0:await RenderingServer.frame_post_draw
	expect(g.device_timers[0]==.0 and d.recharge==1. and d.latch.lift==.0,"settled after clear")
	g.Laws.trigger(g,d.f)
	expect(g.run.reactions==count,"no reward farm")
	g.events.clear()

func portable():
	var p=g.arena.start+Y*1.71+Vector3.FORWARD*4.74
	g.Laws.well(g,p,3.,false,7.81)
	var f=g.fields[-1]
	camera.position=g.arena.start+Y*1.673
	camera.look_at(p)
	for i in 12:
		f.charge=i
		g.Laws.tick(g,.1)
		m.world.render(.1,true,1.)
		var well=m.world.wells[f.id]
		expect(not well.mounted and well.projection,"portable emitter")
		expect(well.powered==mini(9,i),"charges")
		var n=0
		for lamp in well.lamps:
			if lamp.visible:n+=1
		expect(n==well.powered,"collector array")
		if i in [3,11]:await photograph("well"+str(i))
	for k in 21:
		g.Laws.tick(g,.1)
		m.world.render(.1,true,1.)
	expect(m.world.wells.is_empty(),"released")

func pad_test(quiet):
	var deck=m.world.stage
	expect(not deck.pads.is_empty(),"pad spawned")
	var p=deck.pads[0]
	m.profile.config.motion=.0 if quiet else 1.
	m.world.flashes=not quiet
	g.pos=p.position
	g.grounded=true
	g.vel=Vector3.ZERO
	g.pad_lock=.0
	var touched=false
	var prior=-1
	var high=.0
	for k in 102:
		if k==7:g.pos.x+=2.573
		m.step_game(1./60.,Vector2.ZERO,0)
		expect(p.charge>=prior and p.charge<=1.,"fills continuously")
		expect(p.available==(g.pad_lock<=.0),"launch availability")
		for n in deck.pads:
			expect(n.charge==p.charge and n.lift_icon.visible==n.available,"shared lockout")
			if k in [9,40,101]:
				expect(n.wave.visible==(not quiet and (k==101 or (k==9 and n==p))),"floating ring on launch and ready")
			if n!=p or quiet:expect(is_equal_approx(n.rim.position.y,n.RING_HEIGHT),"only fired ring moves")
		prior=p.charge
		if p.rim.position.y>p.RING_HEIGHT+.01:touched=true
		high=maxf(high,g.pos.y)
		if k%11==0:await RenderingServer.frame_post_draw
		if k in [9,40,101] and not quiet:
			camera.position=p.position+Y*1.736-p.position.normalized()*3.109
			camera.look_at(p.position+Y*.341)
			await photograph("launch"+str(k))
	expect(touched!=quiet and p.available and p.charge==1.,"launch and recover")
	expect(high>2.65 and g.last_pad>0.,"physical trajectory")
	launches+=1

func service(id,z):
	await ready(z,9,378596,id)
	var s=m.world.stage.service_desk
	g.pos=Z*4.319
	m.pitch=.171
	g.run.hp=34
	g.run.tickets=245
	for i in 36:m.step_game(1./60.,Vector2.ZERO,0)
	expect(g.at_service(),"walk up")
	await photograph(id+"Start")
	m.interact()
	if id=="supply":
		expect(m.phase=="shop","visit")
		m.act("pick_2")
		m.act("back")
		expect(g.run.purchases==1 and g.run.hp==66 and g.run.tickets==196,"paid medical purchase")
		trades+=1
	elif id=="archive":
		expect(m.phase=="map" and g.run.cells.all(func(room):return room.seen),"archive maps sector")
		m.act("back")
		expect(g.run.charms.is_empty(),"no free finding")
	else:expect(g.run.hp==82,"treated")
	expect(m.phase=="play","return to play")
	for k in 98:
		m.step_game(1./60.,Vector2.ZERO,0)
		if k<23:
			expect(s.receipt<.47,"shows acknowledgement")
			if id=="supply":
				expect(s.happy[0].visible and not s.pupils[0].visible,"visor confirmation")
		if k in [12,25,48,97]:await photograph(id+str(k))
		if k%12==0:await RenderingServer.frame_post_draw
	if id=="supply":expect(s.pupils[0].visible and not s.happy[0].visible,"ready for next visitor")
	else:expect(s.retired>.98 and s.occupied,"spent")

func start():
	args=OS.get_cmdline_user_args()
	capture="--all" in args
	tag=args[args.find("--tag")+1] if "--tag" in args else "labQA"
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	camera=m.camera
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	for z in 6:
		await ready(z,[0,5,1,7,3,6][z])
		camera.fov=65.
		for index in (2 if z==2 else 1):
			var d=m.world.stage.fixtures[index]
			expect(place_view(g.arena.blocks[index],false,"experiment"),"accessible")
			camera.look_at(d.f.p-Y*.581)
			await device(d,z,false)
			await device(d,z,true)
		if z==0:
			m.world.flashes=true
			await end_of_room(m.world.stage.fixtures[0])
			await portable()
			await pad_test(false)
			await pad_test(true)
		print("Instrument ",z," ",checks-fail,"/",checks)
	for z in 3:await service(["supply","archive","clinic"][z],z)
	print("Apparatus ",checks-fail,"/",checks," activations ",triggered," reduced ",rest," frames ",samples," wells ",well_checks," lifts ",launches," trades ",trades," images ",captured)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail or triggered!=7 or rest!=7 or trades!=1 or launches!=2 else 0)
