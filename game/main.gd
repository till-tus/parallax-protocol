extends Node3D
# The simulation is independent of the renderer. Only this scene owns input,
# real time, transitions and checkpoints. Room scripts never change scenes.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Profile=preload("res://game/profile.gd")
const Prizes=preload("res://game/prizes.gd")
const Show=preload("res://world/show.gd")
const VM=preload("res://world/viewmodel.gd")
const Sound=preload("res://game/audio.gd")
const Hud=preload("res://ui/hud.gd")
const Subtitles=preload("res://ui/subtitles.gd")
const Menu=preload("res://ui/screens.gd")
const Loading=preload("res://ui/loading.gd")
const Bindings=preload("res://game/bindings.gd")
const DEFAULT_KEYS=Bindings.DEFAULT
const FRAME_LIMITS=[60,90,120,144,165,240,360]
const WORLD_SCALES=[0,85,70]
const SLIDERS={
	"fps_limit":[Profile.MIN_FPS-1,Profile.MAX_FPS,1],
	"look":[0.0004,0.005,0.00005],"fov":Profile.FOV_RANGE,"motion":[0.0,1.0,0.01],"menu_volume":[0.,1.,0.01],"threat_volume":[0.,1.,0.01],"weapon_volume":[0.,1.,0.01],
	"ambience":[0.,1.,0.01],"stereo":[0.,1.,0.01],"master":[0.0,1.0,0.01],
	"voice_volume":[0.,1.,0.01],"music":[0.0,1.0,0.01],"sound":[0.0,1.0,0.01],"weapon_size":[0.76,1.17,0.01],"gamepad":[0.4,2.4,0.05]
}
const MODALS=["reward","replace","swap_gun","swap_charm","shop"]
const OFFER_GUARD_SECONDS=0.25
const FRONT=["lan","home","crew","research","records","unlocks","routes","guide","settings","controls","seed","confirm","legal","notices"]
const DEFAULT_FOCUS={"home":"new","crew":"deploy","pause":"resume","reward":"pick_0","swap_gun":"replace_0","swap_charm":"replace_0","replace":"replace_0","shop":"back","map":"back","guide":"book_0","research":"invest_0","settings":"slider_look","controls":"bind_forward","confirm":"back","lost":"retry","win":"retry","seed":"digit_1","records":"board_0","unlocks":"category_0","routes":"random"}

var lan=preload("res://game/lan_play.gd").new()
var profile=Profile.new()
var binds=Bindings.new(profile)
var steady:=false
var binding_pad:=false
var prefs_tab:=0
var audio=Sound.new()
var vm=VM.new()
var hud=Hud.new()
var menu=Menu.new()
var camera=Camera3D.new()
var overlay=Control.new()
var g
var run
var offers
var world
var phase:="home"
var history=[]
var mode:="random"
var seed_text:=""
var seed_draft:=""
var confirm_action:=""
var change_key:=""
var guide_page:=0
var book_item:=0
var map_page:=0
var milestone_group:=0
var milestone_item:=0
var board:=0
var detail_record:=-1
var selected_hero:=0
var lab_hero:=0
var difficulty:=0
var paint:=0
var previous_quality:=2
var result_reason:=""
var result_saved:=false
var message:=""
var message_life:=0.0
var yaw:=0.0
var pitch:=0.0
var roll:=0.0
var aim_delta:=Vector2.ZERO
var buttons:=0
var saved_in:=0.0
var save_phase:="play"
var kick:=0.0
var bump:=0.0
var recoil:=0.0
var fov_boost:=0.0
var stop_time:=0.0
var lag:=0.0
var reward_wait:=0.0
var pending_screen:=""
var lock_mouse:=0.0
var released_fire:=true
var testing:=false
var scripted_inputs:=false
var self_test:=false
var pad:=false
var joy:=-1
var menu_axis:=0.0
var wait_for_stick_center:=false
var quitting:=false
var loading:Loading
var close_after_load:=false
var news_t:=0.0
var world_ms:=0
var frame_start_ms:=-1
var last_play_ms:=0
var frame_checkpoint_ms:=0
var frame_room_ms:=0

func _ready():
	var args=OS.get_cmdline_user_args()
	self_test="--self-check" in args
	testing=testing or self_test or "--test" in args
	profile.memory_only=testing
	profile.read()
	binds.sanitize()
	Input.joy_connection_changed.connect(controller_changed)
	get_tree().auto_accept_quit=false
	get_window().min_size=Vector2i(850,485)
	get_viewport().size_changed.connect(update_resolution)
	var cfg=profile.config
	selected_hero=cfg.hero
	difficulty=cfg.difficulty
	paint=cfg.paint
	previous_quality=cfg.quality
	add_child(audio)
	audio.setup(profile,testing and "--audio-test" not in args)
	add_child(camera)
	camera.fov=cfg.fov
	camera.near=0.045
	camera.far=320.0
	camera.current=true
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(vm)
	vm.create(overlay,cfg.quality)
	vm.active(false)
	for ui in [hud,menu,Subtitles.new()]:
		ui.main=self
		overlay.add_child(ui)
	use_settings(true)
	audio.track("parallax")
	set_phase("home")
	if not profile.notice.is_empty():notify(profile.notice)
	if self_test and not loading:call_deferred("self_check")

func update_resolution():
	# Only the room is upscaled. The transparent weapon and the HUD keep
	# their own resolutions, including the lettering on the ammo counter.
	var cfg=profile.config
	var view=get_viewport()
	var scale_3d=WORLD_SCALES[cfg.world_scale]*.01
	# The renderer reconfigures immediately on either assignment. Never
	# briefly feed Cinematic supersampling (> 1) to an active upscaler.
	if cfg.world_scale==0:
		if view.scaling_3d_mode!=Viewport.SCALING_3D_MODE_BILINEAR:
			view.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
		scale_3d=[.78,1.,clampf(1152./maxf(10.,get_window().size.y),1.,1.16)][cfg.quality]
	if not is_equal_approx(view.scaling_3d_scale,scale_3d):view.scaling_3d_scale=scale_3d
	if cfg.world_scale!=0 and view.scaling_3d_mode!=Viewport.SCALING_3D_MODE_FSR:
		view.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR

