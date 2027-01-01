extends RefCounted

# Per-room lighting data. Every reflected beam uses the same endpoints as
# the beam in the air. All calculations here leave the loot and combat RNGs alone.
const K=preload("res://world/kit.gd")
const Studio=preload("res://world/studio.gd")
const Sunlight=preload("res://world/sunbeam.gdshader")
const PATH=Vector3(.7469,-1.,.5036)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var deck
var floor_mat
var lane
var shafts=[]
var hot=[]
var emitters=PackedVector4Array()
var origins=PackedVector3Array()
var receivers=PackedVector3Array()
var power=Vector4.ZERO
var pulse=Vector4.ZERO
var active_count=0

func setup(room,floor_finish):
	deck=room
	floor_mat=floor_finish
	lane=deck.section
	active_count=room.fixtures.size()
	origins.resize(4)
	receivers.resize(4)
	emitters.resize(4)
	for i in active_count:
		var d=room.fixtures[i]
		var p=d.f.p
		var hot_sign=1. if room.zone!=2 or d.f.hot else -1.
		emitters[i]=Vector4(p.x,p.y,p.z,d.f.r*hot_sign)
	floor_mat.set_shader_parameter("devices",active_count)
	floor_mat.set_shader_parameter("emitters",emitters)
	refresh()
	if deck.quality==0 or deck.run.is_safe():return
	if deck.zone in [0,2,4]:
		var color=["ffc37e","a1dfff","ffb675","edafff","ffdfa3","eb8fff"][deck.zone]
		# The ceramic shader supplies the continuous window reflection.
		# Local fills avoid shading the entire chamber with an area light.
		for i in 4:
			var lamp=Studio.light(deck,Vector3(-11.969*lane.x,lane.w-.556,(-12.1+8.1*i)*lane.x),color,1.956,13.964)
			lamp.omni_attenuation=.915
			lamp.light_specular=.441
			lamp.light_volumetric_fog_energy=.246
		# A frustum spanning the entire glazed wall, and a circular ring
		# of light cast through the upper shutter onto the tile surface.
		var bottom=lane.w+.268
		var top=12.713
		var origin=Vector3(-17.19*lane.x,.5*(top+bottom),.0)
		var gain=[1.11,.47,.77,.41,.979,.43][deck.zone]
		cast_volume(origin,Basis(-Z*34.37*lane.x,Y*(top-bottom),PATH*top),color,false,gain)
		if deck.quality==2:
			cast_volume(Y*lane.z,Basis(X*lane.y*2.,Z*lane.y*2.,PATH*lane.z),color,true,gain*.644)
	if deck.quality==2:
		# Cool bounce from the observation windows. These skim the upper
		# rails while leaving the walls behind a hostile in softer light.
		for i in [0,1,2,3]:
			var p=Z.rotated(Y,PI*.5*(i+.33))*(lane.y-.68)
			p.y=lane.z-2.553
			var light=Studio.light(deck,p,deck.palette[4],1.382,11.86)
			light.omni_attenuation=1.039
			light.light_specular=.776
			light.light_volumetric_fog_energy=.113
			hot.append(light)

func cast_volume(origin,axes,color,roof,gain):
	var mesh=BoxMesh.new()
	mesh.size=Vector3.ONE
	var mat=ShaderMaterial.new()
	mat.shader=Sunlight
	mat.set_shader_parameter("tint",K.color(color))
	mat.set_shader_parameter("roof",roof)
	mat.set_shader_parameter("gain",gain)
	var proxy=K.inst(deck,mesh,Vector3.ZERO,mat)
	proxy.transform=Transform3D(axes,origin+axes.z*.5)
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shafts.append(proxy)

func refresh():
	for i in active_count:
		var d=deck.fixtures[i]
		power[i]=d.active
		pulse[i]=d.flux if deck.flashes else .0
		if deck.zone==0:
			origins[i]=d.optical.to_global(d.optical.points[1])
			receivers[i]=d.optical.to_global(d.optical.endpoints[1])
	if deck.zone==0 and active_count>0:
		floor_mat.set_shader_parameter("origins",origins)
		floor_mat.set_shader_parameter("receivers",receivers)
	floor_mat.set_shader_parameter("current",power)
	floor_mat.set_shader_parameter("pressure",pulse)
	for light in hot:
		light.light_energy=1.39+(.97*deck.overhead.energy if deck.flashes else .0)
