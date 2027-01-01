extends SceneTree
# Controlled cross-section of the ten incoming rounds. The projectiles
# are created by Combat, with the path held while we compare settings.
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const Show=preload("res://world/show.gd")
var tag:="signals"
var m
var checks:=0
var failed:=0
var frames:=0

func _init():call_deferred("start")

func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		if failed<8:printerr("FAIL signals ",msg)

func save(id:String):
	for i in 8:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+".png"))==OK,"screenshot")

func group(z:int,quality:int):
	var settings=m.profile.config
	settings.quality=quality
	settings.flashes=true
	settings.motion=1.
	m.use_settings()
	var r=Run.new()
	r.start(384735,0,0,false)
	if z!=0:
		r.itinerary[1]=z
		r.enter_sector(1)
	m.run=r
	m.enter_room()
	m.saved_in=100000
	var g=m.g
	g.begin()
	g.wave_wait=45.
	g.pos=Vector3(0,0,13.87)
	g.dir=Vector3.FORWARD
	m.yaw=0.
	m.pitch=0.
	for i in 58:m.step_game(1./60.,Vector2.ZERO,0)
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	var rounds=[]
	for j in Show.ROUND_KIND.size():
		var aim=Vector3((j%5-2)*1.119,.431-(j/5)*.81,-4.7)
		var b=g.projectile(Show.ROUND_KIND[j],g.eye()+aim,aim.normalized()*-7.4,false,9.,.232)
		b.age=.19
		rounds.append(b)
	var name="z%dq%d"%[z,quality]
	m.world.render(.012,false,1.)
	await save(name+"_all")
	var effects=m.world.polish
	effects.spark(g.eye()+Vector3(0,.1,-3.),"ff7733",.39,.214)
	effects.spill(g.eye()+Vector3(0,.1,-3.),"ff9944",3.21,1.14,.158)
	if quality>0:check(effects.light_pool[0][0].visible,"initial flash")
	settings.flashes=false
	settings.motion=0.
	m.use_settings()
	for it in effects.light_pool:check(not it[0].visible,"suppress existing lights")
	for it in effects.active:check(it[0].material_override.get_shader_parameter("intensity")<.23,"suppress existing sparks")
	for mat in m.world.warnings.values():check(mat.get_shader_parameter("gain")<.8,"live reduction")
	check(m.world.warnings.size()==10,"one material per attack")
	for j in rounds.size():
		var kind=rounds[j].kind
		var batch=m.world.rounds[kind].batch
		check(m.world.warnings[kind].get_shader_parameter("payload")==j,"correct payload")
		check(batch.visible_instance_count==1 and batch.get_instance_transform(0).origin.is_equal_approx(rounds[j].pos),"geometry at target")
	for k in 64:
		var dt=1./120
		for j in rounds.size():
			var b=rounds[j]
			b.pos+=b.vel*dt
			b.age+=dt
		m.world.render(dt,false,0.)
		frames+=1
		for b in rounds:
			var n=m.world.balls[b.uid]
			var dist=-m.camera.global_basis.z.dot(n.position-m.camera.position)
			check(n.position.is_equal_approx(b.pos),"placement")
			if n.visible:check(b.radius*n.scale.x<.082*dist,"close limit")
		if k%3==0:await RenderingServer.frame_post_draw
		if k in [34,59]:await save(name+"_quiet"+str(k))
	settings.flashes=true
	m.use_settings()
	for mat in m.world.warnings.values():check(is_equal_approx(mat.get_shader_parameter("gain"),1.),"levels restored")
	for b in rounds:g.reflect(b,1.)
	m.world.render(.012,false,1.)
	for b in rounds:check(m.world.balls[b.uid].get_meta("good"),"return fire uses friendly shell")
	await save(name+"_return")
	var cap=[0,5,10][quality]
	check(effects.tails.size()==cap,"bounded path history")
	check(effects.wake.visible_instance_count==rounds.size()-cap,"one trail per shot")
	if cap:
		var first:Trail3D=effects.tails[rounds[0].uid]
		for i in 12:
			for b in rounds:
				b.pos+=Vector3(.17,.042*cos(i*.45),-.235)
			m.world.render(.016,false,1.)
			await RenderingServer.frame_post_draw
		check(first.get_current_length()>1. and first.get_current_length()<first.max_length+.01,"curved path length")
		check(first.position.is_equal_approx(rounds[0].pos),"trail head follows the projectile")
		await save(name+"_curve")
		rounds[0].pos.x-=8.
		m.world.render(.016,false,1.)
		await RenderingServer.frame_post_draw
		check(first.get_current_length()<.01,"no streak across a portal")
		m.world.flashes=false
		check(effects.ribbon.get_shader_parameter("gain")<.5,"reduced highlights")
		m.world.render(.016,false,0.)
		check(effects.tails.is_empty() and effects.spare_tails.size()==cap,"zero motion releases trails")
		m.world.render(.016,false,1.)
		check(effects.tails.size()==cap and effects.spare_tails.is_empty(),"reuse path nodes")
	g.orbs.clear()
	m.world.render(.016,false,1.)
	check(effects.tails.is_empty() and effects.wake.visible_instance_count==0,"clear all traces")

func start():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	m.set_process_input(false)
	await process_frame
	for i in [0,1,2]:await group(i*2 if i!=1 else 5,i)
	await group(0,2)
	m.audio.shutdown()
	await m.drain_audio()
	print("Signals ",checks-failed,"/",checks," across ",frames," motion steps, 3 presets, 10 shots")
	quit(1 if failed>0 else 0)