func apply_frame_limit():
	var cfg=profile.config
	# Keep the preference intact when switching apps. A paired simulation
	# still polls the socket and advances its fixed ticks in the background.
	Engine.max_fps=Profile.MIN_FPS if audio.in_background and cfg.limit_background else cfg.fps_limit

func use_settings(boot:bool=false):
	var cfg=profile.config
	camera.fov=cfg.fov
	if not cfg.toggle_focus:steady=false
	vm.flashes=cfg.flashes
	vm.weapon_scale=cfg.weapon_size
	if world:world.flashes=cfg.flashes
	if not testing:
		if get_window().hdr_output_requested!=cfg.hdr_output:
			get_window().hdr_output_requested=cfg.hdr_output
			vm.full_view.use_hdr_2d=cfg.hdr_output
			vm.combat_view.use_hdr_2d=cfg.hdr_output
		var fullscreen=DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if cfg.fullscreen!=fullscreen and (not boot or cfg.fullscreen):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		var vsync=DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode()!=vsync:DisplayServer.window_set_vsync_mode(vsync)
	if not testing or scripted_inputs:apply_frame_limit()
	audio.apply_settings()
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	# Subpixel chord error keeps the silhouette intact without rasterizing
	# full-resolution curves on distant instruments and ceiling fittings.
	get_viewport().mesh_lod_threshold=[2.,1.25,.55][cfg.quality]
	get_viewport().use_taa=cfg.quality==2
	get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if cfg.quality<2 else Viewport.SCREEN_SPACE_AA_DISABLED
	update_resolution()
	if vm.quality!=cfg.quality:vm.set_quality(cfg.quality)

func notify(t:String):
	message=t
	message_life=2.25

func set_phase(next:String,initial:String=""):
	var prior=phase
	phase=next
	vm.live(phase=="play")
	if next=="research" and prior!="research":
		lab_hero=run.hero if run else (selected_hero if profile.hero_available(selected_hero) else profile.config.hero)
	if next=="crew" and prior in ["home","lost","win"]:audio.radio.select_hero(selected_hero)
	hud.visible=phase=="play"
	menu.visible=not hud.visible
	if phase=="play" or phase in MODALS:save_phase=phase
	if not testing:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if phase=="play" else Input.MOUSE_MODE_VISIBLE
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	buttons=0
	if g and not lan.team:
		g.trigger_buffer=0.
		g.ability_buffer=0.
		g.reload_buffer=0.
		g.jump_buffer=0.
		g.dash_buffer=0.
	aim_delta=Vector2.ZERO
	released_fire=testing or not down("fire")
	if initial.is_empty():initial=DEFAULT_FOCUS.get(phase,"back")
	if phase=="home" and not profile.saved.is_empty():initial="continue"
	menu.reset_screen(next,initial)
	# The loading canvas supplies its own transition. Draw the destination
	# at full opacity behind it, including on the very first home frame.
	if loading and loading.visible:menu.age=.45
	wait_for_stick_center=next in MODALS and joy>=0 and Vector2(stick(JOY_AXIS_LEFT_X),stick(JOY_AXIS_LEFT_Y)).length()>=0.31
	menu.queue_redraw()
	if next=="play":
		if previous_quality!=profile.config.quality:
			build_world()
		lock_mouse=0.048
		hud.queue_redraw()
	else:
		menu_axis=0.23
		message_life=0

func go(next:String,initial:String=""):
	history.clear()
	set_phase(next,initial)

func push(next:String,initial:String=""):
	history.append([phase,menu.focus])
	set_phase(next,initial)

func back():
	if phase=="lan":lan.close()
	if lan.team and phase in ["shop","replace","swap_gun","swap_charm"]:
		lan.queue(lan.SKIP if phase=="shop" else lan.CANCEL)
		return
	if change_key!="":
		change_key=""
		return
	if phase=="settings" or phase=="controls":profile.write()
	if not history.is_empty():
		var prev=history.pop_back()
		set_phase(prev[0],prev[1])
		return
	match phase:
		"play":pause_game()
		"pause","map":go("play")
		"reward":push("pause")
		"shop":handle_offer(offers.skip())
		"replace","swap_gun","swap_charm":handle_offer(offers.cancel())
		"home":ask("exit")
		"crew","win","lost":home()
		_:home()

func pause_game():
	if phase!="play":return
	if run.finished():
		finish_game(true,"Singularity contained")
		return
	save_now()
	go("pause")

func home():
	lan.leave()
	if g and not g.failed and not run.finished():save_now()
	remove_world()
	hud.g=null
	hud.run=null
	vm.active(false)
	vm.clear_rack()
	g=null
	run=null
	offers=null
	pending_screen=""
	mode="random"
	seed_text=""
	audio.track("parallax")
	go("home")

func remove_world():
	if is_instance_valid(world):
		world.free()
	world=null

func build_world(progress:=Callable()):
	remove_world()
	Show.K.clear_transient()
	var start=Time.get_ticks_msec()
	world=Show.new()
	add_child(world)
	previous_quality=profile.config.quality
	await world.setup(g,camera,vm,previous_quality,progress)
	world.flashes=profile.config.flashes
	world_ms=Time.get_ticks_msec()-start

func deploy():
	if not profile.variant_open(mode):
		notify("Complete one expedition to unlock this mode")
		return
	if not profile.hero_available(selected_hero):
		notify(C.HERO_GOALS[selected_hero])
		return
	await launch("Deploying "+C.HEROES[selected_hero].name,start_run)

# The boot scene supplies the loading overlay. Standalone simulation and
# replay scenes can still build synchronously without a presentation layer.
func launch(label:String,action:Callable):
	if loading:
		if loading.visible:return
		frame_start_ms=-1
		loading.begin(label,profile.config.motion)
		await loading.report("Preparing expedition",0)
	await action.call()
	if loading:
		await loading.finish()
		loading_finished()

