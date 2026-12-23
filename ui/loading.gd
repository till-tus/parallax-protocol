extends Control

# Loaded before the main script, its dependent scenes and the player's save.
# Keep this canvas independent of the menu, audio bank and 3D renderer.
const LOGOTYPE=preload("res://assets/fonts/Orbitron.ttf")
const MONO=preload("res://assets/fonts/IBMPlexMono.ttf")
const PAPER=Color("fff3dc")
const GOLD=Color("ffcc80")
const TEAL=Color("6bf4df")
const NIGHT=Color("060d1d")
var title:FontVariation
var heading:=""
var status:="Loading station"
var step:=0
var motion:=1.
var elapsed:=0.
var headless:=DisplayServer.get_name()=="headless"

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	title=FontVariation.new()
	title.base_font=LOGOTYPE
	title.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):835.}

func begin(label:String,amount:float):
	heading=label
	motion=amount
	modulate.a=1.
	elapsed=0.
	show()

func report(message:String,index:int):
	status=message
	step=index
	queue_redraw()
	# The caption must actually be on screen before the main-thread work.
	if not headless:await RenderingServer.frame_post_draw
	await get_tree().process_frame

func finish():
	# Let both the world and the independent first-person viewport present
	# their initial frames behind the opaque layer before accepting input.
	if not headless:await RenderingServer.frame_post_draw
	await report("Ready",5)
	if motion>0. and not headless:
		var fade=create_tween()
		fade.tween_property(self,"modulate:a",0.,.16*motion).set_trans(Tween.TRANS_SINE)
		await fade.finished
	hide()

func _process(dt):
	if visible and motion>0:
		elapsed+=minf(dt,.06)*motion
		queue_redraw()

func centered(font:Font,label:String,y:float,sz:int,tint:Color):
	draw_string(font,Vector2(-550,y),label,HORIZONTAL_ALIGNMENT_CENTER,1100,sz,tint)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	var unit=minf(size.x/1600.,size.y/900.)
	draw_set_transform(size*.5,0,Vector2.ONE*unit)
	var t=elapsed
	var origin=Vector2(0,-96)
	# Concentric paths and a slowly precessing orbit around the game mark.
	for j in 3:
		var r=292.+j*104.
		draw_arc(origin,r,0,TAU,180,Color("16243b"),1.1,true)
		var a=.71+j*2.39+t*(.04+j*.012)
		draw_arc(origin,r,a-.21,a,24,Color("3a6176"),1.5,true)
		draw_circle(origin+Vector2.from_angle(a)*r,3.,Color("60889a"),true,-1,true)
	for j in 94:
		var pos=Vector2(fmod(j*372.16,1863.)-931.,fmod(j*j*76.69,1133.)-566.)
		if absf(pos.x)<320 and absf(pos.y)<320:continue
		draw_circle(pos,1.+.44*(j%3),Color(GOLD,.3+.14*sin(j+t)),true,-1,true)
	var tri=PackedVector2Array([origin+Vector2(-82,59),origin+Vector2(0,-86),origin+Vector2(82,59)])
	draw_polyline(PackedVector2Array([tri[0],tri[1],tri[2],tri[0]]),GOLD,9.,true)
	draw_colored_polygon(PackedVector2Array([origin+Vector2(-41,35),origin+Vector2(0,-42),origin+Vector2(41,35)]),GOLD)
	var path=PackedVector2Array()
	for j in 113:
		var a=TAU*j/112.
		path.append(origin+Vector2(116*cos(a),25*sin(a)).rotated(-.34))
	draw_polyline(path,GOLD,5.5,true)
	var phase=.62+1.93*t
	var dot=origin+Vector2(116*cos(phase),25*sin(phase)).rotated(-.34)
	draw_circle(dot,21.,Color(TEAL,.13),true,-1,true)
	draw_circle(dot,11.,TEAL,true,-1,true)
	centered(title,"PARALLAX",69,62,PAPER)
	centered(title,"P R O T O C O L",114,25,GOLD)
	if heading!="":centered(MONO,heading.to_upper(),232,19,PAPER)
	for i in 5:
		var c=TEAL if step>i else (GOLD if step==i else Color("273855"))
		draw_rect(Rect2(-157+i*64,267,58,4),c)
	centered(MONO,status,318,19,Color("adc4df"))
