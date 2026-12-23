extends SceneTree
# Compare retained HUD commands to a complete redraw on the same frame.
# Remove the 3D scene so shader time and temporal AA cannot mask a stale dial.
const Main=preload("res://game/main.gd")
const Readout=preload("res://ui/readout.gd")
const Coop=preload("res://game/coop.gd")
var m
var draws=[]
var checks:=0
var bad:=0

func _init():call_deferred("test")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func record(index:int):
	draws[index]+=1

func paint():
	m.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func compare(label:String):
	var current=await paint()
	var before=draws.duplicate()
	m.hud.invalidate_readouts()
	var forced=await paint()
	check(current.get_data()==forced.get_data(),"retained pixels "+label)
	for i in draws.size():
		check(draws[i]==before[i]+1,"full refresh %s %d"%[label,i])

func test():
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	m.set_process_input(false)
	m.profile.config.subtitles=false
	m.profile.config.quality=1
	m.use_settings()
	m.mode="seed"
	m.seed_text="384735"
	m.deploy()
	root.disable_3d=true
	m.vm.active(false)
	var hud=m.hud
	hud.logo_t=0.
	hud.stage_t=0.
	for panel in hud.panels:
		draws.append(0)
		panel.draw.connect(record.bind(panel.part))
	await paint()
	await compare("first room")
	var baseline=draws.duplicate()
	await paint()
	for i in draws.size():
		check(draws[i]-baseline[i]==int(i==Readout.Part.LIVE),"only moving dials redraw "+str(i))
	# Put both recharge tips at the keycaps and compare with the labels forced on top.
	m.profile.config.cooldown_keys=true
	m.g.dash_charges=0
	m.g.dash_recharge=m.g.dash_time()*.05
	m.g.power_cd=m.g.cooldown()*.5
	var charging=await paint()
	var bindings=hud.panels[Readout.Part.BINDINGS]
	bindings.z_index=1
	var labels_on_top=await paint()
	bindings.z_index=0
	check(charging.get_data()==labels_on_top.get_data(),"recharge rings behind hotkeys")
	hud.logo_t=.53
	await compare("closed shutters")
	hud.logo_t=0.
	await compare("open shutters")
	m.run.hp=23
	m.run.tickets+=42
	m.g.guard=1.
	m.g.dash_charges=0
	m.g.dash_recharge=.93
	m.g.power_cd=10.4
	hud.tick(.16)
	await compare("damage and cooldowns")
	hud.tick(.08)
	await compare("health tail")
	m.g.dash_charges=1
	m.g.power_cd=0.
	hud.tick(.21)
	await compare("recharge")
	hud.tick(.53)
	await compare("settled")
	m.profile.config.cooldown_keys=false
	await compare("hidden bindings")
	for size in [2,0,1]:
		m.profile.config.ui_scale=size
		await compare("interface size "+str(size))
	m.lan.team=Coop.new([{"code":384735,"hero":0,"tier":0,"paint":0,"tech":{}},
		{"code":384735,"hero":1,"tier":0,"paint":1,"tech":{}}])
	m.run=m.lan.team.players[0].run
	m.enter_room()
	m.vm.active(false)
	hud.logo_t=0.
	hud.stage_t=0.
	await compare("new pair")
	m.g.partner().run.hp=11
	await compare("ally health")
	m.g.partner().downed=true
	await compare("ally down")
	m.lan.team=null
	m.audio.shutdown()
	await m.drain_audio()
	print("Retained HUD ",checks-bad,"/",checks)
	quit(int(bad!=0))
