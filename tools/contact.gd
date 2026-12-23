extends SceneTree
# Contact sheets for the local rendering test suite. No imported game assets.
func _init():
	var args=OS.get_cmdline_user_args()
	var w=int(args[0])
	var columns=int(args[1])
	var first=Image.load_from_file("res://.work/"+args[3]+".png")
	if not first:quit(1);return
	var h=roundi(w*float(first.get_height())/first.get_width())
	var result=Image.create(w*columns,h*ceili((args.size()-3.)/columns),false,Image.FORMAT_RGBA8)
	for i in range(3,args.size()):
		var picture=Image.load_from_file("res://.work/"+args[i]+".png")
		if not picture:continue
		picture.convert(Image.FORMAT_RGBA8)
		var scale=minf(float(w)/picture.get_width(),float(h)/picture.get_height())
		var size=Vector2i((Vector2(picture.get_size())*scale).round())
		picture.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		var cell=Vector2i(((i-3)%columns)*w,((i-3)/columns)*h)
		result.blit_rect(picture,Rect2i(Vector2i.ZERO,size),cell+(Vector2i(w,h)-size)/2)
	result.save_png(ProjectSettings.globalize_path("res://.work/"+args[2]+".png"))
	quit()
