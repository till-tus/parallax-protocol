extends SceneTree

# The visual rig consumes resolved pilot data only. Exercise the rapid
# changes a network peer sees, without opening a profile or writing a save.
const Suit=preload("res://world/teammate.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Studio=preload("res://world/studio.gd")
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
var camera=Camera3D.new()
var checks:=0
var bad:=0
var capture:=false
var first_rest={}
var worst={}
var height:=.96
const STEP_LIMITS={"Head":.094,"HandR":.145,"HandL":.16,"ForearmR":.148,"ForearmL":.16,
	"FootR":.24,"FootL":.24,"Pelvis":.063,"ShinR":.211,"ShinL":.211}
var pose_frames=[1,24,27,30,33,36,39,42,45,48,51,54,59,64,69,74,79,84,89,94,99,104,109,114,119,124,129,134,139,145,151,158,168,181,190,205,220,239,254,269]

func _init():call_deferred("test")

func check(ok:bool,note:String):
	checks+=1
	if not ok:
		bad+=1
		if bad<10:printerr("FAIL ",note)

func studio():
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_4X
	var env=Studio.setup(root,0,true,2).environment
	env.background_color=Color("314462")
	env.ssao_radius=.058
	env.tonemap_exposure=.54
	var light=root.get_node("KeyLight")
	light.rotation_degrees=Vector3(-29,144,0)
	light.light_energy=2.06
	light.directional_shadow_max_distance=6.
	light.shadow_bias=.013
	Studio.direction(root,Vector3(-16,52,0),"ffac68",2.5)
	camera.fov=27.
	root.add_child(camera)

func photo(suit,frame:int,key:String):
	var yaw=-1.24 if frame<107 else -.43
	var point=suit.position+Vector3.UP*height
	camera.position=point+Vector3(sin(yaw),.015,-cos(yaw))*4.26
	camera.look_at(point)
	for i in 2:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://.work/%s_motion%03d.png"%[key,frame])

func exercise(id:int):
	var code=C.CREW_IDS[id]
	var run=Run.new()
	run.start(566348,id,0,false)
	var player=Sim.new(run)
	player.arena=Sim.Arena.new()
	player.arena.edge=80.
	player.cleared=true
	player.pos=Vector3.ZERO
	var suit=Suit.new()
	root.add_child(suit)
	suit.build(player)
	if first_rest.is_empty():first_rest=suit.rest.duplicate()
	check(first_rest==suit.rest and suit.joints.size()==56,"identical rig for "+code)
	check(suit.find_children("*","CollisionObject3D",true,false).is_empty(),"visual mesh only")
	for i in suit.mesh.mesh.get_surface_count():
		check(suit.mesh.get_surface_override_material(i).get_shader_parameter("finish")>=0,"material "+code)
	var previous={}
	var minima=1.
	for frame in 270:
		var action=0
		var move=Vector2.ZERO
		if frame>=12 and frame<73:move=Vector2.UP
		if frame>=73 and frame<97:move=Vector2.RIGHT
		if frame>=97 and frame<127:move=Vector2.LEFT
		if frame>=127 and frame<143:move=Vector2.DOWN
		if frame>=143 and frame<177:move=Vector2(.71,-.69)
		if frame in [57,118,159]:action=Sim.JUMP
		if frame in [73,142]:action=Sim.DASH
		if frame in [110,122,134,155,168]:action|=Sim.TRIGGER|Sim.FIRE
		if frame==179:action|=Sim.RELOAD
		player.focussed=frame>120 and frame<147
		var yaw=.43*sin(frame*.068) if frame>110 else 0.
		var pitch=sin(frame*.098)*.42 if frame>125 else .019
		var look=Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
		for i in 2:player.step(1./120.,move,look,action if i==0 else 0)
		player.downed=frame>194 and frame<235
		var snap=[player.pos,player.vel,player.run.hp,player.run.ammo(),player.rng.state]
		suit.update_pose(player,1./60.,.82)
		if frame==72 or frame==97:
			check(not suit.trail.visible and not suit.mesh.material_overlay,"no dash effects during ordinary movement")
		if frame==80:
			var trail=suit.trail
			check(trail.visible and suit.mesh.material_overlay==trail.blur,"air dash on "+code)
			check(trail.path[0].is_equal_approx(suit.global_transform*suit.pose_of("Spine").origin)
				and trail.path[0].distance_to(trail.path[-1])>2.5,"stripe follows the pilot's path")
			var path=trail.path.duplicate()
			suit.update_pose(player,1./144.,.82)
			check(trail.path==path,"no duplicate dash samples between network ticks")
		if frame==88:
			check(suit.trail.visible and not suit.mesh.material_overlay,"sparks outlast the blur")
		check(snap==[player.pos,player.vel,player.run.hp,player.run.ammo(),player.rng.state],"visual side effects")
		check(suit.position==player.pos and suit.scale.is_equal_approx(Vector3.ONE),"unscaled root")
		for joint in STEP_LIMITS:
			var transform=suit.pose_of(joint)
			check(transform.is_finite() and absf(transform.basis.determinant()-1.)<.003,"finite pose")
			var speed=transform.origin.distance_to(previous.get(joint,transform.origin))
			if speed>worst.get(joint,[0])[0]:worst[joint]=[snappedf(speed,.001),frame,code]
			check(speed<STEP_LIMITS[joint],"%s %s snapped at frame %d"%[code,joint,frame])
			previous[joint]=transform.origin
			if joint.begins_with("Foot"):minima=minf(minima,transform.origin.y)
		if capture and frame in pose_frames:await photo(suit,frame,code)
	check(minima>.081,"feet above deck for "+code+" at "+str(minima))
	if id==0:check_weapons(player,suit)
	suit.free()

func check_weapons(player,suit):
	var run=player.run
	player.focussed=true
	player.reload_left=0.
	# Check the actual fitted anchors through the whole legal aim range,
	# including when a weapon or one of its attachments has changed.
	for id in C.GUNS:
		run.weapons.clear()
		run._install_gun(id)
		for incline in [0.,.55,1.49,-1.,-1.49]:
			player.dir=Vector3.FORWARD.rotated(Vector3.RIGHT,incline)
			for i in 45:
				player.time+=1./60.
				suit.update_pose(player,1./60.,.8)
			var gun=suit.weapon
			var grip=gun.transform*Transform3D(Basis(Vector3.RIGHT,gun.GRIP_RAKE),gun.GRIP_ORIGIN)
			var right=grip*Vector3(.067,0,.112)
			var fore=gun.hold(id) if gun.HOLDS.has(id) else Vector3(0,-.077,-.213)
			var left=gun.transform*(fore+Vector3(-.12,-.058,0))
			check(suit.pose_of("HandR").origin.distance_to(right)<.001,id+" trigger grip")
			check(suit.pose_of("HandL").origin.distance_to(left)<.001,id+" support grip")
		run.fit(id,"drive")
		suit.update_pose(player,1./60.)
		check(suit.weapon.charms==run.weapons[0].mods,id+" attachments")

# Follow the same pilot through interrupted actions. This includes landing
# during a dash, jumping again on the next step, reversing aim midair,
# exchanging the lead knee on a double jump and cutting off a reload.
func interruptions(id:int):
	var run=Run.new()
	run.start(566348,id,0,false)
	var player=Sim.new(run)
	player.arena=Sim.Arena.new()
	player.arena.edge=280.
	player.cleared=true
	player.pos=Vector3.ZERO
	var suit=Suit.new()
	root.add_child(suit)
	suit.build(player)
	var previous={}
	var rng=RandomNumberGenerator.new()
	rng.seed=1779
	var yaw=0.
	var pitch=0.
	var move=Vector2.UP
	var turn=0.
	var elevation=0.
	for n in 1800:
		var action=0
		if n%21==0:move=[Vector2.LEFT,Vector2.RIGHT,Vector2.ZERO,Vector2.DOWN,Vector2.UP.rotated(rng.randf()*TAU)][rng.randi()%5]
		if n%37==0:turn=rng.randf_range(-2.87,2.87)
		if n%49==0:elevation=rng.randf_range(-1.49,1.49)
		if n%71==9 or (n%317==18 and id==0):action|=Sim.DASH
		if n%29==15 or n%83==8:action|=Sim.JUMP
		if n%12==8:action|=Sim.TRIGGER|Sim.FIRE
		if n%99==13:action|=Sim.RELOAD
		player.focussed=n%92>57
		yaw=lerp_angle(yaw,turn,.36)
		pitch=lerp_angle(pitch,elevation,.28)
		var look=Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
		for i in 2:player.step(1./120.,move,look,action if i==0 else 0)
		suit.update_pose(player,1./60.,.82)
		for joint in STEP_LIMITS:
			var pose=suit.pose_of(joint)
			var last=previous.get(joint,pose)
			var distance=pose.origin.distance_to(last.origin)
			var angle=pose.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion())
			check(distance<STEP_LIMITS[joint] and angle<.71,"%d %s at %d, step %.3f turn %.3f"%[id,joint,n,distance,angle])
			previous[joint]=pose
		check(previous.FootR.origin.distance_to(previous.FootL.origin)>.16,"boot crossing at "+str(n))
		check(previous.ShinR.origin.distance_to(previous.ShinL.origin)>.175,"knee crossing at "+str(n))
		if n%103==0:
			# Additional rendered frames with no new network input should
			# leave the pose planted, including in the middle of a stride.
			for i in 6:suit.update_pose(player,1./144.,.82)
			for joint in STEP_LIMITS:
				check(suit.pose_of(joint).is_equal_approx(previous[joint]),"drift during pause "+joint)
	suit.free()

func test():
	var args=OS.get_cmdline_user_args()
	capture="--capture" in args
	if capture:studio()
	var names=[]
	for arg in args:
		if arg in C.CREW_IDS:names.append(arg)
	if names.is_empty():names=C.CREW_IDS
	for key in names:await exercise(C.CREW_IDS.find(key))
	if not capture:
		for id in [0,1,7]:interruptions(id)
	K.clear_cache()
	if not capture:camera.free()
	print("Largest frame deltas ",worst)
	print("Crew motion ",checks-bad,"/",checks)
	quit(int(bad>0))
