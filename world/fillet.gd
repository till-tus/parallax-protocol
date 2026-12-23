extends RefCounted

# A closed template for a rounded box. Each octant is one curved triangular
# patch. Adjacent patches share an edge strip, with a single quad for each
# flat face. Only the half-extents and edge radius change between housings.
static var templates={}
const X=Vector3i.RIGHT
const Y=Vector3i.UP
const Z=Vector3i.BACK
var directions=PackedVector3Array()
var corners=PackedVector3Array()
var triangles=PackedInt32Array()
var lookup:Dictionary={}
var resolution:int
var coarse:Dictionary={}

static func shape(segments:int):
	var n=maxi(2,ceili(segments*1.5))
	if not templates.has(n):
		var fillet=new()
		fillet.construct(n)
		templates[n]=fillet
	return templates[n]

func vertex_id(side:Vector3i,bary:Vector3i)->int:
	# Leave the sign bits of components with a zero normal intact.
	var key=side*(bary+Vector3i.ONE)
	if lookup.has(key):return lookup[key]
	var pos=directions.size()
	var k=PI*.5/resolution
	var ray=Vector3(sin(k*bary.x),sin(k*bary.y),sin(k*bary.z)).normalized()*Vector3(side)
	directions.append(ray)
	corners.append(Vector3(side))
	lookup[key]=pos
	return pos

func tri(a:int,b:int,c:int):
	# Godot's front face is clockwise. Compute winding once for this
	# subdivision level using a centred, non-degenerate example.
	var pa=corners[a]+directions[a]
	var pb=corners[b]+directions[b]
	var pc=corners[c]+directions[c]
	triangles.append(a)
	if (pb-pa).cross(pc-pa).dot(directions[a]+directions[b]+directions[c])<0.:
		triangles.append(b)
		triangles.append(c)
	else:
		triangles.append(c)
		triangles.append(b)

func quad(a:int,b:int,c:int,d:int):
	tri(a,b,c)
	tri(a,c,d)

func construct(n:int):
	resolution=n
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var s=Vector3i(x,y,z)
				for i in n:
					for j in n-i:
						var at=Vector3i(i,j,n-i-j)
						var across=at+X-Z
						var up=at+Y-Z
						tri(vertex_id(s,at),vertex_id(s,across),vertex_id(s,up))
						if at.z>=2:
							tri(vertex_id(s,across),vertex_id(s,up),vertex_id(s,across+Y-Z))
				for k in 3:
					var d=Vector3i.ZERO
					var a=Vector3i.ZERO
					var b=Vector3i.ZERO
					d[k]=1
					a[(k+1)%3]=1
					b[(k+2)%3]=1
					if s[k]>0:
						var other=s-2*d
						for j in n:
							var p=a*j+b*(n-j)
							var q=p+a-b
							quad(vertex_id(s,p),vertex_id(s,q),vertex_id(other,q),vertex_id(other,p))
					if s[(k+1)%3]>0 and s[(k+2)%3]>0:
						var normal=d*n
						quad(vertex_id(s,normal),vertex_id(s-2*a,normal),vertex_id(s-2*a-2*b,normal),vertex_id(s-2*b,normal))
	lookup.clear()

func levels(radius:float) -> Dictionary:
	# Remap each coarse corner to its nearest normal in the same octant.
	# Edge strips and flat faces still meet at the very same vertices.
	if coarse.is_empty():
		for subdivisions in [2,1]:
			if subdivisions>=resolution:continue
			var simple=new()
			simple.construct(subdivisions)
			var indices=PackedInt32Array()
			var remap=PackedInt32Array()
			for i in simple.corners.size():
				var closest=-1
				var similarity=-1.
				for j in corners.size():
					if corners[j]!=simple.corners[i]:continue
					var dot=directions[j].dot(simple.directions[i])
					if dot>similarity:
						closest=j
						similarity=dot
				remap.append(closest)
			for index in simple.triangles:indices.append(remap[index])
			coarse[subdivisions]=indices
	var result={}
	if coarse.has(2):result[.156*radius]=coarse[2]
	result[.429*radius]=coarse[1]
	return result

func vertices(size:Vector3,r:float)->PackedVector3Array:
	var inside=size*.5-Vector3.ONE*r
	var verts=PackedVector3Array()
	verts.resize(corners.size())
	for i in corners.size():
		verts[i]=corners[i]*inside+directions[i]*r
	return verts
