extends RefCounted

var pilot:=0
var uid:int
var kind:String
var pos:Vector3
var previous:Vector3
var vel:Vector3
var friendly:bool
var damage:float
var radius:float
var age:=0.0
var ttl:=5.0
var hit_ids:Dictionary = {}
var homing:=false
var returning:=false
var count:=0
var source:=""
var locked=null
var gravity:=0.0
var blast:=0.0
var volley:=0
var rig_used:=false
var ricochet:=0
var power:=0
var payload:="orb"
var auxiliary:=false
var anchor:=false
var copy:=false
var grazed:=false
var countershot:=false
var delay:=0.0
var curve:=0.0
var origin:=Vector3.ZERO
var aim:=Vector3.ZERO
var orbit_phase:=0.0

func _init(id:int, type:String, p:Vector3, v:Vector3, good:bool, dmg:float, rad:float):
	uid=id
	kind=type
	pos=p
	previous=p
	vel=v
	friendly=good
	damage=dmg
	radius=rad
