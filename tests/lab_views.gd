extends SceneTree
# Select collision-free views of procedurally placed station components.
# Each view is repeatable by seed and runs on the live renderer.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
var m
var g
var camera
var tag="lab"
var args
var captured=0
var seen={}
var checks=0
var fail=0
var coverage={}
var names=[]
var scaled=1.

func _init():call_deferred("start")

func expect(value,what):
	checks+=1
	if value:return
	fail+=1
	if fail<=5:print("FAIL ",what)

func shoot(id,n=5):
	for i in n:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	if scaled<.999:pic.resize(roundi(pic.get_width()*scaled),roundi(pic.get_height()*scaled),Image.INTERPOLATE_LANCZOS)
	pic.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+".png"))
	captured+=1
	names.append(id)

func setup(zone:int,layout:int,seed_value=166677,category="combat"):
	m.run=Run.new()
	var r=m.run
	r.start(seed_value+zone*3167,zone%8,0,false)
	r.itinerary[1]=zone
	r.enter_sector(1)
	if category=="continuum":
		r.endless=true
	else:r.cell().kind=category
	r.layout=layout
	r.access(C.KEEPSAKES.keys())
	r.equip(C.KEEPSAKES.keys()[(zone+1)%C.KEEPSAKES.size()])
	r._install_gun(C.GUNS.keys()[zone])
	m.vm.version=-1
	m.enter_room()
	m.saved_in=100000
	g=m.g
	g.started=true
	g.cleared=true
	g.invuln=600.
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	m.hud.visible=true
	m.vm.active(true)
	for j in 35:m.step_game(1./60,Vector2.ZERO,0)
	for i in 4:await RenderingServer.frame_post_draw

func position_camera(point,spot):
	camera.position=point
	camera.look_at(spot)
	expect(camera.global_transform.is_finite(),"view basis")
	for i in 6:m.world.render(.025,false,1.)

func place_view(box:AABB,close:bool,kind:String):
	var side=box.get_longest_axis_size()
	var c=box.get_center()
	var dest=Vector3(c.x,maxf(.53,c.y),c.z)
	if kind=="experiment":dest.y=box.end.y+side*.399+.38
	var w=clampf(side*1.382+1.93,4.35,12.86)
	if close:w=clampf(side*.72+1.463,2.95,6.14)
	var best=-INF
	var result
	for i in 32:
		var angle=TAU*(i+.083)/32
		var d=Z.rotated(Y,angle)
		var q=dest+d*w
		q.y=0.
		if not g.arena.free_point(q,.537):continue
		q.y=1.56 if not close else 1.751
		var edge=dest if kind=="experiment" else box.intersects_segment(q,dest)
		if edge==null:continue
		if not g.arena.clear(q,edge+d*.114,.034):continue
		var score=-q.length()*.204+q.z*.023
		if kind=="experiment":score+=2.*d.z
		score+=absf(d.x if box.size.x<box.size.z else d.z)*3.08
		score-=absf(absf(d.x)+absf(d.z)-1.33)*4.
		if kind=="gallery":score-=absf(d.dot(-c.normalized())-1.)*7.
		if score<best:continue
		best=score
		result=q
	if result==null:return false
	position_camera(result,dest)
	return true

