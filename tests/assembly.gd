extends SceneTree
# Confirm that consolidating static fittings keeps their positions, surface
# normals and material bindings intact and leaves animated parts addressable.
const K=preload("res://world/kit.gd")
var checked=0
var bad=0
var worst=1.
var largest=0.

# The close-up surface must retain each primitive's winding, seam and lighting.
func same_surface(reference:PrimitiveMesh,draw:Mesh):
	var src=reference.get_mesh_arrays()
	var got=draw.surface_get_arrays(0)
	expect(src[Mesh.ARRAY_INDEX]==got[Mesh.ARRAY_INDEX],"triangle winding")
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TANGENT]:
		var before=src[channel]
		var after=got[channel]
		expect(before.size()==after.size(),"matching streams")
		if before.size()!=after.size():continue
		var error=0.
		for i in before.size():
			var d=absf(before[i]-after[i]) if channel==Mesh.ARRAY_TANGENT else before[i].distance_to(after[i])
			error=maxf(error,d)
		# Godot packs normals and tangents with 16-bit octahedral encoding.
		expect(error<(.0004 if channel in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT] else .00001),"%s channel %d error %.7f"%[reference.get_class(),channel,error])

func shapes():
	var root=Node3D.new()
	for steps in [8,19,20,32,38,62]:
		var sphere=SphereMesh.new()
		sphere.radial_segments=steps
		sphere.rings=maxi(5,int(.56*steps))
		same_surface(sphere,K.ball(root,Vector3.ZERO,1.,K.TEAL,steps).mesh)
		for radius in [.128,1.30508,5.5]:
			var torus=TorusMesh.new()
			torus.rings=steps
			torus.ring_segments=10 if steps<=32 else 14
			torus.inner_radius=radius-.025
			torus.outer_radius=radius+.025
			same_surface(torus,K.ring(root,Vector3.ZERO,radius,.025,K.CORAL,false,steps).mesh)
	root.free()

func expect(ok:bool,label:String):
	checked+=1
	if ok:return
	bad+=1
	if bad<=5:printerr("FAIL ",label)

