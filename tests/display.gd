extends SceneTree
# Exercise the real window path without opening a player profile. Leave
# fullscreen alone so a run can use an off-screen test window.
const Main=preload("res://game/main.gd")
var checks:=0
var failures:=0

func _init():call_deferred("test")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func test():
	var m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	m.set_process_input(false)
	await RenderingServer.frame_post_draw
	check(m.profile.memory_only,"profile isolated")
	var cfg=m.profile.config
	cfg.fullscreen=false
	cfg.limit_background=true
	m.testing=false
	print("HDR supported on test display ",DisplayServer.window_is_hdr_output_supported())
	for requested in [true,false]:
		cfg.hdr_output=requested
		m.use_settings()
		await RenderingServer.frame_post_draw
		check(root.hdr_output_requested==requested,"HDR follows preference")
		check(m.vm.full_view.use_hdr_2d==requested and m.vm.combat_view.use_hdr_2d==requested,"match both weapon viewports")
		if not DisplayServer.window_is_hdr_output_supported():
			check(not DisplayServer.window_is_hdr_output_enabled(),"SDR fallback")
	for sync in [false,true,false]:
		for limit in [0,60,162,360]:
			cfg.vsync=sync
			cfg.fps_limit=limit
			m.use_settings()
			await RenderingServer.frame_post_draw
			var mode=DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED
			check(DisplayServer.window_get_vsync_mode()==mode,"window sync "+str(sync))
			check(Engine.max_fps==limit,"foreground limit "+str(limit))
			m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			check(m.audio.in_background and Engine.max_fps==30 and cfg.fps_limit==limit,"preserve preference on focus loss")
			m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			check(not m.audio.in_background and Engine.max_fps==limit,"restore on focus")
			check(cfg.vsync==sync and DisplayServer.window_get_vsync_mode()==mode,"focus preserves V-Sync")
	cfg.limit_background=false
	cfg.fps_limit=117
	m.use_settings()
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(Engine.max_fps==117,"background limit disabled")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for quality in [2,0,1,2]:
		cfg.quality=quality
		for scale in [0,1,2,0]:
			cfg.world_scale=scale
			m.use_settings()
			await RenderingServer.frame_post_draw
			var original=[.78,1.,clampf(1152./root.size.y,1.,1.16)][quality]
			var factor=[original,.85,.7][scale]
			var upscaler=Viewport.SCALING_3D_MODE_FSR if scale else Viewport.SCALING_3D_MODE_BILINEAR
			check(root.scaling_3d_mode==upscaler and is_equal_approx(root.scaling_3d_scale,factor),"room scale "+str(scale))
			check(root.use_taa==(quality==2) and m.vm.quality==quality and Engine.max_fps==117,"preserve preset and limit")
	m.testing=true
	Engine.max_fps=0
	m.audio.shutdown()
	await m.drain_audio()
	m.free()
	print("Display limits ",checks-failures,"/",checks)
	quit(int(failures!=0))
