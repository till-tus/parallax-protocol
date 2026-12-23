extends SceneTree
const Station=preload("res://world/station.gd")
const Run=preload("res://game/run.gd")
const Combat=preload("res://game/combat.gd")
const Entity=preload("res://world/entity.gd")
const C=preload("res://game/catalog.gd")

func _init():
	call_deferred("test_view")

func test_view():
	var cam=Camera3D.new()
	cam.fov=67
	cam.near=0.035
	root.add_child(cam)
	var state=Run.new()
	state.start(384735,0,0,false)
	state.enter_cell(7,2)
	state.cells[7].kind="boss"
	state.layout=8
	var g=Combat.new(state)
	var stage=Station.new()
	root.add_child(stage)
	stage.build(g)
	cam.position=Vector3(0,1.52,5.4)
	cam.rotation=Vector3(-0.08,0,0)
	var sheet=Image.create(1280,2240,false,Image.FORMAT_RGBA8)
	for index in C.FOES.size():
		g.bots.clear()
		var id=C.FOES.keys()[index]
		var bot=g.spawn(id,Vector3(0,0,1.65))
		if bot.boss:
			cam.position=Vector3(0,bot.center().y,10.6)
			cam.rotation.x=0.016
		if bot.flier and not bot.boss:
			cam.rotation.x=(bot.center().y-1.52)*0.24
		elif not bot.boss:
			cam.rotation.x=-0.08
		bot.facing=Vector3(0.269,0,1).normalized()
		bot.spawn=0
		bot.age=2
		var m=Entity.new()
		root.add_child(m)
		m.make(bot)
		m.render(0.015,g,1.0)
		for j in (20 if index==0 else 4):
			stage.update(0.016,false)
			await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var crop=img.get_region(Rect2i(320,40,640,640))
		crop.resize(320,320,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(crop,Rect2i(0,0,320,320),Vector2i((index%4)*320,(index/4)*320))
		print(id, " draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		m.queue_free()
		await process_frame
	sheet.save_png(ProjectSettings.globalize_path("res://.work/mascots.png"))
	quit()
