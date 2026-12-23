extends RefCounted

# The presentation, navigation, line of sight and collision all share this layout.
const EDGE = 17.0
var edge:=EDGE
var modern:=false
const START = Vector3(0,0,12.4)
const CEILING = 11.6
const EYE = 1.56
const BODY = 1.86
const RADIUS = 0.39
const MIN_PAD_DISTANCE = 11.0
var blocks: Array[AABB] = []
var styles: Array[String] = []
# Open service trenches block walking, but leave the firing lane clear.
var gaps: Array[AABB] = []
var footing: Array[AABB] = []
var shape:="lab"
var new_rigs:=false
var pads: Array[Vector3] = []
var gates: Array[Vector3] = []
var spawns: Array[Vector3] = []
const Sector=preload("res://game/sector.gd")
var nav = AStarGrid2D.new()
var fixtures: Array = []
var start:=START
var gate_to_sector:=Vector3.ZERO
var service:=Vector3.ZERO
var rng=RandomNumberGenerator.new()
var style_seed:=1
var orientation:=0
var zone:=0
var layout:=0
var small_room:=false
var systems:Array=[]

func configure(run):
	zone=run.zone()
	layout=run.layout
	style_seed=run.stage_seed(3)
	rng.seed=style_seed
	orientation=rng.randi_range(0,3)
	# Existing station checkpoints retain the footprint in which they were
	# recorded. Newly generated sectors use the wider architectural kit.
	modern=run.cell().get("design",0)>0
	new_rigs=run.cell().get("design",0)>=2
	var first=run.at==0 and run.sector==0
	if run.endless:
		edge=25.0
		start=Vector3(0,0,15.2)
		arena_lab(run)
		sockets()
		return
	if modern:
		if run.is_safe():edge=12.0
		elif run.is_boss():edge=19.0
		elif not first:
			edge=[17.,18.,19.,18.,19.,20.,17.,19.][layout]
			if run.cell().kind=="breach":edge+=1.0
			shape=run.cell().get("shape","lab")
			if shape!="lab":edge=(22. if shape=="warehouse" else 20.)+float(layout%2)
	start=Sector.direction(run.entry)*(edge-3.55)
	for door in run.choices:gates.append(Sector.direction(door.dir)*(edge-0.78))
	if run.is_safe():
		small_room=true
		service=Vector3.ZERO
		cover(0,0,3.8,3.8,4.145,"service")
		for i in 4:
			var p=Vector2(7.7,7.7).rotated(i*PI*0.5)
			cover(p.x,p.y,5.1,5.1,7.6,"pillar")
		start=Sector.direction(run.entry)*minf(edge-4.31,9.1)
		build_nav()
		return
	if run.is_boss():
		gate_to_sector=-Sector.direction(run.entry)*(edge-0.78)
		for i in 4:
			var p=Vector2(rng.randf_range(8.8,10.4),rng.randf_range(8.7,10.3)).rotated(i*PI*0.5)
			var size=Vector2(rng.randf_range(3.2,4.2),2.2)
			if i%2==orientation%2:size=Vector2(size.y,size.x)
			cover(p.x,p.y,size.x,size.y,2.7 if i%2==0 else 1.28)
		for i in [0,2]:
			var p=Vector2(13.2,4.7).rotated((i+orientation)*PI*0.5)
			add_pad(p)
		if modern:
			for i in [-1,1]:
				var p=Vector2(5.9*i,13.8*i).rotated(orientation*PI*0.5)
				device(p,3.08,0.89,i>0)
	else:
		match shape:
			"bridge":bridge(run.cell())
			"warehouse":warehouse()
			"reactor":reactor()
			_:generate_lab(run)
	if modern:
		instrument_cases(first)
		finish_pads()
	sockets()

