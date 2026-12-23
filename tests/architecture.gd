extends SceneTree

# Door approaches at walking height and over the upper observation gallery.
# Uses real saved floor data, moving panels and room-specific windows.
const Main=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Sector=preload("res://game/sector.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
var m
var args=[]
var tag="port_"
var checks=0
var fail=0
var pics=0
var steps=0
var motion=1.
var count=0
var worst=999.
var binds=0

func _init():call_deferred("test")

func expect(value,what):
	checks+=1
	if value:return
	fail+=1
	if fail<=8:printerr("FAIL ",what)

func shoot(id):
	for j in 6:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	var file="res://.work/"+tag+id+".png"
	expect(pic.save_png(ProjectSettings.globalize_path(file))==OK,"wrote "+id)
	pics+=1

func view(pos,target):
	m.camera.position=pos
	m.camera.look_at(target)
	expect(m.camera.transform.is_finite(),"camera")

func test_leaf(node,from,sign_x):
	for child in node.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			var bounds=(from*child.global_transform)*child.get_aabb()
			var x=bounds.position.x if sign_x==1 else -bounds.end.x
			expect(x>2.065,"fully retracted opening")
			expect(bounds.end.z<-.21,"behind gasket")
			worst=minf(x,worst)
		test_leaf(child,from,sign_x)

func room(zone,kind,layout):
	var r=Run.new()
	m.run=r
	r.start(342561+zone*234,zone%8,0,false)
	r.itinerary[1]=zone
	r.enter_sector(1)
	if kind=="boss":
		for cell in r.cells:
			if cell.kind=="boss":
				r.enter_cell(cell.index,2)
				break
	elif kind!="combat":r.cell().kind=kind
	r.layout=layout
	m.enter_room()
	m.hud.visible=false
	m.vm.active(false)
	m.saved_in=1000000.
	m.g.cleared=true
	m.g.started=true
	var deck=m.world.stage
	for j in 31:m.world.render(1./60.,false,motion)
	for j in 4:await RenderingServer.frame_post_draw
	var a=m.g.arena
	var name=str(zone)+kind
	var f=m.camera
	f.fov=75.
	view(a.start+Y*1.56,Vector3(0,8.1,-.114))
	await shoot(name+"_look")
	view(Vector3(-.12,6.693,.467),Vector3(.06,15.711,-3.3))
	await shoot(name+"_ceiling")
	view(Y*6.71+Z*6.,Vector3(-8.1,3.9,-12.4))
	await shoot(name+"_walkway")
	for i in deck.doors.size():
		var door=deck.doors[i]
		var sign=door.sign
		var forward=Sector.direction(sign.dir)
		var right=forward.cross(Y)
		var wall=forward*a.edge
		if i<1 or sign.kind=="transfer":
			if deck.door_t>.001:
				for j in 60:m.world.render(1./60,false,motion)
			var mark=name+("_transfer" if sign.kind=="transfer" else "_entry")
			var seen=false
			var prev=0.
			for j in 77:
				var p=wall-forward*(6.941-j*.061)+right*.84*(1.-sin(float(j)*.059))
				view(p+Y*1.56,wall+Y*2.386)
				m.g.pos=p
				m.world.render(1./60,j>=16,motion)
				if j%8==0:await RenderingServer.frame_post_draw
				if j==5 or j==34 or j==71:await shoot(mark+str(j))
				if m.g.nearby_door()>=0:seen=true
				expect(door.plates[1].position.x>=prev-.001,"opens consecutively")
				prev=door.plates[1].position.x
				steps+=1
			expect(seen,"interaction reachable")
		else:
			for j in 60:m.world.render(1./60.,true,motion)
		expect(door.plates.size()==2 and deck.door_t>.99 and not door.lock.visible,"full opening")
		for j in 2:
			var plate=door.plates[j]
			test_leaf(plate,plate.get_parent().global_transform.affine_inverse(),j*2-1)
		count+=1
	m.hud.visible=true
	m.vm.active(true)

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Main.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.profile.config.quality=2
	if "--quiet" in args:
		motion=0.
		m.profile.config.motion=0.
		m.profile.config.flashes=false
	m.use_settings()
	m.mode="seed"
	m.seed_text="557920"
	m.deploy()
	for j in 8:await RenderingServer.frame_post_draw
	for z in 6:
		await room(z,"combat",[0,2,4,5,7,3][z])
		print("Chamber ",z,"  ",checks-fail,"/",checks)
	if "--all" in args:
		for z in 3:await room(z,["supply","archive","clinic"][z],9)
		for z in [0,5]:await room(z,"boss",3)
	print("Structure ",checks-fail,"/",checks," checks, ",count," openings, ",steps," moving frames, ",pics," pictures, min clearance ",worst)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if fail or count<6 else 0)
