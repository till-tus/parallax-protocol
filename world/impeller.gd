extends RefCounted

# A twisted, rounded airfoil. Use the same profile around the impeller so
# the whole turbine draws in two batches, even with alternating coatings.
const K=preload("res://world/kit.gd")
const Enamel=preload("res://world/airfoil.gdshader")
const STEPS=32
const SIDES=22

static func coating(c,reflected):
	var mat=ShaderMaterial.new()
	mat.shader=Enamel
	mat.set_shader_parameter("tint",K.color(c))
	mat.set_shader_parameter("specular_tint",K.color(reflected))
	return mat

static func profile(t,a):
	var x=cos(a)
	var y=sin(a)
	var taper=sqrt(maxf(.0,1.-pow(maxf(.0,(t-.938)/.062),2.)))
	var thickness=.078+.059*sin(PI*t)
	var camber=1.-x*x
	var twist=.18+.49*sin(t*1.89)
	var r=1.044+4.731*t
	var alpha=.51*sin(t*PI*.737)+(.186+.039*sin(PI*t))*x*taper
	var lift=(r*x*.18*twist+thickness*(y-1.42*camber))*taper
	return Vector3(sin(alpha)*r,lift,cos(alpha)*r)

static func blade():
	var v=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var idx=PackedInt32Array()
	for i in STEPS+1:
		var t=minf(.999976,1.-pow(1.-i/float(STEPS),1.37))
		for j in SIDES:
			var a=j*TAU/SIDES
			var k=v.size()
			var next=k+1 if j<SIDES-1 else k-(SIDES-1)
			v.append(profile(t,a))
			var span=profile(minf(1.,t+.001),a)-profile(t-.001,a)
			var tangent=profile(t,a+.001)-profile(t,a-.001)
			normals.append(tangent.cross(span).normalized())
			uv.append(Vector2(t,cos(a)*.5+.5))
			if i>0:
				idx.append_array(PackedInt32Array([k-SIDES,k,next,k-SIDES,next,next-SIDES]))
	for i in [0,STEPS]:
		var start=i*SIDES
		for j in range(1,SIDES-1):
			if i==0:idx.append_array(PackedInt32Array([start,start+j,start+j+1]))
			else:idx.append_array(PackedInt32Array([start,start+j+1,start+j]))
	return K.arrays(v,normals,idx,uv)

static func assemble(assembly,rotor):
	var metal=coating("527292","8fd9ff")
	var copper=coating("c07148","ffc45f")
	var blades=blade()
	for i in 12:
		var slot=assembly.polar(rotor,i,12)
		K.inst(slot,blades,Vector3.ZERO,metal if i%2==0 else copper)
	# Central hub with service recess and a spinner on sealed bearings.
	for disk in [[-.029,1.255,.678,assembly.rail],[-.356,1.139,.134,assembly.dark],[-.443,.836,.141,assembly.black],[-.577,.537,.197,assembly.gold]]:
		K.cyl(rotor,Vector3.UP*disk[0],disk[1],disk[2],disk[3],.063,42)
	K.ring(rotor,Vector3.DOWN*.49,.696,.056,assembly.glow,false,42)
	K.ball(rotor,Vector3.DOWN*.648,Vector3(1.09,.744,1.09),assembly.rail,22)
	for i in 12:
		var n=assembly.polar(rotor,i,12,.989,-.423)
		K.cyl(n,Vector3.ZERO,.095,.086,assembly.gold,.016,8)
		K.cyl(n,Vector3.DOWN*.052,.041,.039,assembly.black,.009,6)
	assembly.pack(rotor)
