extends SceneTree
# Continuum stage, fire sequences, mode transitions and award handling.
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Loop=preload("res://game/continuum.gd")
var m
var checks=0
var failures=0
var count=0
var tag="cv"
var quick=false
var all=false
var quiet=false
var args
var elapsed=0

func _init():call_deferred("test")

func expect(condition,what):
	checks+=1
	if condition:return
	failures+=1
	if failures<=9:printerr("FAIL ",what)

func shoot(id,frames=4):
	if m.phase!="play":
		for i in 16:m.menu.update(.025)
	for i in frames:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	if quick:pic.resize(800,450,Image.INTERPOLATE_LANCZOS)
	pic.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+".png"))
	count+=1

func tick(frames,buttons=0,move=Vector2.ZERO):
	for i in frames:
		if m.phase!="play":return
		m.step_game(1./60.,move,buttons)
		elapsed+=1
		if elapsed%11==0:await RenderingServer.frame_post_draw

func start_arena(z,rank):
	m.mode="continuum"
	m.selected_hero=(z+3)%8
	m.paint=z+2
	m.run=Run.new()
	var r=m.run
	r.start(285628+z*131,m.selected_hero,1,false,m.paint,{"vital":4,"power":3},"continuum")
	r.access(C.KEEPSAKES.keys())
	r.equip(C.KEEPSAKES.keys()[z%C.KEEPSAKES.size()])
	r._install_gun(C.GUNS.keys()[z+3])
	r.endless_wave=rank*5
	r.clears=rank*5
	r.endless_phases[rank%6]=z
	Loop.open_arena(r)
	m.vm.version=-1
	m.enter_room()
	m.g.invuln=800.
	m.g.pos=Vector3(0,0,14.61)
	m.pitch=-.027
	m.yaw=0.
	m.hud.stage_t=0.
	m.hud.logo_t=0.
	m.profile.config.subtitles=false
	m.saved_in=10000.
	await tick(86)
	expect(m.world.stage.loop_stage!=null and m.run.zone()==z,"correct arena")
	expect(m.world.stage.doors.is_empty(),"no exit")
	await shoot("stage"+str(z))
	await tick(52)
	var g=m.g
	expect(not g.relay.is_empty(),"charge pattern")
	if g.relay.is_empty():return
	g.relay.shape=z
	g.relay.length=Loop.SHOTS[z]+2
	g.relay.arms=Loop.SPOKES[z]
	g.relay.p=Vector3(0,.978,1.8)
	g.relay.aim=Vector3.BACK
	g.relay.timer=.723
	g.relay.uid+=100000
	await tick(21)
	m.pitch=-.125
	await tick(10)
	var node=m.world.stage.loop_stage
	expect(node.project.visible and node.beam.visible,"telegraph visible")
	await shoot("warning"+str(z))
	m.pitch=-.065
	for j in 128:
		await tick(1,Sim.FIRE if j in [16,17,18,19,64] else 0)
		if j in [36,72,114]:await shoot("spray"+str(z)+"_"+str(j))
		if j==43:
			var hostiles=0
			for b in g.orbs:
				if b.kind=="pulse":hostiles+=1
			expect(hostiles>0,"active bullets")
	m.camera.position=Vector3(-3.1,10.43,8.52)
	m.camera.look_at(Vector3(0.,1.4,1.71))
	m.hud.visible=false
	m.vm.active(false)
	await shoot("over"+str(z))
	m.hud.visible=true
	m.vm.active(true)

func finish_offer(w):
	expect(m.phase=="reward","visible upgrade")
	m.act("save_exit")
	m.act("continue")
	expect(m.phase=="reward" and m.g.cleared,"continue draft")
	if w<=5:await shoot("draft"+str(w))
	for step in 7:
		if m.phase=="play":break
		if m.phase=="reward":
			m.act("pick_0")
		elif m.phase=="shop":
			if w==5:await shoot("store")
			if m.offers.can_buy(1):m.act("pick_1")
			if m.phase=="swap_gun":m.act("replace_0")
			m.act("back")
		elif m.phase in ["replace","swap_gun"]:m.act("replace_0")
		else:
			expect(false,"unknown menu "+m.phase)
			break
	expect(m.phase=="play" and m.run.endless_wave==w and not m.g.cleared,"resume after draft "+str(w))

