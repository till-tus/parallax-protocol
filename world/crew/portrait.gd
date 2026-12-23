extends "res://world/crew/puppet.gd"

# Home-screen performances use the very same rest poses and joint limits
# as co-op. Props are separate, so they never appear on a playing pilot.
const K=preload("res://world/kit.gd")
var prop:MeshInstance3D

func dress(id:int):
	fit(id)
	if hero not in [4,5]:return
	prop=MeshInstance3D.new()
	add_child(prop)
	if hero==4:
		var crystal=K.light("affaff",2.4)
		var ice=K.light("539bff",1.48)
		for j in 6:
			var dir=X.rotated(Z,j*TAU/6.)
			K.rod(prop,O,dir*.063,.0029,crystal,8)
			K.ball(prop,dir*.062,.008,ice,9)
			for s in [-1,1]:
				var spike=dir.rotated(Z,.92*s)
				K.rod(prop,dir*.035,dir*.035+spike*.022,.0026,crystal,8)
				K.rod(prop,dir*.02,dir*.02+spike*.013,.0023,ice,8)
		K.ball(prop,O,.021,crystal)
	else:
		var brass=K.chrome("edb450")
		K.box(prop,O,Vector3(.069,.069,.021),brass,.009)
		K.box(prop,-Z*.012,Vector3(.054,.054,.009),K.mat("0b474e"),.006)
		K.box(prop,-Z*.019,Vector3(.033,.033,.011),K.light("4bfdf1",1.8),.003)
		for j in 4:
			var dir=X.rotated(Z,j*PI*.5)
			for n in range(-2,3):
				var pin=dir*.038+dir.cross(Z)*n*.0115
				K.rod(prop,pin+.006*dir,pin-.008*dir,.003,brass,8)

	# Each prop moves as one piece. Bake its rigid parts into a single
	# mesh so the number of active scene nodes stays stable as pilots rotate.
	var groups={}
	for part in prop.get_children():
		var key=[part.material_override,part.mesh.get_class()]
		if not groups.has(key):
			var surface=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(part.material_override)
			groups[key]=surface
		groups[key].append_from(part.mesh,0,part.transform)
		part.free()
	prop.mesh=ArrayMesh.new()
	for surface in groups.values():surface.commit(prop.mesh)

func palm(side:String,toward:Vector3,inside:Vector3) -> Basis:
	var up=-toward.normalized()
	var out=inside.slide(up).normalized()*(1. if side=="L" else -1.)
	return Basis(out,up,out.cross(up))

func portrait(t:float,look:=Vector2.ZERO):
	var b=sin(t*1.83)
	var weight=.59+.29*sin(t*.71)
	var tilt=.042*sin(t*.91)
	if hero in [1,4,7]:weight=-weight
	stance(t,look,b,weight,tilt)
	match hero:
		0:
			hand_on_hip("L",b)
			at_temple(t,false)
		1,2:
			folded("L",hero==1,b)
			folded("R",hero!=1,b)
		3:
			hand_on_hip("L",b)
			wave(t,b)
		4:
			hand_on_hip("R",b)
			frost(t,b)
		5:
			folded("L",false,b)
			invention(t,b)
		6:
			hand_on_hip("L",b)
			at_temple(t,true)
		7:
			hand_on_hip("R",b)
			approval(t,b)

func at_temple(t:float,headset:bool):
	var nod=smoothstep(.22,.96,sin(t*1.1))
	var head=pose_of("Head")
	var target=Vector3(.154,.09,-.035) if headset else Vector3(.093,.116,-.116)
	target.y-=.012*(1.-nod)
	var dir=Vector3(-.69,.67,.29) if not headset else Vector3(-.41,.84,.47)
	var hand=head.basis*palm("R",dir,Vector3(-.45,0,1.))
	var goal=head*target-hand*Vector3(-.014,-.161,-.036)
	arm("R",goal,Vector3(.71,-1.,-.39),hand)
	fingers("R",.77,.106,.019,.26)

func folded(side:String,upper:bool,b:float):
	var s=1. if side=="R" else -1.
	var chest=pose_of("Chest")
	var y=.073 if upper else -.12
	var z=-.244 if upper else -.196
	if hero==1:z-=.024
	var goal=chest*Vector3(-s*(.121 if upper else .09),y+.004*b,z)
	var hand=chest.basis*palm(side,Vector3(-s,.27 if upper else .46,.56),Z+Y*.23)
	arm(side,goal,Vector3(s*.86,-1.,-.57 if upper else -.31),hand)
	fingers(side,.37 if upper else .63,.19,.037,.39)

func wave(t:float,b:float):
	var wave_time=sin(t*4.85)*(.11+.26*smoothstep(-.5,.39,cos(t*.81)))
	var angle=wave_time-.17
	var hand=Basis(Z,angle)*palm("R",Y,Vector3(-.44,0,-1.))
	arm("R",Vector3(.414-.049*wave_time,1.421+.021*b,-.203),Vector3(.42,-1,.3),hand)
	fingers("R",.098+.061*sin(t*4.85-.73),.026,.156,-.43)

func frost(t:float,b:float):
	var hand=palm("L",Vector3(-.86,.19,-.55),Y)
	var goal=Vector3(-.314,1.439+.024*b,-.194)
	arm("L",goal,Vector3(-.76,-1,.03),hand)
	fingers("L",.32,.19,.06,-.12)
	prop.position=goal+hand*Vector3(.134+.018*sin(t*2.35),-.079,0)
	prop.rotation=Vector3(.18*cos(t*1.3),-.24+.42*sin(t*.64),t*.48)

func invention(t:float,b:float):
	var goal=Vector3(.307,1.405+.014*b,-.192)
	var hand=palm("R",Vector3(-.39,.87,-.37),Vector3(-.84,-.19,.47))
	arm("R",goal,Vector3(.34,-1.,-.25),hand)
	fingers("R",.84,.46,.033,.23)
	prop.position=goal+hand*Vector3(-.029,-.111,-.051)
	prop.rotation=Vector3(-.21,.04+.3*sin(t*.93),.16+.14*b)

func approval(t:float,b:float):
	var n=smoothstep(.12,.98,sin(t*1.47))
	var goal=Vector3(-.32,1.393+.013*b+.036*n,-.242)
	var hand=Basis(Z,.17-.22*n)*Basis(Y,-.46)*Basis(X,1.58)
	arm("L",goal,Vector3(-.79,-1,.02),hand)
	fingers("L",1.22,1.18,0.,.04)
	turn("ThumbL",Vector3(.86+.11*n,-.14,.11))
	turn("ThumbTipL",X*.308)
