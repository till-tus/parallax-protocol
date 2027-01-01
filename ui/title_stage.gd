extends SubViewport

# A separate 3D world behind the home canvas. Nothing here opens a run,
# advances a random stream or reads from the gameplay camera.
const Suit=preload("res://world/crew/portrait.gd")
const Studio=preload("res://world/studio.gd")
const Experiment=preload("res://world/experiment.gd")
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
var camera=Camera3D.new()
var lead=Suit.new()
var partner=Suit.new()
var lens:ShaderMaterial
var elapsed:=0.
var gaze:=Vector2.ZERO
var frame:Rect2

func setup(profile):
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	var cfg=profile.config
	use_hdr_2d=cfg.hdr_output
	msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][cfg.quality]
	mesh_lod_threshold=.4
	add_child(camera)
	camera.far=100
	var env=Studio.setup(self,0,true,cfg.quality).environment
	env.background_mode=Environment.BG_SKY
	var sky=env.sky.sky_material
	sky.set_shader_parameter("studio",false)
	sky.set_shader_parameter("top",Color("0c1236"))
	sky.set_shader_parameter("horizon",Color("4c8ee8"))
	sky.set_shader_parameter("height",-.066)
	env.glow_enabled=cfg.quality>0
	env.glow_intensity=.67
	env.ambient_light_energy=.21
	env.tonemap_exposure=.54
	env.ssao_radius=.061
	var sun=get_node("KeyLight")
	sun.directional_shadow_max_distance=6.
	sun.rotation_degrees=Vector3(-29,-38,0)
	sun.light_energy=2.06
	sun.shadow_bias=.013
	Studio.direction(self,Vector3(-16,-123,0),"ffad68",3.42)
	Studio.direction(self,Vector3(-14,117,0),"54daff",1.94)
	lens=Experiment.black_hole(self,Vector3(4.35,8.11,-31.),11.37,-.29,.34).material_override
	observatory()

	var saved=profile.saved.get("state",{})
	var hero=saved.get("hero",cfg.hero)
	# Pair complementary poses and rotate through unlocked partners.
	var others=[]
	var preferred=[1,0,3,2,1,2,0,3][hero]
	for offset in C.HEROES.size():
		var i=(preferred+offset)%C.HEROES.size()
		if i!=hero and profile.hero_available(i):others.append(i)
	add_child(lead)
	lead.dress(hero)
	add_child(partner)
	partner.dress(others[profile.stats.attempts%others.size()])
	partner.position=Vector3(.684 if hero in [4,7] else .648,0,-.685)
	pose()

func observatory():
	var deck=K.node(self,Vector3(0,1.3,-2.4))
	var navy=K.mat("17203d",.32,.48)
	var brass=K.chrome("d5944f")
	var strip=K.light("ffca80",2.)
	var base=Vector3(.124,0,0)
	K.ring(deck,base,1.811,.146,navy,true,128)
	K.ring(deck,base,1.663,.013,brass,true,128)
	K.ring(deck,base,1.646,.004,strip,true,128)
	for side in [-1,1]:
		for i in range(-9,10):
			var a=i*.081
			var foot=Vector3(side*cos(a),sin(a),0)
			var mark=K.box(deck,base+foot*1.72+Vector3.BACK*.133,Vector3(.057 if i%3==0 else .024,.006,.008),brass,.001)
			mark.rotation.z=side*a
	K.box(deck,Vector3(0,-1.23,0),Vector3(18,.45,.28),navy)
	for y in [-.992,-.918,-.676]:
		K.box(deck,Vector3(0,y,0),Vector3(18,.034,.077),brass,.009)
		K.box(deck,Vector3(0,y-.021,0),Vector3(18,.006,.074),strip,.002)
	K.batch(deck,2)

func layout(ui):
	var full=ui.full
	var center=Vector2(986.+(full.size.x-1600.)*.235,450.)
	var extent=Vector2(maxf(1440.,(full.end.x-center.x)*2.),maxf(900.,full.size.y))
	frame=Rect2(center-extent*.5,extent)
	var resolution=ui.get_window().size.y*extent.y/full.size.y
	var limit=[720.,1080.,1440.][ui.main.profile.config.quality]
	var pixels=Vector2i((extent*(minf(resolution,limit)/extent.y)).round())
	if size!=pixels:size=pixels
	camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(15.))*extent.y/900.))

func advance(ui,dt:float):
	var motion=ui.main.profile.config.motion
	if motion<=0.:return
	elapsed+=dt*motion
	var target=Vector2.ZERO if ui.on_keys else (ui.pointer()/ui.BASE-Vector2(.5,.5)).limit_length(.65)
	gaze=gaze.lerp(target*motion,1.-exp(-dt*3.4))
	pose()

func pose():
	var t=elapsed
	camera.position=Vector3(.041*sin(t*.29),1.31+.017*sin(t*.41),2.305+.027*sin(t*.32))
	camera.look_at(Vector3(0,1.343,0))
	lens.set_shader_parameter("phase",t)
	var glance=smoothstep(.55,.96,sin(t*.71-.9))
	lead.rotation.y=PI+(.22 if lead.hero==1 else -.335)
	partner.rotation.y=PI+.388
	var turn=.43-.51*glance if lead.hero==1 else -.82+.42*glance
	lead.portrait(t,Vector2(turn-gaze.x,-.4-gaze.y*.41))
	partner.portrait(2.42+t*1.11,Vector2(.62-.41*glance,-.39))
