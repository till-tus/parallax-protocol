extends Node3D

# Hand geometry is authored in millimetres, in each grip's local space.
# A parallel-transport frame follows the centreline through the knuckles.
# The continuous surface has a fingertip pad, second joint and glove lip.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const B=preload("res://world/blaster.gd")
const SkinTone=preload("res://world/skin.gdshader")
const Fabric=preload("res://world/weave.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const SKIN=["d59168","884f39","e9ae82","c3c0d8","e9a079","9e583a","8c4838","6b3b2b"]
const SLEEVE=["25877e","cb6732","314892","8260ac","6697c8","97ae45","c44a83","ef8c30"]
const GLOVE=["232d49","3c2c32","1e2844","312c48","24304c","342535","401932","3f262a"]
var model
var right
var left
var index_root
var support_digits=[]
var support_thumb
var compression=0.
var surge=0.
var aperture=0.
var cuff_r
var cuff_l
var size_r:float
var size_l:float
var hero:int
var glove
var palm
var seam
var thread
var piping
var skin
var nail
var rib
var rubber
var guard_mat
var ridge_mat
var sleeve
var metal
var ivory
var light
var accent
var robot:=false
var pistol:=false
var finger_tip:=Vector3.ZERO
var contact:=Vector3.ZERO
var seat:=Vector3.ZERO
var hand_home:=Vector3.ZERO
var slip=0.0
var anchor_r:=Vector3.ZERO
var anchor_l:=Vector3.ZERO
var thumb_tip:=Vector3.ZERO
var finger_centres:Array=[]
static var geometry={}

static func v(x:float,y:float,z:float) -> Vector3:
	return Vector3(x,y,z)*.001

static func f(x:float,y:float,z:float,r:float) -> Vector4:
	return Vector4(x,y,z,r)*.001

static func smooth(a:Vector4,b:Vector4,c:Vector4,d:Vector4,t:float) -> Vector4:
	return b+(c-a)*t*.5+(a*2.-b*5.+c*4.-d)*(.5*t*t)+(-a+3.*b-3.*c+d)*(.5*t*t*t)

# Small appliqués are sampled from the same swept section as the base mesh.
# This keeps the nail edge and seams flush even on a flexed distal joint.
static func surface_row(rows:Array,t:float):
	var a=clampi(floori(t),0,rows.size()-2)
	var w=clampf(t-a,0.,1.)
	var p=rows[a]
	var q=rows[a+1]
	return [p[0].lerp(q[0],w),p[1].lerp(q[1],w),p[2].lerp(q[2],w)]

static func row_angle(row:Array,dir:Vector3):
	return atan2(row[2].normalized().dot(dir),row[1].normalized().dot(dir))

static func on_row(row:Array,angle:float,outset:float)->Vector3:
	var d=row[1]*cos(angle)+row[2]*sin(angle)
	return row[0]+d+d.normalized()*outset

static func applique(parent:Node3D,rows:Array,scale:int,detail:Array):
	var material=detail[0]
	var u0=detail[1]*scale
	var u1=detail[2]*scale
	var dir=detail[3]
	var a=row_angle(surface_row(rows,(u0+u1)*.5),dir)
	var width=detail[4]
	if detail.size()>5:
		var path=[]
		var stitches=detail[6] if detail.size()>6 else 0
		var samples=stitches*8 if stitches>0 else 32
		for i in samples+1:
			var u=float(i)/samples
			var ring=surface_row(rows,lerpf(u0,u1,u))
			var height=.00029 if stitches==0 else -.00049-.00135*cos(u*TAU*stitches)
			path.append(on_row(ring,a+detail[5]*(u-.5),height))
		return K.curve(parent,path,width,material,7).mesh
	var xyz=PackedVector3Array()
	var normal=PackedVector3Array()
	var idx=PackedInt32Array()
	var nail_uv=PackedVector2Array()
	for i in 17:
		var u=i/16.
		var ring=surface_row(rows,lerpf(u0,u1,u))
		var w=pow(maxf(.003,sin(u*PI)),.349)
		for j in 17:
			var side=(j-8)/8.
			var theta=a+side*width*w
			var h=.00032+.00104*w*(1.-side*side)
			nail_uv.append(Vector2(u,(side+1.)*.5))
			var pos=on_row(ring,theta,h)
			xyz.append(pos)
			if i>0 and j>0:
				var k=i*17+j
				idx.append_array(PackedInt32Array([k-18,k-17,k,k-18,k,k-1]))
	for i in 17:
		for j in 17:
			var along=xyz[mini(i+1,16)*17+j]-xyz[maxi(i-1,0)*17+j]
			var around=xyz[i*17+mini(16,j+1)]-xyz[i*17+maxi(j-1,0)]
			normal.append(along.cross(around).normalized())
	return K.inst(parent,K.arrays(xyz,normal,idx,nail_uv),O,material).mesh

static func loft(parent:Node3D,control:Array,up:Vector3,mat,flat:float=1.,sides:int=20,sub:int=4,details:Array=[]):
	# Reuse the same surface when a specialist switches between instruments.
	# Dyes vary by suit and belong on the instance, not in this mesh cache.
	var key=[control,up,flat,sides,sub]
	for d in details:key.append(d.slice(1))
	var saved=geometry.get(key)
	if saved:
		for i in details.size():K.inst(parent,saved[i+1],O,details[i][0])
		return K.inst(parent,saved[0],O,mat)
	var rows=[]
	var positions=PackedVector3Array()
	var radii=PackedFloat32Array()
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	for i in control.size()-1:
		var a=control[maxi(i-1,0)]
		var b=control[i]
		var c=control[i+1]
		var d=control[mini(i+2,control.size()-1)]
		for j in sub+int(i==control.size()-2):
			var q=smooth(a,b,c,d,float(j)/sub)
			positions.append(Vector3(q.x,q.y,q.z))
			radii.append(maxf(.00012,q.w))
	for i in positions.size():
		var p=positions[i]
		var t=(positions[mini(i+1,positions.size()-1)]-positions[maxi(0,i-1)]).normalized()
		var lateral=up.cross(t).normalized()
		if lateral.length_squared()<.13:lateral=X.cross(t).normalized()
		up=t.cross(lateral).normalized()
		if not details.is_empty():rows.append([p,up*radii[i]*flat,lateral*radii[i]])
		for j in sides:
			var a=TAU*float(j)/sides
			var x=cos(a)
			var y=sin(a)
			var off=up*x*flat+lateral*y
			vertices.append(p+off*radii[i])
			uv.append(Vector2(i/float(positions.size()-1),float(j)/sides))
			if i>0:
				var p1=i*sides+j
				var p2=i*sides+(j+1)%sides
				indices.append_array(PackedInt32Array([p1-sides,p2-sides,p2,p1-sides,p2,p1]))
	for i in positions.size():
		for j in sides:
			var along=vertices[mini(i+1,positions.size()-1)*sides+j]-vertices[maxi(i-1,0)*sides+j]
			var around=vertices[i*sides+(j+1)%sides]-vertices[i*sides+(j+sides-1)%sides]
			normals.append(along.cross(around).normalized())
	for end in [0,positions.size()-1]:
		var centre=vertices.size()
		vertices.append(positions[end])
		uv.append(Vector2(0. if end==0 else 1.,.5))
		normals.append((positions[end]-positions[1 if not end else end-1]).normalized())
		for j in sides:
			var a=end*sides+j
			var b=end*sides+(j+1)%sides
			indices.append_array(PackedInt32Array([centre,b,a] if end==0 else [centre,a,b]))
	var result=[K.arrays(vertices,normals,indices,uv)]
	for detail in details:result.append(applique(parent,rows,sub,detail))
	geometry[key]=result
	return K.inst(parent,result[0],O,mat)

func textile(c:Color):
	var mat=ShaderMaterial.new()
	mat.shader=Fabric
	mat.set_shader_parameter("fabric",c)
	return mat

func pigment(polished:bool):
	var mat=ShaderMaterial.new()
	mat.shader=SkinTone
	mat.set_shader_parameter("complexion",Color(SKIN[hero]))
	mat.set_shader_parameter("fingernail",polished)
	return mat

func hold(weapon):
	model=weapon
	pistol=not B.HOLDS.has(model.id)
	hand_home=B.hold(model.id)
	compression=0.
	surge=0.

func make(weapon,id:int):
	hero=id
	hold(weapon)
	robot=hero==3
	glove=textile(Color(GLOVE[hero]))
	palm=textile(Color(GLOVE[hero]).lightened(.061))
	seam=K.mat(Color(GLOVE[hero]).lightened(.126),.68,.016)
	thread=K.mat(Color(SLEEVE[hero]).lerp(Color("f6dcb1"),.47),.613,.061)
	piping=K.mat(Color(SLEEVE[hero]).darkened(.06),.531,.162)
	rubber=K.mat(Color(GLOVE[hero]).darkened(.39),.72)
	sleeve=K.mat(SLEEVE[hero],.371,.251)
	guard_mat=ShaderMaterial.new()
	guard_mat.shader=preload("res://world/knuckle.gdshader")
	guard_mat.set_shader_parameter("dye",Color(GLOVE[hero]).lightened(.068))
	guard_mat.set_shader_parameter("trim",Color(SLEEVE[hero]).lerp(Color("f0ebdc"),.14))
	ridge_mat=guard_mat.duplicate()
	ridge_mat.set_shader_parameter("ridge",true)
	metal=B.finish("e6ad60",.213,.789)
	ivory=B.finish("f2e7d2",.303,.193)
	light=K.light(C.HEROES[hero].light,1.14).duplicate()
	accent=B.finish(SLEEVE[hero],.227,.483)
	skin=pigment(false) if not robot else B.finish("d4c9e8",.228,.479)
	nail=pigment(true) if not robot else B.finish("635878",.224,.412)
	if hero==7:
		skin=textile(Color("592e26"))
		nail=B.finish("281923",.337,.188)
	rib=K.mat(Color(SKIN[hero]).darkened(.238),.583,.0) if not robot else rubber
	right=K.node(self,B.GRIP_ORIGIN)
	right.rotation.x=B.GRIP_RAKE
	primary()
	left=K.node(self)
	secondary()
	anchor_r=right.transform*v(53,-53,113)
	anchor_l=v(-88,-78,62)
	cuff_r=forearm(false)
	cuff_l=forearm(true)
	size_r=.449
	size_l=.617
	for part in [right,left,cuff_r,cuff_l]:K.batch(part,3,false,B.Finish)

func primary():
	# Palm wraps the backstrap, keeping its hollow clear of the grip. The
	# metacarpals follow the right side, with the thenar pad on the left.
	loft(right,[f(72,-36,131,31),f(54,-34,113,62),f(23,-17,103,64),f(-7,1,92,47),f(-30,15,85,29),f(-44,28,76,15)],Y,glove,1.14,32,5)
	loft(right,[f(37,-34,99,36),f(59,-27,69,46),f(72,-7,31,48),f(74,0,1,39),f(67,3,-32,37),f(61,1,-48,19)],Y,glove,1.72,30,5,[
		[rubber,.52,3.911,X+Y*.64,.00163,.27],
		[thread,.64,3.864,X+Y*.73,.00091,.27,14],
		[piping,.417,3.796,X-Y*.213,.00194,-.086],
		[thread,.489,3.694,X-Y*.294,.00087,-.085,16],
		[rubber,.97,4.117,X-Y*.792,.00177,-.172],
		[thread,1.09,4.003,X-Y*.94,.00082,-.172,14]
	])
	loft(right,[f(47,-81,81,12),f(27,-64,81,33),f(0,-41,86,32),f(-17,-18,86,30),f(-27,4,91,21)],X,palm,1.41,26,4)
	# Each clenched finger steps back at the second joint, then curls
	# around the leading edge and flattens on the grip's left side.
	for i in 3:
		var y=[17.,-21.1,-56.9][i]
		var r=[21.2,20.55,18.55][i]
		var inset=[0.,.65,2.4][i]
		var tip_z=[9.,4.,-7.][i]
		var bend=[-3.4,-1.5,1.2][i]
		var knuckle=lerpf(-43.,tip_z,.308)
		var pad=lerpf(-43.,tip_z,.606)
		var finger=K.node(right,v(0,y,0))
		finger.rotation.x=.02+.016*i
		loft(finger,[f(72,0,6,r*.81),f(73,0,-31,r*1.14),f(60,0,-56,r*1.096),f(30,0,-68,r*1.058),f(5,0,-70,r),f(-5,0,-69,r*.95)],Y,glove,.95,24,4,[
			[guard_mat,.603,2.799,X-Z*.7,.457]
		])
		loft(finger,[f(8,0,-70,r*.844),f(-9,0,-70,r*.94),f(-32,-.4,-68+inset,r),f(-49,-.18,-58+inset,r*.938),f(-60.5,0,-43,r*.847),f(-63.2,bend*.35,knuckle,r*.942),f(-62.6,bend*.76,pad,r*.894),f(-61,bend,tip_z-7,r*.674),f(-60,bend,tip_z-2,r*.361),f(-60,bend+.3,tip_z,.29)],Y,skin,.99,26,5,[[nail,5.19,7.34,-X,.555]])
		loft(finger,[f(12,0,-69,r*.913),f(6,0,-70,r*1.067),f(-2,0,-70,r*1.086),f(-4,0,-70,r*.972)],Y,rubber,.952,20,2)
		# Subtle crescents mark the bend without segmenting the surface.
		if not robot:
			var path=[]
			for j in 7:
				var a=(j-3)*.204
				path.append(v(-60.88-r*.854*cos(a),r*.761*sin(a),-42.1+2.11*sin(a)))
			K.curve(finger,path,.00046,rib,6)
		else:
			K.rod(finger,v(-61,0,-37),v(-61,0,-42),r*.001*1.047,rubber,16)
			K.ball(finger,v(-61-r,0,-30),.012,metal,14)
			K.ball(finger,v(-64-r,0,-30),.009,light,12)
		finger_centres.append(finger.transform*v(-62,bend,pad))
	trigger_hand()
	thumb()
	if robot:
		for i in 3:
			var part=K.box(right,v(85,31-i*36,13),v(19,31,67),ivory,.009,3)
			part.rotation.x=-.06
	else:
		var welt=[v(85,-51,47),v(97,-27,33),v(95,4,21),v(91,34,11)]
		K.curve(right,welt,.0024,seam,9)

func trigger_hand():
	index_root=K.node(right)
	index_root.set_meta("dynamic",true)
	loft(index_root,[f(69,28,13,28),f(69,48,-12,28),f(63,57,-38,24),f(60,61,-63,22),f(55,64,-78,21),f(50,66,-84,18)],X,palm,1.,24)
	loft(index_root,[f(57,64,-77,18),f(49,67,-86,20.8),f(33,69,-92,19),f(10,70,-91,18.3),f(0,69,-89,18),f(-14,68,-81,16),f(-23,67,-75,11),f(-27,67,-71,.33)],Y,skin,.98,24,5,[[nail,2.88,5.36,-Z,.523]])
	loft(index_root,[f(59,63,-70,21.1),f(57,64,-76,22.26),f(55,64,-79,21.33),f(54,65,-80,19)],X,rubber,1.,20,3)
	finger_tip=v(2,69,-89)

func thumb():
	# Broad thumb web, raised metacarpal ridge, taper, folded cuff and
	# exposed distal phalanx. The nail faces the left side of the camera.
	loft(right,[f(36,-46,107,30),f(17,-29,113,48),f(-5,-14,116,47),f(-31,0,106,43),f(-50,16,85,37),f(-61,30,62,31.5),f(-65,40,42,28.5),f(-65,45,33,25)],X,palm,.91,36,5,[
		[ridge_mat,2.087,5.641,-X+Y*.69+Z*.38,.184],
		[rubber,1.175,6.85,-X+Y*.12+Z*.41,.00185,-.37],
		[thread,1.266,6.829,-X+Y*.13+Z*.429,.00092,-.37,16],
		[seam,1.12,6.79,-X+Y*.174+Z*.322,.00112,-.36],
		[piping,1.07,6.65,-X-Y*.56+Z*.555,.00155,-.076],
		[thread,1.12,6.53,-X-Y*.45+Z*.533,.00086,-.083,15]
	])
	loft(right,[f(-64,38,47,24),f(-66,45,34,25),f(-67,49,22,25.5),f(-67,50,11,23.5),f(-67,51,-4,22.4),f(-66,53,-20,22.1),f(-64,53,-31,17.8),f(-63,53,-38,11.9),f(-62,52,-42,.33)],X,skin,.934,26,5,[[nail,3.88,6.87,-X+Y*.19,.573]])
	loft(right,[f(-63,35.6,51,28.8),f(-65,39,44,31.2),f(-66,43,36,30.75),f(-66,45.4,32,28.25),f(-66,46,30,24.5)],X,rubber,.948,32,4)
	loft(right,[f(-65,39.7,43,30.2),f(-65.6,41.45,39.9,31.8),f(-65.7,42.7,37.41,31.71),f(-66,43.2,36.2,30.)],X,metal if robot else piping,.958,32,3)
	thumb_tip=v(-66,53,-18)
	if robot:
		K.rod(right,v(-67,50,14),v(-67,50,6),.0242,metal,24)
		K.ring(right,v(-67,50,10),.0248,.0018,light,true,24)
	else:
		for j in 2:
			var path=[]
			for i in 9:
				var a=(i-4)*.173
				path.append(v(-67-22.1*cos(a),50+23.4*sin(a),8.9+j*2.+3.6*sin(a)))
			K.curve(right,path,.00052,rib,6)

func secondary():
	# The saddle is authored 124 mm wide. Individual fore-ends set the
	# contact width. The hand closes farther when it takes the magazine.
	loft(left,[f(-95,-74,75,38),f(-78,-62,56,57),f(-55,-45,28,58),f(-47,-39,-9,54),f(-44,-36,-49,44),f(-41,-29,-71,24)],Y,glove,.776,32,5)
	loft(left,[f(-61,-47,44,28),f(-37,-31,30,46),f(-22,-30,4,43),f(-18,-31,-35,39),f(-32,-26,-62,24)],Y,palm,.74,26)
	for i in 4:
		var z=(i-1.5)*39.
		var r=[18.7,19.7,19.1,16.9][i]
		var y=-19.2+i*.33
		var length=[1.,1.06,1.0,.834][i]
		var finger=K.node(left,v(0,0,z))
		finger.set_meta("dynamic",true)
		support_digits.append([finger,finger.position,i])
		loft(finger,[f(-56,-39,0,r),f(-34,-26,0,r*1.3),f(-9,y-.34,0,r*1.047),f(16,y,0,r*1.032),f(39,y+1,0,r*1.026),f(58,y+6,0,r),f(67,y+11,0,r*.84)],Z,glove,.99,20,5)
		loft(finger,[f(51,y+3,0,r*1.013),f(57,y+5,0,r*1.107),f(62,y+8,0,r*1.061)],Z,rubber,1.,18,2)
		loft(finger,[f(57,y+6,0,r*.91),f(71,-3,0,r*.943),f(78,13,0,r*.952),f(79,24*length,0,r*.917),f(78,34*length,0,r*.807),f(77,42*length,0,r*.523),f(76,45*length,0,.4)],Z,skin,.94,24,4,[[nail,2.1,4.69,X,.588]])
		if robot:
			K.rod(finger,v(78,7,0),v(78,11,0),r*.001,rubber,18)
			K.ball(finger,v(95,0,0),.014,light,12)
	support_thumb=K.node(left)
	support_thumb.set_meta("dynamic",true)
	# Opposing thumb braces against the longitudinal rubber side channel.
	loft(support_thumb,[f(-89,-65,56,32),f(-89,-36,38,38),f(-88,-12,22,32),f(-85,8,2,27),f(-82,18,-15,22)],X,palm,.951,30,5,[
		[rubber,.29,3.23,-X-Z*.06,.0015,.197],
		[thread,.44,3.17,-X+Z*.063,.00092,.221,12],
		[piping,.282,3.02,-X-Z*.61,.00131,.22]
	])
	loft(support_thumb,[f(-86,2,9,28),f(-85,7,3,28.7),f(-84,10,-4,27.5),f(-82,11,-6,26)],X,rubber,.973,26,3)
	loft(support_thumb,[f(-85,10,-4,25),f(-84,19,-18,24.3),f(-83,25,-31,22),f(-82,28,-47,21.3),f(-81,29,-60,18.3),f(-81,29,-68,12),f(-81,29,-72,.6)],X,skin,.937,28,5,[[nail,2.08,4.51,-X+Y*.04,.623]])
	if robot:
		K.rod(support_thumb,v(-84,22,-23),v(-84,24,-29),.023,metal,22)
		K.ball(support_thumb,v(-105,27,-26),.012,light,12)
	# A sewn heat-shield panel runs along the metacarpals.
	var guard=K.node(left,v(-91,-46,-22))
	guard.rotation=Vector3(.32,-.22,.21)
	K.box(guard,O,v(15,43,78),rubber,.007,3)
	for j in 3:
		K.box(guard,v(-8,0,(j-1)*23),v(7,29,17),sleeve if not robot else metal,.003,2)
	K.box(guard,v(-12,0,-23),v(1.5,15,3),light,.0007,1)

# A recessed mission pin on each hard gauntlet uses the same silhouette
# as the operator's power. The engraving lies inside a 36 mm brass bezel.
func insignia(strip:Node3D):
	var badge=K.node(strip,v(0,-71,12))
	K.barrel(badge,O,.0199,.0068,rubber,.0023,28)
	K.barrel(badge,v(0,0,3.34),.0183,.0045,metal,.0016,28)
	K.barrel(badge,v(0,0,5.18),.0154,.0022,glove,.00087,28)
	var mark=K.node(badge,v(0,0,6.34))
	var head=light
	match hero:
		0:
			K.ring(mark,O,.0107,.00135,head,true,22)
			K.rod(mark,O,v(0,-8,0),.0014,head,8)
			K.rod(mark,O,v(6,3,0),.0014,head,8)
			K.ball(mark,O,.0043,metal,12)
		1,5:
			if hero==5:K.ring(mark,O,.009,.00144,head,true,20)
			for i in 3:
				var p=Y.rotated(Z,i*TAU/3.)*(-.0069 if hero==1 else -.009)
				if hero==1:K.ring(mark,p,.00459,.00126,head,true,13)
				else:K.ball(mark,p,.0069,head,10)
			K.ball(mark,O,.0048,metal,12)
		2:
			var contour=[v(0,-11,0),v(9,-7,0),v(7,4,0),v(0,11,0),v(-7,4,0),v(-9,-7,0),v(0,-11,0)]
			for i in 6:K.rod(mark,contour[i],contour[i+1],.00151,head,8)
			K.box(mark,O,v(6,6,2),metal,.001,2).rotation.z=PI*.25
		3:
			K.ring(mark,O,.0104,.00116,head,true,19)
			K.ball(mark,O,.0126,head,15)
			for i in 3:K.ball(mark,Y.rotated(Z,i*TAU/3.)*.01,.0059,metal,11)
		4:
			for i in 6:
				var ray=Y.rotated(Z,i*PI/3.)
				K.rod(mark,O,ray*.0118,.00153,head,8)
				K.ball(mark,ray*.0084,.00563,head,9)
		6:
			for i in 5:K.box(mark,v((i-2)*4.37,0,0),v(2.16,[7,15,22,15,7][i],2),head,.00085,2)
		7:
			for side in [-1,1]:K.ring(mark,v(side*4.8,0,0),.0071,.00147,head,true,18)

func forearm(secondary:bool):
	var arm=K.node(self)
	var suit=K.node(arm)
	# Rounded wrist-to-glove transition, a raised pressure seal and separate
	# hard gauntlet. Sleeve taper follows the natural flare of a forearm.
	var radius=1.02 if not secondary else .978
	suit.scale=Vector3(radius,1.,radius)
	K.inst(suit,K.lathe([Vector2(.001,-.059),Vector2(.046,-.054),Vector2(.061,-.036),Vector2(.064,-.018),Vector2(.063,.006),Vector2(.071,.058),Vector2(.074,.142),Vector2(.086,.173),Vector2(.089,.223),Vector2(.114,.562)],38),O,glove)
	for j in 3:
		var y=.007+.012*j
		K.ring(suit,Y*y,.064+j*.0017,.0025,palm,false,36)
	var seal=K.node(suit,Y*.056)
	K.cyl(seal,O,.076,.026,rubber,.006,36)
	K.ring(seal,-Y*.012,.074,.0037,metal,false,40)
	K.ring(seal,Y*.014,.075,.0029,metal,false,40)
	K.cyl(seal,Y*.039,.078,.055,sleeve,.011,38,.082)
	K.cyl(seal,Y*.059,.0823,.0036,light,0,38)
	# Locking tabs break the silhouette of the rotating seal without
	# introducing an independent part that could drift from the wrist.
	for j in 6:
		var latch=K.node(seal,Y*.037)
		latch.rotation.y=TAU*(j+.21)/6.
		K.box(latch,v(0,0,79.7),v(24,22,4),rubber,.00163,2)
		K.box(latch,v(0,0,82.3),v(20,18,3.6),metal,.00163,2)
		K.box(latch,v(0,0,84.53),v(10,3.4,1.25),piping,.0006,1)
	for j in 2:
		K.ring(seal,Y*(.023+j*.028),.0785+.0024*j,.00169,metal if j==0 else rubber,false,38)
	K.cyl(suit,Y*.139,.083,.045,rubber,.005,38,.086)
	K.ring(suit,Y*.133,.084,.0053,metal,false,38)
	K.ring(suit,Y*.151,.086,.0027,titanium(),false,38)
	K.inst(suit,K.lathe([Vector2(.073,.153),Vector2(.084,.153),Vector2(.09,.158),Vector2(.094,.166),Vector2(.098,.211),Vector2(.107,.275),Vector2(.116,.382),Vector2(.116,.553),Vector2(.118,.58)],40),O,ivory)
	var band=K.node(suit)
	for j in 4:
		var plate=K.node(band)
		plate.rotation.y=j*PI*.5+.262
		var strip=K.node(plate,v(0,280,103))
		strip.rotation.x=.112
		K.box(strip,O,v(61,205,15),accent,.007,3)
		K.box(strip,v(0,-32,7),v(46,125,8),sleeve,.003,2)
		insignia(strip)
		var count=1+hero%4
		K.box(strip,v(0,-24,11.38),v(28,39,2.5),rubber,.001,2)
		for i in 4:
			K.box(strip,v(0,-37+8.41*i,12.915),v(19,3.83,1.17),light if i<count else seam,.00054,2)
		for s in [-1,1]:
			K.barrel(strip,v(17*s,18,12),.0033,.00163,metal,.00056,12)
		for s in [-1,1]:
			K.box(strip,v(25*s,6,8),v(2.4,134,3),metal,.001,2)
	if robot:
		K.cyl(suit,Y*.018,.07,.058,titanium(),.012,30)
		for i in 3:K.ring(suit,Y*(.006+i*.011),.071,.003,light if i==0 else rubber,false,34)
	if hero==7:
		for i in 3:K.cyl(suit,Y*(.185+i*.028),.098+i*.003,.012,accent,.002,34)
	return arm

func titanium():
	return B.finish("939bb5",.24,.61)

func set_arm(root:Node3D,start:Vector3,aim:Vector3,side:float):
	root.position=start
	var axis=(aim-start).normalized()
	var normal=axis.cross(Y).normalized()
	if normal.length_squared()<.2:normal=axis.cross(X).normalized()
	root.basis=Basis(axis.cross(normal),axis,normal).rotated(axis,side*.397)
	root.scale.y=clampf(aim.distance_to(start)/.565,.88,1.76)

# The fingers release in sequence, pivoting from their own knuckles.
# The opposing thumb opens in the other direction. Both close before
# the cell moves and stay planted on the magazine until it seats.
func release_grip(sweep:float,motion:float):
	aperture=sweep
	for row in support_digits:
		var j=row[2]
		var open=smoothstep(.062*j,1.,sweep)
		var rot=Basis.from_euler(Vector3((j-1.42)*.062*open,-.053*(1.71-j)*open,-(.29+.056*j)*open))
		var knuckle=v(-47,-38,0)
		row[0].transform=Transform3D(rot,row[1]+knuckle-rot*knuckle)
	var turn=Basis.from_euler(Vector3(-.12*sweep,.072*sweep,.286*sweep+.022*compression*motion))
	var root=v(-89,-64,51)
	support_thumb.transform=Transform3D(turn,root-turn*root)

func pose(dt:float,rack:float,mag_drop:float,fire:float,reload:float,world:Node3D,motion:float=1.,power:float=0.,flashes:bool=true):
	compression=lerpf(compression,clampf(fire*.93+.17*rack,0.,1.),1.-exp(-dt*(52. if fire>compression else 18.)))
	surge=lerpf(surge,power,1.-exp(-dt*12.))
	light.emission_energy_multiplier=1.054+(.537 if flashes else .152)*surge
	if skin is ShaderMaterial and hero!=7:skin.set_shader_parameter("pressure",compression*motion)
	var held=model.hold_anchor
	if held:
		contact=world.to_local(held.global_position)
	else:
		contact=v(-128,-465,82)
	left.visible=not pistol or reload>0 and reload<.998
	index_root.position=Z*(.0072*fire)
	var outlet=model.mag
	var strap=outlet.to_global(v(0,-111,0))
	seat=world.to_local(strap)
	# Contact comes before the lock opens. Follow the base plate throughout
	# the extraction, even on a shortened perfect reload or fast magazine.
	slip=smoothstep(.008,.211,reload)*(1.-smoothstep(.743,.988,reload))
	if mag_drop>.0:slip=1.
	var reach=slip
	var sweep=sin(PI*reach)
	release_grip(sweep,motion)
	var drop_away=sweep*(.127 if not pistol else .036)
	left.position=contact.lerp(seat,reach)+Vector3(-sweep*.057,-drop_away,sweep*.012)
	var support_pitch=held.get_parent().rotation.x if held else 0.
	left.rotation=Vector3(lerpf(support_pitch,outlet.rotation.x,reach),-sweep*.084,outlet.rotation.z*reach-.12*sweep)
	var span=B.HOLDS[model.id].x if held else .059
	left.scale.x=lerpf(span/.062,.995 if not pistol else .857,reach)
	var elbow_r=world.to_local(Vector3(.583,-.563,-.111))
	var elbow_l=world.to_local(Vector3(-.458,-.571,-.203))
	set_arm(cuff_r,anchor_r,elbow_r,1.)
	cuff_l.visible=left.visible
	if left.visible:set_arm(cuff_l,left.transform*anchor_l,elbow_l,-1.)
