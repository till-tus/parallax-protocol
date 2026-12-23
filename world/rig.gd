extends RefCounted

# The small armatures respect the same radius and moving parent as the active
# experiment. Their luminous bands are fed by the real cooldown.
const K=preload("res://world/kit.gd")
const Dial=preload("res://world/induction.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var brass
var steel
var ivory
var dark
var black
var strip
var r
var dial
var clouds=[]
var reagents

func mount(host):
	r=host.f.r
	strip=host.band
	brass=K.mat("e7a14c",.256,.71)
	steel=K.mat("b4c6de",.267,.482)
	ivory=K.mat("faecd6",.33,.142)
	dark=K.mat("203355",.331,.561)
	black=K.mat("091325",.272,.326)
	var radius=host.f.size*.317
	dial=ShaderMaterial.new()
	dial.shader=Dial
	dial.set_shader_parameter("tint",K.color(host.ink))
	dial.set_shader_parameter("radius",radius)
	K.cyl(host.base,Y*(host.f.top+.037),radius,.04,dial,.007,50)
	var casework=K.node(host.base)
	for i in 8:
		var arm=K.node(casework)
		arm.rotation.y=TAU*(i+.5)/8.
		var part=K.node(arm,Z*host.f.size*.536+Y*host.f.top*.175)
		K.box(part,O,Vector3(.151,.084,.053),dark,.024,2)
		K.barrel(part,Z*.033,.037,.028,brass,.012,10)
		K.barrel(part,Z*.049,.017,.023,black,.006,6)
		var upper=K.node(arm,Z*r*1.138+Y*host.f.top*.888)
		K.box(upper,O,Vector3(.376,.08,.037),dark,.017,2)
		K.box(upper,Z*.023,Vector3(.236,.027,.02),strip,.008,1)
	K.unshadowed(casework)
	match host.zone:
		0:optical_bench(host)
		1:magnet(host)
		2:jacket(host)
		3:mass(host)
		4:fork(host)
		5:detector(host)

func optical_bench(host):
	var root=K.node(host.base,Y*host.f.top)
	for j in 3:
		var pose=K.node(root)
		pose.rotation.y=j*TAU/3+.21
		var point=K.node(pose,Y*.056+Z*r*.811)
		K.cyl(point,O,r*.096,.119,dark,.026,14)
		K.cyl(point,Y*.055,r*.067,.042,brass,.016,16)
		K.cyl(point,Y*.081,r*.041,.035,strip,.009,14)

func magnet(host):
	for i in 5:
		var truss=K.node(host.axis)
		truss.rotation.y=i*TAU/5.
		var foot=K.node(truss,Vector3(0,-r*.37,r*.92))
		K.cyl(foot,-Y*r*.705,r*.216,r*.34,dark,.049,20)
		K.cyl(foot,-Y*r*.627,r*.242,r*.091,brass,.028,18)
		K.cyl(foot,-Y*r*.566,r*.198,r*.066,ivory,.027,18)
		K.cyl(foot,Y*r*.58,r*.193,r*.108,brass,.024,22)
		K.ring(foot,Y*r*.796,r*.199,r*.022,dark,false,24)
		K.ring(foot,Y*r*.839,r*.203,r*.018,brass,false,24)
		K.cyl(foot,Y*r*1.018,r*.104,r*.117,dark,.027,14)
		K.ball(foot,Y*r*1.096,r*.133,strip,14)
		for s in [-1,1]:
			var bar=K.node(foot,X*s*r*.233)
			K.box(bar,O,Vector3(.079,r*1.19,.084),steel,.026,2)
			for k in [-1,1]:K.box(bar,Y*k*.476*r,Vector3(.116,.083,.15),dark,.019,2)

func jacket(host):
	var rack=K.node(host.axis)
	reagents=ShaderMaterial.new()
	reagents.shader=preload("res://world/exhaust.gdshader")
	reagents.set_shader_parameter("tint",K.color(host.ink))
	var plume=K.lathe([Vector2(.046,.0),Vector2(.081,.152),Vector2(.277,.49),Vector2(.382,1.)],14)
	var rod=K.mat("9a4f36" if host.f.hot else "357594",.271,.611)
	for i in 3:
		var arm=K.node(rack)
		arm.rotation.y=i*TAU/3.
		var bracket=K.node(arm,Vector3(0,-.38*r,r*1.05))
		bracket.rotation.x=.11
		K.box(bracket,Y*r*.718,Vector3(.408,.128,.31),dark,.046)
		K.box(bracket,Y*r*.765,Vector3(.284,.067,.228),strip,.031,2)
		K.cyl(bracket,Y*r*.804,.098,.061,dark,.019,12)
		K.ring(bracket,Y*r*.819,.087,.013,brass,false,16)
		var gas=K.inst(bracket,plume,Y*r*.834,reagents)
		gas.set_meta("dynamic",true)
		gas.visible=false
		clouds.append(gas)
		K.box(bracket,-Y*r*.69,Vector3(.534,.218,.476),dark,.048)
		for s in [-1,1]:
			K.rod(bracket,Vector3(s*.23,-r*.574,-.084),Vector3(s*.23,r*.521,-.084),.043,rod,8)
			for j in [-1,1]:
				K.cyl(bracket,Vector3(s*.23,r*.379*j,-.084),.064,.09,brass,.014,12)
		var rail=K.node(bracket,Z*.216)
		for k in 6:
			K.box(rail,Vector3(.081,r*(k-2.5)*.136,.0),Vector3(.041,.018,.016),ivory if k%2==0 else brass,0.)
		var socket=K.node(arm,Y*(host.f.top-(host.f.p.y-host.f.base.y))+Z*r*.952)
		K.cyl(socket,O,.305,.123,dark,.021,18)
		K.ring(socket,Y*.065,.254,.028,brass,false,20)
	K.unshadowed(rack)
	K.batch(rack)

func mass(host):
	for i in host.coils.size():
		var wheel=host.coils[i]
		var a=r*(.65+i*.174)
		for j in 20:
			var spot=K.node(wheel)
			spot.rotation.y=j*PI/10.
			if j%10==0:
				K.ring(spot,X*a,r*.133,r*.017,brass,true,16)
				K.ring(spot,X*a,r*.134,r*.014,dark,false,16)
				K.ball(spot,X*a+Y*r*.124,r*.089,strip,10)
			elif j%5==0:
				K.box(spot,X*a,Vector3(.168,.181,.311),dark,.041,2)
				K.box(spot,X*(a+.079),Vector3(.035,.107,.194),strip,.014,1)
			else:
				K.box(spot,X*(a+r*.021),Vector3(r*.066,r*.102,.032),dark if j%2 else ivory,.012,1)
		K.batch(wheel)
	for i in host.debris.size():
		var n=host.debris[i]
		var node=n.get_parent()
		var size=n.get_aabb().size.x
		var crate=K.node(node,n.position)
		crate.rotation=n.rotation
		n.reparent(crate,false)
		n.position=O
		n.rotation=O
		host.debris[i]=crate
		K.box(crate,O,Vector3(1.012,.309,1.012)*size,brass if size>r*.255 else steel,.036*size,2)
		K.box(crate,O,Vector3(1.017,.104,1.017)*size,dark,.019*size,1)
		crate.set_meta("dynamic",true)
		K.unshadowed(crate)

func fork(host):
	for item in host.tines:
		var arm=item[1]
		for j in [-1,1]:
			var face=K.node(arm)
			face.rotation.y=PI if j<0 else 0
			K.box(face,Z*r*.254,Vector3(.13*r,r*1.677,.049),dark,.024,2)
			K.box(face,Z*r*.27,Vector3(.046*r,r*1.573,.054),strip,.019,2)
		K.cyl(arm,Y*r*.979,r*.353,r*.119,dark,.032,24)
		K.cyl(arm,Y*r*1.048,r*.306,r*.063,ivory,.017,24)
		K.cyl(arm,Y*r*1.084,r*.184,r*.051,black,.017,20)
		K.ring(arm,Y*r*1.114,r*.123,r*.021,strip,false,24)
		for k in 16:
			var pin=K.node(arm,Y*r*.794)
			pin.rotation.y=TAU*k/16.
			K.box(pin,Z*r*.34,Vector3(r*.025,r*(.167 if k%4 else .244),.034),dark,.009,1)
		for k in [-1,1]:
			var brace=K.node(arm,Y*r*k*.523)
			K.box(brace,O,Vector3(.301,.089,.549)*r,brass,.041,2)
			K.box(brace,O,Vector3(.31,.039,.558)*r,black,.016,1)
		K.box(arm,-Y*r*.806,Vector3(.402,.331,.612)*r,dark,.06)
		for j in [-1,1]:
			K.barrel(arm,-Y*r*.806+Z*r*.31*j,.113*r,.066,brass,.019,14)
			K.barrel(arm,-Y*r*.806+Z*r*.334*j,.072*r,.041,steel,.01,6)
		K.batch(arm,2,true)
	K.cyl(host.core,-Y*r*.967,.293*r,r*.255,dark,.047,26)
	K.ring(host.core,-Y*r*1.052,.286*r,.031,strip)

func detector(host):
	for i in host.coils.size():
		var wheel=host.coils[i]
		for k in 6:
			var bracket=K.node(wheel)
			bracket.rotation.y=k*TAU/6.
			var instrument=K.node(bracket,X*r*(1.15+i*.27))
			K.box(instrument,O,Vector3(.238,.263,.236),dark,.059,2)
			for s in [-1,1]:
				K.box(instrument,Z*.173*s,Vector3(.247,.273,.041),brass,.017,1)
			K.box(instrument,X*.116,Vector3(.047,.105,.139),strip,.019,1)
		K.batch(wheel)

func refresh(active,recharge,t,impulse,pulse,flashes):
	dial.set_shader_parameter("phase",-.183*t)
	dial.set_shader_parameter("surge",pulse)
	if reagents:
		reagents.set_shader_parameter("phase",t)
		reagents.set_shader_parameter("reaction",pulse)
		reagents.set_shader_parameter("subdued",0. if flashes else 1.)
		for n in clouds:
			n.visible=impulse>.017
			if n.visible:n.scale=Vector3(.46+impulse,.234+1.04*impulse,.46+impulse)

	dial.set_shader_parameter("power",active)
	dial.set_shader_parameter("charge",recharge)
