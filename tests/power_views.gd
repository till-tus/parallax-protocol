extends SceneTree
# Fixed inbound volleys let us check each power at the same camera and
# cadence. Hit points on the stationary drones keep the range open.
const Game=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
var m
var g
var passed=0
var failed=0
var frames=0
var tag="power"
var args
var shots=0
var nearest=INF
var max_size=0.
var max_white=0.
var peak_name=''
var index

func _init():call_deferred("test")

func check(ok,msg):
	if ok:passed+=1
	else:
		failed+=1
		if failed<10:printerr("FAIL ",index," ",msg)

func save(id):
	var path="res://.work/%s%s_%d.png"%[tag,index,id]
	var image=root.get_texture().get_image()
	check(image.save_png(ProjectSettings.globalize_path(path))==OK,"record image")
	var area=0
	var white=0
	for y in range(int(.28*image.get_height()),int(.72*image.get_height()),5):
		for x in range(int(.2*image.get_width()),int(.8*image.get_width()),5):
			var pixel=image.get_pixel(x,y)
			area+=1
			if minf(pixel.r,minf(pixel.g,pixel.b))>.978:white+=1
	var ratio=float(white)/area
	if ratio>max_white:
		max_white=ratio
		peak_name=str(index,"_",id)
	if ratio>.07:print("Hot ",index,"_",id," ",ratio)
	shots+=1

func configure(h:int,quiet:bool):
	m.profile.config.flashes=not quiet
	m.profile.config.motion=.0 if quiet else .94
	m.profile.config.cooldown_keys=not quiet
	m.profile.config.hints=false
	m.use_settings()
	m.vm.version=-1
	var r=Run.new()
	r.start(384735,h,0,false,(1+h)%9)
	r.access(C.KEEPSAKES.keys())
	r.equip(["vial","moth","jar","micro","glass","micro","jar","moth"][h])
	m.run=r
	m.enter_room()
	m.saved_in=100000
	g=m.g
	g.begin()
	g.wave_wait=45.
	g.pos=Vector3(0,0,13.87)
	g.dir=Vector3.FORWARD
	m.yaw=0.
	m.pitch=-.012
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	for i in 3:
		var b=g.spawn(["facet","dart","buzz"][i],Vector3((i-1)*3.11,0,(6.4 if i==1 else 5.84)))
		b.spawn=0.
		b.pos.y=maxf(.0,1.52-b.height*.5)
		b.hp=3500.
		b.max_hp=b.hp
		b.cd=90.
		b.speed=0.
		b.facing=Vector3.BACK
	for i in 58:m.step_game(1./60.,Vector2.ZERO,0)
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	for i in 10:await RenderingServer.frame_post_draw

func volley(spread,speed=9.):
	var result=[]
	for i in range(-2,3):
		var origin=g.eye()+Vector3(spread*i,.32*sin(i*1.35),-5.)
		var target=g.eye()+Vector3(.34*i,-.12,0.)
		var b=g.projectile("ball",origin,origin.direction_to(target)*speed,false,9.,.17)
		b.source="dart"
		result.append(b)
	return result

func view(h:int,quiet:bool):
	index=("q" if quiet else "s")+str(h)
	seed(44013)
	await configure(h,quiet)
	var wave=[]
	var echoes=0
	var events=0
	var bounced=0
	var peak=0
	for i in 230:
		var buttons=0
		if i==16:wave=volley(.86)
		if i==30:buttons|=Sim.POWER
		if i in [51,115,171]:wave=volley(.61,10.5)
		if i>=47 and i<=109:buttons|=Sim.FIRE
		if i==119 and h==6:buttons|=Sim.DASH
		if i==113 and h==7:buttons|=Sim.RELOAD
		if i==139 and h==7:buttons|=Sim.RELOAD
		m.step_game(1./60.,Vector2(1.,0.) if h==6 and i==119 else Vector2.ZERO,buttons)
		if i==31:
			check(g.power_cd>0,"cooldown active")
			if h==4:check(g.bots[1].locked_ice>2.9,"ice lock")
			if h==5:check(m.world.turret!=null,"turret visible")
			if h==6:check(wave.all(func(b):return b.friendly),"opening reflection")
		if i==67 and h==4:check(wave.all(func(b):return not b in g.orbs),"second volley gone")
		if i==70 and h==6:check(wave.any(func(b):return b.friendly),"late reflection")
		if i==123 and h==6:check(wave.any(func(b):return b.vel.z<0),"dash changed path")
		if i==113:check(g.power_cd>0 and g.run.shots>0,"can fire while ability active")
		for b in g.orbs:
			if not b.friendly and m.world.balls.has(b.uid):
				var ball=m.world.balls[b.uid]
				var depth=-m.camera.global_basis.z.dot(ball.position-m.camera.position)
				if ball.visible:
					check(ball.position.is_equal_approx(b.pos) and b.radius*ball.scale.x<.093*depth,"hostile on path with limited close-up scale")
					if depth>3.9:check(is_equal_approx(ball.scale.x,1.),"full size at range")
			if not b.countershot:continue
			echoes+=1
			var n=m.world.balls[b.uid]
			check(n.has_meta("parallel") and n.get_child(1).visible,"armed echo")
		for b in wave:
			if b.friendly:bounced+=1
		if h==7:
			for n in m.world.balls.values():
				if n.has_meta("parallel") and not n.get_child(1).visible:events+=1
		check(m.phase=="play" and m.camera.global_transform.is_finite(),"live scene")
		check(m.vm.model.display.text=="%02d"%g.run.ammo(),"ammo")
		check(m.vm.chains.size()==1,"a single charm")
		peak=maxi(peak,m.world.polish.active.size())
		var view=m.camera.global_transform
		var radius=0.
		for j in m.world.pool.visible_instance_count:
			var t=m.world.pool.get_instance_transform(j)
			var depth=view.basis.z.dot(view.origin-t.origin)
			nearest=minf(depth,nearest)
			radius=maxf(radius,t.basis.get_scale().length()/maxf(depth,.0001))
		max_size=maxf(max_size,radius)
		check(radius<.078,"angular size of solid fragments "+str(radius))
		frames+=1
		if not quiet or i%2==0:await RenderingServer.frame_post_draw
		if i in ([38,64,126] if quiet else [22,34,41,57,64,83,123,136,188,216]):save(i)
	if h==7:check(echoes>0 and events>0,"armed and spent echo")
	print(index," health ",g.run.hp," shots ",g.run.shots," reflected frames ",bounced," echo frames ",echoes," spent ",events," peak emitters ",peak)

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process(false)
	await process_frame
	for quiet in [false,true]:
		for h in (range(8) if "--all" in args else [4,6,7]):await view(h,quiet)
	m.audio.shutdown()
	await m.drain_audio()
	check(nearest>=.19 and max_size>0.,"fragment coverage")
	print("Brightest sight region ",peak_name," ",max_white)
	print("Debris closest visible depth ",nearest," max scale ratio ",max_size)
	print("POWERS ",passed,"/",passed+failed," checks, ",frames," sim frames, ",shots," pictures")
	quit(1 if failed>0 else 0)
