extends SceneTree
# Geometry regressions go through the same navigation grid, collision queries
# and encounter placement as the live game.
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const A=preload("res://game/arena.gd")
var checked=0
var failures={}
var context=""
var floorplans={}
var rooms=0
var arrivals=0
var sensors=0
var sizes={}
var min_pad=99
var min_spawn=99
var min_dist=9999.

func check(value:bool,what:String):
	checked+=1
	if not value:
		if failures.get(what,0)<2:print("Fail ",what," ",context)
		failures[what]=failures.get(what,0)+1

func walk(a,start:Vector3,to:Vector3) -> bool:
	var path=a.nav.get_point_path(a.nearest_cell(start),a.nearest_cell(to),false)
	return not path.is_empty()

func inspect(g):
	rooms+=1
	var run=g.run
	var a=g.arena
	var shapes=""
	var safe=run.is_safe()
	var boss=run.is_boss()
	sizes[a.edge]=sizes.get(a.edge,0)+1
	context="%d %d %d z%d %s L%d E%d"%[run.code,run.sector,run.at,run.zone(),run.cell().kind,run.layout,a.edge]
	check(a.free_point(a.start,A.RADIUS+0.19),"start in cover")
	check(a.start.length()<a.edge-A.RADIUS,"start outside")
	check(not a.on_pad(a.start),"start on pad")
	for i in a.blocks.size():
		var box=a.blocks[i]
		var extent=box.get_center().abs()+box.size*0.5
		check(maxf(extent.x,extent.z)<a.edge+0.0001,"overhang")
		shapes+=str(box)
		for j in i:
			check(not box.grow(-0.02).intersects(a.blocks[j]),"overlap")
	if not safe:floorplans[shapes.hash()]=true
	var gates=a.gates.duplicate()
	if boss and not run.endless:gates.append(a.gate_to_sector)
	for d in gates:
		check(a.free_point(d,0.64),"gate blocked")
		if not safe:check(walk(a,a.start,d),"unreachable gate")
		check(a.clear(d,d.normalized()*(a.edge-4.),A.RADIUS),"blocked approach")
	if safe:
		var p=a.start.normalized()*3.92
		check(a.clear(a.start,p,A.RADIUS) and a.free_point(p,A.RADIUS),"blocked service counter")
		return
	min_spawn=mini(min_spawn,a.spawns.size())
	min_pad=mini(min_pad,a.pads.size())
	check(a.spawns.size()>=12,"insufficient spawns")
	check(a.pads.size()>=2,"insufficient jump pads")
	check(a.fixtures.size()<=2,"instrument limit")
	for pad in a.pads:
		for other in a.pads:
			if pad!=other:check(pad.distance_to(other)>=A.MIN_PAD_DISTANCE,"pad spacing")
		check(a.free_point(pad,1.35),"pad collision")
		check(walk(a,a.start,pad),"blocked pad")
	for f in a.fixtures:
		var can_fire=false
		sensors+=1
		for i in 12:
			var spot=f.base+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*5.5
			if not a.free_point(spot,0.65) or not walk(a,a.start,spot):continue
			var from=spot+Vector3.UP*A.EYE
			if a.clear(from,f.p) and g.Laws.intersect(g,from,f.p)==f:
				can_fire=true
				break
		check(can_fire,"inaccessible experiment")
	check((not a.fixtures.is_empty())==(run.endless or a.Sector.has_instruments(run.cell())),"apparatus placement")
	if boss:
		check(a.free_point(-a.start.normalized()*5.5,2.1),"bad guardian")
	for p in a.spawns:
		check(a.free_point(p,1.21) and not a.on_pad(p),"bad spawn")
	for spot in [a.spawns.front(),a.spawns.back(),a.spawns[a.spawns.size()/2]]:
		check(walk(a,spot,a.start),"disconnected spawn")
	g.emit_fx=false
	g.wave=1
	g.Encounters.wave(g,10+int(run.endless)*4)
	var prior=[]
	for b in g.bots:
		arrivals+=1
		check(a.free_point(b.pos,b.radius),"enemy in cover")
		min_dist=minf(min_dist,b.pos.distance_to(g.pos))
		check(b.pos.distance_to(g.pos)>6.5,"unfair entry")
		for other in prior:
			check(b.pos.distance_to(other.pos)>b.radius+other.radius,"overlapping spawn")
		prior.append(b)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if not args.is_empty() else 24
	for seed_i in n:
		var run=Run.new()
		run.start(610056+seed_i*531,0,seed_i%3,false)
		for z in 5:
			run.enter_sector(z)
			for i in run.cells.size():
				var bearing=run.cells[i].links.keys()[0]
				run.enter_cell(i,bearing)
				inspect(Sim.new(run))
		run.endless=true
		run.sector=1
		run.enter_sector(1)
		inspect(Sim.new(run))
	print("ARENA checks=",checked," rooms=",rooms," distinct=",floorplans.size()," arrivals=",arrivals," accessible=",sensors," min spawns=",min_spawn," min pads=",min_pad," minimum distance=",min_dist," dimensions=",sizes," failures=",failures)
	quit(0 if failures.is_empty() else 1)