func sockets():
	# Stable perimeter and interior spawn candidates. Keep the whole body
	# of an elite inside the shell and out of jump pads and solid props.
	for i in 4:
		for pt in [Vector2(edge-2.5,0),Vector2(edge-2.5,5.6),Vector2(edge-2.5,edge-2.5),
				Vector2(6.7,edge-2.5),Vector2(8.1,-3.9),Vector2(5.2,5.7),Vector2(3.3,9.1),
				Vector2(-5.3,edge-2.6),Vector2(10.2,5.7),Vector2(6.3,0.3)]:
			var p=pt.rotated(i*PI*0.5)
			var v=Vector3(p.x,0,p.y)
			if free_point(v,1.22) and not on_pad(v):spawns.append(v)
	build_nav()

func device(p:Vector2,size:float,y:float,hot:bool):
	cover(p.x,p.y,size,size,y,"experiment")
	var rad=size*0.445
	fixtures.append({"p":Vector3(p.x,y+rad*0.9+0.38,p.y),"size":size,"top":y,"r":rad,
		"base":Vector3(p.x,0,p.y),"hot":hot,"index":fixtures.size(),"edge":edge})

func arena_lab(run):
	# A deliberately open central disc for the five-wave guardian cadence.
	# Keep the four plinths, with opposing instruments and one of each polarity.
	var flip=1 if orientation%2==0 else -1
	for i in 4:
		var a=PI/2*i
		var socket=Vector2(17.2,7.4*flip).rotated(a)
		if i%2==0:device(socket,3.22,.85,i==0)
		else:cover(socket.x,socket.y,3.22,3.22,.85,"bench")
		var b=Vector2(12.4,-9.6*flip).rotated(a)
		var size=Vector2(4.4,2.2) if i%2==0 else Vector2(2.2,4.4)
		cover(b.x,b.y,size.x,size.y,1.19 if i%2==0 else 2.45,"bench" if i%2==0 else "bank")
		add_pad(Vector2(7.2,-4.5*flip).rotated(a))
		var p=Vector2(19.51,19.51).rotated(a)
		cover(p.x,p.y,3.39,3.39,5.9,"tower")

func bulkheads():
	# Working observation pods take chunks out of the square footprint.
	# Their position and depth vary with the type and bearing of the lab.
	var sides=[[0,2],[0,1,3],[1,3],[0,1,2,3],[0,2],[1,2],[0,1],[0,2,3]][layout]
	for d in sides:
		var side=(orientation+d)%4
		var width=rng.randf_range(4.9,7.2)
		var depth=rng.randf_range(3.2,6.1)
		var p=Vector2(edge-width*0.5,edge-depth*0.5).rotated(side*PI*0.5)
		var size=Vector2(width,depth) if side%2==0 else Vector2(depth,width)
		cover(p.x,p.y,size.x,size.y,rng.randf_range(5.7,8.33),"gallery")

func instrument_cases(first:bool):
	var deck=["bench","block","bank","block","bench","block","bank","gimbal"]
	var ix=0
	for i in styles.size():
		if styles[i]=="block":
			if first:styles[i]=["block","bank","block","bank"][ix]
			else:styles[i]=deck[(ix+orientation+layout)%deck.size()]
			if styles[i]=="gimbal" and blocks[i].size.y<2:styles[i]="bench"
			ix+=1
		elif styles[i]=="pillar" and (first or i%3!=0):styles[i]="tower"

func finish_pads():
	if pads.size()>=2:return
	# The random samples can be crowded out by a long apparatus. Protect a
	# reliable outer lane on each wall and fill any missing lift sockets.
	for side in 4:
		for a in [5.4,-5.4,8.4,-8.4]:
			var p=Vector2(a,edge-1.95).rotated(side*PI/2)
			if not free_point(Vector3(p.x,0,p.y),1.69):continue
			if add_pad(p) and pads.size()>=2:return

func arrange(p:Vector2) -> Vector2:
	return p.rotated(orientation*PI*0.5)

func module(x:float,z:float,w:float,d:float,h:float,style:String):
	var p=arrange(Vector2(x,z))
	var size=Vector2(w,d) if orientation%2==0 else Vector2(d,w)
	cover(p.x,p.y,size.x,size.y,h,style)

