extends RefCounted

# Shared procedural geometry. Meshes are shared across scenes, incl. the rotating
# display models and the player's close-up, separately lit view model.
const WHITE = "fff8e9"
const NAVY = "273453"
const INK = "11182e"
const GOLD = "e9ae55"
const CORAL = "ff4c53"
const TEAL = "17c9c4"
const SKY = "3b8aff"
const UP = Vector3.UP
const FONT = preload("res://assets/fonts/BarlowCondensed.ttf")
const Detail=preload("res://world/detail.gd")
const Rigid=preload("res://world/rigid.gd")
static var mats := {}
static var meshes := {}
static var textures := {}

static func clear_cache():
	meshes.clear()
	mats.clear()
	textures.clear()

static func clear_transient():
	# Random dimensions from old rooms never need to stay resident for the
	# whole run. Nodes retain independent references to their live meshes.
	if meshes.size()>1200:
		for key in meshes.keys():
			if key!="shadow" and not key.begins_with("sphere"):meshes.erase(key)

static func node(parent:Node,p:=Vector3.ZERO) -> Node3D:
	var n=Node3D.new()
	n.position=p
	parent.add_child(n)
	return n

static func color(c) -> Color:
	return c if c is Color else Color.from_string(c, Color.WHITE)

static func mat(c,rough:float=0.36,metal:float=0.0,glow:float=0.0) -> StandardMaterial3D:
	if c is StandardMaterial3D:
		return c
	var key=str(c,"_",rough,"_",metal,"_",glow)
	if not mats.has(key):
		var m=StandardMaterial3D.new()
		m.albedo_color=color(c)
		m.roughness=rough
		m.metallic=metal
		m.metallic_specular=0.43
		if glow>0:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=glow
		if m.albedo_color.a<0.999:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mats[key]=m
	return mats[key]

static func light(c,strength:float=1.1) -> StandardMaterial3D:
	return mat(c,0.24,0.06,strength)

static func flat(c) -> StandardMaterial3D:
	var key="flat"+str(c)
	if not mats.has(key):
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=color(c)
		if m.albedo_color.a<0.999:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mats[key]=m
	return mats[key]

static func chrome(c="e8f4ff") -> StandardMaterial3D:
	return mat(c,0.205,0.68)

static func vinyl(c) -> StandardMaterial3D:
	return mat(c,0.255,0.055)

static func soft(c) -> StandardMaterial3D:
	return mat(c,0.58,0.0)

static func inst(parent:Node,mesh:Mesh,p:Vector3,c) -> MeshInstance3D:
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=c if c is Material else mat(c)
	n.position=p
	parent.add_child(n)
	return n

static func instances(parent:Node,mesh:Mesh,finish:Material,count:int,shadows:int=GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> MultiMesh:
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count
	var group=MultiMeshInstance3D.new()
	group.multimesh=mm
	group.material_override=finish
	group.cast_shadow=shadows
	parent.add_child(group)
	return mm

static func arrays(vertices:PackedVector3Array,normals:PackedVector3Array,idx:PackedInt32Array,uv:PackedVector2Array=PackedVector2Array(),levels:Dictionary={}) -> ArrayMesh:
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=idx
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV]=uv
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],levels)
	Rigid.remember(mesh,vertices,normals,idx)
	return mesh

static func sphere_mesh(detail:int) -> Mesh:
	var key="sphere"+str(detail)
	if not meshes.has(key):
		meshes[key]=Detail.sphere(detail,maxi(5,int(detail*0.56))+1)
	return meshes[key]

static func ball(parent:Node,p:Vector3,size,c,detail:int=20) -> MeshInstance3D:
	var n=inst(parent,sphere_mesh(detail),p,c)
	n.scale=size if size is Vector3 else Vector3.ONE*size
	return n

static func box(parent:Node,p:Vector3,size:Vector3,c,r:float=0.06,segments:int=3) -> MeshInstance3D:
	var n
	if r<=0.00001:
		if not meshes.has("box"):
			meshes["box"]=BoxMesh.new()
		n=inst(parent,meshes.box,p,c)
		n.scale=size
	else:
		r=minf(r, minf(minf(size.x,size.y),size.z)*0.499)
		var key=str("b",size,"_",r,"_",segments)
		if not meshes.has(key):
			meshes[key]=round_cube(size,r,segments)
		n=inst(parent,meshes[key],p,c)
	return n

static func round_cube(size:Vector3,r:float,segments:int) -> ArrayMesh:
	var profile=preload("res://world/fillet.gd").shape(segments)
	return arrays(profile.vertices(size,r),profile.directions,profile.triangles,PackedVector2Array(),profile.levels(r))

