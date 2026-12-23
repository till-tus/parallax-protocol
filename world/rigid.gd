extends RefCounted

# Keep the already generated arrays with their mesh while it lives in the kit
# cache. Merging room and weapon components then needs no GPU readback.
const SOURCE=&"rigid_surface"

static func remember(mesh:ArrayMesh,vertices:PackedVector3Array,normals:PackedVector3Array,indices:PackedInt32Array):
	mesh.set_meta(SOURCE,[vertices,normals,indices])

# Only solid, uniformly scaled parts enter here. Keep the untransformed
# position and normal for the receiver's local brushed finish and seam light.
static func join(pieces:Array,local:bool) -> ArrayMesh:
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	var positions=PackedVector3Array()
	var directions=PackedVector3Array()
	for pair in pieces:
		var frame:Transform3D=pair[1]
		var data:Array=pair[0].mesh.get_meta(SOURCE)
		var points:PackedVector3Array=data[0]
		var axes:PackedVector3Array=data[1]
		var triangles:PackedInt32Array=data[2]
		var offset=vertices.size()
		vertices.append_array(frame*points)
		var rotation=Transform3D(frame.basis.orthonormalized(),Vector3.ZERO)
		normals.append_array(rotation*axes)
		for index in triangles:indices.append(index+offset)
		if local:
			positions.append_array(points)
			directions.append_array(axes)
	var result=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=indices
	var flags=0
	if local:
		a[Mesh.ARRAY_CUSTOM0]=positions.to_byte_array().to_float32_array()
		a[Mesh.ARRAY_CUSTOM1]=directions.to_byte_array().to_float32_array()
		flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	return result
