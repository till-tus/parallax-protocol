extends RefCounted

# A physical latch between stationary parts of an experiment. The same
# timer drives the filling lamps on the case, the dial and the moving jaws.
const K=preload("res://world/kit.gd")
const Dial=preload("res://world/capacitor.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var shutters=[]
var sockets:Array[Transform3D]=[]
var fittings=[]
var line
var color
var face
var release=.0
var lift=-1.
var pulse=.0
var ready_time=99.
var resting=true
var span=.0
var sealed=false

func fit(host):
	var r=host.f.r
	var radius=host.f.size*.539
	var h=host.f.top
	var m=host.makeup
	color=Color(host.ink)
	face=K.light(host.ink,1.56).duplicate()
	line=ShaderMaterial.new()
	line.shader=Dial
	line.set_shader_parameter("tint",color)
	line.set_shader_parameter("height",h*.346)
	var ridge=K.lathe([Vector2(radius*.999,-h*.173),Vector2(radius+.031,-h*.143),Vector2(radius+.037,h*.143),Vector2(radius*.999,h*.173)],96)
	K.inst(host.base,ridge,Y*h*.411,line)
	var count=[4,5,3,6,4,6][host.zone]
	span=(.228 if host.zone==0 else .327)*r
	var width=clampf((.269 if host.zone==0 else .368)*r,.319,.842)
	for i in count:
		var frame=K.node(host.base)
		frame.rotation.y=(i+.5)*TAU/count
		var lug=K.node(frame,Vector3(0,h+.096,r*(.948 if host.zone==0 else .852)))
		for s in [-1,1]:
			var p=K.node(lug,X*width*.509*s)
			K.box(p,-Y*.057,Vector3(.158,.228,.329),m.dark,.046,2)
			K.cyl(p,O,.087,.249,m.brass,.026,16).rotation.z=PI*.5
			K.cyl(p,X*.134*s,.063,.029,m.black,.008,8).rotation.z=PI*.5
		var hinge=K.node(lug)
		hinge.set_meta("dynamic",true)
		shutters.append(hinge)
		sockets.append(frame.transform*lug.transform)
		if i>0:continue
		# All shutters of one device have the same raised fittings. Build
		# one leaf and instance each fitting across the moving hinges.
		K.cyl(hinge,O,.083,width*.884,m.steel,.022,14).rotation.z=PI*.5
		K.box(hinge,Y*span*.48,Vector3(width*.773,span*1.05,.142),m.dark,.056,3)
		K.box(hinge,Y*span*.51,Vector3(width*.66,span,.171),m.ivory,.057,3)
		K.box(hinge,Y*span*.359,Vector3(width*.696,.067,.182),m.brass,.017,2)
		for s in [-1,1]:
			var light=K.node(hinge,Y*span*.696+Z*.087*s)
			K.box(light,O,Vector3(width*.394,span*.389,.041),m.black,.019,2)
			for k in 3:
				K.box(light,Y*(k-1)*span*.105+Z*.017*s,Vector3(width*(.287-.046*k),span*.063,.038),face,.011,2)
		K.box(hinge,Y*span*.991,Vector3(width*.598,.065,.132),face,.022)
	var groups={}
	K.collect_static(shutters[0],Transform3D.IDENTITY,groups,true)
	for pieces in groups.values():
		var first=pieces[0][0]
		var batch=K.instances(host.base,first.mesh,first.material_override,count*pieces.size(),first.cast_shadow)
		var poses:Array[Transform3D]=[]
		for piece in pieces:
			poses.append(piece[1])
			piece[0].free()
		fittings.append([batch,poses])
	set_lift(0.)

func set_lift(v):
	if lift==v:return
	lift=v
	for i in shutters.size():
		shutters[i].rotation.x=1.454-v*1.384
		var leaf=sockets[i]*shutters[i].transform
		for group in fittings:
			var batch:MultiMesh=group[0]
			var poses:Array[Transform3D]=group[1]
			for j in poses.size():
				batch.set_instance_transform(i*poses.size()+j,leaf*poses[j])

func state(dt,t,remaining,period,active,charge,motion,flashes):
	sealed=remaining>0.
	if not sealed and not resting:ready_time=.0
	elif sealed:ready_time=99.
	resting=not sealed
	ready_time+=dt
	var life=period-remaining
	var rising=smoothstep(.0,.246,life)
	var settle=exp(-maxf(.0,life-.225)*7.976)*sin(maxf(.0,life-.225)*21.)*.166
	release=(1.-smoothstep(.001,.543,life))*sin(minf(1.,life/.543)*PI)*motion if sealed else .0
	var open=1.-smoothstep(.0,.23,ready_time)
	var late=smoothstep(.0,.322,remaining)
	var value=(rising+settle)*(.66+late*.34) if sealed else open*.66
	set_lift(value*motion)
	pulse=.0
	if flashes:
		if sealed:pulse=release*.869
		else:pulse=sin(PI*smoothstep(0.,.397,ready_time))*.648
	line.set_shader_parameter("charge",charge)
	line.set_shader_parameter("power",active)
	line.set_shader_parameter("phase",t)
	line.set_shader_parameter("surge",pulse)
	face.albedo_color=Color("2d4161").lerp(color,charge)
	face.emission=face.albedo_color
	face.emission_energy_multiplier=.283+1.246*charge+.66*pulse
