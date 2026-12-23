extends SceneTree
const Station=preload("res://world/station.gd")
const Run=preload("res://game/run.gd")
const Combat=preload("res://game/combat.gd")

func _init():
	call_deferred("run_test")

func run_test():
	var cam=Camera3D.new()
	cam.fov=69
	cam.near=0.035
	root.add_child(cam)
	var args=OS.get_cmdline_user_args()
	var levels=range(6)
	if args.size()>0:levels=[int(args[0])]
	for z in levels:
		var state=Run.new()
		state.start(384735,0,0,false)
		if z>0:
			state.itinerary[1]=z
			state.enter_sector(1)
			state.layout=[0,5,1,0,2,4][z]
		var g=Combat.new(state)
		var stage=Station.new()
		root.add_child(stage)
		var start=Time.get_ticks_msec()
		stage.build(g)
		print("Created zone ",z," in ",Time.get_ticks_msec()-start,"ms")
		cam.position=g.eye()
		cam.rotation=Vector3(0.022,0,0)
		for j in 17:
			stage.update(0.06,false)
			await RenderingServer.frame_post_draw
		take("world"+str(z))
		cam.position=Vector3(1.0,2.4,1.3)
		cam.rotation=Vector3(0,0.971,0)
		for j in 6:
			await RenderingServer.frame_post_draw
		take("side"+str(z))
		stage.queue_free()
		await process_frame
		await process_frame
	quit()

func take(id:String):
	var img=root.get_texture().get_image()
	var result=img.save_png(ProjectSettings.globalize_path("res://.work/"+id+".png"))
	print(id," ",result," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
