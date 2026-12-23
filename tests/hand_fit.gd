extends SceneTree
# Diagnostic camera orbits the exact hands and guns used in play. The camera
# changes only after the frame is posed, leaving the grip and wrist transforms
# identical to the ones shown by the first person view.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const B=preload("res://world/blaster.gd")
var m
var vm
var g
var run
var args
var frames=0
var checks=0
var fail=0
var sheet
var prefix

func _init():call_deferred("test")

func assert_that(value:bool,what:String):
	checks+=1
	if value:return
	fail+=1
	if fail<=6:push_error(what)

func shoot(tag:String,dx:Vector3,target:Vector3,fov:float=32.0):
	vm.select_view(vm.full_view)
	var at=vm.pivot.to_global(target)
	vm.camera.fov=fov
	vm.camera.position=at+vm.pivot.global_basis*dx
	vm.camera.look_at(at)
	for i in 2:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png(ProjectSettings.globalize_path("res://.work/"+prefix+tag+".png"))
	vm.camera.transform=Transform3D.IDENTITY
	vm.camera.fov=57

func tick(dt:float,r:float=-1.):
	g.reload_left=(1.-r) if r>=0 else 0
	g.reload_length=1
	vm.render(dt,g,Vector2.ZERO,1.0)
	var hands=vm.hands
	var gun=vm.model
	var tag="%s h%d at %f"%[gun.id,run.hero,r]
	assert_that(hands.anchor_r.distance_to(hands.cuff_r.position)<.001,tag+" wrist right")
	assert_that(hands.right.position.distance_to(B.GRIP_ORIGIN)<.001,tag+" main grip")
	if hands.left.visible:
		assert_that(hands.cuff_l.visible and hands.cuff_l.position.distance_to(hands.left.transform*hands.anchor_l)<.001,tag+" wrist left")
		if r<.0 and not hands.pistol and hands.slip<.001:
			var pad=gun.hold_anchor
			assert_that(pad.global_position.distance_to(hands.left.global_position)<.001,tag+" saddle")
		if r>.47 and r<.69:
			assert_that(hands.left.position.distance_to(hands.seat)<.011,tag+" magazine")
	if gun.display:
		assert_that(gun.display.text=="%02d"%run.ammo(),tag+" readout")
	frames+=1

func variant(index:int,hero:int,record:bool):
	var id=C.GUNS.keys()[index]
	run.hero=hero
	run.keepsake=""
	run.weapons.clear()
	run.slot=0
	run._install_gun(id)
	g.fire_cd=0.
	g.spin=.74
	for i in 39:tick(.015)
	if record:
		await shoot(id+"_L",Vector3(-.69,.062,.054),Vector3(-.009,-.15,.017),31.)
		await shoot(id+"_R",Vector3(.68,-.042,-.148),Vector3(0,-.153,.014),32.)
		await shoot(id+"_fps",Vector3(-.281,.161,.609),Vector3(-.009,-.15,.024),29.)
		if id in B.HOLDS:
			await shoot(id+"_s",Vector3(-.641,.006,.132),B.hold(id),34.)
			await shoot(id+"_p",Vector3(.39,-.422,-.054),B.hold(id)-Vector3.UP*.021,39.)
		await RenderingServer.frame_post_draw
	for j in 17:
		if j==0 or j==9:vm.on_event({"tag":"fire","kick":C.GUNS[id].kick,"id":id})
		tick(1./60)
		if record and j==2:await shoot(id+"_shot",Vector3(-.541,.081,.224),Vector3(0,-.105,.041),42.)
	for j in 70:
		tick(1./70,float(j)/70)
		if j in [17,36,55] and record:
			await shoot(id+"_mag"+str(j),Vector3(-1.12,-.14,.36),Vector3(0,-.297,-.091),44.)
	for j in 18:tick(.016)
	run.loadout_version+=1
	for j in 23:tick(.016)

func test():
	args=OS.get_cmdline_user_args()
	prefix="fit"
	if "--tag" in args:prefix=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.mode="seed"
	m.seed_text="384735"
	m.deploy()
	g=m.g
	vm=m.vm
	run=m.run
	m.hud.visible=false
	m.profile.config.subtitles=false
	g.cleared=true
	for i in 8:await RenderingServer.frame_post_draw
	var all="--all" in args
	for i in 12:
		var id=C.GUNS.keys()[i]
		if args.has(id) or all:await variant(i,i%8,true)
		if all:
			for p in C.HEROES.size():
				if p!=i%8:await variant(i,p,false)
	print("Hand and grip poses ",frames," tests ",checks-fail,"/",checks," failures ",fail)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
