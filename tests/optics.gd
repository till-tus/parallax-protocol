extends SceneTree
# Confirm ray clearance against the actual generated obstacles, other displays
# and the door margins over a family of sectors and wave arenas.
const Optics=preload("res://world/optics.gd")
const Run=preload("res://game/run.gd")
const Arena=preload("res://game/arena.gd")
var checked=0
var count=0
var samples=0
var fails={}
var context
var sizes={}
var worst=0.
var close=0
var align=1.
var per_layout={}

func check(test:bool,label:String):
	checked+=1
	if test:return
	if fails.get(label,0)<4:print("Fail ",label," ",context)
	fails[label]=fails.get(label,0)+1

func inspect(run):
	var a=Arena.new()
	a.configure(run)
	if a.fixtures.is_empty():return
	var plan=Optics.route(a)
	check(plan.size()==a.fixtures.size(),"missing prism")
	var used=[]
	count+=1
	sizes[a.edge]=sizes.get(a.edge,0)+1
	per_layout[run.layout]=per_layout.get(run.layout,0)+1
	for f in a.fixtures:
		var path=plan[f.index]
		worst=maxf(worst,path.cost)
		var contacts=[]
		for j in 2:
			var port=path.ports[j]
			var wall=port.p
			var h=wall-Vector3.UP*wall.y
			var tangent=port.out.cross(Vector3.UP)
			context="%d i%d l%d r%.1f train%d p%s to %s cost %.2f"%[run.code,run.at,run.layout,a.edge,f.index,str(f.p),str(wall),path.cost]
			check(absf(h.dot(port.out)-a.edge)<.00001,"wall")
			check(absf(h.dot(tangent))>3.74*a.edge/17.,"signage")
			for socket in used:check(h.distance_to(socket)>2.4,"port overlap")
			used.append(h)
			var y=-.034 if j==0 else -.121
			var side=(j*2-1)
			var gimbal=wall-port.out*.637
			for i in [-1,0,1]:
				var angle=path.yaw-.062+.061*i
				var pt=Vector3(side*(1.04-y)/1.82,y,.04)*f.r
				var hit=f.p+pt.rotated(Vector3.UP,angle)+Vector3.UP*(.086*i)
				var d=hit.direction_to(gimbal)
				align=minf(align,d.dot(port.out))
				var lens=gimbal-d*.424
				samples+=1
				var body_axis=Vector3.RIGHT.rotated(Vector3.UP,angle)*side
				check(body_axis.dot(d)>.14,"reverse refraction")
				check(port.out.dot(d)>.37,"gimbal angle")
				for k in a.blocks.size():
					var b=a.blocks[k]
					if b.size.y<1.6:continue
					var p=b.grow(.15).intersects_segment(hit,lens)
					check(p==null,"occluded")
					if b.grow(.62).intersects_segment(hit,lens)!=null:close+=1
				for other in a.fixtures:
					if other.index==f.index:continue
					var near=Geometry3D.get_closest_point_to_segment(other.p,hit,lens)
					check(near.distance_to(other.p)>other.r*.9,"prism crossing")
					if i==0:contacts.append(hit)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args.size()>0 else 64
	for j in n:
		var r=Run.new()
		r.start(392855+j*719,0,j%3,false)
		for i in r.cells.size():
			r.enter_cell(i,r.cells[i].links.keys()[0])
			inspect(r)
		r.endless=true
		inspect(r)
	print("Optics ",checked," checks ",count," rooms ",samples," rays min normal alignment ",align," max cost ",worst," near cover ",close," rooms by size ",sizes," layouts ",per_layout," failed ",fails)
	quit(0 if fails.is_empty() else 1)
