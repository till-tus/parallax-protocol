extends SceneTree
# Scripted camera checks for actual guardian entrances, phases, elemental
# reactions, linked wards and the reduced flash/motion variants.
const Game=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
var m
var g
var args
var checks=0
var fail=0
var shots=0
var prefix="test"
var timings=[]
var tag=""

func _init():call_deferred("start")

func expect(value,what):
	checks+=1
	if value:return
	fail+=1
	if fail<9:print("FAIL ",tag," ",what)

func shoot(id,n=3):
	for j in n:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png(ProjectSettings.globalize_path("res://.work/"+prefix+tag+"_"+str(id)+".png"))
	shots+=1

func setup(z,rc=0):
	var r=Run.new()
	r.start(378210+z,rc%8,0,false)
	r.itinerary[1]=z
	r.enter_sector(1)
	for c in r.cells:
		if c.kind=="boss":
			r.enter_cell(c.index,2)
			break
	r.access(C.KEEPSAKES.keys())
	r.equip(C.KEEPSAKES.keys()[z%C.KEEPSAKES.size()])
	m.vm.version=-1
	m.run=r
	m.enter_room()
	m.saved_in=100000
	g=m.g
	g.invuln=600.
	m.pitch=.054
	m.yaw=0.
	m.hud.logo_t=0.
	m.hud.stage_t=0.

func guardian(z,reduced):
	tag=("quiet" if reduced else "intro")+str(z)
	m.profile.config.flashes=not reduced
	m.profile.config.motion=.0 if reduced else 1.
	m.use_settings()
	setup(z,z)
	g.begin()
	for i in 267:
		if i==114:
			var b=g.boss
			expect(b!=null and b.ready(),"ready")
			b.cd=1.97
			b.hp=b.max_hp*.63
		if i==197 and g.boss:
			g.boss.hp=g.boss.max_hp*.30
		var clock=Time.get_ticks_usec()
		m.step_game(1./54,Vector2.ZERO,0)
		timings.append((Time.get_ticks_usec()-clock)*.001)
		if i==52:expect(g.boss and m.world.bots[g.boss.uid].condition.entrance.visible,"forming")
		if i==130:expect(g.boss and g.boss.phase==2 and g.linked_count>0,"second phase")
		if i==226:expect(g.boss and g.boss.phase==3 and g.linked_count>0,"final phase")
		if i in [31,57,104,138,226,257]:
			await shoot(i)
		elif i%4==0:await RenderingServer.frame_post_draw
	expect(m.phase=="play","still active")

func states(z):
	tag="status"+str(z)
	setup(z,z)
	m.hud.visible=false
	m.vm.active(false)
	m.camera.position=Vector3(0,1.683,12.95)
	m.camera.look_at(Vector3(0,1.157,7.88))
	m.camera.fov=49.
	g.started=true
	g.cleared=true
	var ids=[["buzz","facet","dart"],["gauss","flux","dipole"],["rime","wisp","guard"],["gyro","well","bull"],["drum","chime","echo"],["vessel","eclipse","snipe"]][z]
	for j in 3:
		var b=g.spawn(ids[j],Vector3((j-1)*3.073,0,(7.913 if j==1 else 7.044)))
		b.spawn=0.
		b.pos.y=maxf(.0,1.242-b.height*.5)
		b.facing=Vector3(0,0,1)
		b.max_hp=10000.
		b.hp=b.max_hp
	for i in 149:
		for j in 3:
			var b=g.bots[j]
			b.age+=.015
			if i in [21,65,112]:
				b.flash=0.
				b.slow=0.
				b.locked_ice=0.
				b.freeze=0.
				b.burn=0.
				b.charged=0.
				b.vibration_hits=0
				match (j+(0 if i==21 else (1 if i==65 else 2)))%3:
					0:
						g.Reactions.chill(b,3.,1.4)
						b.locked_ice=1.
					1:g.Reactions.ignite(b,5.)
					2:b.charged=3.
				if i==112:b.vibration_hits=j+1
			if i==50:b.flash=.12
			if i==51:b.flash=.0
		m.world.render(.015,false,1.)
		if i in [15,43,50,91,144]:
			await shoot(i)
			for b in g.bots:
				var skin=m.world.bots[b.uid].condition
				expect(skin.display.size()>0,"has surfaces "+b.kind)
				expect(skin.standing==(i>15),"material active")
				expect(skin.crystal.visible==(b.freeze>0),"ice")
				expect(skin.steam.visible==(b.burn>0),"heat")
				expect(skin.sparks.visible==(b.charged>0),"charge")
		elif i%5==0:await RenderingServer.frame_post_draw
	m.vm.active(true)
	m.hud.visible=true
	m.camera.fov=72

func start():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:prefix=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	for z in 6:
		if "--one" in args and z>0:continue
		if "--intro" not in args:await states(z)
		if "--states" not in args:
			await guardian(z,false)
			if z in [0,5] or "--all" in args:await guardian(z,true)
		print("Inspected ",C.ZONES[z].name)
		m.profile.config.flashes=true
		m.profile.config.motion=1.
		m.use_settings()
	if not timings.is_empty():
		timings.sort()
		print("Gameplay simulation, view and HUD p95 ",timings[floori(timings.size()*.95)]," ms")
	print("Guardians and material response ",checks-fail,"/",checks," captures ",shots)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
