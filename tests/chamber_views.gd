extends "res://tests/lab_views.gd"

# Render real seeded chambers from the entry, a second firing lane and
# above the deck. Check powered effects in every discipline.
func open_chamber(zone:int,shape:String):
	var r=Run.new()
	m.run=r
	r.start(342561,0,0,false)
	r.itinerary[1]=zone
	r.enter_sector(1)
	for c in r.cells:
		if c.get("shape","lab")!=shape:continue
		if shape=="lab" and (c.kind!="combat" or r.Sector.has_instruments(c)):continue
		r.enter_cell(c.index,c.links.keys()[0])
		break
	m.enter_room()
	m.saved_in=100000
	g=m.g
	g.started=true
	g.wave_wait=60.
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	m.hud.visible=false
	m.vm.active(false)
	expect(g.arena.shape==shape,"found "+shape)
	expect(g.arena.fixtures.size()==(2 if shape=="reactor" else 0),"fixtures in "+shape)
	print("View ",r.code," ",zone," ",r.cell().code," ",r.room_name()," ",r.entry)
	for j in 35:m.step_game(1./60.,Vector2.ZERO,0)
	for j in 4:await RenderingServer.frame_post_draw

func start():
	args=OS.get_cmdline_user_args()
	tag="chamber_"
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.mode="seed"
	m.seed_text="342561"
	m.deploy()
	camera=m.camera
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	for shape in ["bridge","warehouse","reactor","lab"]:
		await open_chamber(0,shape)
		var a=g.arena
		var center=Y*(3.25 if shape=="reactor" else 1.42)
		position_camera(g.eye(),center)
		await shoot(shape+"_entry")
		var side=Vector3.RIGHT.rotated(Y,-a.orientation*PI*.5)
		var forward=Vector3.FORWARD.rotated(Y,-a.orientation*PI*.5)
		position_camera(Y*10.4-forward*16.+side*2.,center+forward*3.)
		await shoot(shape+"_top")
		if shape=="bridge":
			var panels=0
			for child in m.world.stage.plinth.find_children("*","MeshInstance3D",true,false):
				if child.material_override!=m.world.stage.floor_material:continue
				expect((child.layers & m.world.stage.Discharge.FieldMark.DECK_LAYER)!=0,"bridge deck receives projected fields")
				panels+=1
			expect(panels>=3,"separate deck panels around open shafts")
			position_camera(Y*1.6-forward*5.,Y*.1+side*7.)
			await shoot("bridge_rail")
		if shape=="warehouse":
			position_camera(Y*1.62+side*10.-forward*4.,Y*2.7+side*9.+forward*8.)
			await shoot("warehouse_aisle")
	for zone in 6:
		await open_chamber(zone,"reactor")
		var a=g.arena
		var f=a.fixtures[0]
		if zone==2 and f.hot:f=a.fixtures[1]
		var side=f.base.normalized().cross(Y)
		var at=f.base+side*8.6+f.base.normalized()*2.2
		g.pos=at
		g.dir=g.eye().direction_to(f.p)
		position_camera(g.eye(),f.p)
		var e=g.spawn("dart",f.base-side*5.)
		e.spawn=0.
		g.Laws.trigger(g,f,g.dir)
		if zone==4:
			g.dir=g.eye().direction_to(e.center())
			g.Laws.Experiments.record(g,"popper",26.)
		for i in 48:
			g.Laws.tick(g,1./60.)
			m.world.render(1./60.,false,1.)
		position_camera(g.eye()+Y*1.73,f.p)
		expect(m.world.stage.discharges[f.index].visible,"powered "+str(zone))
		await shoot("active"+str(zone))
		if zone==0:
			position_camera(g.eye(),f.p)
			await shoot("beam_sight")
		if zone in [1,2]:
			var mark=m.world.stage.discharges[f.index].imprint
			expect(mark is Decal and mark.is_visible_in_tree() and not mark.reversed,"initial polarity")
			var initial=mark.last_frame
			var stamp=mark.texture_emission
			g.Laws.trigger(g,a.fixtures[1-f.index] if zone==2 else f,g.dir)
			for i in 20:
				g.Laws.tick(g,1./60.)
				m.world.render(1./60.,false,1.)
			await shoot("switch"+str(zone))
			expect(mark.last_frame!=initial and mark.reversed,"reversed field")
			expect(mark.texture_emission==stamp and stamp is DrawableTexture2D,"reuse decal texture")
			m.world.flashes=false
			m.world.render(.03,false,0.)
			expect(mark.emission_energy<.5 and mark.last_frame==0,"quiet field markings")
			m.world.flashes=true
		for i in 97:g.Laws.tick(g,.06)
		m.world.render(.03,false,0.)
		expect(not m.world.stage.discharges[f.index].visible,"retired "+str(zone))
	print("Chamber views ",checks-fail,"/",checks," checks, ",captured," pictures")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
