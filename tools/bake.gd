extends SceneTree
# Bake transparent artwork from the actual models for the quick swap, pickup,
# inventory and collection screens. No runtime readbacks are needed.
const C=preload("res://game/catalog.gd")
const K=preload("res://world/kit.gd")
const Studio=preload("res://world/studio.gd")
const Blaster=preload("res://world/blaster.gd")
const Trinkets=preload("res://world/trinkets.gd")

func _init():
	call_deferred("bake")

func bake():
	var vp=SubViewport.new()
	vp.own_world_3d=true
	vp.size=Vector2i(832,512)
	vp.transparent_bg=true
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env=Studio.setup(vp,0,true)
	env.environment.tonemap_exposure=0.85
	for child in vp.get_children():
		if child is DirectionalLight3D:
			child.directional_shadow_max_distance=8.5
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var summary=Image.create(1152,1570,false,Image.FORMAT_RGBA8)
	summary.fill(Color("1d3056"))
	var finishes=Image.create(864,537,false,Image.FORMAT_RGBA8)
	finishes.fill(Color("1d3056"))
	var index=0
	var keys=C.GUNS.keys()+C.KEEPSAKES.keys()+C.CHARMS.keys()+["heart","tag","biogel"]
	if "--finishes" in OS.get_cmdline_user_args():keys=[]
	for i in C.PAINTS.size():
		keys.append("finish_"+str(i))
		if i==0:continue
		for model_id in C.GUNS:
			if model_id!="popper":keys.append("finish_"+str(i)+"_"+model_id)
	var medical="--medical" in OS.get_cmdline_user_args()
	if medical:keys=["biogel"]
	for k in keys:
		var model=K.node(vp)
		var skin=k.begins_with("finish_")
		var is_weapon=k in C.GUNS or skin
		var gun_id=k.get_slice("_",2) if k.count("_")==2 else ("popper" if skin else k)
		if is_weapon:
			vp.size=Vector2i(832,512)
			cam.size=0.59 if gun_id not in ["rail","spinner","rocket"] else 0.70
			cam.position=Vector3(0,0.312,1.45)
			var g=Blaster.new()
			model.add_child(g)
			if skin:g.build(gun_id,int(k.get_slice("_",1)))
			else:g.build(k)
			var mid=(g.muzzle.position.z+0.138)*0.5
			g.position=Vector3(0,0.045,-mid)
			model.rotation=Vector3(0.0,1.98,-0.145)
		else:
			vp.size=Vector2i(448,448)
			cam.size=2.83
			cam.position=Vector3(0,0.34,4)
			var charm=Trinkets.build(model,k,1,k in C.KEEPSAKES)
			model.rotation=Vector3(-0.02,-0.23,0.116)
			charm.position.y=-0.093
		cam.look_at(Vector3.ZERO)
		for j in (12 if index==0 or index==12 else 4):
			await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		if skin and gun_id!="popper":img.resize(572,352,Image.INTERPOLATE_LANCZOS)
		var result=img.save_png(ProjectSettings.globalize_path("res://assets/gear/"+k+".png"))
		if result!=OK:
			printerr("Export error ",k)
		if is_weapon:
			img.resize(288,177,Image.INTERPOLATE_LANCZOS)
			if skin and gun_id!="popper":pass
			elif skin:
				var number=int(k.get_slice("_",1))
				finishes.blend_rect(img,Rect2i(0,0,288,177),Vector2i(number%3*288,(number/3)*179))
			else:summary.blend_rect(img,Rect2i(0,0,288,177),Vector2i(index%4*288,(index/4)*179))
		elif not medical:
			img.resize(144,144,Image.INTERPOLATE_LANCZOS)
			summary.blend_rect(img,Rect2i(0,0,144,144),Vector2i((index-12)%8*144,550+((index-12)/8)*145))
		model.queue_free()
		await process_frame
		index+=1
	print("Baked ",index," catalog items")
	if medical:
		quit()
		return
	finishes.save_png(ProjectSettings.globalize_path("res://.work/finishes.png"))
	if "--finishes" not in OS.get_cmdline_user_args():summary.save_png(ProjectSettings.globalize_path("res://.work/catalog.png"))
	quit()
