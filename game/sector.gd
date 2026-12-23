extends RefCounted

# A sector is a graph embedded in a square lattice. Neighbouring cells may
# share a wall without having a doorway. Only recorded links permit travel.
const VECTORS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BEARINGS = ["N", "E", "S", "W"]
const REVERSE = [2,3,0,1]
const MODS = ["storm","fast","shields","split","heavy","rush","lattice"]
const SAFE = ["supply","archive","clinic"]
const RARE = ["double","gold"]
const SPECIAL = ["bridge","warehouse","reactor"]
const LAB_INSTRUMENTS = [0,1,3,5]
var rng = RandomNumberGenerator.new()
var cells: Array = []
var occupied: Dictionary = {}
var spine: int
var count: int

func generate(run_code:int, order:int, zone:int) -> Array:
	rng.seed = 394571*run_code+13441*order+3187*zone
	cells.clear()
	occupied.clear()
	spine = 6+order/2+rng.randi_range(0,1)
	count = 14+order+rng.randi_range(0,3)
	# Drunk walk with backtracking. The end of this path always remains
	# a leaf. More doors can be cut later, after measuring their effects.
	add_cell(Vector2i.ZERO)
	var side=pick([1,3])
	occupied[VECTORS[side]]=-1
	extend_path(0)
	occupied.erase(VECTORS[side])
	var layout_deck = shuffled([0,1,2,3,4,5,6,7])
	if zone==0 and order==0:
		layout_deck.erase(0)
		layout_deck.push_front(0)
	var prizes = shuffled(["credits","charm","gun","credits","heart","charm"])
	for i in spine:
		cells[i].layout = layout_deck.pop_front()
		if layout_deck.is_empty():layout_deck=shuffled([0,1,2,3,4,5,6,7])
		if i==0:
			cells[i].reward="charm"
		else:
			if prizes.is_empty():prizes=shuffled(["credits","charm","gun","credits","heart","charm"])
			cells[i].reward=prizes.pop_front()
			if i>1 and rng.randf()<0.12+order*0.04:
				distort(cells[i])
	cells[spine].kind="boss"
	cells[spine].layout=8
	cells[spine].reward="boss"
	connect_cells(0,add_cell(VECTORS[side]),side)
	branch(rng.randi_range(1,spine-2))
	while cells.size()<count:
		var options=[]
		for i in cells.size():
			if i==spine or i==spine+1 or cells[i].links.size()>=4:continue
			if not neighbours(i).is_empty():
				options.append(i)
				if i>=2 and cells[i].links.size()<3:options.append(i)
		if options.is_empty():break
		branch(pick(options))
	# Loop edges may only join existing paths if they preserve the minimum
	# number of fights before the guardian. A safe room is not on the spine.
	var loops=0
	for i in shuffled(range(spine+1,cells.size())):
		if loops>=2 or i==spine+1 or rng.randf()>0.69:continue
		for d in shuffled(range(4)):
			var j=occupied.get(cells[i].pos+VECTORS[d],-1)
			if j<0 or j==spine or j==spine+1 or cells[i].links.has(d):continue
			connect_cells(i,j,d)
			if distances()[spine]<spine:
				cells[i].links.erase(d)
				cells[j].links.erase(REVERSE[d])
			else:
				loops+=1
				break
	# Shop, clinic and archive never take the place of a required fight.
	var leaves=[]
	for i in range(spine+1,cells.size()):
		if cells[i].links.size()==1:leaves.append(i)
		cells[i].layout=pick_excluding(range(8),[cells[cells[i].links.values()[0]].layout])
		cells[i].reward=pick(["charm","gun","credits","heart","charm","credits"])
		if rng.randf()<0.42:distort(cells[i])
	leaves=shuffled(leaves)
	if leaves.size()>1:
		leaves.erase(spine+1)
		leaves.push_front(spine+1)
	var special=[]
	if order==0 or rng.randf()<0.83:special.append("supply")
	if rng.randf()<0.73:special.append("archive")
	if rng.randf()<0.54:special.append("clinic")
	for label in special:
		if leaves.is_empty() or (leaves.size()==1 and leaves[-1]==spine+1 and label!="supply"):break
		var cell=cells[leaves.pop_back()]
		cell.kind=label
		cell.mutator=""
		cell.layout=9
		cell.reward=label
	var depth=distances()
	for i in cells.size():
		var cell=cells[i]
		cell.depth=depth[i]
		cell.seed=rng.randi_range(1,1999999999)
		cell.index=i
		cell.pressure=rng.randf_range(0.90,1.14) if i!=0 else 1.0
		cell.code="%s%02d" % [char(65+cell.pos.y+6),cell.pos.x+7]
	deal_rewards(order)
	deal_shapes()
	return cells

