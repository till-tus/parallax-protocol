extends SceneTree
# Drive the real weapon selection and reload paths at several update rates.
# A model must stay coupled to the correct hand through stow and draw.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
var m
var vm
var g
var run
var checks=0
var failures=0
var shots=0
var swapped=0
var sequence
var closeups
var fps=90.
var dt=1./90.
var sample_count=0
var widest_jump=0.
var largest_gap=0.

func _init():call_deferred("start")

func expect(value,tag):
	checks+=1
	if value:return
	failures+=1
	if failures<=9:print("FAIL ",tag)

func shot(sheet,x,y,wide=false):
	for i in 2:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	var w=384 if wide else 320
	var h=w*9/16
	var s=Vector2i(pic.get_size()*.625)
	if not wide:pic=pic.get_region(Rect2i(pic.get_size()-s,s))
	pic.convert(Image.FORMAT_RGBA8)
	pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(pic,Rect2i(0,0,w,h),Vector2i(x*w,y*h))
	sample_count+=1

func tick(mask:int):
	var was=vm.model
	var old_id=was.id
	var old_left=vm.hands.left.position
	var seen=vm.hands.left.visible
	var prev=vm.reload_clock
	m.step_game(dt,Vector2.ZERO,mask)
	var h=vm.hands
	var gun=vm.model
	var context=gun.id+" / "+str(run.hero)+" · "+str(vm.reload_clock)
	expect(vm.pivot.global_transform.is_finite(),context+" finite")
	expect(h.right.global_transform.is_finite(),context+" right")
	expect(absf(h.index_root.position.z-gun.trigger.position.z)<.00001,context+" index and trigger")
	if h.slip>.39 and h.slip<.61:expect(h.aperture>.925,context+" open hand")
	if h.slip>.99999 or h.slip<.00001:expect(absf(h.aperture)<.0001,context+" fingers closed")
	if vm.trigger_clock<=0.:expect(is_zero_approx(gun.trigger.position.z),context+" trigger at rest")
	if g.swap_left<.0001:
		if vm.trigger_clock<=0.:expect(is_zero_approx(gun.discharge),context+" hammer at rest")
		if m.profile.config.motion<=0.:expect(is_zero_approx(gun.discharge),context+" reduced movement")
		if g.perfect_buff>.239:expect(gun.boost>=.993,context+" timed reload visible")
		expect(gun.id==run.gun() and gun.display.text=="%02d"%run.ammo(),context+" ready")
	if h.left.visible:
		expect(h.cuff_l.visible and h.cuff_l.position.distance_to(h.left.transform*h.anchor_l)<.00001,context+" continuous wrist")
		if vm.reload_drop>.0:
			var gap=h.left.position.distance_to(h.seat)
			largest_gap=maxf(largest_gap,gap)
			expect(gap<.001,context+" grip magazine")
		elif (vm.reload_clock==0. or h.slip<.0001) and not h.pistol:
			expect(gun.hold_anchor.global_position.distance_to(h.left.global_position)<.001,context+" palm under grip")
			expect(absf(h.left.rotation.x-gun.hold_anchor.get_parent().rotation.x)<.001,context+" pump angle")
		if seen and gun.id==old_id and (prev>0 or vm.reload_clock>0):
			var leap=h.left.position.distance_to(old_left)
			widest_jump=maxf(widest_jump,leap)
			expect(leap<.35,context+" skipped movement "+str(leap))
	if not vm.flashes:expect(not vm.flash.visible and vm.lamp.light_energy==0.,context+" reduced flash")

func play(suit:int,from:int):
	fps=[60.,90.,144.,72.][(suit+from)%4]
	dt=1./fps
	var key=C.GUNS.keys()[from]
	var target=C.GUNS.keys()[(from+3)%C.GUNS.size()]
	run.hero=suit
	run.weapons.clear()
	run.slot=0
	run._install_gun(target)
	run._install_gun(key)
	run.equip(C.KEEPSAKES.keys()[(suit+from)%C.KEEPSAKES.size()])
	run.charms={"bell":(from+suit)%4}
	g.swap_left=0.
	g.reload_left=0.
	g.fire_cd=0.
	g.burst=0
	g.spin=0.
	m.profile.config.motion=0. if suit==6 and from>7 else 1.
	vm.flashes=from%2==0
	vm.version=-1
	var record=from==(suit+7)%12
	for i in ceili(fps*.353):tick(0)
	if record:await shot(sequence,0,suit,true)
	for j in ceili(fps*.172):
		tick(Sim.FIRE)
		if record and j==3:await shot(sequence,1,suit,true)
	expect(run.ammo()<run.capacity(),key+" attack")
	shots+=1
	tick(Sim.RELOAD)
	var initial=g.reload_left
	var snap=false
	var fast=bool((from+suit)%2)
	while g.reload_left>0:
		tick(Sim.RELOAD if g.ready_to_reload() and fast else 0)
		if not snap and vm.reload_clock>.395:
			snap=true
			if record:await shot(sequence,2,suit,true)
	for j in ceili(fps*.114):
		tick(0)
		if record and j==3:await shot(sequence,3,suit,true)
	expect(initial>.0 and run.ammo()==run.capacity(),key+" reload")
	tick(Sim.SWAP)
	var duration=g.swap_left+dt
	var shown=false
	while g.swap_left>0.:
		tick(0)
		if record and not shown and g.swap_left<duration*.446:
			shown=true
			await shot(sequence,4,suit,true)
	for i in 4:tick(0)
	if record:await shot(sequence,5,suit,true)
	expect(run.gun()==target and vm.model.id==target,key+" switch")
	swapped+=1
	await shot(closeups,from%6,suit)
	if from%6==5:
		if suit==7:closeups.save_png(ProjectSettings.globalize_path("res://.work/poses%d.png"%(from/6)))

func start():
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.mode="seed"
	m.seed_text="529350"
	m.deploy()
	vm=m.vm
	g=m.g
	run=m.run
	run.access(C.KEEPSAKES.keys())
	g.cleared=true
	g.started=true
	g.invuln=99999.
	m.hud.visible=false
	m.profile.config.subtitles=false
	m.saved_in=100000
	sequence=Image.create(384*6,216*8,false,Image.FORMAT_RGBA8)
	closeups=Image.create(320*6,180*8,false,Image.FORMAT_RGBA8)
	for i in 14:await RenderingServer.frame_post_draw
	for j in 2:
		for i in 8:
			for k in 6:await play(i,k+6*j)
	sequence.save_png(ProjectSettings.globalize_path("res://.work/gestures.png"))
	print("Gesture playback ",shots," fire and reloads ",swapped," swaps · snapshots ",sample_count," checks ",checks-failures,"/",checks," max grip gap ",largest_gap," max movement ",widest_jump)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if failures>0 else 0)
