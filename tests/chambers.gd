extends SceneTree

const R=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Sector=preload("res://game/sector.gd")
const Profile=preload("res://game/profile.gd")
var checks=0
var bad=0
var context=""
var mix={"lab":0,"bridge":0,"warehouse":0,"reactor":0}
var main=mix.duplicate()
var equipped=0
var first=0
var main_rigs=0
var total=0
var required=0
var baseline=0
var revised=0
var entries=0
var old_rooms=0
var dry_rooms=0

func check(ok,msg):
	checks+=1
	if ok:return
	if bad<20:printerr("FAIL ",context," ",msg)
	bad+=1

func samples():
	for code in range(281501,282501):
		for order in 5:
			var graph=Sector.new()
			var cells=graph.generate(code,order,code%6)
			for cell in cells:
				var shape=cell.get("shape","lab")
				if cell.kind not in ["combat","breach"]:
					check(shape=="lab","noncombat room in deck")
					continue
				total+=1
				mix[shape]+=1
				var has_rig=Sector.has_instruments(cell)
				if has_rig:equipped+=1
				if cell.index<graph.spine:
					required+=1
					main[shape]+=1
					if has_rig:main_rigs+=1
				if cell.index==0:
					first+=1
					check(shape=="lab" and has_rig,"sector opens in an equipped lab")
				elif shape=="lab":
					check(has_rig==(cell.layout in [0,1,3,5]),"selected apparatus plans")
				else:check(has_rig==(shape=="reactor"),"special equipment")
	for shape in mix:
		var ideal=.7 if shape=="lab" else .1
		check(absf(float(mix[shape])/total-ideal)<.006,"chamber share "+shape)
		check(absf(float(main[shape])/required-ideal)<.008,"main path share "+shape)
	print("5,000 sectors, ",total," fights ",mix,", ",equipped," equipped. Main paths ",required," fights ",main,", ",main_rigs," equipped, ",first," entrances.")

func accessible(a,from,to):
	return not a.nav.get_point_path(a.nearest_cell(from),a.nearest_cell(to),false).is_empty()

func example_route():
	# Keep the short playtest route in the README reproducible.
	var r=R.new()
	r.start(140689,0,0,false,0,{},"seed")
	for step in [[0,"F07","bridge"],[1,"F08","warehouse"],[0,"E08","reactor"]]:
		var destination=r.cell().links.get(step[0],-1)
		check(destination>=0,"example exit "+step[1])
		if destination<0:return
		r.enter_cell(destination,Sector.REVERSE[step[0]])
		check(r.cell().code==step[1] and Sim.new(r).arena.shape==step[2],"example room "+step[1])

func check_gap(g):
	var a=g.arena
	check(a.gaps.size()==2,"two open trenches")
	for gap in a.gaps:
		var center=gap.get_center()
		center.y=0.
		var dir=center.normalized()
		var origin=Vector3.ZERO
		check(not a.free_point(center,.39),"no spawn over a drop")
		check(a.clear(origin+Vector3.UP,center+Vector3.UP),"rounds can cross")
		check(not a.walk_clear(origin,center,.39),"ground route must go around")
		var end=a.move(origin,dir*16.,.39)
		check(end.length()>3.7 and end.length()<4.8 and not a.over_gap(end,.38),"rail blocks ground dash")
		check(a.move(Vector3.UP,center,.39,true).distance_to(center+Vector3.UP)<.02,"jump clears rail")
		g.pos=center+Vector3.UP*.28
		check(a.move_pilot(g.pos,dir*.03).is_equal_approx(g.pos+dir*.03),"field pull preserves airborne position")
		g.grounded=false
		g.vel=Vector3.DOWN*10.
		g.move_player(.016,Vector2.ZERO,0)
		check(g.vel.y>10. and g.pos.y>0. and not g.grounded,"updraft recovers a miss")
		g.dir=-dir
		for j in 160:g.move_player(.01,Vector2.UP,0)
		check(not a.over_gap(g.pos,.36),"return to span under own control")

