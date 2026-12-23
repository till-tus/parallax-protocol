extends Node3D
# Carry the moving surfaces of a defeated entity into its last pose.
# These are visual remnants only. No nodes, colliders or targets from the
# defeated entity survive. The draw pool is shared across the entire room.
enum Phase { GLASS, MAGNET, FLAME, FROST, ORBIT, CHORD, HORIZON }
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var active=[]
var idle=[]
var limit=90
var motion=1.
var quality=2

class Piece:
	var mesh:MeshInstance3D
	var offset:Vector3
	var initial:Basis
	var axis:Vector3
	var push:Vector3
	var out:Vector3
	var anchor:Vector3
	var lever:Vector3
	var size:float
	var scale_left:float
	var t:=0.
	var life:float
	var energy:float
	var spin:float
	var family:int
	var index:int
	var radius:float

static func family_of(e):
	if e.get("ice",false):return Phase.FROST
	match e.get("kind",""):
		"guard","flux","dipole","gauss":return Phase.MAGNET
		"bull","lob","wisp","sol":return Phase.FLAME
		"rime":return Phase.FROST
		"well","gyro","atlas":return Phase.ORBIT
		"drum","echo","chime","choir":return Phase.CHORD
		"snipe","vessel","eclipse","umbra":return Phase.HORIZON
		_:return Phase.GLASS

func setup(q:int):
	quality=q
	limit=[27,57,90][q]

# Exclude small details, eyes and HUD geometry. The surface point is
# measured in the animated pose, including any inherited squash or bank.
func surfaces(n:Node3D,candidates:Array,origin:Vector3,r:float):
	if not n.visible:return
	if n is MeshInstance3D and n.mesh:
		pick(candidates,n.mesh,n.material_override,n.global_transform,origin,r)
	elif n is MultiMeshInstance3D:
		var inst=n.multimesh
		var size=inst.instance_count if inst.visible_instance_count==-1 else inst.visible_instance_count
		var tr=n.global_transform
		for i in size:
			pick(candidates,inst.mesh,n.material_override,tr*inst.get_instance_transform(i),origin,r)
	for child in n.get_children():
		if child is Node3D:surfaces(child,candidates,origin,r)

func pick(list:Array,geometry:Mesh,finish:Material,tr:Transform3D,origin:Vector3,r:float):
	var bounds=geometry.get_aabb()
	var p=bounds.get_center()
	var arm=tr*p-origin
	if arm.length_squared()<.032*r*r:return
	var edge=(tr*bounds).size
	var radius=edge.length()*.5
	if radius<r*.106 or radius>r*1.98:return
	# Prefer the outline and solid pieces to the long, fine trim lines.
	var broad=sqrt(maxf(.0001,edge.x*edge.y+edge.x*edge.z+edge.y*edge.z))
	var weight=minf(1.48*r,broad)*clampf(arm.length(),.27*r,r*1.41)
	list.append([weight,geometry,finish,p,arm,tr.basis,radius])

func scatter(actor,e:Dictionary,camera:Camera3D) -> int:
	if motion<=.025 or not actor.pivot.visible or active.size()>=limit:return 0
	if camera.global_position.distance_squared_to(e.p)<e.size*e.size*2.7:return 0
	var pieces=[]
	var family=family_of(e)
	var large=actor.bot.boss
	var r=e.size
	surfaces(actor.body,pieces,e.p,r)
	# The eyes are also a danger signal during attacks. Do not scatter
	# emissive red lenses among the remaining hostile shots.
	for j in range(pieces.size()-1,-1,-1):
		var finish=pieces[j][2]
		if finish==actor.scarlet or finish==actor.ruby or finish in actor.cue.glass:
			pieces.remove_at(j)
	pieces.sort_custom(func(a,b):return a[0]>b[0])
	var n=mini(pieces.size(),mini(limit-active.size(),([11,23,37] if large else [5,11,17])[quality]))
	for i in n:
		var input=pieces[i]
		var piece=Piece.new()
		if not idle.is_empty():
			piece.mesh=idle.pop_back()
		else:
			piece.mesh=MeshInstance3D.new()
			piece.mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(piece.mesh)
		piece.mesh.visible=false
		piece.mesh.mesh=input[1]
		piece.mesh.material_override=input[2]
		piece.offset=input[3]
		piece.lever=input[4]
		piece.initial=input[5]
		piece.size=input[6]
		piece.radius=r
		piece.anchor=e.p
		piece.family=family
		piece.index=i
		var seed_value=i*2.39996323+e.id*.7586
		piece.energy=.56+.44*absf(sin(seed_value*5.73))
		piece.axis=Vector3(cos(seed_value),.731*sin(seed_value*1.99),sin(seed_value)).normalized()
		piece.push=e.impulse*(.24+.32*piece.energy)
		piece.out=(piece.lever.normalized()+.197*piece.axis).normalized()
		piece.spin=(3.47+3.83*sin(seed_value*2.46))*(1. if i%2==0 else -1.)
		piece.life=(.753 if large else .453)*(.615+.412*piece.energy)
		active.append(piece)
	return n

