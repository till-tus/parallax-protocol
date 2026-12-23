extends "res://ui/paint.gd"

var previous:=""
func _process(_delta):
	if not main:return
	var label=main.audio.radio.line+main.phase+str(main.profile.config.subtitles,main.profile.config.ui_scale,size)
	if previous!=label:
		previous=label
		queue_redraw()

func _draw():
	if not main or not main.profile.config.subtitles:return
	var radio=main.audio.radio
	if radio.line.is_empty() or main.phase not in ["crew","lost","win","settings"]:return
	begin()
	var name_tag=radio.who.to_upper()
	var label=radio.line
	var col=ICE if name_tag=="MERIDIAN" else C.HEROES[main.selected_hero].light
	var text_size=20
	var name_size=16
	var w=heavy.get_string_size(label,0,-1,text_size).x
	var tagw=MONO.get_string_size(name_tag,0,-1,name_size).x
	var width=minf(985,w+tagw+78)
	var center=Vector2(800,full.end.y-51)
	match main.phase:
		"crew":
			center=Vector2(1164,531)
			width=minf(width,685)
		"win","lost":
			center=Vector2(1181,692)
			width=minf(width,648)
		"settings":center=Vector2(800,743)
	var r=Rect2(center-Vector2(width*.5,22),Vector2(width,44))
	plate_cut(r,Color("071226ed"),10,alpha(col,.47),1.0)
	var p=r.position+Vector2(19,28)
	mono(p,name_tag,name_size,col)
	line(p+Vector2(tagw+16,-16),p+Vector2(tagw+16,4),alpha(col,.74),1.5)
	bold(p+Vector2(tagw+32,1),label,text_size,MILK,0,width-tagw-68)