func bridge(cell:Dictionary):
	# Face the first connected bank, even on a return visit through a
	# different door. Only side exits need a flanking maintenance walk.
	orientation=cell.links.keys()[0]
	var half_span=rng.randf_range(6.6,7.6)
	var half_width=rng.randf_range(4.2,5.1)
	var tall_side=1 if rng.randi()%2 else -1
	for s in [-1,1]:
		var side=(orientation+(1 if s==1 else 3))%4
		var stop=edge-(6.4 if cell.links.has(side) else 0.)
		var p=arrange(Vector2(s*(half_width+stop)*.5,0))
		var size=Vector2(stop-half_width,half_span*2.)
		if orientation%2:size=Vector2(size.y,size.x)
		var extent=Vector3(size.x,CEILING,size.y)
		gaps.append(AABB(Vector3(p.x,CEILING*.5,p.y)-extent*.5,extent))
		# Low ballistic cover on one shoulder and a full-height cabinet
		# on the other. The central crossing is a full dash wide.
		module(tall_side*s*6.6,s*(half_span+3.3),5.4,2.1,2.52,"bank")
		module(-tall_side*s*6.8,s*(half_span+2.25),5.9,2.05,1.22,"bench")
		module(-tall_side*s*13.6,s*14.1,3.8,3.1,3.8,"tower")
		add_pad(arrange(Vector2(tall_side*s*13.5,s*(half_span+3.8))))
		for x in [-15.,-10.7,-3.15,3.15,10.7,15.]:
			var q=arrange(Vector2(x,s*(edge-3.9)))
			var v=Vector3(q.x,0,q.y)
			if free_point(v,1.22) and not on_pad(v):spawns.append(v)

func warehouse():
	# Interrupted rows with a broad cross aisle, long sightlines down
	# the middle and at least five metres between opposing rack faces.
	var offset=rng.randf_range(-.65,.65)
	for s in [-1,1]:
		for t in [-1,1]:
			var outer=s==t
			module(s*5.7,t*(9.6+offset),3.1,9.3 if outer else 10.6,rng.randf_range(4.8,6.1),"rack")
			module(s*14.1,t*(9.7-offset),3.2,10.5 if outer else 8.8,rng.randf_range(4.2,5.7),"rack")
		module(s*10.,s*17.6,4.42,2.3,1.23,"bench")
		module(s*18.6,-s*6.1,2.,4.,1.31,"block")
		add_pad(arrange(Vector2(s*10.,-s*13.6)))

func reactor():
	# Both instruments are on the ring, offset from the axial doorways.
	# The moving parts stay inside a fixed, full-height containment case.
	var radius=rng.randf_range(7.3,8.35)
	for s in [-1,1]:
		device(arrange(Vector2(radius*s,7.75*s)),3.78,.91,s==1)
	cover(0,0,8.6,8.6,CEILING,"reactor")
	for s in [-1,1]:
		module(8.8*s,-8.2*s,5.4,2.35,1.23,"bench")
		module(-14.*s,5.45*s,2.33,4.,2.74,"bank")
		add_pad(arrange(Vector2(5.1*s,-13.7*s)))
		for t in [-1,1]:
			module(s*(edge-3.75),t*(edge-3.75),7.5,7.5,7.2,"gallery")

