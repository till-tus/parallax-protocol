extends "res://ui/hud.gd"

# Additional checks on dense, discovered charts and guardian reveals.
# Only inspect the fixed instruments. Stacked hit numbers in the world
# are deliberately transient and are checked with a separate volley.
var labels=[]
var issues=[]
var tiny=[]
var clipped=[]
var watch=false
var painted:=0
var bounds=[]
var map_marks=[]
var rooms:=0
var map_bounds:=Rect2()

func _draw():
	if not main or not g or not camera or not visible:return
	labels.clear()
	bounds.clear()
	map_marks.clear()
	rooms=0
	map_bounds=Rect2()
	issues.clear()
	tiny.clear()
	clipped.clear()
	painted+=1
	# Force retained commands to be reissued for this measurement. The
	# children finish drawing after the main HUD in the same frame.
	invalidate_readouts()
	super._draw()

func check_layout():
	if not watch:return
	for i in labels.size():
		var ink=labels[i]
		var rect=ink.r
		if not full.grow(1.0).encloses(rect):
			issues.append("edge %s %s"%( [ink.t,str(rect)] ))
		for j in i:
			var other=labels[j]
			if not other.r.intersects(rect):continue
			var overlap=other.r.intersection(rect)
			if overlap.size.x>=2.4 and overlap.size.y>=2.9:
				issues.append("%s / %s (%.1f x %.1f)"%[ink.t,other.t,overlap.size.x,overlap.size.y])
	for r in bounds:
		if not full.grow(1.5).encloses(r):issues.append("instrument outside safe area "+str(r))
	for r in map_marks:
		if not map_bounds.encloses(r):issues.append("chart cuts a room "+str(r))

func plate_cut(r:Rect2,c,cut:float=12,stroke=TRANSPARENT,wide:float=1.0):
	bounds.append(r)
	super.plate_cut(r,c,cut,stroke,wide)

func shell_rect(r:Rect2,tint,cut:float=12.,opacity:float=1.):
	bounds.append(r)
	super.shell_rect(r,tint,cut,opacity)

func make_panel() -> Readout:
	return ProbePanel.new()

class ProbePanel extends "res://ui/readout.gd":
	var chart:=false
	func minimap(p:Vector2):
		chart=true
		super.minimap(p)
		chart=false

	func card(r:Rect2,c=DARK,radius:int=24,stroke=TRANSPARENT,thick:int=0,skew:float=0.0):
		if chart and radius==4:hud.rooms+=1
		super.card(r,c,radius,stroke,thick,skew)

	func heading(here:Vector2,radius:float):
		hud.rooms+=1
		hud.map_marks.append(Rect2(here-Vector2.ONE*radius,Vector2.ONE*radius*2.))
		super.heading(here,radius)

	func credit_indicator(p:Vector2):
		chart=not run.endless
		super.credit_indicator(p)
		chart=false

	func icon(p:Vector2,id:String,r:float,c=MILK):
		if chart:hud.map_marks.append(Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r))
		super.icon(p,id,r,c)

	func plate_cut(r:Rect2,c,cut:float=12,stroke=TRANSPARENT,wide:float=1.0):
		hud.bounds.append(r)
		super.plate_cut(r,c,cut,stroke,wide)

	func shell_rect(r:Rect2,tint,cut:float=12.,opacity:float=1.):
		hud.bounds.append(r)
		if chart:hud.map_bounds=r
		super.shell_rect(r,tint,cut,opacity)

	func txt(p:Vector2,t,sz:int=32,c=MILK,align:int=0,edge:int=0,outline=INK,body:bool=false,w:float=0.0):
		hud.sample(p,t,sz,c,align,body_font if body else DISPLAY,w)
		super.txt(p,t,sz,c,align,edge,outline,body,w)

	func lettering(p:Vector2,t,sz:int,c=MILK,align:int=0,font=null,limit:float=0.0,outline:int=0):
		hud.sample(p,t,sz,c,align,font if font else MONO,limit)
		super.lettering(p,t,sz,c,align,font,limit,outline)

	func spaced(p:Vector2,t:String,sz:int,c,tracking:float=3.0,align:int=0,font=null):
		hud.sample(p,t,sz,c,align,font if font else heavy,0.,tracking)
		super.spaced(p,t,sz,c,tracking,align,font)

	func paragraph(p:Vector2,t:String,width:float,sz:int=23,c=PALE,center:bool=false,spacing:int=5,max_lines:int=5):
		var n=super.paragraph(p,t,width,sz,c,center,spacing,max_lines)
		if n>max_lines:hud.issues.append("cut paragraph %d of %d lines %s"%[max_lines,n,t])
		return n

func sample(p,t,sz,c,align,font,limit,tracking=0.):
	if not watch or str(t).is_empty() or hex(c).a<.2:return
	var value=str(t)
	var extent=font.get_string_size(value,0,-1,sz)
	var actual=sz
	var width=extent.x
	if limit>0 and extent.x>limit:
		actual=maxi(10,int(sz*limit/extent.x))
		width=font.get_string_size(value,0,-1,actual).x
	if actual<14 and sz>=14 or actual<sz*.75:
		tiny.append("%s %d -> %d"%[value,sz,actual])
	if limit>0 and width>limit+4:clipped.append("%s %d > %d"%[value,width,limit])
	width+=tracking*(value.length()-1)
	# Typical ink body. Exclude font cap padding and external leading.
	var asc=.725*actual
	var desc=.165*actual
	var rect=Rect2(p.x-width*align*.5,p.y-asc,width,asc+desc)
	labels.append({"t":value,"r":rect,"sz":actual})

func txt(p:Vector2,t,sz:int=32,c=MILK,align:int=0,edge:int=0,outline=INK,body:bool=false,w:float=0.0):
	sample(p,t,sz,c,align,body_font if body else DISPLAY,w)
	super.txt(p,t,sz,c,align,edge,outline,body,w)

func lettering(p:Vector2,t,sz:int,c=MILK,align:int=0,font=null,limit:float=0.0,outline:int=0):
	sample(p,t,sz,c,align,font if font else MONO,limit)
	super.lettering(p,t,sz,c,align,font,limit,outline)

func spaced(p:Vector2,t:String,sz:int,c,tracking:float=3.0,align:int=0,font=null):
	sample(p,t,sz,c,align,font if font else heavy,0.,tracking)
	super.spaced(p,t,sz,c,tracking,align,font)

func paragraph(p:Vector2,t:String,width:float,sz:int=23,c=PALE,center:bool=false,spacing:int=5,max_lines:int=5):
	var n=super.paragraph(p,t,width,sz,c,center,spacing,max_lines)
	if n>max_lines:issues.append("cut paragraph %d of %d lines %s"%[max_lines,n,t])
	return n
