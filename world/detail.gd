extends RefCounted

# Share index buffers by topology. All levels sample the original vertices
# (including normals and UVs). The viewport selects a level by projected
# error, so close silhouettes keep their full tessellation.
static var grids:Dictionary={}
static var circles:Dictionary={}
const Rigid=preload("res://world/rigid.gd")

static func circle(steps:int) -> PackedVector3Array:
	if not circles.has(steps):
		var directions=PackedVector3Array()
		for i in steps:
			var angle=TAU*i/steps
			directions.append(Vector3(cos(angle),0,sin(angle)))
		circles[steps]=directions
	return circles[steps]

# A lathe has a welded seam. SphereMesh and TorusMesh include the final
# column of texture coordinates, and wind their rows in opposite directions.
enum Grid { LATHE, SPHERE, TORUS }
static func grid(kind:Grid,w:int,h:int,sx:int,sy:int) -> PackedInt32Array:
	var key=Vector4i(w,h,sx+16*kind,sy)
	if grids.has(key):return grids[key]
	var row=w if kind==Grid.LATHE else w+1
	var indices=PackedInt32Array()
	for y in range(0,h,sy):
		var top=y*row
		var bottom=mini(y+sy,h)*row
		for x in range(0,w,sx):
			var next=mini(x+sx,w)
			if kind==Grid.LATHE and next==w:next=0
			var a=top+x
			var b=top+next
			var c=bottom+x
			var d=bottom+next
			match kind:
				Grid.TORUS:indices.append_array(PackedInt32Array([c,b,a,c,d,b]))
				Grid.SPHERE:indices.append_array(PackedInt32Array([a,b,c,b,d,c]))
				Grid.LATHE:indices.append_array(PackedInt32Array([a,b,d,a,d,c]))
	grids[key]=indices
	return indices

# The maximum chord deviation of a circle with this many segments.
static func sag(radius:float,segments:int,skip:int) -> float:
	return radius*(1.-cos(PI*skip/segments))

static func lathe(radius:float,steps:int,rows:int) -> Dictionary:
	var levels={}
	for skip in [2,4,8]:
		if steps<skip*8:break
		levels[sag(radius,steps,skip)]=grid(Grid.LATHE,steps,rows,skip,1)
	return levels

# Build the same UV grid as the native primitives, including their seam and
# tangent basis. Asking an uploaded primitive for its arrays forces the render
# queue to drain, even when only a new explosion radius is needed.
class Surface:
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var tangents:=PackedFloat32Array()

	func point(normal:Vector3,tangent:Vector3,u:float,v:float):
		normals.append(normal)
		uvs.append(Vector2(u,v))
		tangents.append(tangent.x)
		tangents.append(tangent.y)
		tangents.append(tangent.z)
		tangents.append(1.)

	func mesh(vertices:PackedVector3Array,indices:PackedInt32Array,levels:Dictionary) -> ArrayMesh:
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TANGENT]=tangents
		data[Mesh.ARRAY_TEX_UV]=uvs
		data[Mesh.ARRAY_INDEX]=indices
		var result=ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],levels)
		Rigid.remember(result,vertices,normals,indices)
		return result

static func sphere(w:int,h:int) -> Mesh:
	if w<16 or h<8:
		var simple=SphereMesh.new()
		simple.radial_segments=w
		simple.rings=h-1
		return simple
	var levels={}
	for skip in [2,4,8]:
		if w<skip*8 or h<skip*4:break
		var error=sag(.5,w,skip)+sag(.5,2*h,skip)
		levels[error]=grid(Grid.SPHERE,w,h,skip,skip)
	var directions=circle(w)
	var vertices=PackedVector3Array()
	var surface=Surface.new()
	for y in h+1:
		var v=float(y)/h
		var radius=sin(PI*v)
		var height=cos(PI*v)
		for x in w+1:
			var dir=directions[x%w]
			var normal=Vector3(dir.z*radius,height,dir.x*radius)
			vertices.append(.5*normal)
			surface.point(normal,Vector3(dir.x,0,-dir.z),float(x)/w,v)
	return surface.mesh(vertices,grid(Grid.SPHERE,w,h,1,1),levels)

static var tubes:Dictionary={}
static func torus(inner:float,outer:float,w:int,h:int) -> Mesh:
	var levels={}
	var thickness=(outer-inner)*.5
	var section=sag(thickness,w,2)
	levels[section]=grid(Grid.TORUS,w,h,2,1)
	for skip in [2,4,8]:
		if h<skip*10:break
		levels[section+sag(outer,h,skip)]=grid(Grid.TORUS,w,h,2,skip)
	var key=Vector2i(w,h)
	var directions=circle(h)
	if not tubes.has(key):
		var section_axes=circle(w)
		var profile=Surface.new()
		for y in h+1:
			var dir=directions[y%h]
			for x in w+1:
				var p=section_axes[x%w]
				var normal=Vector3(dir.z*p.x,p.z,dir.x*p.x)
				profile.point(normal,Vector3(-dir.x,0,dir.z),float(y)/h,float(x)/w)
		tubes[key]=profile
	var surface:Surface=tubes[key]
	var vertices=PackedVector3Array()
	vertices.resize(surface.normals.size())
	var radius=.5*(inner+outer)
	for y in h+1:
		var dir=directions[y%h]
		var center=Vector3(-dir.z,0,-dir.x)*radius
		var start=y*(w+1)
		for i in range(start,start+w+1):
			vertices[i]=center+surface.normals[i]*thickness
	return surface.mesh(vertices,grid(Grid.TORUS,w,h,1,1),levels)
