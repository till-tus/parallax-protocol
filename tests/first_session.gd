extends SceneTree
# Exercise the frame input path, including held buttons. These events stay
# in Godot's Input singleton and this off-screen game's viewport.
const Main=preload("res://game/main.gd")
var m
var checks=0
var bad=0
var tag="first_session"
var path="res://.work"
var start_ammo=0
var spent=0

func _init():call_deferred("run_test")

func expect(value:bool,label:String):
	checks+=1
	if value:return
	bad+=1
	printerr("FAIL ",label," from ",m.phase," focus ",m.menu.focus)

func key(k:int,pressed:bool):
	var event=InputEventKey.new()
	event.physical_keycode=k
	event.keycode=k
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(index:int,pressed:bool):
	var event=InputEventMouseButton.new()
	event.position=Vector2(root.size)*.5
	event.button_index=index
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func snap(id):
	for i in 3:await RenderingServer.frame_post_draw
	var filename=path.path_join(tag+"_"+id+".png")
	var result=root.get_texture().get_image().save_png(ProjectSettings.globalize_path(filename))
	expect(result==OK,"wrote "+id)

func tap(k):
	key(k,true)
	key(k,false)
	await RenderingServer.frame_post_draw

func settle():
	for i in 42:
		m._process(1./60)
		if i%6==0:await RenderingServer.frame_post_draw

func advance(n):
	# Boot, transitions and saving stay in test mode. This narrowly enables
	# production key polling for a frame, using the same read-only profile.
	for i in n:
		if m.phase!="play":
			expect(false,"unexpected interruption")
			return
		m.testing=false
		m._process(1./60)
		m.testing=true
		if i%2==0:await RenderingServer.frame_post_draw

func finish():
	print("First session ",checks-bad,"/",checks," checks, ",spent," rounds, isolated ",m.profile.memory_only)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad else 0)

func run_test():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	if "--out" in args:path=args[args.find("--out")+1]
	m=Main.new()
	m.testing=true
	m.scripted_inputs=true
	root.add_child(m)
	m.set_process(false)
	await settle()
	expect(m.profile.memory_only and m.profile.saved.is_empty(),"isolated boot")
	expect(m.phase=="home" and m.menu.focus=="new","start button")
	await tap(KEY_ENTER)
	await settle()
	expect(m.phase=="crew","enter specialist screen")
	if bad:return await finish()
	await snap("crew")
	await tap(KEY_1)
	await settle()
	expect(m.selected_hero==0,"Ayla selected")
	await tap(KEY_E)
	expect(m.phase=="play" and m.hud.visible and not m.menu.visible,"deploy")
	if bad:return await finish()
	var g=m.g
	await advance(70)
	expect(g.bots.size()>0 and not g.cleared,"live threats")
	start_ammo=m.run.ammo()
	var start=g.pos
	key(KEY_W,true)
	mouse(MOUSE_BUTTON_LEFT,true)
	expect(m.down("forward") and m.down("fire"),"held movement and fire")
	await advance(32)
	mouse(MOUSE_BUTTON_LEFT,false)
	key(KEY_W,false)
	spent=start_ammo-m.run.ammo()
	expect(spent>=3,"automatic fire")
	expect(g.pos.distance_to(start)>.6,"walk")
	expect(not m.down("forward") and not m.down("fire"),"released")
	await snap("engaged")
	key(KEY_SPACE,true)
	await advance(4)
	key(KEY_SPACE,false)
	expect(g.pos.y>.05,"jump")
	key(KEY_SHIFT,true)
	await advance(2)
	key(KEY_SHIFT,false)
	expect(g.dashes_used>0,"dash")
	mouse(MOUSE_BUTTON_RIGHT,true)
	await advance(8)
	mouse(MOUSE_BUTTON_RIGHT,false)
	expect(g.power_cd>0. and g.power_left>0.,"ability")
	await snap("power")
	await tap(KEY_TAB)
	expect(m.phase=="map","map")
	await settle()
	await tap(KEY_TAB)
	expect(m.phase=="play","close map")
	await advance(18)
	await tap(KEY_ESCAPE)
	expect(m.phase=="pause","pause")
	var paused=g.time
	await settle()
	expect(is_equal_approx(g.time,paused),"simulation paused")
	await tap(KEY_ESCAPE)
	expect(m.phase=="play","resume")
	if m.phase=="play":
		await advance(8)
		expect(g.time>paused,"simulation resumed")
	expect(m.profile.memory_only,"profile remains isolated")
	await finish()