func generate_lab(run):
	var first=run.at==0 and run.sector==0
	if first:orientation=0
	var centers=[]
	# The main experiment and the distribution of cover change separately.
	# Each experiment has a real action in combat, shared by every weapon.
	match layout:
		0:centers=[Vector2(0,-1.7 if first else 0)]
		1:centers=[Vector2(5.8,0),Vector2(-5.8,0)]
		2:centers=[Vector2(-4.3,4.3),Vector2(4.3,-4.3)]
		3:centers=[Vector2(0,-6.8),Vector2(0,6.8)]
		4:centers=[Vector2(0,0)]
		5:centers=[Vector2(0,-6.1),Vector2(-5.9,4.2),Vector2(5.9,4.2)]
		6:centers=[Vector2(-7.3,-4.0),Vector2(7.3,4.0)]
		7:centers=[Vector2(0,rng.randf_range(-4.0,4.0))]
	var equipped=Sector.has_instruments(run.cell())
	if zone==2 and centers.size()==1:centers=[Vector2(-5,0),Vector2(5,0)]
	if new_rigs and zone==5 and equipped and centers.size()!=2:centers=[Vector2(-6,-4),Vector2(6,4)]
	var hot=rng.randi_range(0,1)
	for i in centers.size():
		var p=arrange(centers[i])
		if not first:p+=Vector2(rng.randf_range(-0.74,0.74),rng.randf_range(-0.74,0.74))
		var size=5.0 if centers.size()==1 else (3.15 if centers.size()>2 else 3.75)
		if not first:size*=rng.randf_range(0.88,1.04)
		var y=1.03 if centers.size()==1 else 0.88
		# Keep the third plinth as cover so seeded layouts retain their footprint.
		if equipped and i<2:device(p,size,y,(i+hot)%2==0)
		elif equipped:cover(p.x,p.y,size,size,y,"bench")
		elif layout!=4:cover(p.x,p.y,size,size,1.21,"block")
	if not first and modern:bulkheads()
	# Furniture can occupy floor sockets or random positions in a band.
	# Protect approaches at every wall and keep room to strafe around props.
	var amount=rng.randi_range(6,10)-centers.size()/2+roundi(edge-EDGE)
	var pattern=rng.randi_range(0,3)
	if first:
		for s in [-1,1]:
			cover(s*rng.randf_range(5.2,6.15),rng.randf_range(4.8,6.7),3.1,2.1,1.19)
			cover(s*rng.randf_range(10.3,11.3),rng.randf_range(-6,-4),2.8,2.6,2.47)
			cover(s*11.8,10.15,2.35,2.35,5.7,"pillar")
		amount=0
	for k in amount:
		for attempt in 42:
			var a=(k%4)*PI/2+0.24+rng.randf_range(0,1.0)
			var v=Vector2.from_angle(a)*rng.randf_range(6.3,edge-2.55)
			if pattern==0:v=Vector2(roundf(v.x/2.5)*2.5,roundf(v.y/2.5)*2.5)
			if pattern==1 and k%2==1 and attempt<4:
				var prior=blocks.back().get_center()
				v=Vector2(-prior.x,-prior.z)
			if pattern==2 and attempt<8:v=arrange(Vector2(signf(v.x)*rng.randf_range(5,9),v.y))
			var tall=rng.randf()<0.26 and k>0 and v.length()>7.1
			var w=rng.randf_range(2.2,3.5) if tall else rng.randf_range(2.1,5.7)
			var h=w if tall else rng.randf_range(1.7,2.8)
			if (k+orientation)%2==1:
				var tmp=w
				w=h
				h=tmp
			if not fits(v,w,h,2.76):continue
			var height=rng.randf_range(4.65,7.5) if tall else (rng.randf_range(1.07,1.44) if k%3!=1 else rng.randf_range(2.37,2.81))
			cover(v.x,v.y,w,h,height,"pillar" if tall else "block")
			break
	var n=2+int(zone==3)+int(rng.randf()<0.47)
	if first:
		add_pad(Vector2(-11.8,1.6))
		add_pad(Vector2(11.8,1.6))
	else:
		for k in n:
			for attempt in 30:
				var v=Vector2.from_angle((k+rng.randf())*TAU/n)*rng.randf_range(5.2,14.4)
				if not fits(v,2.95,2.95,0.28):continue
				if add_pad(v):break

func fits(v:Vector2,w:float,d:float,padding:float) -> bool:
	var x=absf(v.x)+w*0.5
	var z=absf(v.y)+d*0.5
	if maxf(x,z)>edge-3.75:return false
	if (x>edge-7.25 and absf(v.y)-d*0.5<2.8) or (z>edge-7.25 and absf(v.x)-w*0.5<2.8):return false
	var check=AABB(Vector3(v.x-w*0.5,0,v.y-d*0.5),Vector3(w,5,d))
	for box in blocks:
		if box.grow(padding).intersects(check):return false
	return true

