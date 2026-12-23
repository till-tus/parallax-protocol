extends SceneTree

# Independent turntable for the shared rig. The loose GLB option lets artists
# inspect revisions in .work without reimporting other people's meshes.
const Puppet=preload("res://world/crew/movement.gd")
const Studio=preload("res://world/studio.gd")
const Blaster=preload("res://world/blaster.gd")
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
var pilot=Puppet.new()
var camera=Camera3D.new()
var key:String
var gun

func _init():call_deferred("test")

func view(label:String,yaw:float,height:float,distance:float,aim:=0.):
	camera.position=Vector3(sin(yaw)*distance,height+aim,-cos(yaw)*distance)
	camera.look_at(Vector3(0,height,0))
	for i in 4:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var path="res://.work/"+key+"_"+label+".png"
	assert(img.save_png(ProjectSettings.globalize_path(path))==OK)
	print(path)

func test():
	var args=OS.get_cmdline_user_args()
	key=args[0] if not args.is_empty() else "fit"
	var hero=maxi(0,C.CREW_IDS.find(key))
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_4X
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	var env=Studio.setup(root,0,true,2).environment
	env.background_color=Color("283551")
	env.ssao_radius=.057
	env.ssao_intensity=2.1
	env.ambient_light_energy=.19
	env.tonemap_exposure=.54
	var light=root.get_node("KeyLight")
	light.rotation_degrees=Vector3(-29,144,0)
	light.light_energy=2.13
	light.directional_shadow_max_distance=6.
	light.shadow_bias=.013
	Studio.direction(root,Vector3(-16,52,0),"ffac68",2.5)
	camera.fov=27.
	camera.near=.04
	root.add_child(camera)
	root.add_child(pilot)
	var model
	if "--imported" not in args:
		var gltf=GLTFDocument.new()
		var state=GLTFState.new()
		if gltf.append_from_file("res://.work/"+key+".glb",state)!=OK:
			quit(1)
			return
		model=gltf.generate_scene(state)
	pilot.fit(hero,model)
	pilot.portrait(.68,Vector2(.3,.06))
	await view("face",-.38,1.601,.804,.023)
	await view("eyes",0,1.612,.743,.011)
	await view("portrait",.49,1.315,2.31,-.033)
	if "--quick" not in args:
		await view("front",0.,.935,4.35)
		await view("back",2.86,.94,4.35)
		gun=Blaster.new()
		pilot.add_child(gun)
		gun.build(C.HEROES[hero].gun)
		pilot.clock=.72
		pilot.cycle=.34
		pilot.speed=.87
		pilot.pitch=.05
		pilot.locomotion()
		pilot.hold_gun(gun,Vector3(.126,1.34,-.353),Basis.IDENTITY,0.,0.)
		await view("run",1.17,.92,4.21)
		await view("grip",-.72,1.265,1.93,.107)
		pilot.kneel=1.
		pilot.speed=0.
		pilot.locomotion()
		pilot.carry_weapon(gun,0.)
		await view("down",1.03,.557,3.04)
		K.clear_cache()
	quit()
