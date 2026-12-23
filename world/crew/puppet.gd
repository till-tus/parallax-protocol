extends Node3D

# Skeleton space is in metres, with +X to the pilot's right and -Z forward.
# Only this visual skeleton moves. It owns no collision shapes or game state.
const C=preload("res://game/catalog.gd")
const Fabric=preload("res://world/crew/finish.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const HANDS=["Index","Middle","Ring","Pinky"]
var hero:int
var skeleton:Skeleton3D
var mesh:MeshInstance3D
var joints={}
var rest={}

func fit(id:int,model:Node3D=null):
	hero=id
	if not model:
		var packed:PackedScene=load("res://assets/crew/"+C.CREW_IDS[id]+".glb")
		model=packed.instantiate()
	add_child(model)
	skeleton=model.find_child("Skeleton3D",true,false)
	mesh=skeleton.get_child(0)
	for i in skeleton.get_bone_count():
		var key=String(skeleton.get_bone_name(i))
		joints[key]=i
		rest[key]=skeleton.get_bone_rest(i).origin
	for i in mesh.mesh.get_surface_count():
		var base=mesh.mesh.surface_get_material(i) as StandardMaterial3D
		var mat=ShaderMaterial.new()
		mat.shader=Fabric
		mat.set_shader_parameter("rough",base.roughness)
		mat.set_shader_parameter("metal",base.metallic)
		mat.set_shader_parameter("finish",["skin","mouth","eye","shine","hair","fur","cloth",
			"leather","ceramic","metal","light","glass","ink"].find(base.resource_name))
		mesh.set_surface_override_material(i,mat)

func pose_of(key:String) -> Transform3D:
	return skeleton.get_bone_global_pose(joints[key])

func turn(key:String,euler:Vector3):
	skeleton.set_bone_pose_rotation(joints[key],Quaternion.from_euler(euler))

func shift(key:String,delta:Vector3):
	skeleton.set_bone_pose_position(joints[key],rest[key]+delta)

func orient(key:String,basis:Basis):
	var idx=joints[key]
	var parent=skeleton.get_bone_parent(idx)
	var local=skeleton.get_bone_global_pose(parent).basis.transposed()*basis
	skeleton.set_bone_pose_rotation(idx,local.get_rotation_quaternion())

# Intersect the two reach spheres in the bend plane. Solving in skeleton
# space keeps the stock seated while the torso breathes or twists.
func reach(upper:String,lower:String,tip:String,goal:Vector3,pole:Vector3,basis:Basis):
	var origin=pose_of(upper).origin
	var a:Vector3=rest[lower]
	var b:Vector3=rest[tip]
	var axis=origin.direction_to(goal)
	var d=clampf(origin.distance_to(goal),absf(a.length()-b.length())+.001,a.length()+b.length()-.0002)
	var run=(d*d+a.length_squared()-b.length_squared())/(2.*d)
	var bend=pole.slide(axis).normalized()
	if bend.length_squared()<.5:bend=X.slide(axis).normalized()
	var joint=axis*run+bend*sqrt(maxf(0.,a.length_squared()-run*run))
	var top=Basis(Quaternion(a.normalized(),joint.normalized()))
	var mid=Basis(Quaternion((top*b).normalized(),(axis*d-joint).normalized()))*top
	orient(upper,top)
	orient(lower,mid)
	orient(tip,basis)

func arm(side:String,goal:Vector3,pole:Vector3,basis:Basis):
	reach("UpperArm"+side,"Forearm"+side,"Hand"+side,goal,pole,basis)

func leg(side:String,goal:Vector3,basis:Basis,pole:Vector3=Vector3.FORWARD):
	reach("Thigh"+side,"Shin"+side,"Foot"+side,goal,pole,basis)

func fingers(side:String,curl:float,index:float=-1.,spread:float=.0,thumb:float=.5):
	var sign_x=1. if side=="R" else -1.
	for j in 4:
		var key=HANDS[j]
		var grip=index if j==0 and index>=0. else curl*(.91+j*.046)
		turn(key+side,Vector3((1.5-j)*spread,0,-sign_x*grip*1.12))
		turn(key+"Tip"+side,-Z*sign_x*grip*1.42)
	turn("Thumb"+side,Vector3(.32*thumb,.63*sign_x*thumb,-.22*sign_x*thumb))
	turn("ThumbTip"+side,-X*.67*thumb)

func expression(t:float,look:Vector2,vigor:float,blink:float=-1.):
	var beat=fposmod(t+hero*.88,8.7)
	if blink<0.:
		var gap=minf(absf(beat-1.82),absf(beat-6.63))
		blink=1.-smoothstep(.012,.103,gap)
	for side in ["R","L"]:
		var s=1. if side=="R" else -1.
		skeleton.set_bone_pose_scale(joints["Lid"+side],Vector3(1.,1.-.94*blink,1.))
		# Follow the curve of the cornea. Sliding in a flat plane can
		# bury the iris on the inner side of a sideways glance.
		var gx=clampf(look.x,-1.,1.)*.0026
		var gy=clampf(look.y,-1.,1.)*.0012
		shift("Eye"+side,Vector3(gx,gy,.46*s*gx-.48*absf(gx)-.64*absf(gy)))
		shift("Brow"+side,Y*(.0017*sin(1.71*t+s*.8)+.0023*look.y+.002*blink))
		turn("Lock"+side,Vector3(.039*sin(t*2.7+s)+.14*vigor,0.,s*.034*sin(t*2.1)))
	turn("Hair",Vector3(-.06*sin(t*1.87)-.32*vigor,.081*cos(t*1.41),.047*sin(t*1.65)))
	turn("HairTip",Vector3(-.045*sin(t*1.87-.42)-.1*vigor,.05*sin(t*1.41-.72),0.))
	turn("Antenna",Z*(.078*sin(t*2.3)+.09*vigor))
	turn("Tail",Vector3(.12*sin(t*1.9)-.42*vigor,.42*sin(t*1.37),0))
	turn("TailMid",Vector3(.16*sin(t*1.9-.76),.34*sin(t*1.37-.58),0))
	turn("TailTip",Vector3(.24*sin(t*1.9-1.2),.36*sin(t*1.37-1.3),0))

func stance(t:float,look:Vector2,breath:float,weight:float,tilt:float):
	shift("Pelvis",Vector3(.032*weight,-.018+.003*breath,.017))
	turn("Pelvis",Vector3(.027,.113*weight,-.041*weight))
	turn("Spine",Vector3(-.027+.012*breath,-.137*weight,.047*weight))
	turn("Chest",Vector3(.022*breath,tilt,.022*sin(.72*t)))
	turn("Neck",Vector3(.025,-.18*look.x,.018*weight))
	turn("Head",Vector3(.053+.15*look.y+.017*breath,-.26*look.x,.058*weight+.026*sin(1.28*t)))
	for side in ["R","L"]:
		var s=1. if side=="R" else -1.
		turn("Clavicle"+side,Z*s*breath*.017)
		leg(side,Vector3(s*.163,.1,s*.063*weight),Basis(Y,-s*.162),Vector3(s*.31,0,-1))
	expression(t,look,0.)

func hand_on_hip(side:String,breath:float):
	var s=1. if side=="R" else -1.
	var hand=Basis(Y,s*.66)*Basis(X,1.14)
	arm(side,Vector3(s*.203,1.035+.004*breath,-.048),Vector3(s*1.2,.17,.81),hand)
	fingers(side,.22,.11,.056,.12)

func relaxed(side:String,t:float):
	var s=1. if side=="R" else -1.
	arm(side,Vector3(s*(.261+.012*sin(t*1.4)),.835,-.107+.014*sin(t*1.7)),
		Vector3(s*.67,0,1),Basis(X,.33)*Basis(Z,-s*.12))
	fingers(side,.41,.26,.048)

func portrait(t:float,look:=Vector2.ZERO):
	var breath=sin(t*1.88)
	var weight=.64+.26*sin(t*.71)
	stance(t,look,breath,weight,-.08+.039*sin(.91*t))
	hand_on_hip("L",breath)
	relaxed("R",t)
