extends SceneTree

const Main=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
var m
var checks:=0
var bad:=0

func _init():call_deferred("test")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		bad+=1
		printerr("TEST FAILED ",msg)

func key(k:int):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	m._input(e)

func click(k:int):
	var e=InputEventMouseButton.new()
	e.button_index=k
	e.pressed=true
	m._input(e)

func pad(k:int):
	var e=InputEventJoypadButton.new()
	e.button_index=k
	e.pressed=true
	e.device=0
	m._input(e)

func trigger(axis:int,v:float):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=v
	e.device=0
	m._input(e)

func snap(n:String):
	m.menu.age=1.5
	m.menu.changed_t=0
	for j in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.work/play_"+n+".png"))

func point_for(id:String,fraction:=.5) -> Vector2:
	for reg in m.menu.regions:
		if reg.id!=id:continue
		var point=reg.bounds.get_center()
		point.x=reg.bounds.position.x+9.+(reg.bounds.size.x-18)*fraction
		return m.menu.get_global_transform_with_canvas()*(m.menu.origin+point*m.menu.unit)
	check(false,"no region: "+id)
	return Vector2.ZERO

func pointer(at:Vector2,pressed:int):
	var e
	if pressed<0:
		e=InputEventMouseMotion.new()
		e.relative=Vector2(7.,3.)
	else:
		e=InputEventMouseButton.new()
		e.pressed=pressed==1
		e.button_index=MOUSE_BUTTON_LEFT
	e.position=at
	m._input(e)

func draw_twice():
	m.menu.age=1.5
	m.menu.lock_until=0.
	m.menu.queue_redraw()
	for i in 2:await RenderingServer.frame_post_draw

func test_sliders():
	for scale in 3:
		m.profile.config.ui_scale=scale
		await draw_twice()
		var p=point_for("slider_ambience",.25)
		pointer(p,1)
		check(is_equal_approx(m.profile.config.ambience,.25) and m.menu.dragging=="slider_ambience","slider click")
		pointer(point_for("slider_ambience",1.3),-1)
		check(m.profile.config.ambience==1.,"drag beyond right")
		pointer(point_for("slider_ambience",-.345),-1)
		check(m.profile.config.ambience==.0,"drag beyond left")
		pointer(point_for("slider_ambience",.63),0)
		check(m.menu.dragging.is_empty() and is_equal_approx(m.profile.config.ambience,.63),"release + stop dragging")
		pointer(point_for("slider_ambience",.24),-1)
		check(is_equal_approx(m.profile.config.ambience,.63),"hover after drag does not edit")
		key(KEY_LEFT)
		check(is_equal_approx(m.profile.config.ambience,.59),"left arrow edits slider")
		pad(JOY_BUTTON_DPAD_RIGHT)
		check(is_equal_approx(m.profile.config.ambience,.63),"controller edits slider")
		var stationary=InputEventMouseMotion.new()
		stationary.position=point_for("toggle_subtitles")
		m._input(stationary)
		check(m.menu.on_keys and m.menu.cursor()=="slider_ambience","stationary cursor preserves controller focus")
		stationary.relative=Vector2(1,1)
		m._input(stationary)
		check(not m.menu.on_keys and m.menu.hovered=="toggle_subtitles","moving pointer restores hover")
		var active=m.profile.config.subtitles
		var toggle=point_for("toggle_subtitles")
		pointer(toggle,1)
		pointer(point_for("pref_1"),0)
		check(m.profile.config.subtitles==active and not m.pad,"release elsewhere cancels activation and exits pad mode")
		pointer(toggle,1)
		pointer(toggle,0)
		check(m.profile.config.subtitles!=active,"release over toggle activates once")
		key(KEY_ENTER)
		check(m.profile.config.subtitles==active,"keyboard confirm after pointer use")
	m.act("pref_2")
	await draw_twice()
	var cycle=point_for("cycle_ui_scale")
	pointer(cycle,1)
	pointer(cycle,0)
	check(m.profile.config.ui_scale==0,"scale switches via pointer")
	await draw_twice()
	m.act("cycle_ui_scale")
	m.act("pref_0")
	m.act("toggle_swap_sticks")
	check(m.profile.config.swap_sticks and m.profile.config.ui_scale==1,"left handed controls")
	m.act("pref_1")
	await draw_twice()

