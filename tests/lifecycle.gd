extends SceneTree
# Session soak: exercise destruction of whole scenes, audio, HUD, weapon and
# quality transitions. Use identical cycles to separate caches from leaks.
const Main=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const G=preload("res://game/combat.gd")
const K=preload("res://world/kit.gd")
var m
var checks:=0
var bad:=0
var step_count:=0
var orphan_count=0

func _init():call_deferred("test")

func check(yes:bool,what:String):
	checks+=1
	if yes:return
	bad+=1
	if bad<=10:printerr("FAIL ",what)

func draw(n=1):
	for j in n:await RenderingServer.frame_post_draw

func flow(index):
	m.selected_hero=index%8
	m.paint=index%9
	m.profile.config.quality=index%3
	m.profile.config.motion=.0 if index%4==0 else .9
	m.profile.config.flashes=index%3!=0
	m.use_settings()
	m.mode="seed"
	m.seed_text=str(321781+index*29)
	m.deploy()
	check(m.g and m.run.hero==index%8 and m.vm.surface.visible,"ready")
	var r=m.run
	r.itinerary[1]=index%6
	r.enter_sector(1)
	r.access(C.KEEPSAKES.keys())
	r.equip(C.KEEPSAKES.keys()[index%C.KEEPSAKES.size()])
	if index%3:r.equip(C.STARTING_KEEPSAKES[(index+1)%5])
	var id=C.ARSENALS[r.hero][1+index%3]
	r.add_gun(id)
	r.fit(id,"drive")
	m.enter_room()
	m.g.invuln=300.
	for j in 128:
		var action=G.FIRE
		if j==18:action|=G.DASH
		if j==38:action|=G.SWAP
		if j==68:action|=G.POWER
		if j==97:action|=G.RELOAD
		m.yaw=sin(j*.012)*.49
		m.step_game(1./60.,Vector2(.6,-.27),action)
		step_count+=1
		if j%14==1:await draw()
		if j==103:
			m.pause_game()
			await draw(2)
			check(m.vm.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED and m.vm.surface.visible,"reuse last weapon frame on pause")
			var world=m.world
			var hp=r.hp
			var state=m.g.rng.state
			m.act("settings")
			m.act("cycle_quality")
			m.back()
			m.act("resume")
			check(m.vm.vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume weapon animation")
			check(m.phase=="play" and m.g.rng.state==state and m.run.hp==hp,"video change resumes without sim change")
			check(not is_instance_valid(world) and m.world and m.vm.quality==m.profile.config.quality,"quality rebuild")
	check(m.vm.version==r.loadout_version and m.vm.hero==r.hero and m.vm.chains.size()==r.pendants().size(),"current suit and dangling charms")
	for link in m.vm.chains:
		check(link.charm_id in r.pendants() and link.rings.size()==7,"one swivel per physical charm")
	if m.vm.chains.size()==2:
		var first=m.vm.chains[0]
		var second=m.vm.chains[1]
		m.vm.on_event({"tag":"charm","id":first.charm_id})
		check(first.remaining==.42 and first.pin.position.distance_to(second.pin.position)>.116,"independent receivers")
	m.pause_game()
	m.act("save_exit")
	var data=m.profile.lab().data
	m.act("continue")
	check(m.phase=="pause" and m.profile.lab().data==data and m.g.run.code==r.code,"resume")
	m.act("retire")
	m.act("confirm")
	check(m.phase=="lost" and m.profile.saved.is_empty(),"retire")
	m.act("home")
	await draw(3)
	check(m.g==null and not m.world and m.phase=="home" and not m.vm.surface.visible,"release active scene")
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)<=orphan_count,"no orphan nodes")
	check(K.meshes.size()<2400,"transient mesh bound")

func test():
	var args=OS.get_cmdline_user_args()
	var passes=int(args[args.find("--cycles")+1]) if "--cycles" in args else 3
	var initial_buses=AudioServer.bus_count
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.profile.stats.victories=8
	m.profile.stats.stations=m.C.NIKO_GOAL
	m.profile.stats.max_guardians=5
	m.profile.stats.kills=500
	m.profile.stats.champions=[1,1,1,1,1,1]
	m.profile.stats.wins=[1,1,1,1,1,1,1,1]
	m.profile.stats.hard_wins=1
	m.profile.stats.redline_wins=1
	m.profile.stats.best_wave=20
	await draw(5)
	orphan_count=Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var baseline=0
	for j in passes:
		seed(104592)
		for index in 12:await flow(index)
		await draw(7)
		var total=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var peak=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.
		if j==0:baseline=total
		print("Cycle ",j+1," nodes ",total," orphan ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," materials ",K.mats.size()," meshes ",K.meshes.size()," GPU MiB ",snappedf(peak,.1)," pending ",m.profile.saved.size())
		check(total<=baseline+4,"stable active node count")
		check(m.profile.stats.records.size()==m.Profile.MAX_RECORDS,"bounded history")
	m.audio.shutdown()
	await m.drain_audio()
	m.free()
	await draw(3)
	check(AudioServer.bus_count==initial_buses,"audio buses released")
	print("LIFECYCLE ",checks-bad,"/",checks," checks, ",12*passes," sessions, ",step_count," live steps")
	quit(1 if bad>0 else 0)