func advance(dt:float,cam:Camera3D,amount:float):
	motion=amount
	if active.is_empty():return
	var view=cam.global_transform
	for i in range(active.size()-1,-1,-1):
		var f:Piece=active[i]
		f.t+=dt/f.life
		if f.t>=1. or motion<=.025:
			f.mesh.visible=false
			f.mesh.mesh=null
			f.mesh.material_override=null
			idle.append(f.mesh)
			active.remove_at(i)
			continue
		var t=f.t
		var q=1.-pow(1.-t,3.)
		var p=f.lever
		var spin=f.spin*t
		var reach=f.energy*f.radius
		var launch=(f.out+f.push)*reach
		match f.family:
			Phase.MAGNET:
				# Two poles gather the needles, then the field snaps shut.
				var field=Y.cross(f.push).normalized()
				if field.is_zero_approx():field=X
				if f.out.dot(field)<0.:field=-field
				p+=launch*1.327*q+Y*reach*t
				p=p.lerp((field*1.8+Y*.23)*f.radius,smoothstep(.22,.74,t))
				p*=1.-smoothstep(.75,1.,t)
				spin*=.72
			Phase.FLAME:
				p+=launch*1.619*q
				p.y+=reach*(1.26*t+t*t*1.87)
				p=p.rotated(Y,1.15*t)
			Phase.FROST:
				p+=(launch*1.87+Y*reach*.52)*q
				p.y-=2.96*t*t*f.radius
				spin*=.42
			Phase.ORBIT:
				p+=(launch*1.12+Y*reach*.723)*q
				p=p.rotated(Y,t*2.7)
				p.y+=reach*t*.81
			Phase.CHORD:
				var beat=t+f.index%3*.273
				p+=launch*(1.931*q+.188*sin(TAU*beat*2.4))
				p.y+=reach*(1.42*t-1.57*t*t)
			Phase.HORIZON:
				p+=launch*(1.34*sin(t*PI))
				p=p.rotated(Vector3(.21,.41,.62).normalized(),4.*t*t)
				p*=1.-smoothstep(.33,.989,t)
			_:
				p+=(launch*2.11+Y*reach*.75)*q
				p.y-=2.16*t*t*f.radius
		var position=f.anchor+f.lever.lerp(p,motion)
		var shrink=clampf((1.-smoothstep(.144,1.,t))*(1.-.544*q),.0,1.)
		position.y=maxf(.018+minf(.233,f.size*.23*shrink),position.y)
		var depth=view.basis.z.dot(view.origin-position)
		# A dash can travel almost through a burst. Cap its angular size
		# and retire each piece before it can cross the near plane.
		var size=minf(shrink,depth*.158/f.size)*smoothstep(.43,1.63,depth)
		f.scale_left=size
		f.mesh.visible=size>.009
		if f.mesh.visible:
			var axes=(Basis(f.axis,spin*motion)*f.initial).scaled(Vector3.ONE*size)
			f.mesh.global_transform=Transform3D(axes,position-axes*f.offset)