func loading_finished():
	if close_after_load:
		quit_game()
	elif phase=="play" and audio.in_background:
		pause_game()

func start_run():
	var daily=mode=="daily"
	var code=profile.daily_code() if daily else (int(seed_text) if mode=="seed" and seed_text.length()==6 else randi_range(100000,999999))
	if not profile.saved.is_empty() and not g:
		var abandoned=profile.restore()
		if abandoned:profile.finish(abandoned.run,false,"Run retired")
	result_saved=false
	profile.begin_run(mode=="continuum")
	profile.config.hero=selected_hero
	profile.config.difficulty=difficulty
	profile.config.paint=paint
	run=Run.new()
	run.start(code,selected_hero,0 if daily else difficulty,daily,paint,profile.lab(selected_hero).tech,mode)
	if not daily:run.access(profile.mastered_charms())
	run.daily_date=profile.today() if daily else ""
	run.fixed_seed=mode=="seed"
	audio.radio.start(run)
	vm.version=-1
	audio.cue("power",0.73)
	await enter_room()

func resume_saved():
	await launch("Resuming expedition",restore_run)

func restore_run():
	result_saved=false
	g=profile.restore()
	if not g:
		notify("Could not read the suspended run")
		return
	run=g.run
	audio.radio.start(run)
	selected_hero=run.hero
	paint=run.paint
	mode=run.mode()
	seed_text="%06d"%run.code if mode=="seed" else ""
	difficulty=run.difficulty
	vm.version=-1
	await enter_room(true)

func enter_room(restoring:bool=false):
	var entered=Time.get_ticks_msec()
	var progress=loading.report if loading and loading.visible else Callable()
	if lan.team:
		g=lan.team.players[lan.seat]
		offers=lan.team.prizes[lan.seat]
	else:
		if not restoring:g=Sim.new(run)
		offers=Prizes.new(run)
	pending_screen=""
	reward_wait=0
	if restoring:
		var saved=profile.saved
		offers.restore(saved.offer)
		yaw=saved.yaw
		pitch=saved.pitch
	else:
		yaw=atan2(-g.dir.x,-g.dir.z)
		pitch=0.014 if not run.is_safe() else -0.035
	roll=0
	bump=0
	kick=0
	recoil=0
	lag=0
	stop_time=0
	fov_boost=0
	steady=false
	if progress.is_valid():await progress.call("Equipping "+C.HEROES[run.hero].name,1)
	vm.inspecting=false
	vm.active(true)
	vm.render(0.01,g,Vector2.ZERO,profile.config.motion)
	if progress.is_valid():await progress.call("Building "+C.ZONES[run.zone()].name,2)
	await build_world(progress)
	hud.attach(g,camera,restoring)
	update_camera(0.001)
	world.render(0.001,g.cleared,profile.config.motion)
	var track_id="umbra" if run.is_boss() and not g.cleared else ("parallax" if run.is_safe() else Sound.SECTOR_MUSIC[run.zone()])
	if run.endless and not run.is_boss():track_id="continuum"
	audio.track(track_id)
	if not restoring:audio.radio.enter(run)
	if restoring and profile.saved.phase in MODALS:
		go(offers.state.screen if offers.state.screen in MODALS else profile.saved.phase)
	elif restoring and not g.cleared:
		save_phase="play"
		go("pause")
	else:
		go("play")
	save_now()
	frame_room_ms+=Time.get_ticks_msec()-entered

func save_now():
	saved_in=10.0
	if not g or g.failed or result_saved or run.finished() or phase in ["lost","win"]:return
	var screen=pending_screen if pending_screen in MODALS else save_phase
	var started=Time.get_ticks_msec()
	profile.save_room(g,yaw,pitch,screen,offers.checkpoint())
	frame_checkpoint_ms+=Time.get_ticks_msec()-started

func finish_game(won:bool,reason:String):
	if phase in ["win","lost"]:return
	if lan.team:
		lan.leave()
		pending_screen=""
	result_reason=reason
	if not result_saved:
		profile.finish(run,won,reason)
		result_saved=true
	go("win" if won else "lost")
	vm.active(false)
	audio.track("parallax")
	audio.radio.end(run,won,reason=="Run retired")
	if won:audio.cue("win")

func travel(index:int,transit:bool=false):
	if not g.cleared or not pending_screen.is_empty():return
	g.stash()
	var changed=false
	if transit:changed=run.transit(index)
	elif index==run.choices.size():changed=run.advance_sector()
	else:changed=run.advance(index)
	if changed:
		audio.cue("door")
		enter_room()

func interact():
	if not g:return
	if lan.team:
		lan.queue(lan.USE)
		return
	if not pending_screen.is_empty():
		# Once the last impact has read, a tap can bring the offer in early.
		if reward_wait<.81:reward_wait=.0
		return
	if g.nearby_drop() and g.take_drop():
		consume_events()
		save_now()
		return
	if g.at_service():
		var old=run.hp
		var scanning=run.cell().kind=="archive" and not run.cell().claimed
		var next=offers.service()
		if scanning:
			audio.cue("power")
			save_now()
			open_map()
			return
		if next=="doors" and old==run.hp:return
		if old<run.hp:
			hud.toast("+%d health"%(run.hp-old))
			audio.cue("heal")
		handle_offer(next)
		return
	var i=g.nearby_door()
	if i>=0:travel(i)

func handle_offer(next:String):
	if next=="win":
		finish_game(true,"Singularity contained")
		return
	if next=="doors" and run.endless:
		if g.Continuum.resume(g):
			audio.cue("door")
			enter_room()
			return
		offers=Prizes.new(run)
		hud.clear_t=0.
	if next=="doors":
		go("play")
		if offers.state.heal>0 and not run.is_safe():
			hud.toast("Biogel   +10 max health","+%d HP restored"%offers.state.heal,"ff9b9f",2.5)
	else:go(next)
	if not lan.team and vm.version!=run.loadout_version:
		g.reload_left=0
		g.burst=0
		g.spin=0
		g.swap_left=0.17
		vm.render(0.01,g,Vector2.ZERO,profile.config.motion)
		audio.cue("charm")
	save_now()