# Rotate a profile of (radius, height) pairs about the Y axis. Start at the
# bottom center and finish at the top center to get soft beveled end caps.
static func lathe(points:Array,steps:int=32) -> ArrayMesh:
	var verts=PackedVector3Array()
	var norms=PackedVector3Array()
	var radial_axes=Detail.circle(steps)
	var radius=0.
	for j in points.size():
		var a=points[maxi(0,j-1)]
		var b=points[mini(points.size()-1,j+1)]
		var tangent=(b-a).normalized()
		var point:Vector2=points[j]
		radius=maxf(radius,absf(point.x))
		for radial:Vector3 in radial_axes:
			verts.append(radial*point.x+UP*point.y)
			norms.append((radial*tangent.y-UP*tangent.x).normalized())
	var rows=points.size()-1
	var idx=Detail.grid(Detail.Grid.LATHE,steps,rows,1,1)
	return arrays(verts,norms,idx,PackedVector2Array(),Detail.lathe(radius,steps,rows))

static func cyl(parent:Node,p:Vector3,r:float,h:float,c,bevel:float=0.0,steps:int=32,top:float=-1.0) -> MeshInstance3D:
	return inst(parent,cylinder_mesh(r,h,bevel,steps,top),p,c)

static func cylinder_mesh(r:float,h:float,bevel:float,steps:int,top:float=-1.) -> Mesh:
	if top<0:
		top=r
	var key=str("c",r,"_",h,"_",bevel,"_",top,"_",steps)
	if not meshes.has(key):
		if bevel<=0.0001:
			var m=CylinderMesh.new()
			m.bottom_radius=r
			m.top_radius=top
			m.height=h
			m.rings=0
			m.radial_segments=steps
			meshes[key]=m
		else:
			var f=minf(minf(r,top)*0.85,minf(bevel,h*0.47))
			var d=h*0.5
			var points=[Vector2(0,-d),Vector2(r-f,-d),Vector2(r-f*0.31,-d+f*0.20),Vector2(r-f*0.08,-d+f*0.54),Vector2(r,-d+f),Vector2(top,d-f),Vector2(top-f*0.08,d-f*0.54),Vector2(top-f*0.31,d-f*0.20),Vector2(top-f,d),Vector2(0,d)]
			meshes[key]=lathe(points,steps)
	return meshes[key]

static func barrel(parent:Node,p:Vector3,r:float,length:float,c,bevel:float=0.0,steps:int=32) -> MeshInstance3D:
	var n=cyl(parent,p,r,length,c,bevel,steps)
	n.rotation.x=PI*0.5
	return n

static func rod(parent:Node,a:Vector3,b:Vector3,r:float,c,segments:int=12,round_caps:bool=false) -> MeshInstance3D:
	var len=maxf(a.distance_to(b),0.0001)
	var n=cyl(parent,(a+b)*0.5,1.0,1.0,c,0,segments)
	n.quaternion=Quaternion(UP,(b-a).normalized()) if len>0.0001 else Quaternion.IDENTITY
	n.scale=Vector3(r,len,r)
	if round_caps:
		ball(parent,a,r*2,c,segments)
		ball(parent,b,r*2,c,segments)
	return n

static func ring_mesh(r:float,thick:float,steps:int) -> Mesh:
	var key=str("o",r,"_",thick,"_",steps)
	if not meshes.has(key):
		meshes[key]=Detail.torus(maxf(0.0001,r-thick),r+thick,10 if steps<=32 else 14,steps)
	return meshes[key]

static func ring(parent:Node,p:Vector3,r:float,thick:float,c,face:bool=false,steps:int=36) -> MeshInstance3D:
	var n=inst(parent,ring_mesh(r,thick,steps),p,c)
	if face:
		n.rotation.x=PI*0.5
	return n

static func curve(parent:Node,points:Array,radius:float,c,sides:int=14,closed:bool=false) -> MeshInstance3D:
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var idx=PackedInt32Array()
	var prev_x=Vector3.ZERO
	for j in points.size():
		var a=points[maxi(0,j-1)]
		var b=points[mini(j+1,points.size()-1)]
		var dir=(b-a).normalized()
		var x=dir.cross(Vector3.UP).normalized() if absf(dir.y)<0.98 else dir.cross(Vector3.BACK).normalized()
		if j>0:
			x=(prev_x-dir*prev_x.dot(dir)).normalized()
		var y=dir.cross(x)
		prev_x=x
		for i in sides:
			var k=j*sides+i
			var angle=i*TAU/sides
			var outward=x*cos(angle)+y*sin(angle)
			verts.append(points[j]+outward*radius)
			normals.append(outward)
			if j>0:
				var l=j*sides+(i+1)%sides
				idx.append_array(PackedInt32Array([k-sides,k,l,k-sides,l,l-sides]))
	var n=inst(parent,arrays(verts,normals,idx),Vector3.ZERO,c)
	if closed:
		ball(parent,points[0],radius*2.0,c,sides)
		ball(parent,points[-1],radius*2.0,c,sides)
	return n

