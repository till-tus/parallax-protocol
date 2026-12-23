extends SceneTree
# Test fixed indicators on discovered floors and during real guardian reveals.
const Main=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Probe=preload("res://tests/probe_hud.gd")
var m
var hud
var tag="chart"
var data=[]
var passed=0
var bad=0
var pics=0
var lines=0
var frames=0
var quiet=false
var width=0

func _init():call_deferred("begin")

func check(ok,label):
	if ok:passed+=1
	else:
		bad+=1
		if bad<=16:printerr("FAIL ",label)

func measure(id,snap=false):
	hud.queue_redraw()
	var start=hud.painted
	await RenderingServer.frame_post_draw
	hud.check_layout()
	check(start<hud.painted,id+" draw")
	check(hud.issues.is_empty(),id+" "+str(hud.issues))
	check(hud.tiny.is_empty(),id+" "+str(hud.tiny))
	check(hud.clipped.is_empty(),id+" "+str(hud.clipped))
	check(hud.labels.size()>=6,id+" labels")
	frames+=1
	lines+=hud.labels.size()
	if quiet or not snap:return
	var image=root.get_texture().get_image()
	check(image.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+".png"))==OK,"save "+id)
	pics+=1

func show(z):
	var r=Run.new()
	m.run=r
	r.start(387885+z*131,z%8,1,false,z+1,{"reserve":1,"vital":4})
	r.itinerary[1]=z
	r.enter_sector(1)
	var widest=0
	var at=0
	for c in r.cells:
		if c.kind!="combat":continue
		var amount=0
		for other in r.cells:
			var delta=other.pos-c.pos
			if maxi(abs(delta.x),abs(delta.y))<=2:amount+=1
		if amount>widest:
			widest=amount
			at=c.index
	width=maxi(width,widest)
	r.enter_cell(at,2)
	for c in r.cells:
		c.seen=true
		if c.index<at and c.kind!="boss":c.cleared=true
	r.mutator="fast" if z%2 else "rush"
	r.tickets=24539
	r.hp=129
	r.max_hp=274
	r.anomaly=1
	r.refresh()
	r.mutator="fast" if z%2 else "rush"
	m.vm.version=-1
	m.enter_room()
	m.g.invuln=600.
	m.g.guard=1
	m.saved_in=100000
	for j in 71:m.step_game(1./60.,Vector2.ZERO,0)
	m.hud.logo_t=0.
	m.hud.stage_t=.564
	m.hud.message_t=0.
	for i in 3:
		m.profile.config.ui_scale=i
		m.profile.config.cooldown_keys=i>0
		m.g.combo=11
		m.g.combo_left=3.0
		m.g.dash_charges=i%2
		m.g.power_cd=10.4 if i==1 else 0.
		m.g.dash_recharge=.782
		m.yaw=PI*.5*i
		m.update_camera(.018)
		m.world.render(.025,false,1.)
		for j in 6:await RenderingServer.frame_post_draw
		await measure("map%d_%d"%[z,i],true)
		check(hud.rooms==widest and hud.map_marks.size()>=widest,"visible chart locations %d of %d"%[hud.rooms,widest])
	for c in r.cells:
		if c.kind=="boss":
			r.enter_cell(c.index,2)
			break
	m.enter_room()
	m.g.invuln=600.
	m.g.begin()
	m.hud.logo_t=0.
	m.hud.stage_t=0.
	for step in 142:
		m.step_game(1./54.,Vector2.ZERO,0)
		if step==91:m.g.boss.hp=m.g.boss.max_hp*.628
		if step in [4,14,30,44,55,61,72,86,116,132]:
			for i in 3:
				m.profile.config.ui_scale=i
				m.profile.config.motion=[0.,.5,1.][posmod(i+step,3)]
				await measure("boss%d_%d_%d"%[z,step,i],z in [1,5] and step in [44,116])
		elif step%6==0:await RenderingServer.frame_post_draw

func begin():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	quiet="--quiet" in args
	m=Main.new()
	m.hud.ability_edge.free()
	m.hud.free()
	hud=Probe.new()
	m.hud=hud
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.set_process(false)
	hud.watch=true
	m.profile.config.subtitles=false
	m.profile.config.show_fps=true
	m.profile.config.damage_text=false
	for z in 6:await show(z)
	m.audio.shutdown()
	await m.drain_audio()
	print("Chart ",passed,"/",passed+bad," checks, ",frames," rendered layouts, ",lines," labels, ",width," rooms visible, ",pics," screenshots.")
	quit(1 if bad>0 else 0)