func consume_events():
	camera.position=g.eye()
	camera.rotation=Vector3(pitch,yaw,roll*profile.config.motion)
	for ev in g.events:
		world.event(ev)
		vm.on_event(ev)
		hud.handle(ev)
		audio.event(ev)
		audio.radio.event(ev,g)
		if pad and joy>=0 and profile.config.vibration and not testing:
			match ev.tag:
				"fire":Input.start_joy_vibration(joy,0.13+ev.kick*0.52,0.045,0.052)
				"hurt":Input.start_joy_vibration(joy,0.38,0.71,0.17)
				"dash":Input.start_joy_vibration(joy,0.23,0.29,0.094)
		match ev.tag:
			"fire":
				recoil=minf(0.023,recoil+ev.kick*0.094)
				kick=maxf(kick,ev.kick*0.018)
			"land":bump=ev.force*0.079
			"hurt":
				kick=0.023
				stop_time=0.032
			"blast":
				kick=maxf(kick,0.016*maxf(0.0,1.0-ev.p.distance_to(g.pos)/13.0))
			"pop":
				if ev.size>1.3:stop_time=0.051
			"boss":
				if run.endless:audio.track("umbra")
			"incoming":
				if run.endless:save_now()
			"clear":
				if lan.team:
					save_now()
					continue
				pending_screen=offers.finish_room(ev)
				if pending_screen=="win" and not result_saved:
					profile.finish(run,true,"Singularity contained")
					result_saved=true
				reward_wait=1.36 if run.is_boss() else .933
				save_now()
	g.events.clear()

func update_camera(dt:float):
	var cfg=profile.config
	var motion=cfg.motion
	kick=move_toward(kick,0,dt*0.199)
	bump=lerpf(bump,0,1.0-exp(-dt*12.7))
	recoil=lerpf(recoil,0,1.0-exp(-dt*17.0))
	var right=g.dir.cross(Vector3.UP).normalized()
	var weight=clampf(g.vel.dot(right)*-0.0016,-0.032,0.032)
	roll=lerpf(roll,weight,1.-exp(-dt*9.6))
	var bob=sin(vm.bob*2-0.76)*vm.step_size*0.023
	camera.position=g.eye()+Vector3(0,bob-bump,0)*motion
	var shiver=Vector2(sin(g.time*137.1),cos(g.time*167.8))*kick
	camera.rotation=Vector3(pitch+motion*(shiver.x+recoil),yaw+shiver.y*motion,roll*motion)
	fov_boost=lerpf(fov_boost,8.0 if g.dash_left>0 else 0.0,1.0-exp(-dt*14.8))
	camera.fov=cfg.fov+fov_boost*motion-13.5*vm.focus

func key_code(id:String) -> int:
	return binds.get_code(id)

func key_text(id:String) -> String:
	return binds.get_text(id,pad,true)

func down(id:String) -> bool:
	return binds.down(id)

func aim(amount:Vector2):
	if lock_mouse>0:return
	var fov=profile.config.fov
	var value=amount*(tan(deg_to_rad(fov-13.5*vm.focus)*.5)/tan(deg_to_rad(fov)*.5))
	yaw=wrapf(yaw-value.x,-PI,PI)
	pitch=clampf(pitch-value.y*(-1 if profile.config.invert else 1),-1.49,1.49)
	aim_delta+=value

func step_game(dt:float,movement:Vector2,btn:int):
	var time=dt
	if stop_time>0:
		time-=minf(dt,stop_time)*0.82
		stop_time=maxf(0,stop_time-dt)
	var look=Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
	var steps=maxi(1,ceili(time*110))
	for i in steps:
		g.step(time/steps,movement,look,btn)
		btn&=Sim.FIRE
		if g.failed:break
	consume_events()
	present_frame(dt)
	if g.failed:
		finish_game(false,g.death_cause)
		return
	if not pending_screen.is_empty():
		reward_wait-=dt
		if reward_wait<=0:
			var dest=pending_screen
			pending_screen=""
			handle_offer(dest)
	saved_in-=dt
	if saved_in<0:save_now()

func present_frame(dt:float):
	vm.render(dt,g,aim_delta,profile.config.motion)
	aim_delta=Vector2.ZERO
	hud.inspected=vm.showing
	update_camera(dt)
	world.render(dt,g.cleared and pending_screen.is_empty(),profile.config.motion)
	hud.tick(dt)

func deadzone(x:float) -> float:
	return signf(x)*pow(maxf(0,(absf(x)-0.165)/0.835),1.35)

func controller_changed(device:int,connected:bool):
	if connected or joy!=device or quitting:return
	var was_playing=pad and phase=="play"
	joy=-1
	binds.joy=-1
	binds.clear_triggers()
	pad=false
	change_key=""
	menu_axis=.0
	if was_playing:
		pause_game()
		notify("Controller disconnected")

func stick(axis:int) -> float:
	if joy<0:return 0
	return deadzone(Input.get_joy_axis(joy,axis))

# The engine clamps simulation time. A wall clock still catches a rare
# multi-second hitch. Report only unusually slow gameplay frames to the
# normal local engine log. The checkpoint may be part of a room change.
func frame_gap(now_ms:int) -> String:
	var report=""
	if frame_start_ms>=0 and now_ms-frame_start_ms>=500 and g and run and not audio.in_background:
		report="Long frame | %d ms | play update %d ms | checkpoint %d ms | room setup %d ms | sector %d | room %s | wave %d | enemies %d | projectiles %d"%[
			now_ms-frame_start_ms,last_play_ms,frame_checkpoint_ms,frame_room_ms,run.sector+1,run.cell().code,g.wave,g.bots.size(),g.orbs.size()]
	frame_start_ms=now_ms if phase=="play" and not audio.in_background else -1
	last_play_ms=0
	frame_checkpoint_ms=0
	frame_room_ms=0
	return report

