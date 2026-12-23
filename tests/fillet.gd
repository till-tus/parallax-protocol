extends SceneTree
const Fillet=preload("res://world/fillet.gd")
var passed:=0
var bad:=0

func expect(ok:bool,label:String):
	if ok:passed+=1
	else:
		bad+=1
		if bad<10:printerr("FAIL ",label)

func _init():
	for i in range(1,9):
		var profile=Fillet.shape(i)
		var points=profile.vertices(Vector3(1.,.51,.25),.12475)
		var n=profile.resolution
		var ns=profile.directions
		expect(points.size()==4*(n+1)*(n+2),"octant size")
		var t=profile.triangles
		expect(t.size()==(12+24*n+8*n*n)*3,"triangle count")
		for surface in [t]+profile.levels(.12475).values():
			check_mesh(surface,points,ns)
		for j in points.size():
			expect(absf(ns[j].length()-1.)<.000001,"unit normal")
			var nearest=points[j].clamp(Vector3(-.37525,-.13025,-.00025),Vector3(.37525,.13025,.00025))
			expect(absf(nearest.distance_to(points[j])-.12475)<.000001,"distance from flat face")
	print("Fillets ",passed,"/",passed+bad," across eight radii subdivisions.")
	quit(1 if bad else 0)

func check_mesh(t:PackedInt32Array,points:PackedVector3Array,ns:PackedVector3Array):
	var links={}
	for j in range(0,t.size(),3):
		var a=points[t[j]]
		var b=points[t[j+1]]
		var c=points[t[j+2]]
		expect((b-a).cross(c-a).dot(ns[t[j]]+ns[t[j+1]]+ns[t[j+2]])<0.,"outward")
		for k in 3:
			var p=t[j+k]
			var q=t[j+(k+1)%3]
			var edge=Vector2i(p,q)
			expect(not links.has(edge),"unique edge")
			links[edge]=true
	for edge in links:expect(links.has(Vector2i(edge.y,edge.x)),"no open edges")
