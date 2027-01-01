extends Node3D

# Powered indicators are driven by simulation state, including immediately
# after Continue. Build the meshes once, outside the weapon's firing path.
const K=preload("res://world/kit.gd")
const Field=preload("res://world/experiment_field.gdshader")
const FieldMark=preload("res://world/field_mark.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
var index:int
var zone:int
var f:Dictionary
var field:ShaderMaterial
var marker:MeshInstance3D
var imprint:FieldMark
var shield:Node3D
var vapor:Node3D
var steam:ShaderMaterial
var beam:Node3D
var ray:ShaderMaterial
var rotor:Node3D
var lamps=[]
var ripples=[]

func setup(deck,spec):
	f=spec
	index=f.index
	zone=deck.zone
	visible=false
	var color=K.light(deck.ink,1.9)
	if zone in [1,2,3]:
		field=ShaderMaterial.new()
		field.shader=Field
		var floor_ring=PlaneMesh.new()
		floor_ring.size=Vector2.ONE*2.
		marker=K.inst(self,floor_ring,f.base+Y*(.048+.002*index),field)
		marker.scale=Vector3.ONE*(12. if zone!=2 else (8.6 if f.hot else 9.5))
		if zone in [1,2] and deck.quality==2 and RenderingServer.get_rendering_device():
			imprint=FieldMark.new()
			imprint.setup(f,zone==2)
			add_child(imprint)
			field.set_shader_parameter("inner_waves",false)
	match zone:
		0:
			beam=K.node(self)
			ray=ShaderMaterial.new()
			ray.shader=preload("res://world/steered_beam.gdshader")
			K.barrel(beam,O,.098,1.,ray,0,16)
			K.box(beam,-Y*1.478,Vector3(.138,.012,1.),K.light("4adfff77",1.),0)
			rotor=K.node(self,f.base+Y*1.52)
			for s in [-1,1]:
				K.ring(rotor,Z*s*f.r*.98,.281,.04,deck.brass,true,26)
				K.ring(rotor,Z*s*f.r,.209,.029,color,true,26)
		1,2:
			shield=K.node(self)
			var w=f.size+.85
			var surface=K.light("70d3ff43" if zone==1 else "81eaff61",.57)
			K.box(shield,O,Vector3(w,2.35,.052),surface,.024,1)
			if zone==1:
				for s in [-1,1]:
					K.box(shield,X*s*(w-.17)*.5,Vector3(.17,2.36,.19),deck.steel,.049,2)
					K.box(shield,Y*s*1.09,Vector3(w,.173,.18),deck.trim,.042,2)
					K.box(shield,Y*s*.989,Vector3(w,.04,.16),color,0)
				for j in 8:
					K.box(shield,Y*(j-3.5)*.24,Vector3(w-.19,.041,.092),deck.rail,.018,1)
			else:
				var cold=K.light("8eefffa9",.68)
				for j in 12:
					var height=1.69+.66*absf(sin(j*2.35))
					var crystal=K.cyl(shield,Vector3(w*((j+.5)/12.-.5),height*.5-1.17,0),w*.054,height,cold,0,5,.008)
					crystal.rotation.z=.055*sin(j*3.49)
				vapor=K.node(self,f.base)
				steam=ShaderMaterial.new()
				steam.shader=preload("res://world/exhaust.gdshader")
				steam.set_shader_parameter("tint",Color("ffb778"))
				var plume=K.lathe([Vector2(.08,0.),Vector2(.19,.27),Vector2(.38,.7),Vector2(.51,1.)],14)
				for j in 12:
					var ring=K.node(vapor)
					ring.rotation.y=TAU*j/12.
					var gas=K.inst(ring,plume,Z*f.size*.54,steam)
					gas.rotation.x=.32
					gas.scale=Vector3(1.63,2.52+.64*cos(j*2.39),1.63)
				K.batch(vapor)
			K.batch(shield,2,true)
		3:
			for j in 4:
				ripples.append(K.ring(self,f.base,f.r*1.32+.25*j,.037,color,false,38))
		4:
			rotor=K.node(self,f.base+Y*(f.top+.14))
			for j in 20:
				var p=K.node(rotor)
				p.rotation.y=TAU*j/20.
				lamps.append(K.box(p,Z*f.r*1.15,Vector3(.125,1.,.112),color,.04,1))
		5:
			rotor=K.node(self,f.p)
			var rim=K.light("ffd790" if index<2 else "8cedff",2.02)
			for s in [-1,1]:
				var frame=K.node(rotor)
				frame.rotation.z=s*.51
				K.ring(frame,O,f.r*1.12,.036,rim,false,52)
				for j in 8:
					var p=K.node(frame)
					p.rotation.y=j*PI*.25
					K.box(p,Z*f.r*1.12,Vector3(.28,.11,.14),deck.light,.034,1)
			K.batch(rotor,2,true)
	K.unshadowed(self)

func advance(s,t:float,motion:float,flashes:bool):
	visible=s!=null
	if not visible:return
	if imprint:imprint.advance(s,t,motion,flashes)
	if field:
		var shade=["","719bff","78eaff","c091ff"][zone]
		if s.get("push",false) or s.get("steam",false):shade="ff9554"
		field.set_shader_parameter("tint",Color(shade))
		field.set_shader_parameter("sweep",t*(1. if zone==1 and not s.push else -1.))
		field.set_shader_parameter("strength",minf(s.left*4.,1.)*(1. if flashes else .59))
	match zone:
		0:
			ray.set_shader_parameter("gain",1. if flashes else .55)
			beam.position=(s.a+s.b)*.5
			beam.rotation.y=atan2(s.b.x-s.a.x,s.b.z-s.a.z)
			beam.scale.z=maxf(.01,s.a.distance_to(s.b))
			rotor.rotation.y=beam.rotation.y
		1,2:
			shield.visible=not s.get("steam",false)
			if shield.visible:
				shield.position=s.screen.get_center()
				shield.rotation.y=atan2(s.normal.x,s.normal.z)
			if vapor:
				marker.scale=Vector3.ONE*(8.6 if s.steam else 9.5)
				vapor.visible=s.steam
				steam.set_shader_parameter("phase",t)
				steam.set_shader_parameter("reaction",minf(1.,s.left*.4))
				steam.set_shader_parameter("subdued",0. if flashes else 1.)
		3:
			for j in ripples.size():
				ripples[j].position.y=fposmod(t*3.6+j*2.14,8.56)+.2
		4:
			for j in lamps.size():
				var signal_level=.13+.33*absf(sin(t*7.+j*1.26))*motion
				lamps[j].scale.y=signal_level+(.53 if s.playing or j<s.tape.size() else 0.)
				lamps[j].position.y=lamps[j].scale.y*.5
			rotor.rotation.y=t*(-1. if s.playing else 1.)
		5:rotor.rotation.y=t*(1. if index%2 else -1.)