func _process(delta:float):
	if quitting or (loading and loading.visible):return
	if not testing:
		var gap=frame_gap(Time.get_ticks_msec())
		if not gap.is_empty():print(gap)
	var dt=minf(delta,0.067)
	lock_mouse=maxf(0,lock_mouse-dt)
	message_life=maxf(0,message_life-dt)
	audio.tick(dt,phase,g and phase=="play" and g.time_scale<0.7)
	if lan.state!=lan.IDLE:
		lan.poll()
		if lan.team and lan.state==lan.IDLE:
			lan.end_session(self)
			return
		if phase=="lan" and lan.state==lan.PLAYING:
			launch("LAN co-op",lan.deploy.bind(self))
			return
	if phase!="play":
		if lan.team:lan.advance(self,dt,Vector2.ZERO,false)
		if joy>=0 and pad:
			menu_axis=maxf(0,menu_axis-dt)
			var nav=Vector2(stick(JOY_AXIS_LEFT_X),stick(JOY_AXIS_LEFT_Y))
			if nav.length()<0.31:
				menu_axis=0.0
				wait_for_stick_center=false
			elif not wait_for_stick_center and menu_axis<=0:
				menu.navigate(Vector2(signf(nav.x),0) if absf(nav.x)>absf(nav.y) else Vector2(0,signf(nav.y)))
				menu_axis=0.203
		menu.update(dt)
		return
	if testing and not lan.team:return
	var movement=Vector2(int(down("right"))-int(down("left")),int(down("backward"))-int(down("forward")))
	if joy>=0:
		var left_stick=Vector2(stick(JOY_AXIS_LEFT_X),stick(JOY_AXIS_LEFT_Y))
		var right_stick=Vector2(stick(JOY_AXIS_RIGHT_X),stick(JOY_AXIS_RIGHT_Y))
		movement+=right_stick if profile.config.swap_sticks else left_stick
		var view=left_stick if profile.config.swap_sticks else right_stick
		aim(view*Vector2(3.69,2.77)*dt*profile.config.gamepad)
	var shoot=down("fire")
	if shoot and released_fire:buttons|=Sim.FIRE
	if not shoot:released_fire=true
	var focus=steady if profile.config.toggle_focus else down("focus")
	vm.inspecting=down("inspect")
	if lan.team:
		lan.advance(self,dt,movement.limit_length(),focus)
		buttons&=~Sim.FIRE
		return
	g.focussed=focus
	step_game(dt,movement.limit_length(1.0),buttons)
	last_play_ms=Time.get_ticks_msec()-frame_start_ms
	buttons=0

func capture(id:String,code:int,is_pad:bool):
	if is_pad!=binding_pad:
		notify("Press a controller button" if binding_pad else "Press a key or mouse button")
		return
	if binds.bind(id,code,is_pad):
		change_key=""
		audio.cue("click")
	else:
		notify("Use a different input for this action")

func play_action(id:String):
	match id:
		"fire":
			if released_fire:buttons|=Sim.FIRE|Sim.TRIGGER
		"power":buttons|=Sim.POWER
		"map":open_map()
		"jump":buttons|=Sim.JUMP
		"dash":buttons|=Sim.DASH
		"reload":buttons|=Sim.RELOAD
		"switch":buttons|=Sim.SWAP
		"interact":interact()
		"focus":
			if profile.config.toggle_focus:steady=not steady

