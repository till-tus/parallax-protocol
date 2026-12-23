extends RefCounted

# Every heat exchanger, return pipe and bank of samples is supplied by the
# closest reservoir. The grid uses the same signed points as the shaders.
const Z=Vector3.BACK
var layout=PackedVector3Array()
var walls={}
var units=0
var edge=0.

func setup(arena):
	layout.resize(4)
	edge=arena.edge
	if arena.zone!=2:return
	units=arena.fixtures.size()
	for i in units:
		var f=arena.fixtures[i]
		layout[i]=Vector3(f.p.x,f.p.z,1. if f.hot else -1.)
	if units==0:return
	# Use the two faces with greatest thermal separation.
	var high=-INF
	var low=INF
	var hot=0
	var cold=0
	for i in 4:
		var diff=field(-Z.rotated(Vector3.UP,-i*PI*.5)*edge)
		if diff>high:
			hot=i
			high=diff
		if diff<low:
			cold=i
			low=diff
	if units==2:
		walls[hot]=high>.0
		walls[cold]=low>.0

func field(p:Vector3) -> float:
	var a=10000.
	var b=10000.
	for i in units:
		var q=layout[i]
		var d=Vector2(p.x-q.x,p.z-q.y).length_squared()
		if q.z>0.:a=minf(a,d)
		else:b=minf(b,d)
	return (sqrt(b)-sqrt(a))*.5

func project(mat:ShaderMaterial):
	mat.set_shader_parameter("tanks",layout)
	mat.set_shader_parameter("circuits",units)