func flow():
	m.home()
	# The art fixtures may already have set a higher best than this route.
	var prior_best=m.profile.stats.best_wave
	m.profile.saved={}
	m.profile.config.subtitles=true
	m.act("new")
	m.selected_hero=0
	m.act("continuum")
	m.act("deploy")
	expect(m.phase=="play" and m.run.endless,"deploy arena mode")
	expect(m.audio.track_id=="continuum","arena score")
	for w in range(1,12):
		m.g.invuln=999.
		await tick(128)
		if w==1 or w==6:
			await shoot("play"+str(w))
			m.act("map")
			await shoot("kit"+str(w))
			m.act("back")
		if w in [2,5,10]:
			await tick(131)
			if w==5:expect(m.audio.track_id=="umbra","guardian score")
			await shoot("fight"+str(w))
			m.pause_game()
			if w==2:await shoot("pause")
			m.act("save_exit")
			if w==2:await shoot("saved")
			m.act("continue")
			expect(m.phase=="pause","resume suspended")
			m.act("resume")
			expect(m.run.room==w and not m.g.bots.is_empty(),"restored live wave "+str(w))
		for j in 9:
			for b in m.g.bots:b.hp=0.
			await tick(1)
			if m.g.cleared or m.g.wave_wait>0:break
		expect(m.run.endless_wave==w,"wave "+str(w))
		if w==1 or w%5 in [3,0]:
			await tick(113)
			await finish_offer(w)
		if failures>=4:return
	await tick(144)
	m.g.invuln=0.
	m.g.guard=0
	m.g.hurt(9999,Vector3.ZERO,"Spiral relay")
	await tick(2)
	expect(m.phase=="lost" and m.profile.saved.is_empty(),"arena debrief")
	expect(m.profile.stats.best_wave==maxi(prior_best,11),"arena best never regresses")
	expect(m.profile.stats.arena_records.size()==1 and m.profile.stats.arena_records[0].wave==11,"records this run independently")
	await shoot("lost")
	m.act("retry")
	expect(m.run.endless and m.run.endless_wave==0,"repeat arena")
	m.pause_game()
	m.act("retire")
	m.act("confirm")
	m.act("home")
	m.act("records")
	await shoot("records")
	m.act("board_1")
	await shoot("board")
	m.act("back")
	m.act("new")
	m.act("redline")
	await shoot("redcrew")
	m.act("deploy")
	expect(m.run.anomaly==1 and m.run.difficulty>=1,"launch redline")
	m.g.invuln=999.
	await tick(165)
	await shoot("red")
	m.pause_game()
	m.act("save_exit")
	m.act("continue")
	m.act("resume")
	expect(m.run.mode()=="redline" and m.phase=="play" and m.run.mutator!="","resume redline")
	await tick(61)
	await shoot("red2")

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	quick="--quick" in args
	all="--all" in args
	quiet="--quiet" in args
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.mode="continuum"
	m.deploy()
	expect(m.g==null and m.phase=="home","fresh lock")
	m.profile.stats.victories=1
	m.profile.stats.stations=90
	m.profile.stats.champions=[1,1,1,1,1,1]
	m.profile.stats.max_guardians=5
	if quiet:
		m.profile.config.motion=0.
		m.profile.config.flashes=false
		m.use_settings()
	if "--flow" not in args:
		for z in (range(6) if all else [0,4]):
			await start_arena(z,1+z)
	if "--art" not in args:await flow()
	print("Arena UI ",checks-failures,"/",checks," checks, ",count," GPU captures, ",elapsed," game frames")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if failures>0 else 0)