func test_fov():
	m.act("pref_2")
	await draw_twice()
	pointer(point_for("slider_fov",.5),1)
	check(m.profile.config.fov==80. and m.camera.fov==80.,"display FOV changes world view")
	pointer(point_for("slider_fov",-1.),-1)
	check(m.camera.fov==50.,"minimum FOV")
	pointer(point_for("slider_fov",1.3),-1)
	check(m.camera.fov==110.,"maximum FOV")
	pointer(point_for("slider_fov",.75),0)
	key(KEY_LEFT)
	check(m.profile.config.fov==94. and m.camera.fov==94.,"one degree keyboard step")
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(m.profile.config.fov==95. and m.camera.fov==95.,"one degree pad step")
	await snap("fov_display")
	m.act("pref_0")
	await draw_twice()
	pointer(point_for("slider_fov",.6),1)
	pointer(point_for("slider_fov",.6),0)
	check(m.profile.config.fov==86. and m.camera.fov==86. and m.vm.camera.fov==57.,"gameplay FOV keeps the weapon independent")
	await snap("fov_gameplay")
	m.act("pref_1")
	await draw_twice()

func test_frame_limit():
	m.act("pref_2")
	await draw_twice()
	var cfg=m.profile.config
	var id="slider_fps_limit"
	var sync=cfg.vsync
	check(Engine.max_fps==0 and cfg.fps_limit==0,"default has no hidden FPS limit")
	pointer(point_for(id,1.),1)
	check(Engine.max_fps==360,"maximum frame limit")
	pointer(point_for(id,-.1),0)
	check(Engine.max_fps==0,"left end removes the limit")
	key(KEY_RIGHT)
	check(Engine.max_fps==30,"first level after uncapped")
	pad(JOY_BUTTON_DPAD_LEFT)
	check(Engine.max_fps==0,"pad can uncap")
	pad(JOY_BUTTON_A)
	check(Engine.max_fps==60,"confirm selects 60")
	key(KEY_ENTER)
	check(Engine.max_fps==90,"confirm cycles common limits")
	for target in Main.FRAME_LIMITS:
		var near=point_for(id,(target-1.-29.)/(360.-29.))
		pointer(near,1)
		pointer(near,0)
		check(Engine.max_fps==target,"pointer snaps to "+str(target))
	key(KEY_ENTER)
	check(Engine.max_fps==0,"confirm wraps to uncapped")
	var x=(162.-29.)/(360.-29.)
	pointer(point_for(id,x),1)
	pointer(point_for(id,x),0)
	check(cfg.fps_limit==162 and Engine.max_fps==162 and cfg.vsync==sync,"precise slider independent of sync")
	key(KEY_RIGHT)
	check(cfg.fps_limit==163 and Engine.max_fps==163,"one FPS keyboard step")
	m.audio.in_background=true
	m.apply_frame_limit()
	check(Engine.max_fps==30 and cfg.fps_limit==163,"temporary background cap")
	m.act("toggle_limit_background")
	check(Engine.max_fps==163,"background limit optional")
	m.act("toggle_limit_background")
	m.audio.in_background=false
	m.apply_frame_limit()
	check(Engine.max_fps==163,"foreground limit restored")
	await snap("frame_limit")
	var saved=m.Profile.new()
	saved.file_name=m.profile.file_name
	saved.read()
	check(saved.config.fps_limit==163 and saved.config.limit_background,"frame preferences persisted")
	var original=root.scaling_3d_scale
	var weapon=m.vm.frame_size
	for index in [1,2,0]:
		var target=point_for("cycle_world_scale")
		pointer(target,1)
		pointer(target,0)
		await draw_twice()
		var desired=Main.WORLD_SCALES[index]*.01 if index else original
		var mode=Viewport.SCALING_3D_MODE_FSR if index else Viewport.SCALING_3D_MODE_BILINEAR
		check(cfg.world_scale==index and is_equal_approx(root.scaling_3d_scale,desired) and root.scaling_3d_mode==mode,"world scale cycle "+str(index))
		check(m.vm.frame_size==weapon and Engine.max_fps==163,"independent weapon resolution and cap")
		saved.read()
		check(saved.config.world_scale==index,"world scale persisted")
		if index==1:await snap("fsr")
	var hdr=point_for("toggle_hdr_output")
	pointer(hdr,1)
	pointer(hdr,0)
	saved.read()
	check(cfg.hdr_output and saved.config.hdr_output,"HDR preference persists")
	var shortcut=InputEventKey.new()
	shortcut.pressed=true
	shortcut.physical_keycode=KEY_ENTER
	shortcut.alt_pressed=true
	m._input(shortcut)
	check(cfg.fullscreen and cfg.hdr_output and m.phase=="settings","Alt+Enter toggles only fullscreen")
	m._input(shortcut)
	m.act("reset_settings")
	m.act("confirm")
	check(Engine.max_fps==0 and cfg.fps_limit==0,"reset restores uncapped")
	check(not cfg.hdr_output,"default display is SDR")

