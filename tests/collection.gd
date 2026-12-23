extends SceneTree
# Reproducible viewpoints for art reviews. All geometry, shaders, poses, gear,
# animations and interface code come from the playable scene. Only spawn
# positions, equipment, AI windup time and capture times are staged here.
const Main=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const CASES=[
	["hop","dart","fan","buzz","facet","iris"],
	["guard","flux","dipole","gauss"],
	["bull","lob","wisp","rime","sol"],
	["well","gyro","atlas"],
	["drum","echo","chime","choir"],
	["snipe","vessel","eclipse","umbra"]
]
var tag="collection_"
var only=[]
var args
var m
var shots=0
var checks=0
var fail=0
var quiet=false
var motion=1.
var frames=0
var ledger
var seen={}

func _init():call_deferred("start")

func expect(ok:bool,what:String):
	checks+=1
	if ok:return
	fail+=1
	if fail<=10:print("FAIL ",what)

func selected(id):
	return only.is_empty() or id in only

func picture(id,still=5):
	for j in still:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	var file=ProjectSettings.globalize_path("res://.work/%s%s.png"%[tag,id])
	expect(pic.save_png(file)==OK,id+" written")
	var cam=m.camera
	ledger.store_csv_line(PackedStringArray([id,str(m.run.code),str(m.run.zone()),str(m.run.hero),m.run.gun(),m.run.keepsake,str(cam.position),str(cam.rotation),str(cam.fov),str(pic.get_size())]))
	shots+=1

func chamber(z:int,boss:bool=false):
	var r=Run.new()
	r.start(378210+z,z%8,0,false)
	r.itinerary[1]=z
	r.enter_sector(1)
	if boss:
		for c in r.cells:
			if c.kind=="boss":
				r.enter_cell(c.index,2)
				break
	r.access(C.KEEPSAKES.keys())
	r.equip(C.KEEPSAKES.keys()[z%C.KEEPSAKES.size()])
	m.run=r
	m.vm.version=-1
	m.enter_room()
	m.saved_in=1000000.
	m.hud.stage_t=0.
	m.hud.logo_t=0.
	m.g.started=true
	m.g.wave=1
	m.g.wave_count=2
	m.g.wave_wait=0.
	m.g.invuln=600.
	m.g.pos=Vector3(0,0,13.43)
	m.yaw=0.
	m.pitch=.015
	m.g.cleared=true
	for i in 45:m.step_game(1./60,Vector2.ZERO,0)
	for j in 9:await RenderingServer.frame_post_draw

func examine(z:int,id:String):
	var boss=id in C.BOSS_IDS
	if boss:await chamber(z,true)
	var g=m.g
	g.cleared=false
	g.bots.clear()
	g.boss=null
	var reach=7.152 if boss else 3.679
	var b=g.spawn(id,Vector3(0,0,g.pos.z-reach))
	b.spawn=0.
	b.facing=Vector3.BACK
	b.age=1.27
	b.cd=90.
	if boss:g.boss=b
	var point=b.center()
	m.camera.fov=64.
	m.camera.position=g.eye()
	m.camera.look_at(point)
	m.hud.visible=false
	m.vm.active(false)
	for i in 59:
		var turn=clampf(float(i-24)/31.,0.,1.)
		b.facing=Vector3.BACK.rotated(Vector3.UP,turn*.92)
		b.age+=1./60
		g.time+=1./60
		g.bots[0].wind=b.windup*(1.-turn*.84) if turn>.0 else 0.
		m.world.render(1./60,false,motion)
		frames+=1
		var ent=m.world.bots.get(b.uid)
		expect(is_instance_valid(ent) and ent.pivot.global_transform.is_finite(),id+" transform")
		if i%6==0:await RenderingServer.frame_post_draw
		if i==20:await picture("front_"+id)
		if i==58:await picture("turn_"+id)
	g.cleared=true
	g.bots.clear()
	g.boss=null
	m.hud.visible=true
	m.vm.active(true)
	seen[id]=true

func equip(i:int,finish:int):
	var g=m.g
	var run=m.run
	var gun=C.GUNS.keys()[i%C.GUNS.size()]
	run.hero=i%C.HEROES.size()
	run.paint=finish
	run.weapons.clear()
	run.slot=0
	run._install_gun(gun)
	run.charms={}
	run.keepsake=""
	run.keepsake_rank=0
	var charm=C.KEEPSAKES.keys()[i%C.KEEPSAKES.size()]
	run.equip(charm)
	if finish>0:run.equip(charm)
	m.vm.version=-1
	g.fire_cd=0.
	g.swap_left=0.
	g.reload_left=0.
	g.burst=0
	g.spin=0.
	var key=("paint"+str(finish)) if finish>0 else gun
	m.vm.inspecting=false
	m.hud.visible=true
	m.yaw=0.
	m.pitch=.013
	for j in 68:
		m.step_game(1./60,Vector2.ZERO,0)
		if j%11==0:await RenderingServer.frame_post_draw
		frames+=1
	var vm=m.vm
	expect(vm.model.id==gun,key+" model")
	expect(vm.chains.size()==1 and run.keepsake==charm,key+" pendant")
	expect(vm.model.display.text=="%02d"%run.ammo(),key+" loaded")
	await picture("held_"+key)
	for j in 59:
		vm.inspecting=true
		m.step_game(1./60,Vector2.ZERO,0)
		if j%6==0:await RenderingServer.frame_post_draw
		frames+=1
	await picture("inspect_"+key)
	vm.inspecting=false
	if finish>0:return
	var fired=false
	var loaded=false
	for j in 217:
		var mask=Sim.FIRE if j>=29 and j<36 else (Sim.RELOAD if j==44 else 0)
		m.step_game(1./60,Vector2.ZERO,mask)
		if j%5==0:await RenderingServer.frame_post_draw
		frames+=1
		if j==30:
			expect(run.ammo()<run.capacity(),key+" firing")
			fired=true
			await picture("fired_"+key)
		if not loaded and vm.reload_clock>.397:
			loaded=true
			await picture("cell_"+key)
		if j>50 and g.reload_left<=0. and loaded:break
	expect(fired and loaded and run.ammo()==run.capacity(),key+" reload complete")

func start():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	if "--only" in args:only=Array(args[args.find("--only")+1].split(","))
	quiet="--quiet" in args
	motion=0. if quiet else 1.
	ledger=FileAccess.open("res://.work/%sviews.csv"%tag,FileAccess.WRITE)
	ledger.store_line("name,seed,zone,hero,gun,charm,position,rotation,fov,size")
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.profile.config.quality=2
	m.profile.config.motion=motion
	m.profile.config.flashes=not quiet
	m.profile.config.subtitles=false
	m.use_settings()
	seed(921337)
	for i in 12:await RenderingServer.frame_post_draw
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	if "--threats" in args or "--all" in args:
		for z in CASES.size():
			var first=true
			for id in CASES[z]:
				if not selected(id):continue
				if first and id not in C.BOSS_IDS:
					await chamber(z)
					first=false
				await examine(z,id)
				print("View ",z," ",id," ",checks-fail,"/",checks)
		if only.is_empty():
			for k in C.FOES:expect(seen.has(k),"missing "+k)
	if "--gear" in args or "--all" in args:
		await chamber(0)
		for i in C.GUNS.size():
			if selected(C.GUNS.keys()[i]):await equip(i,0)
		for p in range(1,C.PAINTS.size()):
			if selected("paint"+str(p)):await equip(p+3,p)
	ledger.close()
	print("Collection ",checks-fail,"/",checks," checks, ",frames," pose frames, ",shots," pictures")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail or shots==0 else 0)
