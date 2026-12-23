extends SceneTree
# Compare the real occluded display with the same digits drawn through
# the housing in a static pose. Exclude the bezel and non-text pixels.
# A slide cutting the figures is visible as real lost foreground pixels.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
var m
var vm
var g
var run
var args
var bad:=0
var checks:=0
var poses:=0
var worst:=0.
var total_ink:=0
var smallest:=99999
var tag:="digits"

func _init():call_deferred("start")

func expect(value,context):
	checks+=1
	if value:return
	bad+=1
	if bad<18:print("FAIL ",context)

func read_display(region:Rect2i):
	for j in 2:await RenderingServer.frame_post_draw
	return vm.vp.get_texture().get_image().get_region(region)

func verify(name:String):
	var lcd=vm.model.display
	var at=vm.camera.unproject_position(lcd.global_position)
	var extent=roundi(vm.frame_size.y*.102)
	var region=Rect2i(Vector2i(at)-Vector2i.ONE*extent,Vector2i.ONE*extent*2)
	region=region.intersection(Rect2i(Vector2i.ZERO,vm.vp.size))
	expect(region.has_area(),name+" display visible")
	if not region.has_area():return
	var actual=await read_display(region)
	if "--all" in args or name in ["popper_shot","snub_shot","spinner_seated","rail_focus","tesla_rack"]:
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.work/%s_%s.png"%[tag,name]))
	lcd.visible=false
	var blank=await read_display(region)
	lcd.no_depth_test=true
	lcd.visible=true
	var ideal=await read_display(region)
	lcd.no_depth_test=false
	var pixels=0
	var missing=0
	for y in region.size.y:
		for x in region.size.x:
			var a=ideal.get_pixel(x,y)
			var b=blank.get_pixel(x,y)
			if absf(a.g-b.g)+absf(a.r-b.r)+absf(a.b-b.b)<.37:continue
			pixels+=1
			var c=actual.get_pixel(x,y)
			if absf(c.g-b.g)+absf(c.r-b.r)+absf(c.b-b.b)<.198:missing+=1
	var ratio=missing/float(maxi(pixels,1))
	poses+=1
	smallest=mini(smallest,pixels)
	total_ink+=pixels
	worst=maxf(worst,ratio)
	expect(pixels>=56,name+" too little contrast "+str(pixels))
	expect(ratio<.0025,name+" occlusion "+str(missing)+"/"+str(pixels))
	expect(lcd.text=="%02d"%run.ammo(),name+" ammunition")
	if "--verbose" in args:print(name,"  ",lcd.text,"  ",pixels,"  ",missing)

func view(id:String,index:int):
	run.hero=index%8
	run.charms={"can":3}
	run.weapons.clear()
	run.slot=0
	run._install_gun(id)
	run.equip(C.KEEPSAKES.keys()[index%C.KEEPSAKES.size()])
	vm.version=-1
	g.focussed=false
	g.burst=0
	g.reload_left=0.
	g.fire_cd=0.
	g.perfect_buff=0.
	g.ammo_free=0.
	g.spin=0.
	vm.weapon_scale=1.
	for j in 38:m.step_game(1./60.,Vector2.ZERO,0)
	await verify(id+"_held")
	for j in 3:m.step_game(1./90.,Vector2.ZERO,Sim.FIRE)
	await verify(id+"_shot")
	g.focussed=true
	vm.weapon_scale=1.17
	for j in 32:m.step_game(1./60.,Vector2.ZERO,0)
	await verify(id+"_focus")
	g.focussed=false
	vm.weapon_scale=1.
	m.step_game(1./60.,Vector2.ZERO,Sim.RELOAD)
	while g.reload_left>0. and g.reload_progress()<.474:m.step_game(1./60.,Vector2.ZERO,0)
	await verify(id+"_rack")
	while g.reload_left>0.:m.step_game(1./60.,Vector2.ZERO,Sim.RELOAD if g.ready_to_reload() else 0)
	for j in 12:m.step_game(1./60.,Vector2.ZERO,0)
	await verify(id+"_seated")
	run.weapons[run.slot].ammo=1
	vm.weapon_scale=.76
	for j in 18:m.step_game(1./60.,Vector2.ZERO,0)
	await verify(id+"_last")

func start():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	m.set_process_input(false)
	m.mode="seed"
	m.seed_text="397624"
	m.deploy()
	vm=m.vm
	run=m.run
	g=m.g
	run.access(C.KEEPSAKES.keys())
	g.cleared=true
	g.started=true
	g.invuln=9999.
	m.profile.config.subtitles=false
	m.saved_in=100000
	for j in 8:await RenderingServer.frame_post_draw
	for i in C.GUNS.size():
		var id=C.GUNS.keys()[i]
		if "--one" in args and id!=args[args.find("--one")+1]:continue
		await view(id,i)
	print("Readouts ",checks-bad,"/",checks," across ",poses," poses. Pixels ",total_ink," smallest ",smallest," worst occlusion ",worst)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