func _input(e):
	if quitting or (loading and loading.visible) or (testing and not scripted_inputs):return
	var offer_menu=phase in MODALS
	var guarding=offer_menu and menu.age<OFFER_GUARD_SECONDS
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		var b=-1
		if e is InputEventJoypadMotion:
			if joy!=e.device and absf(e.axis_value)<.31:return
			if joy!=e.device:binds.clear_triggers()
			b=binds.capture_trigger(e)
			if absf(e.axis_value)<0.31:return
		elif e.pressed:
			if guarding and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_BACK,JOY_BUTTON_START]:return
			if joy!=e.device:binds.clear_triggers()
			b=e.button_index
		else:return
		joy=e.device
		binds.joy=joy
		pad=true
		menu.on_keys=true
		if b<0:return
		if change_key!="":
			if b==JOY_BUTTON_START:change_key=""
			else:capture(change_key,b,true)
			return
		var id=binds.find(b,true)
		if b==JOY_BUTTON_START:back()
		elif phase=="play":play_action(id)
		elif phase=="map" and id=="map" and b not in [JOY_BUTTON_A,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_LEFT]:back()
		else:
			match b:
				JOY_BUTTON_A:menu.accept()
				JOY_BUTTON_LEFT_SHOULDER:menu.sequence(true)
				JOY_BUTTON_RIGHT_SHOULDER:menu.sequence(false)
				JOY_BUTTON_B,JOY_BUTTON_BACK:back()
				JOY_BUTTON_DPAD_RIGHT:menu.navigate(Vector2.RIGHT)
				JOY_BUTTON_DPAD_LEFT:menu.navigate(Vector2.LEFT)
				JOY_BUTTON_DPAD_UP:menu.navigate(Vector2.UP)
				JOY_BUTTON_DPAD_DOWN:menu.navigate(Vector2.DOWN)
		return
	if phase=="notices" and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		menu.turn_notice(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if e is InputEventMouse:
		# Window focus and display changes can deliver a stationary cursor event.
		# Keep controller focus until the pointer moves or a button is pressed.
		if e is InputEventMouseMotion and phase!="play" and menu.on_keys and e.relative.is_zero_approx() and menu.dragging.is_empty():return
		if change_key!="":
			if e is InputEventMouseButton and e.pressed:capture(change_key,-e.button_index,false)
			return
		if e is InputEventMouseButton or e.relative.length_squared()>4:pad=false
		if phase=="play":
			if e is InputEventMouseMotion:aim(e.screen_relative*profile.config.look)
			elif e is InputEventMouseButton and e.pressed:
				var id=binds.find(-e.button_index)
				if id=="" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and profile.config.wheel_swap:id="switch"
				play_action(id)
		elif e is InputEventMouseButton and e.pressed and phase=="map" and e.button_index!=MOUSE_BUTTON_LEFT and -e.button_index==key_code("map"):back()
		# reset_screen clears held. Never arm a click that starts during the guard,
		# even if the player releases it after the guard expires.
		elif offer_menu and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and (guarding or e.button_mask & ~MOUSE_BUTTON_MASK_LEFT):
			menu.select_mouse(e)
		else:menu.mouse(e)
		return
	if not e is InputEventKey or not e.pressed:return
	var key=e.physical_keycode if e.physical_keycode else e.keycode
	# Route the engine's new fullscreen shortcut through the saved option.
	# Otherwise Alt+Enter can also accept a focused menu item.
	if e.alt_pressed and key in [KEY_ENTER,KEY_KP_ENTER]:
		if not e.echo and change_key.is_empty():act("toggle_fullscreen")
		return
	if offer_menu:
		if key in [KEY_SPACE,KEY_R,KEY_W,KEY_A,KEY_S,KEY_D] or (key>=KEY_1 and key<=KEY_8):return
		if guarding and key in [KEY_ENTER,KEY_KP_ENTER]:return
	pad=false
	if change_key!="":
		if key==KEY_ESCAPE:change_key=""
		elif not e.echo:capture(change_key,key,false)
		return
	if phase=="notices" and key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		menu.turn_notice(1 if key==KEY_PAGEDOWN else -1)
		return
	if key==KEY_F11 and not e.echo:
		act("toggle_fullscreen")
		return
	if key==KEY_ESCAPE and not e.echo:back();return
	if key==KEY_F1 and not e.echo:
		if phase=="guide":back()
		elif phase in ["play","pause","home","map"]:act("guide")
		return
	if phase=="play":
		if not e.echo:play_action(binds.find(key))
	elif phase=="map" and key==key_code("map") and key not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_W,KEY_A,KEY_S,KEY_D]:
		if not e.echo:back()
	elif key==KEY_TAB:
		menu.sequence(e.shift_pressed)
	elif phase=="lan" and lan.state==lan.IDLE and (key in [KEY_BACKSPACE,KEY_DELETE] or (e.ctrl_pressed and key==KEY_V) or e.unicode==46 or (e.unicode>=48 and e.unicode<=57)):
		lan.error=""
		if key==KEY_BACKSPACE:lan.address=lan.address.left(-1)
		elif key==KEY_DELETE:lan.address=""
		elif e.ctrl_pressed:
			var ip=DisplayServer.clipboard_get().strip_edges()
			if lan.lan_address(ip):lan.address=ip
			else:lan.error="Paste a local IPv4 address."
		elif lan.address.length()<15:lan.address+=String.chr(e.unicode)
		menu.focus="join"
		menu.on_keys=true
	elif phase=="seed":
		menu.on_keys=true
		if key==KEY_BACKSPACE:act("erase_digit")
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if not e.echo:menu.accept()
		elif key in [KEY_W,KEY_UP]:menu.navigate(Vector2.UP)
		elif key in [KEY_S,KEY_DOWN]:menu.navigate(Vector2.DOWN)
		elif key in [KEY_A,KEY_LEFT]:menu.navigate(Vector2.LEFT)
		elif key in [KEY_D,KEY_RIGHT]:menu.navigate(Vector2.RIGHT)
		elif key==KEY_V and e.ctrl_pressed:
			var code=DisplayServer.clipboard_get().strip_edges()
			if code.is_valid_int() and code.length()==6 and int(code)>=100000:
				seed_draft=code
				menu.focus="apply_seed"
			else:notify("Paste six digits from 100000 to 999999")
		elif e.unicode>=48 and e.unicode<=57 and seed_draft.length()<6:
			act("digit_"+String.chr(e.unicode))
	else:
		menu.on_keys=true
		match key:
			KEY_W,KEY_UP:menu.navigate(Vector2.UP)
			KEY_S,KEY_DOWN:menu.navigate(Vector2.DOWN)
			KEY_A,KEY_LEFT:menu.navigate(Vector2.LEFT)
			KEY_D,KEY_RIGHT:menu.navigate(Vector2.RIGHT)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not e.echo:menu.accept()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:
				if e.echo:return
				var ix=str(key-KEY_1)
				if phase=="crew":menu.trigger("hero_"+ix)
			KEY_E:
				if phase=="crew" and not e.echo:menu.trigger("deploy")

func open_map():
	if not pending_screen.is_empty():return
	map_page=1 if run.endless else 0
	push("map")

func adjust(id:String,fraction:float,dragged:bool=false):
	var bounds=SLIDERS[id]
	if id=="fps_limit":
		var fps=roundi(lerpf(bounds[0],bounds[1],clampf(fraction,0.,1.)))
		# There are more integer limits than pixels on a small display.
		# Snap the mouse to the ticks while preserving one-FPS key steps.
		if dragged:
			for target in FRAME_LIMITS:
				if absi(fps-target)<=2:
					fps=target
					break
		profile.config.fps_limit=0 if fps<Profile.MIN_FPS else fps
		apply_frame_limit()
		return
	profile.config[id]=clampf(snappedf(lerpf(bounds[0],bounds[1],fraction),bounds[2]),bounds[0],bounds[1])
	if id in audio.LEVELS:audio.apply_settings()
	elif id=="weapon_size":vm.weapon_scale=profile.config.weapon_size
	elif id=="fov":camera.fov=profile.config.fov

func nudge(id:String,dir:int):
	var bounds=SLIDERS[id]
	var span=float(bounds[1]-bounds[0])
	var step=bounds[2]/span if id in ["fov","fps_limit"] else .04
	adjust(id,(maxf(profile.config[id],bounds[0])-bounds[0])/span+dir*step)
	audio.preview(id)
	profile.write()

