extends "res://ui/subtitles.gd"

# Track the actual speech panel rather than predicting its dimensions from
# the speaker. Test the final transformed panel alongside the real menu.
var panel:=Rect2()
var small=[]
var visible_line=""

func _draw():
	panel=Rect2()
	small.clear()
	visible_line=""
	super._draw()

func plate_cut(r:Rect2,c,cut:float=12,stroke=TRANSPARENT,wide:float=1.0):
	panel=r
	super.plate_cut(r,c,cut,stroke,wide)

func bold(p:Vector2,t,sz:int=24,c=MILK,align:int=0,w:float=0):
	visible_line=str(t)
	var extent=heavy.get_string_size(visible_line,0,-1,sz)
	if w>0 and extent.x>w:
		var shrunken=maxi(10,int(sz*w/extent.x))
		if shrunken<16:small.append(visible_line+" at "+str(shrunken))
	super.bold(p,t,sz,c,align,w)