static func rounded(points:PackedVector2Array,amount:float=0.17) -> PackedVector2Array:
	var p=PackedVector2Array()
	for i in points.size():
		var a=points[i]
		var b=points[(i+1)%points.size()]
		p.append(a.lerp(b,amount))
		p.append(a.lerp(b,1-amount))
	return p

static func stamp(parent:Node,p:Vector3,poly:PackedVector2Array,depth:float,c,bevel:float=0.12) -> MeshInstance3D:
	# Round the end of the actual extrusion. Using a squashed metre-wide
	# mesh makes polished chamfers disappear at the scale of a gun sight.
	var key=str("stamp",poly,"_",bevel,"x",depth)
	if not meshes.has(key):
		if Geometry2D.is_polygon_clockwise(poly):poly.reverse()
		var vertices=PackedVector3Array()
		var ns=PackedVector3Array()
		var indices=PackedInt32Array()
		var count=poly.size()
		var inset=minf(depth*0.42,bevel*minf(poly[0].length(),poly[count/2].length()))
		var segments=4
		for j in 2*(segments+1):
			var rear=j<=segments
			var a=PI*0.5*(1.0-float(j)/segments) if rear else PI*0.5*float(j-segments-1)/segments
			var z=depth*0.5-inset+inset*sin(a)
			var k_z=-1.0 if rear else 1.0
			for i in count:
				var prior=poly[(i-1+count)%count]
				var next=poly[(i+1)%count]
				var tangent=((poly[i]-prior).normalized()+(next-poly[i]).normalized()).normalized()
				var lateral=Vector2(tangent.y,-tangent.x)
				var v=poly[i]-lateral*inset*(1.-cos(a))
				vertices.append(Vector3(v.x,v.y,k_z*z))
				ns.append(Vector3(lateral.x*cos(a),lateral.y*cos(a),k_z*sin(a)))
				if j>0:
					var k=j*count+i
					var l=j*count+(i+1)%count
					indices.append_array(PackedInt32Array([k-count,k,l,k-count,l,l-count]))
		var triangles=Geometry2D.triangulate_polygon(poly)
		var end=count*(segments*2+1)
		for i in range(0,triangles.size(),3):
			var a=triangles[i]
			var b=triangles[i+1]
			var d=triangles[i+2]
			indices.append_array(PackedInt32Array([a,b,d,end+a,end+d,end+b]))
		meshes[key]=arrays(vertices,ns,indices)
	return inst(parent,meshes[key],p,c)

static func star(parent:Node,p:Vector3,r:float,depth:float,c,points:int=5) -> MeshInstance3D:
	var poly=PackedVector2Array()
	for i in points*2:
		var theta=PI*0.5+i*PI/points
		poly.append(Vector2(cos(theta),sin(theta))*(1.0 if i%2==0 else 0.53))
	var n=stamp(parent,p,rounded(rounded(poly,0.13),0.24),depth,c,0.16)
	n.scale=Vector3(r,r,1.0)
	return n

static func label(parent:Node,p:Vector3,text:String,size:float,c,outline=INK,edge:int=10) -> Label3D:
	var n=Label3D.new()
	n.font=FONT
	n.font_size=96
	n.pixel_size=size/96
	n.text=text
	n.position=p
	n.modulate=color(c)
	n.outline_modulate=color(outline)
	n.outline_size=edge
	n.double_sided=false
	n.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(n)
	return n

static func footprint(parent:Node,w:float,d:float,r:float,weight:float=1.) -> MeshInstance3D:
	# Round and rectangular bases share this distance field. The mesh is
	# already parallel to the floor and has its own metre-space UV bounds.
	var m=ShaderMaterial.new()
	m.shader=preload("res://world/contact.gdshader")
	var span=clampf(minf(w,d)*.348,.47,1.27)
	m.set_shader_parameter("size_m",Vector2(w,d))
	m.set_shader_parameter("span",span)
	m.set_shader_parameter("edge_radius",minf(minf(w,d)*.5,r))
	m.set_shader_parameter("weight",weight)
	if not meshes.has("base_contact"):
		var plane=PlaneMesh.new()
		plane.size=Vector2.ONE
		meshes["base_contact"]=plane
	var n=inst(parent,meshes.base_contact,Vector3.UP*.009,m)
	n.scale=Vector3(w+span*2.,1.,d+span*2.)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func shadow(parent:Node,p:Vector3,w:float,d:float,alpha:float=0.39) -> MeshInstance3D:
	if not textures.has("shadow"):
		var grad=Gradient.new()
		grad.offsets=PackedFloat32Array([0,0.52,0.79,1])
		grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.7),Color(1,1,1,0.21),Color(1,1,1,0)])
		var tex=GradientTexture2D.new()
		tex.gradient=grad
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(0.5,0.5)
		tex.fill_to=Vector2(1,0.5)
		tex.width=128
		tex.height=128
		textures["shadow"]=tex
		var mesh=PlaneMesh.new()
		mesh.size=Vector2.ONE
		meshes["shadow"]=mesh
	var m=flat(Color(0.038,0.038,0.15,alpha))
	m.albedo_texture=textures.shadow
	var n=inst(parent,meshes.shadow,p,m)
	n.scale=Vector3(w,1,d)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func unshadowed(root:Node3D):
	# A distant array has no contact with the stage. Its own silhouettes
	# remain lit, but it does not draw into every interior shadow cascade.
	if root is GeometryInstance3D:root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in root.get_children():
		if n is Node3D:unshadowed(n)