func chamber(z,layout):
	await setup(z,layout)
	var a=g.arena
	var pivot=m.world.stage
	for i in 6:m.step_game(1./55,Vector2(0,-.8),0)
	await shoot("stage"+str(z))
	m.hud.visible=false
	m.vm.active(false)
	camera.fov=57
	for j in a.blocks.size():
		var b=a.blocks[j]
		var kind=a.styles[j]
		var name=("apparatus"+str(z)) if kind=="experiment" else kind
		if kind=="experiment" and z==2:name+=str(pivot.fixtures[j].f.hot)
		if seen.has(name):continue
		if not place_view(b,false,kind):continue
		m.world.render(.0,false,.82)
		await shoot(name)
		seen[name]=true
		for i in 42:
			m.world.render(.022,false,.82)
			if i%6==0:await RenderingServer.frame_post_draw
		if place_view(b,true,kind):await shoot(name+"_near")
		if "--active" in args and kind=="experiment":
			var fixture=pivot.fixtures[j]
			g.cleared=false
			g.Laws.trigger(g,fixture.f)
			g.cleared=true
			var time=g.Laws.PERIODS[z]
			expect(g.device_timers[j]==time,"capture real activation")
			for k in 121:
				g.Laws.tick(g,time/120.)
				m.world.render(time/120.,false,.62)
				if k in [12,59,120]:
					await shoot(name+"_cd"+str(k))
					var bar=fixture.gauges[0]
					expect(is_equal_approx(bar.scale.x,clampf((k+1)/120.,.0,1.)),"station charge bar")
					var meter=fixture.makeup.dial
					expect(is_equal_approx(meter.get_shader_parameter("charge"),bar.scale.x),"pedestal scale")
					expect(is_equal_approx(meter.get_shader_parameter("power"),fixture.active),"active indicator")
					for field in [fixture.fluid_body,fixture.corona,fixture.lattice]:
						if field:expect(is_equal_approx(field.get_shader_parameter("charge"),fixture.active),"apparatus material follows power")
				if k%7==0:await RenderingServer.frame_post_draw
			for i in 12:m.world.render(.026,false,.62)
			expect(fixture.active>.96,"restored activity")
	if not seen.has("gate") and a.gates.size()>0:
		var p=a.gates[0]
		var place=p-p.normalized()*5.819+Y*1.56
		position_camera(place,p+Y*2.559)
		for j in 25:m.world.render(1./60,false,1.)
		await shoot("gate")
		for j in 59:m.world.render(1./60,true,1.)
		await shoot("gate_open")
		seen.gate=true
	if not seen.has("pad") and a.pads.size()>0:
		var target=a.pads[0]
		position_camera(target-target.normalized()*3.24+Y*1.56,target)
		await shoot("pad")
		seen.pad=true
	camera.fov=72
	print("Lab ",z," layout ",layout," ",a.styles)

func pickups():
	await setup(0,0,655419)
	for i in 13:
		var id=C.GUNS.keys()[i] if i<12 else ""
		g.drops=[{"uid":i+851,"p":g.pos+Vector3.FORWARD*2.327,"kind":"gun" if id else "heal","id":id,"since":g.time}]
		g.run.hp=71
		m.pitch=-.173
		for j in 49:
			m.step_game(1./60,Vector2.ZERO,0)
			if j%12==0:await RenderingServer.frame_post_draw
		expect(m.world.drops.size()==1,"pickup in room")
		await shoot("pick"+str(i))
	g.drops=[]
	for i in 6:m.step_game(1./55,Vector2.ZERO,0)
	expect(m.world.drops.size()==0,"stand removal")
	m.hud.logo_t=.53
	for j in 28:
		m.step_game(1./60,Vector2.ZERO,0)
		if j in [5,11,26]:await shoot("transition"+str(j))
	g.cleared=false
	g.wave_wait=12.
	for i in 77:
		var b=0
		if i<10:b=Sim.FIRE
		if i==11:b=Sim.RELOAD
		if i>11 and g.ready_to_reload() and i>49:b=Sim.RELOAD
		m.step_game(1./60,Vector2.ZERO,b)
		if i in [3,37,48,54,75]:await shoot("reload"+str(i))
	g.combo=9
	g.combo_left=3.81
	await shoot("combo")

func start():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	if "--compact" in args:scaled=.55
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	camera=m.camera
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	if "--items" not in args:
		if "--services" not in args:
			for i in 6:await chamber(i,[0,5,1,7,3,6][i])
		for id in ["supply","archive","clinic"]:
			await setup(["supply","archive","clinic"].find(id),9,378596,id)
			if "--services" in args:
				for j in 35:m.step_game(1./60,Vector2.ZERO,0)
				await shoot(id+"_entry")
			g.pos=Vector3(0,0,4.57)
			m.pitch=.063
			for i in 16:m.step_game(1./60,Vector2.ZERO,0)
			await shoot(id)
			if "--services" in args:
				for j in 185:
					m.yaw=TAU*j/230.
					g.pos=Vector3.BACK.rotated(Y,m.yaw)*(4.15+1.79*sin(j*.044))
					m.pitch=.103
					m.step_game(1./60,Vector2.ZERO,0)
					if j%5==0:await RenderingServer.frame_post_draw
					expect(g.arena.free_point(g.pos,.301),"station approach")
					if j in [17,51,114,147]:await shoot(id+str(j))
				if id!="supply":
					g.run.cell().claimed=true
					for j in 91:m.step_game(1./60,Vector2.ZERO,0)
					await shoot(id+"_spent")
		if "--services" not in args:
			for name in ["bench","bank","gallery","block","gate","pad"]:
				expect(seen.has(name),"missing "+name)
	if "--rooms" not in args and "--services" not in args:await pickups()
	print("Lab ",checks-fail,"/",checks," checks, captures ",captured," ",names)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail else 0)