func ask(id:String):
	confirm_action=id
	push("confirm")

func act(id:String):
	if quitting or (loading and loading.visible):return
	var cfg=profile.config
	var suffix=id.get_slice("_",1)
	var index=int(suffix)
	if lan.team and lan.menu_action(id,index):return
	if id.begins_with("inspect_"):
		menu.inspected=id
		return
	if id.begins_with("digit_"):
		if index==0 and seed_draft.is_empty():notify("The first digit must be 1 to 9")
		elif seed_draft.length()<6:
			seed_draft+=str(index)
			if seed_draft.length()==6:menu.focus="apply_seed"
		return
	if id.begins_with("category_"):
		milestone_group=index
		milestone_item=0
		return
	if id.begins_with("milestone_"):
		milestone_item=index
		return
	if id.begins_with("board_"):
		board=index
		detail_record=-1
		return
	if id.begins_with("record_"):
		detail_record=-1 if detail_record==index else index
		return
	if id.begins_with("hero_"):
		selected_hero=index
		audio.radio.select_hero(index)
		menu.changed()
		return
	if id.begins_with("paint_"):
		if profile.open_paints()[index]:paint=index
		else:notify(C.PAINTS[index].goal)
		return
	if id.begins_with("tier_"):
		if mode!="daily":difficulty=clampi(index,1 if mode=="redline" else 0,2)
		return
	if id.begins_with("lab_"):
		if index in range(C.HEROES.size()) and profile.hero_available(index):
			lab_hero=index
			menu.changed()
		return
	if id.begins_with("invest_") and phase=="research":
		if profile.invest(index,lab_hero):
			audio.cue("charm")
			menu.changed()
		elif profile.cost(index,lab_hero)>0:notify("Earn more data with "+C.HEROES[lab_hero].short)
		return
	if id.begins_with("toggle_"):
		var name=id.trim_prefix("toggle_")
		cfg[name]=not cfg[name]
		use_settings()
		profile.write()
		return
	if id.begins_with("cycle_"):
		var prop=id.trim_prefix("cycle_")
		cfg[prop]=(cfg[prop]+1)%3
		use_settings()
		profile.write()
		return
	if id.begins_with("device_"):
		binding_pad=index==1
		menu.focus="device_"+str(index)
		return
	if id.begins_with("pref_"):
		prefs_tab=index
		menu.focus=id
		return
	if id.begins_with("bind_"):
		change_key=suffix
		return
	if id.begins_with("map_"):
		map_page=index
		return
	if id.begins_with("goto_"):
		menu.inspected=id
		travel(index,true)
		return
	if id.begins_with("pick_"):
		if phase=="shop" and not offers.can_buy(index):return
		var old=run.hp
		var prev_charm=run.pendants()
		handle_offer(offers.choose(index))
		if run.pendants()!=prev_charm:audio.radio.charm(run)
		if run.hp>old:audio.cue("heal")
		return
	if id.begins_with("replace_"):
		var was_swap=phase=="swap_charm"
		handle_offer(offers.replace(index))
		if was_swap and phase!="swap_charm":audio.radio.charm(run)
		return
	if id.begins_with("book_"):
		guide_page=index
		book_item=0
		return
	if id.begins_with("index_"):
		book_item=index
		return
	match id:
		"slider_fps_limit":
			# Confirm jumps between common targets. Left/right still move by one.
			var limit=0
			for target in FRAME_LIMITS:
				if target>cfg.fps_limit:
					limit=target
					break
			cfg.fps_limit=limit
			apply_frame_limit()
			profile.write()
		"new","lan":
			lan.selected=id=="lan"
			mode="random"
			seed_text=""
			go("crew")
		"host","join":
			if phase=="lan" and lan.state==lan.IDLE:lan.connect_crew(self,id=="host")
		"stop_host":
			lan.close()
			menu.focus="host"
		"clear_ip":
			lan.address=""
			lan.error=""
		"retry":
			if run and run.coop:
				home()
				act("lan")
				return
			if mode not in ["redline","continuum"]:mode="random"
			seed_text=""
			deploy()
		"crew":
			if run and run.coop:home()
			go("crew")
		"continue":resume_saved()
		"deploy":
			if lan.selected:
				if profile.hero_available(selected_hero):push("lan","host")
			elif not profile.saved.is_empty():ask("restart")
			else:deploy()
		"routes":push("routes",mode)
		"random","daily","continuum","redline":
			if not profile.variant_open(id):
				notify("Finish one expedition to unlock "+id.capitalize())
				return
			mode=id
			if id=="redline":difficulty=maxi(1,difficulty)
			if phase=="routes":back()
		"seed":
			seed_draft=seed_text
			push("seed","apply_seed" if seed_draft.length()==6 else "digit_1")
		"erase_digit","reset_digits":
			seed_draft=seed_draft.left(-1) if id=="erase_digit" else ""
			if seed_draft.is_empty() or menu.focus=="apply_seed":menu.focus="digit_1"
		"apply_seed":
			if seed_draft.length()==6 and seed_draft.is_valid_int() and int(seed_draft)>99999:
				seed_text=seed_draft
				mode="seed"
				back()
				if phase=="routes":back()
			else:notify("Enter a six-digit seed from 100000 to 999999")
		"guide":
			guide_page=0
			book_item=0
			push("guide")
		"map":open_map()
		"settings":
			prefs_tab=0
			push(id)
		"controls":
			binding_pad=pad
			push("controls","device_1" if binding_pad else "device_0")
		"records":
			board=0
			detail_record=-1
			push(id)
		"unlocks":
			milestone_group=0
			milestone_item=0
			var initial="category_0"
			if phase in ["lost","win"] and not profile.new_awards.is_empty():
				var award=menu.showing_award()
				var groups=menu.achievement_groups()
				for page in groups.size():
					for i in groups[page].size():
						if groups[page][i].name==award:
							milestone_group=page
							milestone_item=i
							initial="milestone_"+str(i)
			push(id,initial)
		"research","legal":push(id)
		"notices":
			menu.notice_page=0
			push(id,"notice_next")
		"notice_next","notice_prev":menu.turn_notice(1 if id=="notice_next" else -1)
		"notice_engine","notice_components","notice_terms","notice_fonts":
			menu.notice_page=menu.notice_sections[id]
		"reset_keys","reset_settings":ask(id)
		"pause":pause_game()
		"resume","back":back()
		"save_exit","home":home()
		"retire","exit":ask(id)
		"confirm":
			match confirm_action:
				"reset_keys":
					binds.reset(binding_pad)
					profile.write()
					back()
					notify("Default controls restored")
				"reset_settings":
					for key in Profile.DEFAULT_SETTINGS:
						if key not in ["hero","difficulty","paint"]:cfg[key]=Profile.DEFAULT_SETTINGS[key]
					use_settings()
					profile.write()
					back()
					notify("Default settings restored")
				"restart":deploy()
				"retire":finish_game(false,"Run retired")
				"exit":quit_game()
		"skip":handle_offer(offers.skip())
		"restock":
			if offers.refresh_stock():
				audio.cue("switch")
				menu.focus="back"
				menu.changed()
				save_now()
		"roll":
			if offers.roll():
				audio.cue("switch")
				menu.changed()
				save_now()
		"copy":
			if not testing:
				DisplayServer.clipboard_set("%06d"%run.code)
				notify("Seed copied")

