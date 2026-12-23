extends RefCounted

# A chamber's apparatus decides its lead pair. The rest of the formation
# comes from the sector, with limits on heavy units and area denial.
const C=preload("res://game/catalog.gd")
const PACKS=[
	[["buzz","facet"],["facet","dart"],["buzz","snipe"],["hop","facet"],["fan","dart"],["buzz","fan"],["snipe","buzz"],["facet","hop"]],
	[["flux","dipole"],["guard","flux"],["dipole","dart"],["flux","bull"],["dipole","guard"],["guard","dart"],["flux","dipole"],["bull","flux"]],
	[["rime","wisp"],["rime","lob"],["wisp","hop"],["lob","wisp"],["wisp","rime"],["rime","guard"],["rime","fan"],["wisp","rime"]],
	[["gyro","well"],["well","buzz"],["gyro","bull"],["gyro","fan"],["well","lob"],["gyro","buzz"],["bull","well"],["gyro","well"]],
	[["drum","chime"],["echo","hop"],["chime","echo"],["drum","bull"],["chime","hop"],["echo","chime"],["drum","fan"],["echo","drum"]],
	[["eclipse","well"],["vessel","eclipse"],["gyro","eclipse"],["vessel","echo"],["eclipse","snipe"],["vessel","flux"],["well","eclipse"],["vessel","eclipse"]]
]
const OPENER=[["buzz","dart","hop","buzz"],["buzz","hop","dart","dart"],["buzz","dart","fan","hop"],["buzz","buzz","facet","hop"]]
const HEAVY=["bull","guard","drum","well","vessel","eclipse"]
const AREA=["drum","well","snipe","lob","dipole","rime","chime"]
const UNIQUE=["facet","dipole","rime","gyro","chime","eclipse"]
const PRESSURE=["hop","bull","buzz","flux","wisp","gyro"]
const FORWARDS=[Vector3(-3.45,0,3.8),Vector3(3.4,0,2.4),Vector3(6.7,0,-3.3),Vector3(-7.3,0,-1.0)]

static func composition(g,count:int,number:int=-1,modifier:String="auto") -> Array:
	var r=g.run
	if number<0:number=g.wave
	if modifier=="auto":modifier=r.mutator
	var z=r.zone()
	var first=r.at==0 and r.sector==0 and not r.endless
	var intro=first and number==1 and z==0
	var seeded=RandomNumberGenerator.new()
	seeded.seed=r.stage_seed(number+132)
	var lead=PACKS[z][r.layout%8].duplicate()
	if intro:lead=OPENER[seeded.randi_range(0,OPENER.size()-1)]
	elif first and z==0:lead=["facet","buzz","hop"]
	elif number%2==0:
		lead=[UNIQUE[z],C.ZONES[z].foes[seeded.randi_range(0,2)]]
		if lead[1]==lead[0]:lead[1]=C.ZONES[z].foes[0]
	elif number>=3:lead.reverse()
	if modifier=="shields":lead.push_front("guard")
	var deck=C.ZONES[z].foes.duplicate()
	# Within each discipline, particular rigs attract certain threats.
	if z==2:deck.append("wisp" if r.layout in [3,4,5] else "rime")
	elif z==0:deck.append("buzz" if number%2 else "facet")
	elif z==5 and r.itinerary.size()>1:deck.append(UNIQUE[r.itinerary[seeded.randi_range(0,3)]])
	if first:deck.erase("snipe")
	if r.stage()==1 and z==0:deck.erase("guard")
	var team=[]
	var heavy=0
	var area=0
	for i in count:
		var candidate=""
		if i<lead.size():candidate=lead[i]
		else:
			var possible=[]
			for species in deck:
				if species in HEAVY and heavy>=1+count/4:continue
				if species in AREA and area>=1+count/4:continue
				if species in ["snipe","drum","well","dipole","rime","chime","eclipse"] and team.has(species):continue
				if team.count(species)>=2+int(count>=11):continue
				possible.append(species)
			if possible.is_empty():
				for species in deck:
					if species not in AREA and species not in HEAVY:possible.append(species)
			if possible.is_empty():possible=deck
			candidate=possible[seeded.randi_range(0,possible.size()-1)]
		team.append(candidate)
		if candidate in HEAVY:heavy+=1
		if candidate in AREA:area+=1
	return team

