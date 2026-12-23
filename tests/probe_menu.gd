extends "res://ui/screens.gd"

# QA-only subclass. Record the canvas where players actually see each
# line, including the requested maximum width and any downscaling.
var labels=[]
var issues=[]
var tiny=[]
var clipped=[]
var watch=false
var painted:=0

func _draw():
	if not main or not visible:return
	labels.clear()
	issues.clear()
	tiny.clear()
	clipped.clear()
	painted+=1
	super._draw()
	if not watch or main.change_key or main.message_life>0:return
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