# Draw last so the sector graph, enemy seeds and loot stay reproducible.
# Deal both routes a share, including the regular launch lab in the budget.
func deal_shapes():
	var deck=[]
	for path in [range(spine),range(spine+1,cells.size())]:
		var candidates=[]
		for i in path:
			if cells[i].kind in ["combat","breach"]:candidates.append(i)
		var amount=floori(.3*candidates.size()+rng.randf())
		candidates.erase(0)
		candidates=shuffled(candidates)
		for j in amount:
			if deck.is_empty():deck=shuffled(SPECIAL)
			var shape=deck.pop_back()
			var index=candidates.back()
			for i in candidates:
				if not cells[i].links.values().any(func(n):return cells[n].get("shape","")==shape):
					index=i
					break
			cells[index].shape=shape
			candidates.erase(index)

static func has_instruments(cell:Dictionary) -> bool:
	if cell.kind in SAFE:return false
	if cell.kind=="boss":return cell.get("design",0)>0
	if cell.get("design",0)<2 or cell.kind=="continuum":return true
	match cell.get("shape","lab"):
		"reactor":return true
		"bridge","warehouse":return false
	return cell.index==0 or cell.layout in LAB_INSTRUMENTS

# Draw after layout and encounter seeds are final. Adding a side room can
# change where a reward lands, but cannot create a whole extra set of rolls.
# One research stop on the main path, sometimes one off it. Preserve
# the original layout RNG above so a familiar seed keeps its geometry.
func deal_rewards(order:int):
	var main=[]
	var side=[]
	var breaches=[]
	var medical=[]
	for c in cells:
		if c.kind not in ["combat","breach"] or (order==0 and c.index==0):continue
		if c.kind=="breach":breaches.append(c)
		elif c.reward=="heart":medical.append(c)
		c.reward="standard"
		var deck=main if c.index<spine else side
		deck.append(c)
	main=shuffled(main)
	side=shuffled(side)
	var study=main.pop_back()
	study.reward="charm"
	if rng.randf()<.52+.08*order:
		if order>=2 and study.kind=="breach" and rng.randf()<.35:
			study.reward="double"
		elif not side.is_empty():side.pop_back().reward="charm"
	for c in shuffled(medical):
		if c.reward=="standard":
			c.reward="heart"
			break
	for c in shuffled(breaches):
		if c.reward=="standard":
			c.reward="gold"
			break
	var direct=rng.randf()<.6
	if not place_cache(main if direct else side):
		place_cache(side if direct else main)

func place_cache(deck:Array) -> bool:
	for c in shuffled(deck):
		if c.reward=="standard" and c.kind=="combat":
			c.reward="gun"
			return true
	return false

func add_cell(coord:Vector2i) -> int:
	var id=cells.size()
	cells.append({"design":2,"pos":coord,"links":{},"layout":0,"kind":"combat","mutator":"","reward":"credits",
		"seen":false,"visited":false,"cleared":false,"loot":[],"shop":{},"claimed":false})
	occupied[coord]=id
	return id

func connect_cells(a:int,b:int,d:int):
	cells[a].links[d]=b
	cells[b].links[REVERSE[d]]=a

func shuffled(source:Array) -> Array:
	var result=source.duplicate()
	for k in range(result.size()-1,0,-1):
		var j=rng.randi_range(0,k)
		var prev=result[k]
		result[k]=result[j]
		result[j]=prev
	return result

func pick(source:Array):
	return source[rng.randi_range(0,source.size()-1)]

func pick_excluding(source:Array,exclude:Array):
	var pool=source.duplicate()
	for item in exclude:pool.erase(item)
	return pick(pool)

func neighbours(i:int) -> Array:
	var options=[]
	for d in 4:
		var p=cells[i].pos+VECTORS[d]
		if not occupied.has(p) and maxi(abs(p.x),abs(p.y))<=5:options.append(d)
	return options

func extend_path(i:int) -> bool:
	if i==spine:return true
	for d in shuffled(neighbours(i)):
		if i==0 and d==2:continue
		var coord=cells[i].pos+VECTORS[d]
		var j=add_cell(coord)
		connect_cells(i,j,d)
		if extend_path(j):return true
		occupied.erase(coord)
		cells.pop_back()
		cells[i].links.erase(d)
	return false

func branch(i:int):
	var directions=neighbours(i)
	if directions.is_empty():return
	if i==0 and directions.size()>1:directions.erase(2)
	var d=pick(directions)
	var j=add_cell(cells[i].pos+VECTORS[d])
	connect_cells(i,j,d)

func distort(cell:Dictionary):
	cell.kind="breach"
	cell.mutator=pick(MODS)
	cell.reward=pick(RARE)

func distances(start:int=0) -> Array:
	var depths=[]
	depths.resize(cells.size())
	depths.fill(-1)
	depths[start]=0
	var queue=[start]
	while not queue.is_empty():
		var index=queue.pop_front()
		for n in cells[index].links.values():
			if depths[n]<0:
				depths[n]=depths[index]+1
				queue.append(n)
	return depths

static func direction(d:int) -> Vector3:
	return Vector3(VECTORS[d].x,0,VECTORS[d].y)
