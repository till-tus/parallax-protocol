extends SceneTree
# Automated native presentation tour. This is excluded from release exports.
const Main=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const C=preload("res://game/catalog.gd")
var m
var bad:=0
var checks:=0
var no_pics:=false
func _init():call_deferred("test")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		printerr("ERROR ",msg)
		bad+=1

func action(id:String):
	m.act(id)

func advance(n:int,dt:float=0.045):
	for i in n:
		if m.phase=="play":m.step_game(dt,Vector2.ZERO,0)
		else:m.menu.update(dt)

func snap(name:String):
	if m.phase!="play":
		m.menu.age=1.0
		m.menu.changed_t=0
		m.menu.queue_redraw()
	for i in 3:await RenderingServer.frame_post_draw
	if not no_pics:root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.work/play_"+name+".png"))
	print("Tested ",name," - ",m.phase," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func test():
	no_pics="--skip-images" in OS.get_cmdline_user_args()
	m=Main.new()
	m.testing=true
	root.add_child(m)
	await snap("home")
	action("settings")
	await snap("settings")
	action("pref_1")
	await snap("audio")
	action("cycle_dynamic_range")
	action("pref_2")
	await snap("display")
	action("controls")
	await snap("controls")
	action("device_1")
	await snap("controller")
	m.back()
	m.back()
	action("research")
	m.profile.lab().data=230
	action("invest_0")
	await snap("research")
	m.back()
	action("guide")
	for i in 6:
		action("book_"+str(i))
		await snap("guide"+str(i))
	m.back()
	action("new")
	for i in C.HEROES.size():
		action("hero_"+str(i))
		await snap("crew"+str(i))
	action("hero_0")
	action("seed")
	m.seed_draft="384735"
	await snap("seed")
	action("apply_seed")
	action("deploy")
	check(m.run.code==384735 and m.run.max_hp==106,"seed and lab stats")
	advance(56)
	await snap("start")
	action("pause")
	await snap("pause")
	action("save_exit")
	await snap("saved")
	action("continue")
	check(m.phase=="pause" and m.g.bots.size()>0,"recover combat")
	m.back()
	action("map")
	await snap("map")
	m.back()
	for j in 35:
		m.step_game(0.048,Vector2(0.339,0),Sim.FIRE|(Sim.POWER if j==2 else 0))
		if j==8:await snap("power")
	m.step_game(0.045,Vector2.ZERO,Sim.RELOAD)
	advance(14)
	await snap("reload")
	check(m.g.nearby_door()==-1,"sealed under fire")
	# Resolve encounters with controlled inputs so that the test doesn't depend on aim.
	m.g.clear_room()
	advance(29)
	check(m.phase=="reward","charm selection after combat")
	await snap("reward")
	action("pick_1")
	check(m.phase=="play" and not m.run.keepsake.is_empty() and m.run.charms.size()==0,"single dangling charm after first fight")
	advance(49)
	await snap("clear")
	m.g.pos=m.g.arena.gates[0]*0.893
	m.yaw=atan2(-m.g.pos.x,-m.g.pos.z)
	advance(7)
	await snap("door")
	m.interact()
	check(m.run.at!=0,"walk through a door")
	advance(25)
	await snap("next")
	var shop=-1
	var boss=-1
	for cell in m.run.cells:
		if cell.kind=="supply":shop=cell.index
		elif cell.kind=="boss":boss=cell.index
		cell.cleared=true
		cell.visited=true
		cell.seen=true
	m.run.cells[boss].cleared=false
	m.g.cleared=true
	m.run.tickets=380
	m.run.hp=47
	m.open_map()
	await snap("many")
	check(shop>=0,"shop on floor one")
	if shop>=0:
		action("goto_"+str(shop))
		check(m.run.is_shop() and m.g.cleared,"travel to a supply room")
		advance(34)
		await snap("vendor")
		m.g.pos=m.g.arena.start*0.42
		m.interact()
		await snap("shop")
		action("pick_0")
		action("pick_1")
		action("pick_2")
		check(m.run.purchases==3 and m.run.hp==79,"purchases")
		await snap("purchased")
		m.back()
	for id in C.CHARMS:
		if m.run.charms.size()<C.MAX_CHARMS and m.run.finding_allowed(id) and not m.run.rank(id):m.run.add_charm(id)
	m.vm.inspecting=true
	advance(33)
	await snap("charms")
	m.open_map()
	action("map_1")
	await snap("equipment")
	m.back()
	m.vm.inspecting=false
	m.offers.state.left=1
	m.offers.state.kind="gun"
	m.go(m.offers.next_screen())
	await snap("guns")
	action("pick_0")
	await snap("swapgun")
	action("replace_0")
	check(m.phase=="play" or m.phase=="shop","gun replacement complete")
	if m.phase=="shop":m.back()
	m.offers.state.left=1
	m.offers.state.kind="charm"
	m.go(m.offers.next_screen())
	await snap("finding")
	for i in m.offers.state.options.size():
		if m.run.rank(m.offers.state.options[i])==0:
			action("pick_"+str(i))
			await snap("replace")
			action("replace_3")
			break
	check(m.run.charms.size()==C.MAX_CHARMS,"charm replacement")
	if m.phase=="shop":m.back()
	m.travel(m.run.cells[boss].links.values()[0],true)
	var entry=-1
	for i in m.run.choices.size():
		if m.run.choices[i].target==boss:entry=i
	check(entry>=0,"boss reachable")
	m.travel(entry)
	advance(61)
	await snap("boss")
	m.g.clear_room()
	advance(32)
	await snap("bossreward")
	action("skip")
	advance(44)
	m.g.pos=m.g.arena.gate_to_sector*0.89
	m.yaw=atan2(-m.g.pos.x,-m.g.pos.z)
	advance(7)
	await snap("lift")
	m.interact()
	check(m.run.sector==1,"boss lift")
	advance(57)
	await snap("sector2")
	m.g.invuln=0
	m.g.guard=0
	m.g.hurt(300,Vector3.ZERO,"bull")
	advance(1)
	await snap("lost")
	check(m.phase=="lost" and m.profile.saved.is_empty(),"end on death")
	action("home")
	action("records")
	await snap("records")
	m.back()
	print("Journey checks ",checks-bad,"/",checks)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
