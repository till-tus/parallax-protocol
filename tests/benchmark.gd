extends SceneTree
# Editor entry point. The Windows build calls the same replay from boot.
const Replay=preload("res://game/benchmark.gd")

func _init():
	var replay=Replay.new()
	root.add_child(replay)
	replay.call_deferred("begin",OS.get_cmdline_user_args())