func _notification(what):
	if testing or not is_inside_tree() or quitting:return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		frame_start_ms=-1
		binds.clear_triggers()
		audio.in_background=true
		apply_frame_limit()
		audio.apply_settings()
		if phase=="play" and not (loading and loading.visible):pause_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		audio.in_background=false
		apply_frame_limit()
		audio.apply_settings()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		# Do not serialize a half-built room or tear down an active viewport.
		if loading and loading.visible:close_after_load=true
		else:quit_game()

func quit_game(exit_code:int=0):
	quitting=true
	lan.leave()
	if g and not g.failed and not run.finished():save_now()
	elif g and run.finished() and not result_saved:profile.finish(run,true,"Singularity contained")
	else:profile.write()
	audio.shutdown()
	await drain_audio()
	get_tree().quit(exit_code)

func drain_audio():
	# Once the last voice has been stopped, retire the two 3D views while
	# the rendering device is still running. In particular, avoid leaving
	# a populated arena and an updating view texture to engine teardown.
	quitting=true
	# Pace shutdown too. The mixer drains in real time, so don't submit
	# hundreds of empty frames while the driver retires the last scene.
	Engine.max_fps=30
	var start=Time.get_ticks_msec()
	await get_tree().process_frame
	overlay.hide()
	vm.active(false)
	vm.surface.texture=null
	remove_world()
	vm.queue_free()
	await get_tree().process_frame
	Show.clear_cache()
	VM.Gloves.geometry.clear()
	# Audio has its own clock. A short minimum duration covers slow mixer
	# ticks, and several complete frames retire queued rendering resources.
	var settled=0
	while Time.get_ticks_msec()-start<260 or settled<5:
		await get_tree().process_frame
		settled+=1
	RenderingServer.force_sync()

func self_check():
	# Read-only profile, fixed encounters and in-engine screenshots make it
	# possible to test the packaged executable without touching player saves.
	for i in 12:await RenderingServer.frame_post_draw
	menu.age=1.5
	menu.queue_redraw()
	await RenderingServer.frame_post_draw
	var dir=OS.get_executable_path().get_base_dir()
	var path=dir.path_join("check-title.png")
	var title=get_viewport().get_texture().get_image().save_png(path)
	var ok=title==OK and phase=="home" and profile.memory_only and profile.saved.is_empty() and profile.stats.attempts==0
	print("Title capture ",title," / isolated memory profile ",profile.memory_only)
	ok=ok and menu.enabled("notices")
	act("notices")
	await RenderingServer.frame_post_draw
	menu.age=1.5
	menu.queue_redraw()
	await RenderingServer.frame_post_draw
	ok=ok and menu.notice_sections.size()==4 and menu.notice_lines.size()>1000
	get_viewport().get_texture().get_image().save_png(dir.path_join("check-licenses.png"))
	act("notice_fonts")
	ok=ok and menu.notice_lines[menu.notice_page*menu.NOTICE_ROWS]=="BarlowCondensed"
	back()
	ok=ok and phase=="home"
	mode="seed"
	seed_text="384735"
	await deploy()
	for i in 44:
		step_game(0.047,Vector2.ZERO,0)
		await RenderingServer.frame_post_draw
	var arena=get_viewport().get_texture().get_image().save_png(dir.path_join("check-game.png"))
	print("Arena capture ",arena)
	ok=ok and arena==OK and phase=="play" and g.started and not g.cleared and g.bots.size()>0
	print("Parallax Protocol | self-check | ",run.code," / ",run.cells.size()," chambers / ",g.bots.size()," entities / ",world_ms," ms")
	for i in 55:
		var target=g.target(g.eye(),[],60.)
		if target!=null:
			var view=g.eye().direction_to(target.center())
			yaw=atan2(-view.x,-view.z)
			pitch=asin(clampf(view.y,-.99,.99))
		step_game(1./55.,Vector2(.16,0),Sim.FIRE)
		await RenderingServer.frame_post_draw
	save_now()
	var resumed=profile.restore()
	var loaded=resumed!=null and resumed.run.shots==run.shots and resumed.run.damage==run.damage and resumed.pos.is_equal_approx(g.pos)
	ok=ok and run.shots>0 and run.damage>0 and not g.failed and loaded
	if "--audio-test" in OS.get_cmdline_user_args():
		ok=ok and not audio.quiet and audio.tracks[audio.active_track].playing and audio.radio.spoken>0
	print("Combat check | shots ",run.shots," / damage ",run.damage," / restore ",loaded," / radio cues ",audio.radio.spoken," / passed ",ok)
	await quit_game(0 if ok else 1)