func test():
	m=Main.new()
	m.testing=true
	m.scripted_inputs=true
	root.add_child(m)
	# Only the explicit m._input() calls below drive this offscreen pilot.
	m.set_process_input(false)
	m.profile.file_name="res://.work/device_test.sav"
	m.profile.memory_only=false
	m.act("settings")
	m.act("controls")
	m.act("bind_dash")
	key(KEY_F11)
	key(KEY_F1)
	check(m.change_key=="dash" and m.phase=="controls" and m.key_code("dash")==KEY_SHIFT and not m.profile.config.fullscreen,"reserved keys protected")
	key(KEY_Q)
	check(m.key_code("switch")==KEY_SHIFT and m.key_code("dash")==KEY_Q,"key collision swaps")
	m.act("bind_power")
	click(MOUSE_BUTTON_XBUTTON1)
	check(m.key_text("power")=="M4","side button mapping")
	m.act("bind_interact")
	click(MOUSE_BUTTON_WHEEL_UP)
	check(m.binds.find(-MOUSE_BUTTON_WHEEL_UP)=="interact","wheel maps to single action")
	m.act("bind_fire")
	click(MOUSE_BUTTON_WHEEL_DOWN)
	check(m.change_key=="fire" and m.key_code("fire")==-1,"wheel invalid for continuous action")
	key(KEY_ESCAPE)
	check(m.change_key=="" and m.phase=="controls","escape cancels capture")
	m.act("device_1")
	m.act("bind_power")
	trigger(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(m.binds.get_code("power",true)==m.binds.RT and m.binds.get_code("fire",true)==JOY_BUTTON_RIGHT_SHOULDER,"pad trigger swap")
	trigger(JOY_AXIS_TRIGGER_RIGHT,0)
	m.act("bind_jump")
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(m.key_text("jump")=="D RIGHT","pad display text")
	m.act("reset_keys")
	check(m.phase=="confirm" and m.binds.get_code("jump",true)==JOY_BUTTON_DPAD_RIGHT,"controller reset waits for confirmation")
	pad(JOY_BUTTON_B)
	check(m.phase=="controls" and m.binds.get_code("jump",true)==JOY_BUTTON_DPAD_RIGHT,"controller reset cancelled")
	m.act("reset_keys")
	m.act("confirm")
	check(m.phase=="controls" and m.binds.get_code("jump",true)==JOY_BUTTON_A and m.key_code("dash")==KEY_Q,"device-only reset")
	m.back()
	m.act("toggle_swap_sticks")
	m.act("reset_settings")
	key(KEY_ESCAPE)
	check(m.phase=="settings" and m.profile.config.swap_sticks,"preserve settings on cancel")
	m.act("reset_settings")
	m.act("confirm")
	check(m.phase=="settings" and not m.profile.config.swap_sticks and m.key_code("dash")==KEY_Q,"reset settings keeps bindings")
	await test_frame_limit()
	m.act("pref_1")
	await test_sliders()
	await test_fov()
	m.act("cycle_dynamic_range")
	m.adjust("threat_volume",0.0)
	m.adjust("weapon_volume",.74)
	m.adjust("stereo",.39)
	m.adjust("music",0.0)
	m.act("toggle_cooldown_keys")
	m.act("toggle_toggle_focus")
	var a=m.audio
	var c=m.profile.config
	check(a.compressor.ratio>2 and absf(a.width.pan_pullout-.39)<.01,"compressor and stereo")
	check(AudioServer.is_bus_mute(a.bus_indices.music) and AudioServer.is_bus_mute(a.bus_indices.threat_volume),"muted groups")
	check(not AudioServer.is_bus_mute(a.bus_indices.weapon_volume) and not AudioServer.is_bus_mute(a.bus_indices.voice_volume),"unrelated channels unaffected")
	check(AudioServer.get_bus_send(a.bus_indices.weapon_volume)=="Effects" and AudioServer.get_bus_send(a.bus_indices.voice_volume)=="Master","bus routing")
	a.in_background=true
	a.apply_settings()
	check(AudioServer.is_bus_mute(0),"background mute")
	a.in_background=false
	a.apply_settings()
	m.profile.write()
	var loaded=m.Profile.new()
	loaded.file_name=m.profile.file_name
	loaded.read()
	check(loaded.keybinds==m.profile.keybinds and loaded.config==c,"bindings and settings saved")
	m.back()
	m.act("new")
	m.act("hero_5")
	m.act("deploy")
	check(m.phase=="crew" and m.g==null,"cannot deploy locked pilot")
	m.profile.stats.stations=m.C.NIKO_GOAL
	m.act("hero_5")
	a.radio.tick(.71,"crew")
	check(a.radio.line!="","selection voice starts with a subtitle")
	await snap("niko_select")
	m.mode="seed"
	m.seed_text="451189"
	m.act("deploy")
	var r=m.run
	check(m.phase=="play" and r.hero==5,"unlocked deployment")
	check(m.frame_gap(1000)=="" and m.frame_gap(1017)=="","initial and normal frames are quiet")
	m.frame_checkpoint_ms=642
	m.frame_room_ms=0
	m.last_play_ms=701
	var gap=m.frame_gap(2417)
	check("1400 ms" in gap and "checkpoint 642 ms" in gap and "play update 701 ms" in gap and "room "+r.cell().code in gap,"wall clock distinguishes simulation and disk work")
	check(m.frame_gap(2424)=="" and m.frame_checkpoint_ms==0 and m.last_play_ms==0,"frame costs do not carry over")
	a.in_background=true
	check(m.frame_gap(5400)=="" and m.frame_start_ms==-1,"unfocused game cannot report a hitch")
	a.in_background=false
	a.radio.tick(.85,"play")
	check(a.radio.who=="Meridian","station call supersedes selection")
	var total=a.radio.spoken
	a.radio.schedule("niko",4,0,"banter")
	check(a.radio.pending.is_empty() and total==a.radio.spoken,"does not interrupt speech")
	for j in 56:m.step_game(.04,Vector2.ZERO,0)
	key(KEY_Q)
	check(m.buttons&Sim.DASH and not m.buttons&Sim.SWAP,"new dash key")
	click(MOUSE_BUTTON_XBUTTON1)
	check(m.buttons&Sim.POWER!=0,"mouse mapped power")
	m.step_game(.02,Vector2.ZERO,m.buttons)
	m.buttons=0
	key(KEY_CTRL)
	check(m.steady,"toggle aim")
	key(KEY_TAB)
	check(m.phase=="map","map key")
	key(KEY_TAB)
	check(m.phase=="play","close map")
	pad(JOY_BUTTON_A)
	check(m.buttons&Sim.JUMP!=0,"gamepad jump")
	key(KEY_ESCAPE)
	check(m.phase=="pause","pause")
	pad(JOY_BUTTON_START)
	check(m.phase=="play","controller resume")
	trigger(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(m.binds.triggers[m.binds.RT],"held trigger recognized")
	m.controller_changed(1,false)
	check(m.phase=="play","unrelated controller ignored")
	m.controller_changed(0,false)
	check(m.phase=="pause" and m.joy==-1 and m.binds.joy==-1 and m.buttons==0 and not m.binds.triggers[m.binds.RT],"disconnection releases trigger and pauses safely")
	key(KEY_ESCAPE)
	check(m.phase=="play" and m.released_fire,"no stuck fire after reconnecting by keyboard")
	await snap("turret")
	for role in a.radio.Sheet.LINES:
		var j=0
		for label in a.radio.Sheet.LINES[role]:
			var stream=load("res://assets/voices/%s_%d.wav"%[role,j])
			check(stream and stream.get_length()>.31 and stream.get_length()<7.0,"voice %s %d"%[role,j])
			j+=1
	m.pause_game()
	m.act("settings")
	await test_fov()
	await snap("sound_full")
	a.shutdown()
	await m.drain_audio()
	print("Controls, dialogue and sound ",checks-bad,"/",checks)
	quit(1 if bad>0 else 0)
