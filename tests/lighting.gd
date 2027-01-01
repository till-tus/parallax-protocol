extends "res://tests/lab_views.gd"

# A fixed camera pair isolates only the light volumes. The rest of the
# replay checks moving reflections, chamber colour and live blast controls.
var pictures=false
var covered=0
var sampled=0
var n_decks=0
var maximum_error=.0
var hot=0
var peak=0.
var crossing=0
var poses=0
var levels=[]

func snap(name):
	if pictures:await shoot(name)

func image_diff(id,lamps):
	for n in lamps:n.visible=false
	for i in 12:await RenderingServer.frame_post_draw
	var before=root.get_texture().get_image()
	if pictures:before.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+"Dark.png"))
	for n in lamps:n.visible=true
	for i in 12:await RenderingServer.frame_post_draw
	var after=root.get_texture().get_image()
	if pictures:after.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+"Lit.png"))
	var lit=0
	var count=0
	var bright=0
	var total=.0
	var max_light=.0
	for y in range(0,after.get_height(),5):
		for x in range(0,after.get_width(),5):
			var a=before.get_pixel(x,y)
			var b=after.get_pixel(x,y)
			var diff=b.get_luminance()-a.get_luminance()
			if diff>.017:lit+=1
			if b.r>.984 and b.g>.984 and b.b>.984:bright+=1
			total+=diff
			count+=1
			max_light=maxf(max_light,diff)
	covered+=lit
	sampled+=count
	hot+=bright
	peak=maxf(peak,max_light)
	expect(bright<.05*count,"highlight headroom")
	expect(total/count<.108,"keep scenery visible")
	levels.append([id,snappedf(total/count,.0001),snappedf(lit*100./count,.01),snappedf(bright*100./count,.01)])

func windows(z,quality):
	var deck=m.world.stage
	var beams=deck.illumination.shafts
	expect(beams.size()==quality,"quality tier")
	for n in beams:
		expect(n.basis.determinant()>.0 and n.basis.z.normalized().is_equal_approx(deck.illumination.PATH.normalized()),"solar alignment")
	if beams.is_empty():return
	m.hud.visible=false
	m.vm.active(false)
	var edge=g.arena.edge
	var poses_q=[[g.arena.start+Y*1.56,Vector3(-edge*.77,4.647,-6.787)],[Vector3(-edge*.211,5.351,9.791),Vector3(-edge*.788,8.243,-4.427)],[Vector3(-edge*.751,10.253,1.228),Vector3(-edge+.463,11.715,-5.576)]]
	for i in poses_q.size():
		var pair=poses_q[i]
		camera.position=pair[0]
		camera.look_at(pair[1])
		await image_diff("q"+str(quality)+"z"+str(z)+"v"+str(i),beams)
	m.vm.active(true)

func receptor(z,mode):
	var deck=m.world.stage
	var d=deck.fixtures[mode]
	var id="source"+str(z)+str(mode)
	var illum=deck.illumination
	expect(illum.active_count==deck.fixtures.size(),"fixture count")
	expect(place_view(g.arena.blocks[mode],true,"experiment"),"operator approach")
	g.pos=camera.position
	g.pos.y=.0
	g.dir=g.eye().direction_to(d.f.p)
	camera.position=g.eye()
	camera.look_at(d.f.p)
	var fill=m.vm.fill
	for i in 44:
		m.vm.render(.0167,g,Vector2.ZERO,1.)
		m.world.render(.0167,false,1.)
	expect(fill.source==mode and fill.bounce.visible,"nearest fixture %s"%id)
	expect(fill.response==.0 and fill.daylight.light_energy>.0,"at rest")
	if z==2:
		var color=fill.bounce.light_color
		expect((color.r>color.b)==d.f.hot,"correct local tint")
	var facing=fill.daylight.position
	await snap(id+"Facing")
	var initial=g.dir
	for k in 48:
		g.dir=initial.rotated(Y,TAU*(k+1)/48.)
		camera.look_at(g.eye()+g.dir)
		m.vm.render(1./75.,g,Vector2.ZERO,1.)
		m.world.render(1./75.,false,1.)
		if z==0:
			var start=d.optical.to_global(d.optical.points[1])
			var end=d.optical.to_global(d.optical.endpoints[1])
			maximum_error=maxf(maximum_error,maxf(start.distance_to(illum.origins[mode]),end.distance_to(illum.receivers[mode])))
			expect(maximum_error<.0001,"reflected beam alignment")
		expect(fill.bounce.transform.is_finite() and fill.daylight.transform.is_finite(),"stable fill")
		if k==23:
			expect(fill.daylight.position.distance_to(facing)>.73,"view-relative light")
			await snap(id+"Back")
		if k%7==0:await RenderingServer.frame_post_draw
		poses+=1
	g.dir=initial
	g.cleared=false
	g.Laws.trigger(g,d.f)
	m.consume_events()
	for k in 8:
		g.Laws.tick(g,1./60.)
		m.vm.render(1./60.,g,Vector2.ZERO,1.)
		m.world.render(1./60.,false,1.)
	expect(illum.pulse[mode]>.37 and fill.response>.0,"light reaches hands and floor")
	await snap(id+"Discharge")
	m.world.flashes=false
	m.vm.flashes=false
	m.vm.render(.034,g,Vector2.ZERO,.0)
	m.world.render(.034,false,.0)
	expect(illum.pulse[mode]==.0 and fill.response==.0,"quiet reaction")
	for entry in m.world.effects:
		if entry[4] and entry[6]:expect(entry[6].get_shader_parameter("gain")==.0,"live shell suppressed")
	await snap(id+"Quiet")
	m.world.flashes=true
	m.vm.flashes=true
	g.cleared=true
	for i in 133:
		g.Laws.tick(g,.055)
		m.world.render(.055,false,1.)
	expect(m.world.wells.is_empty() and m.world.effects.is_empty(),"clean room")
	crossing+=1

func review(z,quality):
	m.profile.config.quality=quality
	m.use_settings()
	await setup(z,[0,5,1,7,3,6][z])
	m.hud.visible=false
	var deck=m.world.stage
	n_decks+=1
	expect(deck.get_node("KeyLight").shadow_contact_shadows_allow==(quality==2),"contact shadow tier")
	expect(not m.vm.full_view.get_node("KeyLight").shadow_contact_shadows_allow,"no duplicate weapon shadow pass")
	if z in [0,2,4]:await windows(z,quality)
	if quality==2:
		for i in (2 if z==2 else 1):await receptor(z,i)
	print("Floor ",z," q",quality," checks ",checks-fail,"/",checks)

func start():
	args=OS.get_cmdline_user_args()
	pictures="--all" in args
	tag=args[args.find("--tag")+1] if "--tag" in args else "sunQA"
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	camera=m.camera
	m.profile.config.subtitles=false
	for i in [0,1]:await review(0,i)
	for z in 6:await review(z,2)
	print("Light contribution ",levels)
	expect(covered>.017*sampled,"visible shafts")
	expect(crossing==7 and n_decks==8,"coverage")
	print("Lighting ",checks-fail,"/",checks," checks, samples ",sampled," lifted ",covered," >.984 ",hot," peak ",peak," beams ",maximum_error," m, ",poses," views, ",captured," stills")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
