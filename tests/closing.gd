extends SceneTree
# Exit the native game while GPU work and/or audio are still in flight.
# The same external script can run against the embedded Windows pack.
const Main=preload("res://game/main.gd")
const G=preload("res://game/combat.gd")
const Logbook=preload("res://game/profile.gd")
var m
var mode="lost"
var bad=0
var checks=0

func _init():call_deferred("test")

func expect(ok,label):
	checks+=1
	if not ok:
		bad+=1
		printerr("FAIL ",label)

func fight():
	var r=m.Run.new()
	m.run=r
	m.mode="continuum"
	m.selected_hero=7
	m.difficulty=1
	m.profile.stats.victories=1
	m.profile.begin_run(true)
	r.start(172554,7,1,false,0,{"vital":6,"power":6},"continuum")
	r.equip("micro")
	r.equip("glass")
	r.fit(r.gun(),"feed")
	r.endless_wave=19
	r.clears=19
	r.endless_phases[3]=4
	G.Continuum.open_arena(r)
	for key in ["star","mint","shield","wing","release","crown","egg"]:
		r.add_charm(key)
	m.vm.version=-1
	m.enter_room()
	m.g.wave=4
	m.g.invuln=600.
	for frame in 336:
		var action=G.FIRE if frame>116 else 0
		if frame==276:action|=G.POWER
		m.yaw=.39*sin(frame*.012)
		m.step_game(1./60.,Vector2(.44,-.15),action)
		if frame%12==1:await RenderingServer.frame_post_draw
	expect(m.phase=="play" and m.g.boss and m.g.boss.hp>0,"fighting")
	expect(m.g.orbs.size()>5,"active projectiles")
	if mode=="lost":
		m.g.invuln=0.
		m.g.hurt(9999,Vector3.ZERO,"choir")
		m.step_game(1./60.,Vector2.ZERO,0)
		expect(m.phase=="lost" and m.g.failed,"lost to guardian")
	elif mode=="pause":m.pause_game()
	elif mode=="map":m.open_map()
	expect(m.phase==mode,"in "+mode)
	if mode!="play":
		for f in 14:m.menu.update(.028)
		for f in 4:await RenderingServer.frame_post_draw

func test():
	var args=OS.get_cmdline_user_args()
	if "--at" in args:mode=args[args.find("--at")+1]
	var base=ProjectSettings.globalize_path("res://.work")
	if "--out" in args:base=args[args.find("--out")+1].replace("\\","/").trim_suffix("/")
	if not base.ends_with("/.work") or not DirAccess.dir_exists_absolute(base) or mode not in ["home","play","pause","map","lost"]:
		printerr("FAIL isolated test path or screen")
		quit(1)
		return
	m=Main.new()
	m.testing=true
	root.add_child(m)
	var filename=base.path_join("check_exit_"+mode+".sav")
	m.profile.file_name=filename
	m.profile.memory_only=false
	m.profile.config.look=.00365
	if "--quiet-video" in args:
		m.profile.config.quality=0
		m.profile.config.motion=0.
		m.profile.config.flashes=false
		m.use_settings()
	for f in 10:await RenderingServer.frame_post_draw
	if mode!="home":await fight()
	var active=m.g.orbs.size() if m.g else 0
	expect(not m.audio.quiet,"mixer started")
	# Route the same close callback as a window close, then inspect the
	# new profile while the last sounds exit. A second request is harmless.
	m.testing=false
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	m.testing=true
	expect(m.quitting,"closing")
	expect(m.audio.quiet,"mixer stopped")
	var readback=Logbook.new()
	readback.file_name=filename
	readback.read()
	expect(readback.config.look==m.profile.config.look,"preferences")
	if mode=="lost":
		expect(readback.stats.arena_records.size()==1 and readback.saved.is_empty(),"loss once")
		expect(readback.stats.best_wave==19,"score")
	elif mode=="home":
		expect(readback.stats.attempts==0 and readback.saved.is_empty(),"clean title exit")
	else:
		var restored=readback.restore()
		expect(restored and restored.orbs.size()==active and restored.boss and restored.run.endless_wave==19,"restorable guardian")
		expect(restored and m.g.rng.state==restored.rng.state and m.run.shots==restored.run.shots and m.g.pos==restored.pos,"exact shot state")
	print("CLOSE ",mode," ",checks-bad,"/",checks," checks, ",active," in-flight shots, ",filename)
	if bad>0:quit(1)
