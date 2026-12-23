extends SceneTree
const Station=preload("res://world/station.gd")
const Run=preload("res://game/run.gd")
const Combat=preload("res://game/combat.gd")
const VM=preload("res://world/viewmodel.gd")
const C=preload("res://game/catalog.gd")

func _init():
	call_deferred("test_view")

func test_view():
	var cam=Camera3D.new()
	cam.fov=69
	cam.near=0.035
	root.add_child(cam)
	var state=Run.new()
	state.start(384735,0,0,false)
	var g=Combat.new(state)
	var stage=Station.new()
	root.add_child(stage)
	stage.build(g)
	cam.position=g.eye()
	cam.rotation=Vector3(0.022,0,0)
	var overlay=CanvasLayer.new()
	root.add_child(overlay)
	var canvas=Control.new()
	overlay.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vm=VM.new()
	root.add_child(vm)
	vm.create(canvas)
	var sheet=Image.create(1440,1080,false,Image.FORMAT_RGBA8)
	for index in 12:
		var id=C.GUNS.keys()[index]
		state.hero=index%8
		state._install_gun(id)
		state.charms={}
		state.keepsake="" if index==0 else C.KEEPSAKES.keys()[index%C.KEEPSAKES.size()]
		state.keepsake_rank=2
		if index>0:
			for i in mini(index,5):
				state._install_finding(C.CHARMS.keys()[(i*3+index)%24])
		for j in 59:
			vm.render(1.0/80,g,Vector2.ZERO)
		for j in (20 if index==0 else 6):
			stage.update(0.016,false)
			await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		if index>=0:
			img.save_png(ProjectSettings.globalize_path("res://.work/view"+str(index)+".png"))
		var crop=img.get_region(Rect2i(640,360,640,360))
		crop.resize(480,270,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(crop,Rect2i(0,0,480,270),Vector2i((index%3)*480,(index/3)*270))
		print(id, " muzzle ",vm.muzzle_uv()," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	sheet.save_png(ProjectSettings.globalize_path("res://.work/weapon_sheet.png"))
	quit()
