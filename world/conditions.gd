extends RefCounted

# Status is read directly from the simulation. No extra timers affect combat.
# Coatings follow the animated meshes, preserving eyes and windup signals.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const E=preload("res://world/experiment.gd")
const Bot=preload("res://game/bot.gd")
const SkinShader=preload("res://world/charge_skin.gdshader")
const Field=preload("res://world/field_skin.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var coating
var ice
var halo
var sphere:Node3D
var display=[]
var steam:Node3D
var standing=false
var chill=0.
var current=0.
var heat=0.
var sparks:Node3D
var crystal:Node3D
var entrance
var shutters=[]
var scan
var surface
var tones=[]
var elapsed=0.
var flames:MultiMesh
var tips:MultiMesh
var pips:Array[Node3D]=[]
static var frost_shell=[]
static var frost_edges:MultiMesh

static func clear_cache():
	frost_edges=null
	frost_shell.clear()

func setup(owner):
	coating=ShaderMaterial.new()
	coating.shader=SkinShader
	coating.set_shader_parameter("height",owner.bot.height)
	coating.render_priority=3
	collect(owner.body)
	sphere=K.node(owner.pivot)
	sphere.visible=false
	crystal=K.node(sphere)
	steam=K.node(sphere)
	sparks=K.node(sphere)
	for model in [crystal,steam,sparks]:model.visible=false
	if not frost_edges:prepare_crystal()
	if owner.bot.boss:guardian(owner)

# The shell and all 84 fine edge pieces have the same local coordinates on
# every foe. Share their geometry. Only the material carries per-foe state.
static func prepare_crystal():
	var plate=K.lathe([Vector2(.001,-1.013),Vector2(.801,-.853),Vector2(1.094,-.639),Vector2(1.149,.436),Vector2(.878,.857),Vector2(.001,1.238)],7)
	frost_shell.append([plate,Transform3D.IDENTITY])
	var template=Node3D.new()
	var wire=K.light("9feeff",1.197)
	var edges:Array[Transform3D]=[]
	for i in 7:
		var prism=E.gem(template,Vector3(0,-.726,1.035),.132,.397+(i%3)*.131,K.WHITE,wire,4)
		prism.rotation.x=.314
		var frame=Transform3D(Basis(Y,i*TAU/7.),O)*prism.transform
		for child in prism.get_children():
			if child.material_override==wire:edges.append(frame*child.transform)
			else:frost_shell.append([child.mesh,frame*child.transform])
	frost_edges=K.instances(template,K.cylinder_mesh(1.,1.,0.,8),wire,edges.size())
	for i in edges.size():frost_edges.set_instance_transform(i,edges[i])
	template.free()

func make_crystal():
	ice=ShaderMaterial.new()
	ice.shader=Field
	ice.set_shader_parameter("ice",true)
	ice.set_shader_parameter("tint",Color("72e0fb"))
	ice.render_priority=4
	for piece in frost_shell:
		var n=K.inst(crystal,piece[0],O,ice)
		n.transform=piece[1]
	var wires=MultiMeshInstance3D.new()
	wires.multimesh=frost_edges
	wires.material_override=K.light("9feeff",1.197)
	crystal.add_child(wires)
	K.unshadowed(crystal)

func make_sparks():
	for i in 3:
		var root=K.node(sparks)
		root.rotation.y=i*TAU/3.
		var lead=K.node(root,Z*1.103)
		var wire=K.curve(lead,[Vector3(-.182,.159,0),Vector3(-.051,.077,.034),Vector3(-.086,.012,.02),Vector3(.171,-.166,.021)],.022,K.light("81eaff",2.378),7)
		wire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		K.ball(lead,X*.17-Y*.16,.091,K.light("e5fcff",1.728),10)
		pips.append(lead)

func collect(parent):
	for child in parent.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			var mat=child.material_override
			if mat is StandardMaterial3D and (mat.emission_enabled or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED):continue
			if mat is ShaderMaterial and mat.shader==E.Horizon:continue
			display.append(child)
		elif child is Node3D:collect(child)

func guardian(owner):
	var actor=owner.bot
	entrance=K.node(owner)
	entrance.visible=false
	var width=actor.radius*1.503
	var height=actor.height*1.629
	surface=ShaderMaterial.new()
	surface.shader=Field
	surface.set_shader_parameter("tint",Color(owner.color))
	var cylinder=CylinderMesh.new()
	cylinder.height=height
	cylinder.top_radius=width
	cylinder.bottom_radius=width
	cylinder.radial_segments=56
	cylinder.cap_bottom=false
	cylinder.cap_top=false
	var field=K.inst(entrance,cylinder,Y*height*.5,surface)
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scan=K.node(entrance)
	K.ring(scan,O,width,.027,K.light("fff1ba",1.482),false,58)
	K.ring(scan,Y*.107,width*.996,.014,owner.glow,false,58)
	dial_pieces(entrance,width,owner.glow,owner.gold)
	for j in 3:
		var ring=K.node(entrance)
		var mesh=K.ring(ring,O,width*(.72+j*.198),.026,owner.glow if j!=1 else owner.gold,false,60)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tones.append(ring)
	for s in [-1,1]:
		var bracket=K.node(entrance,X*width*s)
		for j in 4:
			var block=K.node(bracket)
			block.rotation.y=j*.384*s
			K.box(block,Z*.23*j,Vector3(.13,.221,.162),owner.bone,.038)
			K.box(block,Z*.232*j+Y*.018,Vector3(.143,.118,.181),owner.gold,.031)
		shutters.append([bracket,s])
	K.batch(scan)

func dial_pieces(root,r,lamp,gold):
	halo=K.node(root)
	for j in 36:
		var tooth=K.node(halo)
		tooth.rotation.y=j*TAU/36.
		K.box(tooth,Z*r*1.051,Vector3(.041 if j%3 else .091,.028,.157 if j%3 else .36),lamp if j%3 else gold,.011,2)
	K.batch(halo)

func arrival(e,motion,arrive,height,flashes):
	var phase=smoothstep(.0,.541,e.phase_lock)
	var fresh=e.spawn>0
	entrance.visible=fresh or phase>.002
	if not entrance.visible:return
	entrance.position.y=-height+.067
	var prog=arrive if fresh else clampf(1.-e.phase_lock/1.27,.0,1.)
	var envelope=smoothstep(.0,.128,prog)*(1.-smoothstep(.663,1.,prog))
	var pass_t=smoothstep(.07,.891,prog)
	if not fresh:pass_t=1.-pass_t
	entrance.scale=Vector3(.806+.194*envelope,1.,.806+.194*envelope)
	scan.position.y=e.height*1.629*pass_t
	scan.scale.y=maxf(.007,envelope)
	scan.visible=envelope>.089
	halo.visible=envelope>.075
	halo.rotation.y=(1.-pow(1.-prog,3))*TAU*.326*motion
	halo.scale=Vector3.ONE*(.866+.173*envelope)
	surface.set_shader_parameter("charge",(.82 if flashes else .432)*envelope)
	surface.set_shader_parameter("phase",1.-pass_t)
	for j in 3:
		tones[j].visible=envelope>.046
		tones[j].position.y=.019+.171*envelope*j
		tones[j].scale=Vector3.ONE*maxf(.008,1.-pow(1.-clampf(prog*3.48-.115*j,0.,1.),3.))
	for piece in shutters:
		piece[0].position.y=scan.position.y
		piece[0].rotation.y=piece[1]*(.113+prog*.789)
		piece[0].scale=Vector3.ONE*maxf(.018,envelope)

func render(dt:float,e:Bot,flashes:bool,motion:float,arrive:float,height:float):
	elapsed+=dt*(.287+.713*motion)
	if entrance:arrival(e,motion,arrive,height,flashes)
	var pulse=clampf(e.flash*12.7,0.,1.) if flashes else 0.
	chill=move_toward(chill,1. if e.locked_ice>0. else (.695 if e.freeze>0 else (.319 if e.slow>0 else 0.)),dt*6.72)
	heat=move_toward(heat,1. if e.burn>0. else 0.,dt*5.77)
	current=move_toward(current,1. if e.charged>0. else 0.,dt*6.75)
	var active=chill+heat+current+float(e.vibration_hits)+pulse>.001
	if active!=standing:
		standing=active
		for part in display:part.material_overlay=coating if standing else null
		sphere.visible=active
	if not active:
		if crystal.visible or steam.visible or sparks.visible:
			for model in [crystal,steam,sparks]:model.visible=false
		return
	coating.set_shader_parameter("charge",current)
	coating.set_shader_parameter("seconds",elapsed)
	coating.set_shader_parameter("ice",chill)
	coating.set_shader_parameter("heat",heat)
	coating.set_shader_parameter("hit",pulse)
	coating.set_shader_parameter("shock",e.vibration_hits/3.)
	coating.set_shader_parameter("origin",e.pos)
	crystal.visible=chill>.363
	if crystal.visible:
		if not ice:make_crystal()
		ice.set_shader_parameter("charge",chill)
		crystal.scale=Vector3.ONE*(.83+.214*chill)
	steam.visible=heat>0.
	if steam.visible:
		if not flames:
			flames=K.instances(steam,K.cylinder_mesh(.062,.293,0.,6,.006),K.light("ff672a",1.584),8,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			tips=K.instances(steam,K.sphere_mesh(10),K.light("ffc36b",1.398),8,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		steam.rotation.y=elapsed*1.149
		for i in 8:
			var q=fposmod(elapsed*(.86+.18*(i%3))+i*1.891,1.)
			var angle=Basis(Y,i*2.39)
			var p=angle*(Y*(q*1.73-.761)+Z*(.986+.163*sin(q*PI)))
			var scale=maxf(.001,heat*sin(q*PI)*.876)
			flames.set_instance_transform(i,Transform3D(angle*scale,p))
			tips.set_instance_transform(i,Transform3D(angle*(.134*scale),p-Y*(.114*scale)))
	sparks.visible=current>.001
	if sparks.visible:
		if pips.is_empty():make_sparks()
		sparks.rotation.y=-elapsed*2.958
		for j in pips.size():
			var a=elapsed*5.371+j*1.863
			pips[j].position.y=.452*sin(a)
			pips[j].rotation.z=-.242+.412*cos(a)
			pips[j].scale=Vector3.ONE*maxf(.009,current*(1.+.272*sin(a*2.)))