func facing(root,mode):
	var origin=K.node(root,Vector3(2,-.44,7))
	origin.rotation=Vector3(-.2,.65,.18)
	var static_mat=K.chrome("b18c74")
	var plate=K.node(origin,Vector3(-1.,1.,.32))
	plate.rotation=Vector3(.1,-.38,.22)
	var normals=PackedVector3Array()
	var pos=PackedVector3Array()
	var stretched=[]
	for i in 5:
		var foot=K.node(plate,Vector3(i*1.1,.09*i,.073))
		foot.rotation.z=i*.22
		var m=K.box(foot,Vector3(.03,0.,.05),Vector3(.441+.13*i,.42,.58),static_mat,.07,2)
		if mode==1 and i in [1,3]:m.scale=Vector3(.455,1.14,.718)
		m.rotation.x=.021*i
		var tr=origin.transform*plate.transform*foot.transform*m.transform
		if mode==1 and i in [1,3]:
			stretched.append([m,tr])
			continue
		var array=m.mesh.surface_get_arrays(0)
		var inverse=tr.basis.inverse().transposed()
		for p in array[Mesh.ARRAY_VERTEX]:pos.append(tr*p)
		for n in array[Mesh.ARRAY_NORMAL]:normals.append((inverse*n).normalized())
	var dynamic=K.node(plate,Vector3(.09,.49,.5))
	dynamic.set_meta("dynamic",true)
	var grip=K.cyl(dynamic,Vector3.ZERO,.21,.6,static_mat)
	var moving=K.box(plate,Vector3(-.4,.74,-.2),Vector3(.3,.4,.5),static_mat,.07,2)
	moving.set_meta("dynamic",true)
	var shaded=K.light("527ba3")
	var pair=[]
	for i in 4:
		var x=K.rod(plate,Vector3(.3,i*.3,.8),Vector3(.73,.7+i*.22,-.32),.077,shaded)
		pair.append(origin.transform*plate.transform*x.transform)
	var glass=K.ball(plate,Vector3.ZERO,.256,K.mat(Color(.8,.3,.1,.51)))
	K.batch(root,2,true)
	expect(is_instance_valid(grip) and grip.get_parent()==dynamic,"moving container")
	expect(is_instance_valid(moving) and moving.get_parent()==plate,"moving mesh")
	expect(is_instance_valid(glass) and glass.get_parent()==plate,"transparent")
	for pair_node in stretched:
		var mesh=pair_node[0]
		expect(is_instance_valid(mesh) and (origin.transform*plate.transform*mesh.get_parent().transform*mesh.transform).is_equal_approx(pair_node[1]),"stretched part preserves its normal transform")
	var total=0
	var count=0
	for child in root.get_children():
		if child is MultiMeshInstance3D:
			expect(child.material_override==shaded,"emitting fitting material")
			var mm=child.multimesh
			count+=mm.instance_count
			# The dummy rendering server never stores GPU instance data.
			if DisplayServer.get_name()!="headless":
				for i in mm.instance_count:expect(mm.get_instance_transform(i).is_equal_approx(pair[i]),"preserve transform")
		elif child is MeshInstance3D:
			expect(child.material_override==static_mat,"combined fitting material")
			var arrays=child.mesh.surface_get_arrays(0)
			var points=arrays[Mesh.ARRAY_VERTEX]
			var dirs=arrays[Mesh.ARRAY_NORMAL]
			total+=points.size()
			expect(points.size()==dirs.size(),"normal count")
			for i in points.size():
				var dot=dirs[i].dot(normals[i])
				worst=minf(worst,dot)
				var d=points[i].distance_to(pos[i])
				largest=maxf(largest,d)
				expect(dot>.9999,"baked normal")
				expect(d<.00001,"baked point")
	expect(total==pos.size(),"complete surface")
	expect(count==pair.size(),"all parts present")

func receiver():
	# Receiver shading samples the local coordinates of the original piece.
	# A rigid merge must keep these alongside the transformed vertices.
	var root=Node3D.new()
	var finish=ShaderMaterial.new()
	finish.shader=preload("res://world/instrument.gdshader")
	finish.set_shader_parameter("glass",0.)
	var points=PackedVector3Array()
	var directions=PackedVector3Array()
	for i in 4:
		var part=K.box(root,Vector3(.1*i,.25,.5),Vector3(.11+.03*i,.22,.28),finish,.018,2)
		part.rotation.z=.51*i
		var data=part.mesh.get_meta(K.Rigid.SOURCE)
		points.append_array(data[0])
		directions.append_array(data[1])
	var glass=finish.duplicate()
	glass.set_shader_parameter("glass",1.)
	var lens=K.box(root,Vector3.ZERO,Vector3(.2,.3,.12),glass,.011,2)
	K.batch(root,2,false,finish.shader)
	expect(is_instance_valid(lens) and root.get_child_count()==2,"receiver only merges solids")
	expect(not finish.get_shader_parameter("assembled"),"original material unchanged")
	for child in root.get_children():
		if child.material_override==glass:continue
		expect(child.material_override.get_shader_parameter("assembled"),"assembled material variant")
		var surface=child.mesh.surface_get_arrays(0)
		expect(surface[Mesh.ARRAY_CUSTOM0]==points.to_byte_array().to_float32_array(),"local positions preserved")
		expect(surface[Mesh.ARRAY_CUSTOM1]==directions.to_byte_array().to_float32_array(),"local normals preserved")
	root.free()

func _init():
	shapes()
	receiver()
	for m in 2:
		var room=Node3D.new()
		facing(room,m)
		room.free()
	K.clear_cache()
	print("Assembly ",checked-bad,"/",checked," worst normal ",worst," maximum shift ",largest)
	quit(1 if bad else 0)