static func spawn_clearance(p:Vector3,pilots:Array) -> float:
	var clearance:=INF
	for pilot in pilots:
		if pilot.downed:continue
		# Measure on the floor so jumping and looking up don't shrink the buffer.
		var delta:Vector3=p-pilot.pos
		var offset:=Vector2(delta.x,delta.z)
		var facing:=Vector2(pilot.dir.x,pilot.dir.z).normalized()
		var aim:=offset.normalized().dot(facing)
		# Smoothly interpolate through 10 ahead, 12 beside and 15 behind.
		var minimum:=12.0-2.5*aim+0.5*aim*aim
		clearance=minf(clearance,offset.length()-minimum)
	return clearance

static func place(g,kind:String,i:int,first:bool,offset:int=0) -> Vector3:
	var z=g.run.zone()
	var arena=g.arena
	var pos=g.pos
	var pilots=g.pilots()
	if first and i<4 and g.wave==1:
		var spot=FORWARDS[i]+Vector3(g.rng.randf_range(-.43,.43),0,g.rng.randf_range(-.45,.45))
		if arena.free_point(spot,1.04) and spawn_clearance(spot,pilots)>=0:
			# An earlier arrival may already have fallen back to a socket here.
			if not g.bots.any(func(b):return b.pos.distance_squared_to(spot)<4.):return spot
	var reach=10.4 if kind in PRESSURE else (19.8 if kind in ["snipe","lob","dipole","chime"] else 14.8)
	var best=arena.spawns[0]
	var best_score=-INF
	var best_shortfall:=INF
	var best_occupied:=true
	for p in arena.spawns:
		var shortfall:=maxf(0.0,-spawn_clearance(p,pilots))
		var d=g.nearest_pilot(p).pos.distance_to(p)
		var score=g.rng.randf_range(0,4.0)-absf(d-reach)*0.272
		if d>26.0:score-=(d-26.0)*.44
		if first or g.wave==1:
			var aim=(p-pos).normalized().dot(g.dir)
			score+=aim*1.7
			if aim<-.14:score-=5.0
		if kind=="snipe" and arena.clear(p+Vector3.UP*1.35,g.body()):score+=2.6
		if z==2 and kind in ["rime","wisp"]:
			for f in arena.fixtures:
				if f.hot==(kind=="wisp"):score+=maxf(0.,2.4-f.p.distance_to(p)*.18)
		# The lead pair chooses opposite flanks in open rooms.
		if i<2 and not first:
			var side=signf((p-pos).dot(g.dir.cross(Vector3.UP)))
			if side==(-1 if (i+offset)%2==0 else 1):score+=1.35
		var occupied:=false
		for other in g.bots:
			var gap=other.pos.distance_squared_to(p)
			if gap<4.0:occupied=true
			if gap<10.5:score-=19.0
			elif gap<26:score-=2.2
		# Avoid stacking. When no free socket meets the buffer, miss by as little as possible.
		if occupied!=best_occupied:
			if occupied:continue
		elif shortfall>best_shortfall or (shortfall==best_shortfall and score<=best_score):
			continue
		best_occupied=occupied
		best_shortfall=shortfall
		best=p
		best_score=score
	return best

static func wave(g,count:int):
	var r=g.run
	var first=r.sector==0 and r.at==0 and not r.endless
	var list=composition(g,count)
	var offset=g.rng.randi_range(0,1)
	var depth=r.stage()-1
	for i in list.size():
		var kind=list[i]
		var forced=i==0 and (r.difficulty>=2 or r.mutator!="" or r.sector>=3)
		var elite=forced or (not first and g.rng.randf()<0.023*r.sector+0.026*r.difficulty+0.010*depth)
		var spot=place(g,kind,i,first,offset)
		var bot=g.spawn(kind,spot,elite)
		if bot:
			bot.spawn+=.13*(i%4)
			if first and g.wave==1:bot.cd+=.27+.11*i
			if kind in ["rime","chime","eclipse","flux","echo","vessel"]:bot.pattern=g.rng.randi_range(0,2)