func add_pad(v:Vector2) -> bool:
	var p=Vector3(v.x,0,v.y)
	for other in pads:
		if p.distance_to(other)<MIN_PAD_DISTANCE:return false
	pads.append(p)
	return true

# Small projectile sweeps account for most rays in a late arena.
# Each cell holds every original AABB within a padded neighbourhood,
# preserving contact order and the full ray algorithm for long shots.
const CELL=2.0
const PAD=1.25
const ACROSS=28
var nearby=[]
var indexed_count:=-1

func index_cover():
	indexed_count=blocks.size()
	nearby.clear()
	for i in ACROSS*ACROSS:nearby.append([])
	for b in blocks:
		var reach=b.grow(PAD+.001)
		var x0=maxi(0,floori(reach.position.x/CELL)+ACROSS/2)
		var x1=mini(ACROSS-1,floori(reach.end.x/CELL)+ACROSS/2)
		var z0=maxi(0,floori(reach.position.z/CELL)+ACROSS/2)
		var z1=mini(ACROSS-1,floori(reach.end.z/CELL)+ACROSS/2)
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):nearby[z*ACROSS+x].append(b)

func candidates(p:Vector3,reach:float) -> Array:
	if reach>PAD or blocks.size()!=indexed_count:return blocks
	var x=floori(p.x/CELL)+ACROSS/2
	var z=floori(p.z/CELL)+ACROSS/2
	if x<0 or x>=ACROSS or z<0 or z>=ACROSS:return blocks
	return nearby[z*ACROSS+x]

func build_nav():
	index_cover()
	if not gaps.is_empty():footing=blocks+gaps
	var bound=int(edge)-1
	nav.region = Rect2i(-bound,-bound,bound*2+1,bound*2+1)
	nav.cell_size = Vector2.ONE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for x in range(-bound,bound+1):
		for z in range(-bound,bound+1):
			if not free_point(Vector3(x,0,z),1.04):
				nav.set_point_solid(Vector2i(x,z))

func cover(x:float,z:float,w:float,d:float,h:float,style:String="block"):
	blocks.append(AABB(Vector3(x-w/2.0,0,z-d/2.0),Vector3(w,h,d)))
	styles.append(style)

func free_point(pos:Vector3,r:float) -> bool:
	if maxf(absf(pos.x),absf(pos.z)) > edge-r:
		return false
	if pos.y<.15 and over_gap(pos,r):return false
	for b in blocks:
		if pos.y>=b.end.y-0.01:
			continue
		if pos.x>b.position.x-r and pos.x<b.end.x+r and pos.z>b.position.z-r and pos.z<b.end.z+r:
			return false
	return true

func over_gap(p:Vector3,r:float=0.) -> bool:
	for b in gaps:
		if p.x>b.position.x-r and p.x<b.end.x+r and p.z>b.position.z-r and p.z<b.end.z+r:return true
	return false

func walk_clear(a:Vector3,b:Vector3,r:float) -> bool:
	for gap in gaps:
		if gap.grow(r).intersects_segment(a,b)!=null:return false
	return clear(a,b,r)

func on_pad(p:Vector3) -> bool:
	for pad_pos in pads:
		if (p-pad_pos).length_squared()<2.37:
			return true
	return false

func floor_at(p:Vector3,r:float=0.01) -> float:
	for b:AABB in candidates(p,r):
		if p.x>b.position.x-r and p.x<b.end.x+r and p.z>b.position.z-r and p.z<b.end.z+r:
			return b.end.y
	return 0.0

# Vector3 components use 32-bit precision. A small allowance keeps the
# second axis from treating a rounded contact on the first as penetration.
const TOUCH=0.00004

func move_pilot(pos:Vector3,delta:Vector3) -> Vector3:
	# Field forces and steering must agree while descending into an updraft.
	return move(pos,delta,RADIUS,pos.y>.60 or over_gap(pos,RADIUS-.002))

