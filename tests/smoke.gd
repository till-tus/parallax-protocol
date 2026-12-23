extends SceneTree
const C = preload("res://game/catalog.gd")
const Run = preload("res://game/run.gd")
const Combat = preload("res://game/combat.gd")

func _init():
	var state=Run.new()
	state.start(100002,0,0,false)
	var g=Combat.new(state)
	g.emit_fx=false
	g.begin()
	for i in 2000:
		g.step(1.0/90.0,Vector2.ZERO,Vector3.FORWARD,0)
		if g.failed:
			break
	print("Stationary test • HP ",state.hp," in ",snapped(g.time,0.01),"s. Bots ",g.bots.size()," shots ",g.orbs.size())
	quit(0 if g.failed else 1)
