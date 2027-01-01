extends Node

# Drivers can enumerate a Vulkan device even when the desktop won't give
# it a presentation surface. Detect that case before opening a profile.
const Loading=preload("res://ui/loading.gd")
const MAIN_PATH="res://game/main.gd"

class PresentationCheck extends Logger:
	var failed:=0
	func _log_error(function:String,file:String,_line:int,_code:String,_rationale:String,_editor_notify:bool,_error_type:int,_script_backtraces:Array[ScriptBacktrace]) -> void:
		if function=="swap_chain_resize" and file.contains("vulkan"):
			failed+=1

func _ready():
	var args=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0]=="--benchmark":
		# Enter before opening a profile or creating the loading overlay.
		var replay=load("res://game/benchmark.gd").new()
		add_child(replay)
		replay.call_deferred("begin",args.slice(1))
		return
	var layer=CanvasLayer.new()
	layer.layer=100
	add_child(layer)
	var loading=Loading.new()
	layer.add_child(loading)
	var driver=RenderingServer.get_current_rendering_driver_name()
	if OS.has_feature("windows") and not OS.has_feature("editor") and driver=="vulkan" and "--display-fallback" not in args:
		var probe=PresentationCheck.new()
		OS.add_logger(probe)
		var consecutive=0
		for i in 8:
			var errors=probe.failed
			await RenderingServer.frame_post_draw
			consecutive=consecutive+1 if probe.failed>errors else 0
		OS.remove_logger(probe)
		if consecutive>=5:
			print("Vulkan presentation unavailable. Restarting once on Direct3D 12.")
			var options=PackedStringArray(["--rendering-driver","d3d12"])
			if "--self-check" in args:
				options.append_array(["--windowed","--resolution","1280x720","--position","-3400,-2100",
					"--audio-driver","Dummy","--disable-vsync","--quit-after","2400","--log-file",
					OS.get_executable_path().get_base_dir().path_join("check-fallback.log")])
			options.append("--")
			options.append("--display-fallback")
			options.append_array(args)
			OS.set_restart_on_exit(true,options)
			get_tree().quit()
			return
	print("Presentation driver ",driver)
	await loading.report("Loading station",0)
	var script
	if ResourceLoader.load_threaded_request(MAIN_PATH)==OK:
		while ResourceLoader.load_threaded_get_status(MAIN_PATH)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		script=ResourceLoader.load_threaded_get(MAIN_PATH)
	else:script=load(MAIN_PATH)
	if not script:
		await loading.report("Could not load the game. Please restart.",0)
		return
	await loading.report("Preparing instruments",2)
	var main=script.new()
	main.loading=loading
	add_child(main)
	loading.motion=main.profile.config.motion
	await loading.report("Opening launch bay",4)
	await loading.finish()
	main.loading_finished()
	if main.self_test:main.call_deferred("self_check")
