extends SceneTree

const Arena=preload("res://game/arena.gd")
const Run=preload("res://game/run.gd")
const Thermal=preload("res://world/temperatures.gd")
const Loop=preload("res://game/continuum.gd")
var checks=0
var bad=0
var count=0
var variants={}
var quadrants={}
func expect(value,id):
	checks+=1
	if value:return
	bad+=1
	if bad<=7:printerr("FAIL heat ",id)

func inspect(r):
	var a=Arena.new()
	a.configure(r)
	var climate=Thermal.new()
	climate.setup(a)
	expect(climate.units==a.fixtures.size(),"sources")
	count+=1
	var mask=0
	for k in climate.walls:
		var s=Vector3.BACK.rotated(Vector3.UP,-k*PI*.5)
		expect((climate.field(-s*a.edge)>0.)==climate.walls[k],"supply port")
		if climate.walls[k]:mask|=(1<<k)
	if r.is_safe():
		expect(climate.field(Vector3.ONE)==0. and climate.units==0,"respite")
		return
	expect(climate.units==2 and climate.walls.size()==2 and mask in [1,2,4,8],"one hot and one cold circuit")
	variants[mask]=1
	if r.endless:quadrants[signf(climate.layout[0].y)]=1
	for f in a.fixtures:
		var c=climate.layout[f.index]
		expect((climate.field(f.p)>.0)==f.hot,"thermal match")
		expect(c.x==f.p.x and c.y==f.p.z and (c.z>0.)==f.hot,"shader location")
	for j in 17:
		var p=Vector3.FORWARD.rotated(Vector3.UP,j*TAU/17.)*(a.edge*.93)
		var best=INF
		var hot=false
		for f in a.fixtures:
			var d=f.base.distance_squared_to(p)
			if d<best:
				best=d
				hot=f.hot
		expect((climate.field(p)>0.)==hot or absf(climate.field(p))<.0001,"closest %s, point %s, %s m %s"%[r.code,p,climate.field(p),climate.layout])
func _init():
	for i in 64:
		var r=Run.new()
		r.start(471672+i*871,0,0,false)
		r.itinerary[1]=2
		r.enter_sector(1)
		for j in 8:
			r.layout=j
			inspect(r)
		for cell in r.cells:
			if cell.kind=="boss":
				r.enter_cell(cell.index,2)
				break
		inspect(r)
		r.cell().kind="archive"
		inspect(r)
		r=Run.new()
		r.start(576338+i*17,2,0,false,0,{},"continuum")
		r.endless_wave=10
		r.endless_phases[2]=2
		Loop.open_arena(r)
		inspect(r)
	expect(quadrants.size()==2,"both polarities")
	expect(variants.size()==4,"hot circuit on every bearing")
	print("Heat transfer ",checks-bad,"/",checks," decks ",count," arrangements ",variants.size()," arena pairs ",quadrants.size())
	quit(1 if bad else 0)
