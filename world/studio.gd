extends RefCounted

const SkyShader=preload("res://world/skylight.gdshader")
const K=preload("res://world/kit.gd")

static func setup(root:Node,zone:int=0,model:bool=false,quality:int=2) -> WorldEnvironment:
	var holder=WorldEnvironment.new()
	var env=Environment.new()
	holder.environment=env
	root.add_child(holder)
	var sky=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	var sm=ShaderMaterial.new()
	sm.shader=SkyShader
	sm.set_shader_parameter("studio",model)
	if model:
		sm.set_shader_parameter("top",Color("d4e4ff"))
		sm.set_shader_parameter("horizon",Color("f7eddf"))
		sm.set_shader_parameter("bounce",Color("8a9abd"))
	else:
		sm.set_shader_parameter("top",Color(["203a85","0b164c","151350","241449","063351","0a0925"][zone]))
		sm.set_shader_parameter("horizon",Color(["7cceff","70aaff","ffbd8b","ae82ff","78fff4","ff9759"][zone]))
		sm.set_shader_parameter("height",[0.276,0.105,0.08,-0.32,0.155,-0.73][zone])
		sm.set_shader_parameter("bounce",Color("7787af"))
	sky.sky_material=sm
	env.sky=sky
	env.background_mode=Environment.BG_SKY if not model else Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy=0.32 if model else [0.293,0.269,0.31,0.267,0.289,0.188][zone]
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=0.766 if model else [.751,.791,.756,.797,.76,.799][zone]
	env.tonemap_white=5.8 if model else 10.36
	env.adjustment_enabled=true
	env.adjustment_saturation=1.13
	env.adjustment_contrast=1.11 if model else 1.099
	if not model:
		env.fog_enabled=true
		env.fog_light_color=Color(["e3ebff","9daaff","ffc996","ac97ff","8dffe3","d39cfb"][zone])
		env.fog_density=0.0022 if zone!=5 else 0.0045
		env.fog_light_energy=0.48
		env.fog_sky_affect=0.0
		env.glow_enabled=quality>=1
		env.glow_normalized=true
		env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
		env.glow_intensity=.861
		env.glow_strength=0.94
		env.glow_bloom=0.007
		env.glow_hdr_threshold=1.171
		env.volumetric_fog_enabled=quality>=2
		env.volumetric_fog_density=[.0041,.0042,.0052,.0038,.0032,.0045][zone]
		env.volumetric_fog_albedo=Color(["ecedff","a4caff","f0e2e8","dac5ff","c8fffa","ffcbfd"][zone])
		env.volumetric_fog_length=54
		env.volumetric_fog_detail_spread=1.39
		env.volumetric_fog_ambient_inject=0.12
		env.volumetric_fog_anisotropy=.61
		env.volumetric_fog_sky_affect=.07
		env.ssil_enabled=quality>=2
		env.ssil_intensity=1.28
		env.ssil_radius=4.18
		env.ssil_normal_rejection=.76
		env.ssr_enabled=quality>=2
		# Godot's hierarchical reflection pass operates on half-resolution
		# depth. Short lab sight lines do not need a long ray march.
		env.ssr_max_steps=48
		env.ssr_fade_in=0.18
		env.ssr_fade_out=1.32
		env.ssr_depth_tolerance=0.24
	env.ssao_enabled=quality>=1
	env.ssao_radius=0.16 if model else 1.28
	env.ssao_intensity=2.2 if model else 2.85
	env.ssao_power=1.57
	env.ssao_detail=0.68
	env.ssao_light_affect=0.37
	env.ssao_sharpness=0.88
	var key_color="ffe2be" if model else ["ffcc96","c9e6ff","ffbf92","fff3ea","ffe6b4","ffb576"][zone]
	var sun=direction(root,Vector3(-48,-124,0) if not model else Vector3(-44,-36,0),key_color,1.945 if model else [4.293,2.594,3.319,2.628,2.968,2.449][zone])
	sun.name="KeyLight"
	sun.shadow_enabled=quality>=1
	sun.shadow_contact_shadows_allow=not model and quality==2
	sun.shadow_bias=0.027
	sun.shadow_normal_bias=0.56
	# Balanced keeps the filtered dynamic shadow without a second blocker
	# search at each pixel. Cinematic retains contact-hardening penumbrae.
	sun.shadow_blur=1.52 if model else (1.42 if quality==1 else 1.08)
	sun.light_angular_distance=.78 if not model and quality==2 else 0.
	sun.directional_shadow_max_distance=2.5 if model else 64.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if model else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity=0.98
	if not model:
		sun.light_volumetric_fog_energy=2.2
		sun.light_specular=.343
	direction(root,Vector3(-26,-137,0) if model else Vector3(-23,144,0),"b5e1ff" if model else ["bcd6ff","7093ff","7ce2ff","ba8eff","73ebed","8a7cff"][zone],0.61 if model else 0.41)
	if model:
		direction(root,Vector3(25,60,0),"ffa163",0.43)
		var kicker=direction(root,Vector3(-18,137,0),"c2eaff",0.59)
		kicker.light_specular=0.7
		light(root,Vector3(-0.54,0.63,-0.36),"ffdfb4",0.88,2.1)
	else:
		direction(root,Vector3(26,41,0),"ffc9a1",0.16)
	return holder

static func direction(root:Node,rot:Vector3,c:String,energy:float) -> DirectionalLight3D:
	var l=DirectionalLight3D.new()
	l.shadow_contact_shadows_allow=false
	l.rotation_degrees=rot
	l.light_color=Color(c)
	l.light_energy=energy
	l.light_specular=0.34 if rot.x<0 else 0.12
	root.add_child(l)
	return l

static func light(root:Node,p:Vector3,c,energy:float=1.0,radius:float=5.0) -> OmniLight3D:
	var l=OmniLight3D.new()
	l.light_color=K.color(c)
	l.position=p
	l.light_energy=energy
	l.omni_range=radius
	l.omni_attenuation=1.26
	l.shadow_enabled=false
	l.light_volumetric_fog_energy=.26
	l.light_specular=.31
	root.add_child(l)
	return l
