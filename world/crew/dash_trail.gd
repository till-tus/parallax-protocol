extends MultiMeshInstance3D

# Only the remote pilot owns this draw. A short position history keeps the
# ribbon on the actual path, even if the pilot turns, jumps or hits cover.
const TICK=preload("res://game/lan.gd").TICK
const SEGMENTS=7
const LIFE=TICK*SEGMENTS
var path:=PackedVector3Array()
var segments:=0
var charge:=-1
var elapsed:=0.
var released:=0.
var strength:=0.
var blur=ShaderMaterial.new()

func _init():
	hide()
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=5.
	var quad=QuadMesh.new()
	quad.subdivide_width=SEGMENTS-1
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=quad
	multimesh.instance_count=40
	for i in multimesh.instance_count:multimesh.set_instance_transform(i,Transform3D.IDENTITY)
	path.resize(SEGMENTS+1)
	material_override=ShaderMaterial.new()
	material_override.shader=preload("res://world/crew/dash_trail.gdshader")
	blur.shader=preload("res://world/crew/dash_blur.gdshader")

func clear(body:MeshInstance3D):
	hide()
	if body.material_overlay==blur:body.material_overlay=null
	segments=0
	elapsed=0.
	released=0.

func sample(suit,player,span:float,motion:float,flashes:bool):
	if motion<=0. or player.downed or span<0. or span>LIFE:
		if visible:clear(suit.mesh)
		return
	# Consume lockstep samples once, regardless of display refresh rate.
	if span<.00001:return
	var moved=Vector2(suit.travel.x,suit.travel.z).length()
	if player.dash_left>0. and moved>2.:
		var anchor=suit.global_transform*suit.pose_of("Spine").origin
		if not visible or charge!=player.dashes_used or released>0.:
			charge=player.dashes_used
			segments=0
			elapsed=0.
			path.fill(anchor-suit.travel*span)
			show()
		var steps=clampi(roundi(span/TICK),1,SEGMENTS)
		for i in range(SEGMENTS,steps-1,-1):path[i]=path[i-steps]
		for i in steps:path[i]=anchor.lerp(path[steps],float(i)/steps)
		segments=mini(SEGMENTS,segments+steps)
		elapsed+=span
		released=0.
		strength=smoothstep(2.,21.,moved)*smoothstep(0.,.038,elapsed)
		material_override.set_shader_parameter("path",path)
		material_override.set_shader_parameter("span",float(segments))
		material_override.set_shader_parameter("phase",elapsed/LIFE)
		blur.set_shader_parameter("shutter",suit.travel*.005)
		if not suit.mesh.material_overlay:suit.mesh.material_overlay=blur
	elif visible:
		# Leave the last sparks in world space while the pilot recovers.
		released+=span
		if released>=LIFE:
			clear(suit.mesh)
			return
	else:return
	var gain=motion*strength*(1. if flashes else .48)
	material_override.set_shader_parameter("gain",gain)
	material_override.set_shader_parameter("release",released/LIFE)
	if released<.05:
		blur.set_shader_parameter("strength",gain*(1.-smoothstep(0.,.05,released)))
	elif suit.mesh.material_overlay==blur:suit.mesh.material_overlay=null
