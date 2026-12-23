extends Node3D

# The projector is optional. A containment rig is already its own emitter.
# Charge from real captured shots lights the collectors around the aperture.
const K=preload("res://world/kit.gd")
const E=preload("res://world/experiment.gd")
const Swirl=preload("res://world/well.gdshader")
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var projection
var basin
var crown
var collectors=[]
var lamps=[]
var streak
var powered=0
var mounted=false

func setup(f,deck):
	position=f.p
	var radius=1.249
	if deck.zone in [3,5]:
		for fixture in deck.arena.fixtures:
			if fixture.p.distance_squared_to(f.p)<.00001:
				mounted=true
				radius=fixture.r*1.392
				break
	crown=K.node(self)
	if not mounted:projection=E.black_hole(crown,O,3.7,.26,1.81,"a38eff")
	streak=K.light("b78fff",1.451).duplicate()
	var rim=K.mat(Color("90beff83"),.238,.088,1.19)
	var light=K.light("ffda83",1.877)
	for i in 3:
		var arm=K.node(crown)
		arm.rotation=Vector3(.279*(i-1),i*TAU/3.,-.147)
		var r=radius+.296*i
		K.ring(arm,O,r,.019,streak if i==0 else rim,false,52)
		for j in 3:
			var a=j*TAU/3.+i*PI/6.
			var location=Z.rotated(Y,a)*r
			var node=K.node(arm,location)
			node.rotation.y=a
			K.ball(node,O,.112,streak,10)
			var lamp=K.ball(node,O,.199,light,10)
			lamp.set_meta("dynamic",true)
			lamp.visible=false
			lamps.append(lamp)
		collectors.append(arm)
	K.unshadowed(crown)
	K.batch(crown)
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*f.r*2.
	basin=ShaderMaterial.new()
	basin.shader=Swirl
	basin.set_shader_parameter("detonation",(7.8 if f.collapse else 5.3)/f.r)
	var pool=K.inst(self,plane,Y*(.061-f.p.y),basin)
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tick(f,t,motion,flashes):
	var entrance=minf(f.duration-f.time,f.time)
	var progress=clampf(f.time/f.duration,.0,1.)
	var visible_power=smoothstep(.0,.247,entrance)
	var stored=minf(1.,f.charge*7./180.)
	var gain=1. if flashes else .63
	crown.rotation.y=t*1.234
	crown.scale=Vector3.ONE*(.431+.569*visible_power if motion>.0 else 1.)
	crown.visible=visible_power>.047
	streak.emission_energy_multiplier=gain*(1.189+.89*stored)
	if projection:
		projection.material_override.set_shader_parameter("phase",t)
		projection.material_override.set_shader_parameter("flux",gain*(.838+stored*.451))
	for i in lamps.size():lamps[i].visible=i<clampi(f.charge,0,9)
	powered=mini(9,f.charge)
	basin.set_shader_parameter("phase",t)
	basin.set_shader_parameter("charge",stored)
	basin.set_shader_parameter("remaining",progress)
	basin.set_shader_parameter("gain",gain)
	basin.set_shader_parameter("strength",visible_power)
