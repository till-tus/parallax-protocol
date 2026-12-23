extends Node3D
const K=preload("res://world/kit.gd")
const Blaster=preload("res://world/blaster.gd")
const Trinkets=preload("res://world/trinkets.gd")
const Field=preload("res://world/exhibit.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var carrier
var display
var column
var medical=false
var age=0.
var close=0.
var brackets=[]
var time=0.
var tint
var tint_color
var active=true
var pickup
var clips=[]

func setup(drop):
	position=drop.p
	time=drop.uid*.571
	var gun=drop.kind=="gun"
	medical=not gun
	if drop.since<0:age=1.
	var tone="57f5ff" if gun else "ff7588"
	var light=K.light(tone,1.323).duplicate()
	tint=light
	tint_color=Color(tone)
	var brass=K.chrome("efbc67")
	var black=K.mat("1c2948",.294,.381)
	K.shadow(self,Y*.017,2.067,1.762,.573)
	K.cyl(self,Y*.038,.67,.074,black,.03,52)
	K.ring(self,Y*.066,.65,.021,brass,false,52)
	K.cyl(self,Y*.084,.501,.031,"13243c",.009,48)
	K.ring(self,Y*.098,.509,.014,light,false,48)
	K.ring(self,Y*.097,.241,.021,brass,false,38)
	for i in 12:
		var tick=K.node(self)
		tick.rotation.y=TAU*i/12
		K.box(tick,Vector3(0,.081,.575),Vector3(.048,.019,.079),light if i%3==0 else brass,.006,2)
	for j in 3:
		var node=K.node(self)
		node.rotation.y=TAU*j/3.
		var bracket=K.node(node,Z*.717+Y*.133)
		bracket.rotation.x=.417
		K.box(bracket,O,Vector3(.343,.206,.221),black,.043)
		K.box(bracket,Y*.067,Vector3(.318,.172,.181),"eee5d9",.041)
		K.box(bracket,Y*.121,Vector3(.176,.078,.147),light,.018)
		for s in [-1,1]:
			K.rod(bracket,X*s*.127,X*s*.186,.05,brass,12)
		var ear=K.node(node,Z*.067+Y*.114)
		K.box(ear,Z*.271,Vector3(.044,.014,.417),brass,.005)
		var band=K.box(ear,Z*.271+Y*.008,Vector3(.024,.012,.311),light,.004)
		clips.append(band)
		for k in [-1,1]:
			K.box(bracket,X*.115*k+Y*.086+Z*.071,Vector3(.045,.066,.059),black,.018)
			K.barrel(bracket,X*.114*k+Y*.086+Z*.109,.014,.026,brass,.004,10)
		brackets.append(bracket)
	column=ShaderMaterial.new()
	column.shader=Field
	column.set_shader_parameter("tint",Color(tone))
	var beam=CylinderMesh.new()
	beam.top_radius=.341
	beam.bottom_radius=.61
	beam.height=.983
	beam.cap_bottom=false
	beam.cap_top=false
	display=K.inst(self,beam,Y*.583,column)
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carrier=K.node(self,Y*.74)
	if gun:
		var piece=Blaster.new()
		carrier.add_child(piece)
		piece.build(drop.id)
		pickup=piece
		piece.scale=Vector3.ONE*1.892
		piece.position.z=-(piece.muzzle.position.z+.12)*.946
	else:
		var item=Trinkets.build(carrier,"heart",1,false)
		item.scale=Vector3.ONE*.493

func tick(dt:float,selected:bool,camera:Vector3,motion:float,can_use:bool=true):
	active=can_use
	close=lerpf(close,float(selected),1.-exp(-dt*13.4))
	time+=dt*motion
	age+=dt
	var azimuth=atan2(camera.x-position.x,camera.z-position.z)
	var settle=smoothstep(.0,.271,age)
	var momentum=sin(PI*smoothstep(.102,.479,age))*motion
	var showcase=azimuth+(.092 if medical else 1.331)
	var world_angle=azimuth+.524*sin(time) if medical else time+1.58
	var side=lerp_angle(world_angle,showcase,close)
	carrier.rotation.y=lerp_angle(carrier.rotation.y,side,1.-exp(-dt*11.7))
	carrier.rotation.x=.087+motion*.115*sin(time*.78)
	carrier.rotation.z=.09*sin(time*1.314)*motion-.261*momentum
	carrier.scale=Vector3.ONE*maxf(.013,settle+.152*momentum+.055*close)
	carrier.position.y=.23+settle*.746+motion*.071*sin(time*2.56)+close*.184+.282*momentum
	for bracket in brackets:
		bracket.position.z=.704+.088*close
		bracket.rotation.x=.417+close*.311
	var intensity=(.91+close*.537) if can_use else .196
	var color=tint_color if can_use else Color("92a6ce")
	tint.albedo_color=color
	tint.emission=color
	tint.emission_energy_multiplier=intensity
	for clip in clips:clip.scale.z=.319+.67*close if can_use else .151
	column.set_shader_parameter("tint",color)
	column.set_shader_parameter("gain",intensity)
	column.set_shader_parameter("phase",time)
	column.set_shader_parameter("proximity",close)
