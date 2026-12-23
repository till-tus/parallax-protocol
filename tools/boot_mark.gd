extends SceneTree

# Render the first frame of the real loading canvas for the interval
# before the engine can start processing scripts.
func _init():call_deferred("capture")

func capture():
	var canvas=preload("res://ui/loading.gd").new()
	canvas.motion=0.
	root.add_child(canvas)
	for i in 3:await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if frame.is_empty() or frame.get_size()!=Vector2i(1600,900):
		printerr("Capture requires --resolution 1600x900")
		quit(1)
		return
	frame.convert(Image.FORMAT_RGB8)
	var result=frame.save_png("res://assets/startup.png")
	print("Startup panel ",result)
	quit(int(result!=OK))