func inspect(r):
	var g=Sim.new(r)
	var a=g.arena
	var c=r.cell()
	context="%d/%d/%d %s"%[r.code,r.sector,r.at,a.shape]
	check(Sector.has_instruments(c)==(not a.fixtures.is_empty()),"map matches room")
	if a.fixtures.is_empty():
		check(r.room_notes()[0]=="No instruments","no stale hints")
		dry_rooms+=1
	elif r.zone()==5:check(a.fixtures.size()%2==0,"portals paired")
	if r.zone()==2 and not a.fixtures.is_empty():
		check(a.fixtures.any(func(f):return f.hot) and a.fixtures.any(func(f):return not f.hot),"both temperatures")
	for wave in range(1,g.wave_count+1):
		c.design=1
		var before=g.formation_size(wave)
		c.design=2
		var after=g.formation_size(wave)
		check(before-after==int(a.fixtures.is_empty() and wave==2 and before>=5),"only one fewer reinforcement")
		baseline+=before
		revised+=after
	if a.shape=="lab":return
	if a.shape=="bridge":check_gap(g)
	if a.shape=="warehouse":
		check(a.styles.count("rack")==8,"split racks")
		for i in a.blocks.size():
			if a.styles[i]!="rack":continue
			for j in i:
				if a.styles[j]=="rack":check(not a.blocks[i].grow(5.).intersects(a.blocks[j]),"wide aisles")
	if a.shape=="reactor":
		check(a.fixtures.size()==2 and a.styles.count("reactor")==1,"paired reactor sockets")
		check(not a.free_point(Vector3.ZERO,.4),"solid core")
	for d in c.links:
		r.enter_cell(c.index,d)
		var visit=Sim.new(r)
		var b=visit.arena
		entries+=1
		check(a.blocks==b.blocks and a.pads==b.pads and a.gaps==b.gaps and a.fixtures==b.fixtures,"geometry stable from every door")
		check(b.free_point(b.start,.66) and not b.on_pad(b.start),"entry clear")
		var wing=Sim.new(r)
		visit.pair_with(wing)
		check(b.free_point(wing.pos,.46) and not b.on_pad(wing.pos),"co-op entry")
		for gate in b.gates:check(accessible(b,b.start,gate),"gate reachable")
		for point in b.spawns:check(accessible(b,b.start,point),"spawn reachable")
		if entries%24==0:
			visit.begin()
			visit.next_wave()
			check(visit.bots.size()==visit.formation_size(1),"full co-op wave")
			for e in visit.bots:
				check(b.free_point(e.pos,e.radius),"clear spawn")
				check(visit.Encounters.spawn_clearance(e.pos,visit.pilots())>=-.01,"both pilots have space")

func legacy(r):
	# Pre-1.4 sectors didn't store a shape. They keep the old layout and
	# firing rules even in a lab that would now be unpowered.
	for c in r.cells:
		c.erase("shape")
		c.design=1
	for c in r.cells:
		if c.kind not in ["combat","breach"]:continue
		r.enter_cell(c.index,c.links.keys()[0])
		var g=Sim.new(r)
		check(not g.arena.new_rigs and g.arena.shape=="lab" and not g.arena.fixtures.is_empty(),"old apparatus")
		check(r.room_notes()==r.C.LEGACY_LAWS[r.zone()],"old guide")
		g.begin()
		g.next_wave()
		g.Laws.trigger(g,g.arena.fixtures[0])
		check(g.active_rigs.is_empty(),"old effect")
		var p=Profile.new()
		p.memory_only=true
		p.save_room(g,.0,.0,"play",{})
		p.saved.combat.erase("active_rigs")
		p.saved=bytes_to_var(var_to_bytes(p.saved))
		var copy=p.restore()
		check(copy!=null and copy.arena.blocks==g.arena.blocks and copy.arena.fixtures==g.arena.fixtures,"old footprint restored")
		check(copy.device_timers==g.device_timers and copy.active_rigs.is_empty(),"old cooldown restored")
		old_rooms+=1

func _init():
	example_route()
	samples()
	for j in 30:
		var r=R.new()
		r.start(511872+j*182,0,j%3,false)
		for i in 5:
			r.itinerary[i]=(j+i)%6
			r.enter_sector(i)
			for c in r.cells:
				if c.kind not in ["combat","breach"]:continue
				r.enter_cell(c.index,c.links.keys()[0])
				inspect(r)
			if j<2:legacy(r)
	check(revised>.95*baseline and revised<baseline,"modest total reduction")
	print("Chambers ",checks-bad,"/",checks,", ",entries," special entrances, ",old_rooms," old checkpoints, ",dry_rooms," unequipped labs or special rooms, formations ",baseline," -> ",revised)
	quit(1 if bad else 0)
