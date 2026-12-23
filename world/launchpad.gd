extends Node3D
# All pads share the pilot's cooldown. Only the fired pad sends up a launch wave.
const K=preload("res://world/kit.gd")
const Housings=preload("res://world/housings.gd")
const Y=Vector3.UP
const RING_HEIGHT=.14
var rim
var wave
var glow
var lift_icon
var age=99.
var charge=1.
var tint
var available=true

func setup(deck,base):
	position=base
	var n=K.node(deck.plinth,base)
	tint=K.color(deck.ink)
	glow=K.light(tint,1.15).duplicate()
	K.footprint(n,3.24,3.24,1.62,.541)
	K.cyl(n,Y*.036,1.62,.07,deck.graphite,.012,64)
	Housings.pad(deck,n)
	K.cyl(n,Y*.074,1.413,.042,deck.steel,.014,64)
	K.cyl(n,Y*.094,1.246,.034,deck.vent,.012,64)
	var surface=K.mat(deck.trim.albedo_color,.68,.32)
	K.cyl(n,Y*.118,1.062,.062,surface,.022,64)
	K.ring(n,Y*.139,1.069,.023,deck.brass,false,64)
	K.ring(n,Y*.15,.906,.011,deck.rail,false,48)
	rim=K.ring(self,Y*RING_HEIGHT,1.314,.048,glow,false,64)
	wave=K.ring(self,Y*.187,1.31,.039,K.flat(Color(.26,.98,1.,.48)),false,40)
	lift_icon=K.node(self,Y*.22)
	K.box(lift_icon,Y*.45,Vector3(.14,.83,.08),glow,.018,1)
	for s in [-1,1]:
		K.box(lift_icon,Vector3(s*.18,.73,0),Vector3(.6,.14,.08),glow,.018,1).rotation.z=-s*PI/4.
	K.batch(lift_icon,2,true)
	K.unshadowed(self)

func advance(dt,t,remaining,motion,flashes):
	age+=dt
	available=remaining<=.0
	lift_icon.visible=available
	var camera=get_viewport().get_camera_3d()
	if available and camera:
		var view=camera.global_position-global_position
		lift_icon.rotation.y=atan2(view.x,view.z)
	charge=1.-clampf(remaining/1.4,.0,1.)
	var thrust=sin(PI*smoothstep(.0,.434,age))*motion
	rim.position.y=RING_HEIGHT+.18*thrust
	wave.visible=motion>.002 and (available or age<.463)
	if wave.visible:
		var k=fmod(t*1.13,1.) if available else smoothstep(.0,.461,age)
		wave.scale=Vector3.ONE*(.95-.19*k)
		wave.position.y=.187+(.51 if available else 1.77)*k
		wave.scale.y=1.-k*.95
	var lit=1. if available else .14+.55*charge
	glow.albedo_color=Color("4b5e7b").lerp(tint,lit)
	glow.emission_energy_multiplier=1.15*lit+(.65*thrust if flashes else .0)
