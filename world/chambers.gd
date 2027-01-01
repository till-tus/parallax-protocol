extends RefCounted

# These parts live in unscaled simulation space. Reuse the station's
# finishes, floor shader and static batches, including on the cut deck.
const K=preload("res://world/kit.gd")
const FieldMark=preload("res://world/field_mark.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const AMBER="ffac3a"

static func tile(n,mat,x:float,z:float,w:float,d:float):
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(w,d)
	var part=K.inst(n,mesh,Vector3(x,0,z),mat)
	part.layers|=FieldMark.DECK_LAYER
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func bridge(deck):
	var a=deck.arena
	var n=K.node(deck.plinth)
	n.rotation.y=-a.orientation*PI*.5
	var gap=a.gaps[0]
	var half=(gap.size.z if a.orientation%2==0 else gap.size.x)*.5
	var w=(gap.size.x if a.orientation%2==0 else gap.size.z)
	var width=Vector2(gap.get_center().x,gap.get_center().z).length()-w*.5
	var edge=a.edge+.5
	var mat=deck.floor_material
	mat.set_shader_parameter("variation",.0)
	tile(n,mat,0,0,width*2.,half*2.)
	for i in 2:
		var s=2*i-1
		gap=a.gaps[i]
		w=gap.size.x if a.orientation%2==0 else gap.size.z
		var walk=edge-width-w
		tile(n,mat,0,s*(edge+half)*.5,edge*2.,edge-half)
		if walk>.7:tile(n,mat,s*(edge-walk*.5),0,walk,half*2.)
		var shaft=K.node(n,X*s*(width+w*.5))
		cooling(shaft,deck,w,half*2.)
		# A solid knuckle at each end of the span and a thin brass
		# handrail above the blue updraft. Shots clear the rail.
		railing(shaft,deck,-s*w*.5,0,half*2.,false)
		if walk>.7:railing(shaft,deck,s*w*.5,0,half*2.,false)
		for end in [-1,1]:
			railing(shaft,deck,0,end*half,w,true)
		for offset in [0.,.31]:
			K.box(n,Vector3(s*(width-.64-offset),.014,0),Vector3(.09,.022,half*2.),deck.brass if offset==0. else deck.active,0)
		for j in 3:
			for sign_x in [-1,1]:
				var bracket=K.node(n,Vector3(sign_x*.56,.012,s*(half+1.91-.63*j)))
				bracket.rotation.y=-s*sign_x*.55
				K.box(bracket,O,Vector3(1.37,.018,.19),deck.light,0)
		K.box(n,Vector3(0,.01,s*(half-.37)),Vector3(width*1.35,.016,.28),deck.trim,0)
		for j in 17:
			K.box(n,Vector3((j-8)*.313,.022,s*(half-.37)),Vector3(.114,.012,.26),deck.brass,0).rotation.y=.52
	for j in 15:
		K.box(n,Vector3(0,.008,(j-7)*.774),Vector3(2.*width-2.42,.012,.03),deck.trim,0)

static func railing(parent,deck,x:float,z:float,length:float,across:bool):
	var n=K.node(parent,Vector3(x,0,z))
	if across:n.rotation.y=PI*.5
	K.box(n,Y*-.232,Vector3(.29,.544,length+.14),deck.graphite,.053,2)
	K.box(n,Y*.523,Vector3(.11,.119,length+.05),deck.brass,.036,2)
	K.box(n,Y*.382,Vector3(.069,.048,length),K.light("7eeaff",2.),0)
	var posts=ceili(length/2.6)
	for j in posts+1:
		var p=Z*length*(float(j)/posts-.5)
		K.box(n,p+Y*.234,Vector3(.212,.64,.182),deck.trim,.042,2)
		K.box(n,p+Y*.512,Vector3(.224,.117,.198),deck.light,.024,2)

static func cooling(n,deck,w:float,d:float):
	var blue=K.light("44dfff",1.58)
	K.box(n,-Y*8.46,Vector3(w+.24,.2,d+.24),deck.vent,0)
	for s in [-1,1]:
		K.box(n,Vector3(s*w*.5,-4.24,0),Vector3(.116,8.48,d),deck.graphite,0)
		K.box(n,Vector3(0,-4.24,s*d*.5),Vector3(w,8.48,.116),deck.trim,0)
		for j in 4:
			K.box(n,Vector3(s*(w*.5-.093),-1.42-j*1.96,0),Vector3(.183,.08,d),blue,0)
			K.box(n,Vector3(0,-1.42-j*1.96,s*(d*.5-.093)),Vector3(w,.08,.183),blue,0)
		for j in 5:
			var z=d*(j-2.)*.19
			K.cyl(n,Vector3(s*(w*.5-.24),-4.4,z),.17,8.09,deck.steel,0,10)
		var fan=K.node(n,Vector3(0,-4.9,d*.246*s))
		var radius=minf(d*.208,w*.4)
		K.cyl(fan,O,radius,.52,deck.vent,.04,36)
		K.ring(fan,Y*.32,radius,.078,blue,false,40)
		K.ring(fan,Y*.32,radius*.92,.135,deck.steel,false,40)
		K.cyl(fan,Y*.45,radius*.23,.47,deck.brass,.06,18)
		K.ring(fan,Y*.7,radius*.17,.043,deck.light,false,20)
		for j in 12:
			var fin=K.node(fan,Y*.39)
			fin.rotation.y=j*PI/6.
			K.box(fin,Z*radius*.54,Vector3(.31*radius,.075,.68*radius),deck.steel,.029,1).rotation.z=.38
		for j in 3:
			K.ring(fan,Y*(1.54+j*1.14),radius*(.54+j*.16),.024,K.light("66e5ff86",1.2),false,32)

static func aisles(deck):
	var n=K.node(deck.plinth)
	n.rotation.y=-deck.arena.orientation*PI*.5
	deck.floor_material.set_shader_parameter("variation",.12)
	var edge=deck.arena.edge
	for s in [-1,1]:
		for x in [3.19,7.99,12.,16.36]:
			for z in [-1,1]:
				K.box(n,Vector3(s*x,.011,z*9.7),Vector3(.092,.018,12.67),deck.light if x==3.19 else deck.brass,0)
		for j in 14:
			K.box(n,Vector3((j-6.5)*2.77,.013,s*2.85),Vector3(1.68,.016,.11),deck.brass,0)
		# Crane rails sit above the jump ceiling.
		for x in [5.7,14.1]:
			K.box(n,Vector3(s*x,11.9,0),Vector3(.43,.57,edge*1.97),deck.graphite,.055,2)
			K.box(n,Vector3(s*x,11.6,0),Vector3(.54,.12,edge*1.97),deck.brass,.02,1)
			for j in 5:
				K.box(n,Vector3(s*x,11.52,(j-2)*7.5),Vector3(.19,.084,4.16),deck.light,.019,1)

static func rack(deck,b:AABB,id:int):
	var p=b.get_center()
	var n=K.node(deck.plinth,Vector3(p.x,0,p.z))
	if b.size.x>b.size.z:n.rotation.y=PI*.5
	var w=minf(b.size.x,b.size.z)
	var d=maxf(b.size.x,b.size.z)
	var h=b.size.y
	var level=(h-.28)/3.
	var bay=(d-.46)/3.
	var yellow=K.mat(AMBER,.28,.48)
	var cream=K.mat("e8e4d7",.38,.2)
	var shells=[deck.back,deck.steel,cream,deck.trim]
	K.footprint(n,w,d,.18)
	K.box(n,Y*h*.5,Vector3(.2,h-.1,d-.21),deck.vent,0)
	for i in 4:
		var y=.112+level*i
		K.box(n,Y*y,Vector3(w-.09,.192,d-.05),deck.graphite,.041,1)
		for s in [-1,1]:
			K.box(n,Vector3(s*(w*.5-.075),y,0),Vector3(.09,.122,d-.12),yellow,.024,1)
			K.box(n,Vector3(s*(w*.5-.12),h*.5,(i-1.5)*bay),Vector3(.18,h,.19),deck.steel,.042,2)
	for row in 3:
		for col in 3:
			var at=Vector3(0,.247+level*(row+.5),(col-1)*bay)
			var tint=shells[(id*3+row*2+col*5)%4]
			var box=K.node(n,at)
			K.box(box,O,Vector3(w-.47,level-.32,bay-.27),tint,.105,2)
			for s in [-1,1]:
				var face=K.node(box,X*s*(w-.47)*.5)
				face.rotation.y=s*PI*.5
				for k in [-1,1]:
					K.box(face,X*k*bay*.284,Vector3(.147,level-.28,.106),deck.graphite,.027,1)
				K.box(face,Z*.034,Vector3(bay*.37,level*.34,.078),deck.trim,.034,1)
				K.box(face,Z*.082-Y*.058,Vector3(bay*.19,.053,.034),deck.active,0)
				K.box(face,Z*.076+Y*.067,Vector3(.26,.061,.034),cream,0)
	for s in [-1,1]:
		var end=K.node(n,Z*s*(d*.5-.08))
		if s<0:end.rotation.y=PI
		K.box(end,Y*h*.5,Vector3(w-.19,h-.12,.17),deck.trim,.072,2)
		K.box(end,Y*(h-.55)+Z*.085,Vector3(w-.48,.83,.08),yellow,.038,2)
		K.label(end,Vector3(0,h-.51,.14),"%s   /   %02d"%[deck.C.ZONES[deck.zone].short,id+1],.54,"162445","162445",0)
		for k in [-1,1]:
			K.box(end,Vector3(k*(w*.5-.23),h*.42,.098),Vector3(.115,h*.7,.091),deck.steel,.023,1)
		for j in 7:
			K.box(end,Vector3(0,h*.37+j*.128,.095),Vector3(w*.58,.078,.099),deck.vent,.012,1)
		K.box(end,Vector3(0,.38,.106),Vector3(w*.67,.073,.095),deck.active,0)

static func reactor(deck,b:AABB):
	var r=b.size.x*.5
	var h=b.size.y
	var n=K.node(deck.plinth)
	var glow=K.light(deck.ink,2.64)
	var warm=K.light("ffac51",2.05)
	var shell=K.mat(deck.palette[0],.26,.28)
	K.footprint(n,r*2.,r*2.,.84)
	K.box(n,Y*.69,Vector3(r*2.,1.38,r*2.),deck.trim,.36,4)
	K.box(n,Y*1.41,Vector3(r*1.99,.24,r*1.99),deck.brass,.11,3)
	K.cyl(n,Y*5.96,2.32,9.83,deck.vent,.19,48)
	for j in 17:
		var y=1.89+j*.47
		K.ring(n,Y*y,2.42,.156,glow if j%4 else deck.brass,false,52)
	# Stationary corner pylons put an unmistakable edge on the collision
	# footprint. Counter-rotating centrifuges run entirely inside it.
	for j in 4:
		var side=K.node(n)
		side.rotation.y=j*PI*.5
		var p=Vector3(r-.61,0,r-.61)
		K.box(side,p+Y*h*.5,Vector3(1.17,h,1.17),deck.graphite,.21,3)
		K.box(side,p+Y*5.02,Vector3(1.25,6.42,1.25),shell,.22,3)
		for v in [X,Z]:
			K.box(side,p+Y*5.02+v*.618,Vector3(.138,5.51,.138),deck.trim,.046,2)
			K.box(side,p+Y*5.02+v*.68,Vector3(.077,5.18,.077),glow,.028,2)
		for y in [1.71,8.35,10.03]:
			K.box(side,p+Y*y,Vector3(1.34,.32,1.34),deck.brass,.112,3)
		for s in [-1,1]:
			var q=Vector3(s*(r-1.6),0,r-.26)
			K.cyl(side,q+Y*5.67,.147,8.62,deck.steel,0,14)
			for y in [2.4,4.14,6.78,8.52]:K.cyl(side,q+Y*y,.181,.137,warm,0,14)
		K.box(side,Vector3(0,.81,r+.01),Vector3(4.91,.73,.11),shell,.053,2)
		K.label(side,Vector3(0,.837,r+.073),"REACTOR    /    "+deck.run.cell().code,.457,"213350","213350",0)
		K.box(side,Vector3(0,9.61,r-.39),Vector3(7.64,1.32,.68),deck.trim,.128,2)
		for k in 13:
			K.box(side,Vector3((k-6)*.52,9.61,r-.044),Vector3(.29,.81,.083),deck.steel,.029,1).rotation.z=.28
	for y in [1.68,4.87,8.17,10.5,11.31]:
		K.cyl(n,Y*y,r*.983,.5,deck.graphite,.08,52)
		K.ring(n,Y*(y-.173),r*.98,.047,deck.light,false,60)
		K.ring(n,Y*(y+.123),r*.98,.084,deck.brass,false,60)
	for j in 2:
		var rotor=K.node(deck,Y*(3.25+j*3.25))
		K.ring(rotor,O,3.54,.257,deck.trim,false,54)
		K.ring(rotor,O,3.78,.044,warm,false,60)
		for k in 12:
			var arm=K.node(rotor)
			arm.rotation.y=k*TAU/12
			var fin=K.node(arm,Z*3.44)
			fin.rotation.z=.284 if j==0 else -.284
			K.box(fin,O,Vector3(.66,2.43,.57),shell,.124,3)
			K.box(fin,Z*.286,Vector3(.39,1.72,.085),deck.graphite,.04,2)
			K.box(fin,Z*.331,Vector3(.124,1.41,.039),glow,.014,1)
		K.batch(rotor,2,true)
		deck.rings.append([rotor,.51 if j else -.65])
	for f in deck.arena.fixtures:
		var dir=f.base.normalized()
		var to=dir.cross(Y)
		for s in [-1,1]:
			var start=dir*5.88+to*s*.185+Y*.018
			var end=f.base-dir*2.08+to*s*.185+Y*.018
			K.rod(n,start,end,.071,deck.trim,8)
			K.rod(n,start+Y*.053,end+Y*.053,.032,glow,8)
