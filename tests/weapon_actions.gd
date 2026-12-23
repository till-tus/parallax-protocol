extends SceneTree
# Advance real fire, reload and focus input. Capture the readout from a
# range of poses and ensure it stays on the screen in the usable states.
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
var m
var checks=0
var failures=0
var sheet
var width
var height
var tag="action"

func _init():call_deferred("test")

func expect(value:bool,what:String):
	checks+=1
	if not value:
		failures+=1
		if failures<=9:print("FAIL ",what)

func action(id,index:int):
	var g=m.g
	var run=m.run
	run.hero=index%8
	run.charms={}
	# Each pose tests one specific pendant. A run can now keep two, and
	# replacing the weapon alone preserves both sockets.
	run.keepsake=""
	run.keepsake_rank=0
	run.secondary=""
	run.secondary_rank=0
	run.weapons.clear()
	run.slot=0
	run._install_gun(id)
	run.access(C.KEEPSAKES.keys())
	var pendant=C.KEEPSAKES.keys()[index%C.KEEPSAKES.size()]
	expect(run.equip(pendant),"equip "+pendant)
	m.vm.version=-1
	g.fire_cd=0.
	g.swap_left=0.
	g.reload_left=0.
	g.burst=0
	g.spin=0.
	for i in 43:m.step_game(1./75,Vector2.ZERO,0)
	# Exercise mouse aim, supersized magazines, quick reload, and inspect.
	var done=false
	var seated=0
	var shot=0
	for i in 158:
		var b=0
		if i>=2 and i<20:b=Sim.FIRE
		g.focussed=i>=30 and i<52
		if i==54 and g.reload_left<=0.0:b=Sim.RELOAD
		if g.reload_left>0 and g.ready_to_reload() and not done:
			b=Sim.RELOAD
			done=true
		m.vm.inspecting=i>125
		m.step_game(1./55,Vector2.ZERO,b)
		for p in g.orbs:
			if p.friendly and m.world.balls.has(p.uid):
				var ball=m.world.balls[p.uid]
				var d=-m.camera.global_basis.z.dot(ball.position-m.camera.position)
				if ball.visible:
					expect(d>.015 and ball.scale.x*p.radius<d*.054,id+" excessive angular size")
					expect(p.age<.15 or ball.position.is_equal_approx(p.pos),id+" diverged from path")
		if i==2 or i==3 or i==6:
			for j in 3:await RenderingServer.frame_post_draw
			var shot_view=root.get_texture().get_image()
			shot_view.resize(width,height,Image.INTERPOLATE_LANCZOS)
			shot_view.save_png(ProjectSettings.globalize_path("res://.work/%s%s_b%d.png"%[tag,id,i]))
		if done:seated+=1
		if seated==10:
			expect(g.perfect_buff>0.0 and m.vm.model.boost>.999,id+" boosted receiver")
			for j in 3:await RenderingServer.frame_post_draw
			var boosted=root.get_texture().get_image()
			boosted.save_png(ProjectSettings.globalize_path("res://.work/%s%s_boost.png"%[tag,id]))
		if i==5 or i==49:
			var model=m.vm.model
			var x=m.vm.screen_uv(model.display.global_position)
			expect(x.x<.94 and x.x>.46 and x.y>.5 and x.y<.94,"ammo "+id+" "+str(x))
			expect(model.display.text=="%02d"%run.ammo(),"ammo mismatch "+id)
			expect(m.vm.chains.size()==1 and m.vm.chains[0].charm_id==pendant,"single pendant "+id)
		if i==5 or i==49 or i==81 or i==156:
			for j in 3:await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(width,height,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img,Rect2i(0,0,width,height),Vector2i((index%3)*width,(index/3)*height))
			img.save_png(ProjectSettings.globalize_path("res://.work/%s%s_%d.png"%[tag,id,shot]))
			shot+=1
	expect(g.reload_left==0 and done,"reload finished "+id)
	expect(run.ammo()==run.capacity(),"reload feed "+id)
	m.vm.inspecting=false

func test():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.mode="seed"
	m.seed_text="397624"
	m.deploy()
	m.g.cleared=true
	m.g.started=true
	m.g.invuln=9999.
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	width=640
	height=roundi(width*float(root.size.y)/float(root.size.x))
	sheet=Image.create(width*3,height*4,false,Image.FORMAT_RGBA8)
	for i in 15:await RenderingServer.frame_post_draw
	for i in C.GUNS.size():await action(C.GUNS.keys()[i],i)
	sheet.save_png(ProjectSettings.globalize_path("res://.work/weapons_inspect.png"))
	print("ACTIONS passed ",checks-failures,"/",checks)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if failures>0 else 0)
