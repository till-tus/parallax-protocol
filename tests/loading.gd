extends SceneTree

# Drive the actual boot scene, including the threaded resource load, with a
# memory-only profile. The other main-scene tests run without presentation.
var game
var loader
var bad:=0
var checks:=0
var capture:=false
var start:=0

func _init():call_deferred("test")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func sample(label:String):
	var steps=[]
	while loader.visible:
		await RenderingServer.frame_post_draw
		if loader.step in steps:continue
		steps.append(loader.step)
		print(label," ",loader.step," ",loader.status," at ",Time.get_ticks_msec()-start," ms")
		if capture:
			var path="res://.work/loading_%s_%d.png"%[label,loader.step]
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
		if game:
			var event=InputEventKey.new()
			event.physical_keycode=KEY_ESCAPE
			event.pressed=true
			var phase=game.phase
			game._input(event)
			check(game.phase==phase,"suppressed input during load")
			if game.g:check(game.g.time==0.,"no combat under cover")
	return steps

func test():
	if "--test" not in OS.get_cmdline_user_args():
		printerr("Requires -- --test for an isolated profile")
		quit(1)
		return
	capture="--capture" in OS.get_cmdline_user_args()
	start=Time.get_ticks_msec()
	var boot=load("res://game.tscn").instantiate()
	root.add_child(boot)
	loader=boot.get_child(0).get_child(0)
	var seen=await sample("boot")
	game=boot.get_child(1)
	game.scripted_inputs=true
	check(game.profile.memory_only and game.phase=="home" and seen.has(0) and seen.has(5),"boot presented")
	game.act("new")
	game.mode="seed"
	game.seed_text="384735"
	await RenderingServer.frame_post_draw
	start=Time.get_ticks_msec()
	game.act("deploy")
	check(loader.visible and not game.g,"deploy presents before simulation setup")
	game.act("deploy")
	seen=await sample("deploy")
	check(seen==[0,1,2,3,4,5],"all room setup stages drawn")
	check(game.g and game.phase=="play" and game.world and game.vm.surface.visible,"ready")
	check(game.profile.stats.attempts==1,"one expedition")
	var code=game.run.code
	game.pause_game()
	game.home()
	game.profile.config.motion=0.
	start=Time.get_ticks_msec()
	game.act("continue")
	seen=await sample("resume")
	check(game.phase=="pause" and game.run.code==code,"restore target preserved")
	check(seen.has(5) and loader.elapsed==0.,"static transition with motion off")
	print("LOADING ",checks-bad,"/",checks)
	await game.quit_game(int(bad>0))
