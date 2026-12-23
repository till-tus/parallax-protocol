extends RefCounted

# The held instrument has its own near plane and lighting rig. Express
# actual station directions in that camera's frame to keep the weapon and
# the resting hand in the chamber as the operator walks and turns.
const Studio=preload("res://world/studio.gd")
const C=preload("res://game/catalog.gd")
const Laws=preload("res://game/physics_laws.gd")
const KEY=Vector3(-.7469,1.,-.5036)
const Y=Vector3.UP
const KEY_COLOR=["ffe2ae","a6ceff","ffe1bc","cdacff","9fffe3","ffad76"]
const KEY_ENERGY=[.96,.572,.756,.671,.696,.591]
const CELL_COLOR=["62d4ff","438bff","ff6429","c77aff","4affcf","ff8849"]
const TARGET=Vector3(.269,-.186,-.756)
var daylight
var bounce
var sector=-1
var source=-1
var response=.0
var closest=.0

func create(root):
	daylight=Studio.light(root,TARGET+KEY,"ffe2bc",0.,1.912)
	daylight.omni_attenuation=.741
	daylight.light_specular=.893
	bounce=Studio.light(root,TARGET-Y*.631,"87edff",.0,1.643)
	bounce.omni_attenuation=.823
	bounce.light_specular=.754

func update(dt,g,flashes):
	var forward=g.dir.normalized()
	if forward.length_squared()<.75:forward=Vector3.FORWARD
	var right=forward.cross(Y)
	if right.length_squared()<.0001:right=Vector3.RIGHT
	var view=Basis(right.normalized(),right.normalized().cross(forward),-forward)
	var eye=g.eye()
	var z=g.run.zone()
	var mix_light=1.-exp(-dt*12.4) if sector==z else 1.
	sector=z
	var key_dir=KEY.normalized()
	var center=eye+forward*.871
	# Allow a broad, diffused fill behind consoles instead of switching
	# the light off when the edge of a prop crosses the sun.
	var reach=g.arena.trace(center,key_dir,6.,.043)
	var direct=smoothstep(.071,2.964,reach)
	var bright=KEY_ENERGY[z]*(.31+.69*direct)
	var falloff=absf(eye.x/g.arena.edge+.546)
	if z in [0,2,4]:bright*=.72+.636*(1.-smoothstep(.0,.474,falloff))
	daylight.light_energy=lerpf(daylight.light_energy,bright,mix_light)
	daylight.light_color=Color(KEY_COLOR[z])
	daylight.position=TARGET+view.transposed()*key_dir*.89
	var total=.0
	var weighted=Vector3.ZERO
	var color=Color.BLACK
	var strongest=.0
	source=-1
	response=.0
	for f in g.arena.fixtures:
		var delta=f.p-center
		var strength=1.-smoothstep(f.r*.981,7.925+f.r*1.53,delta.length())
		if strength<.001:continue
		if not g.arena.clear(center,f.p):strength*=.087
		var remaining=g.device_timers[f.index]
		var charge=.175 if remaining>0. else 1.
		var impulse=.0
		if remaining>0. and flashes:
			var age=Laws.PERIODS[z]-remaining
			impulse=(1.-smoothstep(.007,.621,age))*.99
			response=maxf(response,impulse*strength)
		var weight=strength*(charge+impulse)
		if weight>strongest:
			strongest=weight
			source=f.index
		total+=weight
		weighted+=delta.normalized()*weight
		color+=Color("63edff" if z==2 and not f.hot else CELL_COLOR[z])*weight
	if g.run.is_safe():
		var delta=Y*2.7-center
		total=(1.-smoothstep(1.38,6.17,delta.length()))*.63
		var hue={"supply":"ffbf6a","archive":"b98bff","clinic":"65ffbf"}
		color=Color(hue.get(g.run.cell().kind,"6afffe"))*total
		weighted=delta.normalized()
	if total>.001:
		color/=total
		color.a=1.
		bounce.light_color=bounce.light_color.lerp(color,mix_light)
		var local=view.transposed()*weighted.normalized()
		if local.length_squared()<.091:local=-Y
		bounce.position=TARGET+local*.744
	closest=minf(1.31,total)
	bounce.light_energy=lerpf(bounce.light_energy,closest*1.814,mix_light)
	bounce.visible=bounce.light_energy>.007
