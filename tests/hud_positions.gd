extends SceneTree

# The weapon is rendered by a separate transparent viewport. Sample it
# directly, before compositing HUD labels, to verify an open sight picture.
const C=preload("res://game/catalog.gd")
const Sheet=preload("res://game/lines.gd")
const Game=preload("res://game/main.gd")
var m
var checks=0
var bad=0
var pics=0
var tag="hud"
var args
var min_gap=1000.
var max_x=0.0
var max_y=0.0
var obscured=0

func _init():call_deferred("test")

func expect(condition,reason):
	checks+=1
	if condition:return
	bad+=1
	if bad<32:printerr("FAIL ",reason)

func capture(name,save):
	for i in 3:await RenderingServer.frame_post_draw
	var h=m.hud
	var v=m.vm
	var r=h.full
	var bounds=Rect2(h.MID-Vector2(50,50),Vector2(100,100))
	var vitals=Rect2(r.position.x+29,r.end.y-139,570,125)
	var uv=v.screen_uv(v.model.display.global_position)
	max_x=maxf(uv.x,max_x)
	max_y=maxf(uv.y,max_y)
	var weapon_readout=r.position+r.size*uv
	expect(r.encloses(vitals) and not bounds.intersects(vitals),name+" vitals")
	expect(uv.x>.45 and uv.x<.959 and uv.y<.913 and uv.y>.5,name+" ammo "+str(uv))
	expect(h.MID.distance_to(h.projected(m.camera.position-m.camera.global_basis.z*9))<.1,name+" projection")
	for box in [h.caption_box,h.prompt_box]:
		if box.has_area():
			expect(r.encloses(box),name+" visible "+str(box))
			expect(not box.intersects(bounds),name+" reticle overlap")
			expect(not box.intersects(vitals),name+" vitals overlap")
			expect(not box.grow(110.).has_point(weapon_readout),name+" readout overlap")
	expect(not h.prompt_box.intersects(h.caption_box),name+" text overlap")
	expect(h.caption_box.has_area()==m.profile.config.subtitles,name+" radio")
	expect(h.prompt_box.has_area()==(not m.g.drops.is_empty()),name+" prompt")
	var img=v.vp.get_texture().get_image()
	var center=v.frame_size/2-v.view_offset
	var step=Vector2(v.frame_size)/r.size
	var nearest=90.
	var n=ceili(84.*step.y)
	for y in range(-n,n,2):
		for x in range(-n,n,2):
			if img.get_pixel(x+center.x,y+center.y).a>.32:
				nearest=minf(nearest,(Vector2(x,y)/step).length())
	min_gap=minf(min_gap,nearest)
	expect(nearest>19.,name+" sights blocked, gap "+str(nearest))
	if nearest<31.:print("Near ",name," min ",nearest," at ",uv)
	if save and not "--quiet" in args:
		var frame=root.get_texture().get_image()
		expect(frame.save_png(ProjectSettings.globalize_path("res://.work/"+tag+name+".png"))==OK,"save "+name)
		pics+=1

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	m.mode="seed"
	m.seed_text="397624"
	m.deploy()
	m.g.cleared=true
	m.g.started=true
	m.g.invuln=9999.
	var cfg=m.profile.config
	var r=m.run
	for j in 17:await RenderingServer.frame_post_draw
	for j in 38:m.step_game(1./54.,Vector2.ZERO,0)
	m.hud.stage_t=0.
	m.hud.logo_t=0.
	print("Native window ",root.size," canvas ",m.hud.size," gun ",m.vm.vp.size)
	m.binds.bind("interact",KEY_PAGEDOWN)
	m.binds.bind("power",KEY_BACKSPACE)
	m.binds.bind("dash",KEY_KP_MULTIPLY)
	m.audio.radio.line=Sheet.LINES.control[0]
	m.audio.radio.who="Meridian"
	r.access(C.KEEPSAKES.keys())
	for i in C.GUNS.size():
		var id=C.GUNS.keys()[i]
		r.hero=i%8
		r.charms={"can":3}
		r.weapons.clear()
		r.slot=0
		r._install_gun(C.GUNS.keys()[(i+2)%12])
		r._install_gun(id)
		r.equip(C.KEEPSAKES.keys()[i%C.KEEPSAKES.size()])
		m.vm.version=-1
		m.g.drops=[{"uid":500+i,"p":m.g.pos+m.g.dir*1.95,"kind":"gun","id":C.GUNS.keys()[(i+1)%12],"since":0.}]
		for mode in 3:
			cfg.ui_scale=mode
			cfg.cooldown_keys=mode>0
			cfg.subtitles=mode>0
			cfg.crosshair=mode if mode!=2 else 0
			cfg.motion=.82
			m.vm.weapon_scale=[.76,1.,1.17][mode]
			m.g.power_cd=4.5 if mode==1 else 0.
			m.g.dash_charges=mode%2
			m.g.dash_recharge=.79
			for aimed in [false,true]:
				m.g.focussed=aimed
				for j in 27:m.vm.render(.02,m.g,Vector2.ZERO,cfg.motion)
				m.update_camera(.02)
				m.world.render(.02,true,cfg.motion)
				m.hud.tick(.02)
				var name="%s_%d%d"%[id,mode,int(aimed)]
				await capture(name,"--all" in args or (i in [0,2,5,6,9] and mode==2) or (i==1 and aimed))
	m.g.drops.clear()
	for i in 3:
		cfg.ui_scale=i
		cfg.cooldown_keys=true
		m.g.focussed=false
		cfg.subtitles=true
		r.hp=15
		m.hud.trail_hp=28
		m.hud.hurt_t=.23
		for j in 27:m.vm.render(.02,m.g,Vector2.ZERO,.8)
		m.update_camera(.02)
		m.hud.tick(.02)
		await capture("calm"+str(i),true)
	print("HUD passed ",checks-bad,"/",checks," min clear ",min_gap," max dial x/y ",max_x," ",max_y," images ",pics)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
