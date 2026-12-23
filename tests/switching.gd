extends SceneTree

# Two complete loadouts, including live pendants. Starting a swap and
# lifting the second weapon must not rebuild either model during combat.
const Main=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
var m
var bad:=0
var checks:=0

func _init():call_deferred("test")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		bad+=1
		if bad<10:printerr("FAIL ",what)

func test():
	m=Main.new()
	m.testing=true
	m.profile.config.quality=1
	root.add_child(m)
	m.mode="seed"
	m.seed_text="397624"
	m.deploy()
	m.set_process(false)
	var g=m.g
	var run=m.run
	var vm=m.vm
	g.started=true
	g.cleared=true
	g.invuln=600.
	run._install_gun("spinner")
	run.equip("micro")
	run.equip("jar")
	var baseline="--baseline" in OS.get_cmdline_user_args()
	var models={}
	var swaps=0
	var poses=[]
	var frames=[]
	var prior=Time.get_ticks_usec()
	for i in 560:
		var old=vm.model
		var start=Time.get_ticks_usec()
		var step=i%56
		m.step_game(1./60.,Vector2.ZERO,Sim.SWAP if step==43 else (Sim.FIRE if step==35 else 0))
		var cost=Time.get_ticks_usec()-start
		if old!=vm.model and i>15:
			swaps+=1
			poses.append(cost/1000.)
			var gun=vm.model.id
			check(gun==run.gun(),"selected gun")
			check(vm.hands.model==vm.model and vm.model.is_visible_in_tree(),"grip follows weapon")
			check(vm.chains.size()==run.pendants().size() and not vm.flash.visible,"pendants and flash")
			if models.has(gun) and not baseline:
				check(models[gun]==vm.model.get_instance_id(),"reuse "+gun)
			models[gun]=vm.model.get_instance_id()
		if g.swap_left<=0. and i>20:
			check(vm.model.display.text=="%02d"%run.ammo(),"live ammo")
		await RenderingServer.frame_post_draw
		var finish=Time.get_ticks_usec()
		if i>=32:frames.append((finish-prior)/1000.)
		prior=finish
	check(swaps==10 and models.size()==2,"ten swaps")
	if not poses.is_empty():
		poses.sort()
		print("INFO SWAP median step ",poses[poses.size()/2]," ms peak step ",poses.max()," ms worst frame ",frames.max()," ms")
	var former=vm.model
	run.paint=2
	run._install_gun("tesla")
	m.step_game(.016,Vector2.ZERO,0)
	check(vm.model!=former and vm.model.id=="tesla","replacement picked up")
	check(vm.model.display.text=="%02d"%run.ammo(),"replacement ammo")
	print("Weapon switches ",checks-bad,"/",checks)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad else 0)