static func collect_static(current:Node3D,local:Transform3D,buckets:Dictionary,interior:bool):
	for n in current.get_children():
		if n is MeshInstance3D and n.mesh and n.material_override and not n.has_meta("dynamic") and n.get_child_count()==0:
			if interior and n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				# Small wall trim is a poor match for the shadow atlas texel
				# size. Leave its contact shading to the ambient pass.
				var extent=n.mesh.get_aabb().size*(local*n.transform).basis.get_scale().abs()
				var along=maxf(extent.x,maxf(extent.y,extent.z))
				var breadth=extent.x+extent.y+extent.z-along-minf(extent.x,minf(extent.y,extent.z))
				var finish=n.material_override as StandardMaterial3D
				if along<.34 or breadth<.151 or (finish and finish.emission_enabled):
					n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var id=Vector3i(n.mesh.get_instance_id() & 0x7fffffff,n.material_override.get_instance_id() & 0x7fffffff,n.cast_shadow)
			if not buckets.has(id):
				buckets[id]=[]
			buckets[id].append([n,local*n.transform])
		elif n is Node3D and not n.has_meta("dynamic"):
			collect_static(n,local*n.transform,buckets,interior)

# Repeat one rigid, unparented assembly around Y without constructing and
# freeing a scene tree per copy. Keep each part's own material and shadows.
static func radial(root:Node3D,prototype:Node3D,count:int):
	var buckets={}
	collect_static(prototype,prototype.transform,buckets,false)
	for parts in buckets.values():
		var first:MeshInstance3D=parts[0][0]
		var group=instances(root,first.mesh,first.material_override,count*parts.size(),first.cast_shadow)
		var index=0
		for i in count:
			var frame=Transform3D(Basis(UP,TAU*i/count),Vector3.ZERO)
			for pair in parts:
				group.set_instance_transform(index,frame*pair[1])
				index+=1
	prototype.free()

static func batch(root:Node3D,minimum:int=3,interior:bool=false,receiver:Shader=null):
	# Collapse identical props to instanced draws, including arrays of individual optical parts.
	var buckets={}
	collect_static(root,Transform3D.IDENTITY,buckets,interior)
	var unique={}
	for bucket in buckets.values():
		if bucket.size()<minimum:
			if interior or receiver:
				for pair in bucket:
					var item=pair[0]
					var finish=item.material_override
					var stored=item.mesh.has_meta(Rigid.SOURCE)
					if finish is StandardMaterial3D:
						if finish.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or finish.albedo_texture:continue
					elif not (stored and receiver and finish is ShaderMaterial and finish.shader==receiver and not finish.get_shader_parameter("glass")):
						continue
					if not stored and not interior:continue
					if pair[1].basis.determinant()<.00000001:continue
					# SurfaceTool rotates normals with the position basis. A
					# stretched part needs the inverse transpose from its draw.
					if not pair[1].basis.is_conformal():continue
					var format=Rigid.SOURCE if stored else item.mesh.get_class()
					var group=[finish,item.cast_shadow,format]
					if not unique.has(group):unique[group]=[]
					unique[group].append(pair)
			continue
		var first=bucket[0][0]
		var mm=instances(root,first.mesh,first.material_override,bucket.size(),first.cast_shadow)
		for j in bucket.size():
			mm.set_instance_transform(j,bucket[j][1])
			bucket[j][0].free()
	# Rigid single-use items of the same finish can share one surface.
	# Keep individual projection spaces for procedural materials.
	for group in unique:
		var pieces=unique[group]
		if pieces.size()<3:continue
		var finish=group[0]
		var merged:Mesh
		if group[2]==Rigid.SOURCE:
			var local=finish is ShaderMaterial
			merged=Rigid.join(pieces,local)
			if local:
				finish=finish.duplicate()
				finish.set_shader_parameter("assembled",true)
		else:
			var surface=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			for pair in pieces:surface.append_from(pair[0].mesh,0,pair[1])
			merged=surface.commit()
		var draw=inst(root,merged,Vector3.ZERO,finish)
		draw.cast_shadow=group[1]
		for pair in pieces:pair[0].free()