func move(pos:Vector3, delta:Vector3, r:float, airborne:bool=false) -> Vector3:
	# Clip the entire sweep against the approached face, preserving the
	# tangent. This also covers a large single-tick field push or rebound.
	var p=pos
	var limit=edge-r
	var barriers=blocks if gaps.is_empty() or airborne else footing
	p.x=clampf(pos.x+delta.x,-limit,limit)
	for b:AABB in barriers:
		if p.y>=b.end.y-.005 or p.z<=b.position.z-r+TOUCH or p.z>=b.end.z+r-TOUCH:continue
		var left=b.position.x-r
		var right=b.end.x+r
		if pos.x<=left+TOUCH:p.x=minf(p.x,left)
		elif pos.x>=right-TOUCH:p.x=maxf(p.x,right)
		elif p.x>left and p.x<right:
			# A flier can descend into low furniture. Use only a free face.
			if right>limit or (left>=-limit and pos.x-left<right-pos.x):p.x=left
			else:p.x=right
	p.z=clampf(pos.z+delta.z,-limit,limit)
	for b:AABB in barriers:
		if p.y>=b.end.y-.005 or p.x<=b.position.x-r+TOUCH or p.x>=b.end.x+r-TOUCH:continue
		var front=b.position.z-r
		var rear=b.end.z+r
		if pos.z<=front+TOUCH:p.z=minf(p.z,front)
		elif pos.z>=rear-TOUCH:p.z=maxf(p.z,rear)
		elif p.z>front and p.z<rear:
			if rear>limit or (front>=-limit and pos.z-front<rear-pos.z):p.z=front
			else:p.z=rear
	return p

func clear(a:Vector3,b:Vector3,r:float=0.0) -> bool:
	for obstacle:AABB in blocks:
		if r!=0.:obstacle=obstacle.grow(r)
		if obstacle.intersects_segment(a,b) != null:
			return false
	return true

func trace(p:Vector3,dir:Vector3,limit:float=75.0,r:float=0.0) -> float:
	# Exact segment distance, including the backstop and the arena ceiling.
	var t = limit
	if absf(dir.x)>0.00001:
		t = minf(t,((edge-r)*signf(dir.x)-p.x)/dir.x)
	if absf(dir.z)>0.00001:
		t = minf(t,((edge-r)*signf(dir.z)-p.z)/dir.z)
	if dir.y < -0.00001:
		t = minf(t,(r-p.y)/dir.y)
	elif dir.y > 0.00001:
		t = minf(t,(CEILING-r-p.y)/dir.y)
	var possible=candidates(p,absf(t)+r) if dir.length_squared()<=1.0001 else blocks
	if possible.is_empty():return maxf(t,0.)
	var end=p+dir*t
	for b:AABB in possible:
		if r!=0.:b=b.grow(r)
		var hit=b.intersects_segment(p,end)
		if hit != null:
			t = minf(t,p.distance_to(hit))
			end=p+dir*t
	return maxf(t,0.0)

func waypoint(start:Vector3,finish:Vector3,r:float) -> Vector3:
	var a = Vector3(start.x,0.3,start.z)
	var b = Vector3(finish.x,0.3,finish.z)
	if walk_clear(a,b,r):
		return b
	var from = nearest_cell(a)
	var to = nearest_cell(b)
	var path = nav.get_point_path(from,to,true)
	for j in range(mini(7,path.size()-1),0,-1):
		var next = Vector3(path[j].x,0.3,path[j].y)
		if j == 1 or walk_clear(a,next,r*0.96):
			return next
	return Vector3(from.x,0.3,from.y)

func nearest_cell(p:Vector3) -> Vector2i:
	var cell = Vector2i(roundi(p.x),roundi(p.z)).clamp(nav.region.position,nav.region.end-Vector2i.ONE)
	if not nav.is_point_solid(cell):
		return cell
	var best = cell
	var best_d := INF
	for x in range(-4,5):
		for z in range(-4,5):
			var q = cell+Vector2i(x,z)
			if not nav.is_in_boundsv(q) or nav.is_point_solid(q):
				continue
			var d = Vector2(p.x,p.z).distance_squared_to(q)
			if d<best_d:
				best_d=d
				best=q
	return best
