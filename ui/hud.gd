extends "res://ui/gauges.gd"

const Notes=preload("res://ui/field_notes.gd")
const Sector=preload("res://game/sector.gd")
const Guardians=preload("res://game/guardians.gd")
const Bot=preload("res://game/bot.gd")
const SMOKE=Color("081327dc")
const Readout=preload("res://ui/readout.gd")
var panels:Array[Readout]=[]
const PAIN=Color("ff624c")
var g
var run
var camera
var cfg
var hit_t:=0.0
var kill_t:=0.0
var critical:=false
var hurt_t:=0.0
var cross:=0.0
var trail_hp:=0.0
var trail_boss:=0.0
var banner:=""
var message:=""
var message_color=TURQ
var message_t:=0.0
var message_length:=0.0
var stage_t:=0.0
var stage_length:=0.0
var hazard_t:=0.0
var numbers=[]
var damage_dirs=[]
var focus_t:=0.0
var clear_t:=0.0
var logo_t:=0.0
var pulses=[]
var flare:=0.0
var ability_edge=ColorRect.new()
var edge_material=ShaderMaterial.new()
var active_left:=0.0
var wave_t:=0.0
var perfection_t:=0.0
var incoming:=0.0
var scan:=0.0
var reward_message:=""

var inspected:=false
var aimed_exit:=-1
var door_marks=[]
var dash_was:=0
var ability_was:=true
var dash_filled:=0.
var power_filled:=0.
var credit_gain:=0.
var last_balance:=0
var prompt_box:=Rect2()
var caption_box:=Rect2()

func make_panel() -> Readout:
	return Readout.new()

func _ready():
	super()
	edge_material.shader=preload("res://ui/ability_edge.gdshader")
	ability_edge.material=edge_material
	ability_edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ability_edge.show_behind_parent=true
	ability_edge.hide()
	add_child(ability_edge)
	ability_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part in Readout.Part.size():
		var panel=make_panel()
		panel.part=part
		panel.main=main
		panel.hud=self
		panels.append(panel)
		add_child(panel)
	visibility_changed.connect(invalidate_readouts)

func invalidate_readouts():
	for panel in panels:panel.invalidate()

func attach(sim,cam,returning:bool=false):
	g=sim
	invalidate_readouts()
	run=g.run
	camera=cam
	cfg=main.profile.config
	trail_hp=run.hp
	dash_was=g.dash_charges
	ability_was=g.power_cd<=0.
	power_filled=0.
	dash_filled=0.
	aimed_exit=-1
	door_marks.clear()
	last_balance=run.tickets
	credit_gain=0.
	trail_boss=1.0
	message=""
	message_t=0
	clear_t=0
	numbers=[]
	damage_dirs=[]
	hit_t=0
	kill_t=0
	hurt_t=0
	hazard_t=0
	stage_length=3.0 if run.at==0 and not g.cleared else 1.21
	stage_t=0.0 if returning else stage_length
	logo_t=0.53
	wave_t=0
	critical=false
	flare=0
	edge_material.set_shader_parameter("pilot",run.hero)
	edge_material.set_shader_parameter("tint",hex(C.HEROES[run.hero].color))
	update_ability_edge()
	cross=0
	perfection_t=0
	incoming=0
	inspected=false


func toast(t:String,sub:String="",c=TURQ,life:float=1.78):
	banner=t
	message=sub
	message_t=life
	message_length=life
	message_color=hex(c)

func handle(e):
	match e.tag:
		"fire":cross=minf(13,cross+e.kick*83)
		"hit":
			hit_t=0.131
			critical=e.critical
			if cfg.damage_text and e.dmg>0:
				if not numbers.is_empty() and numbers[-1].id==e.id and numbers[-1].time>0.51:
					numbers[-1].dmg+=e.dmg
					numbers[-1].crit=numbers[-1].crit or e.critical
				else:
					numbers.append({"p":e.p+Vector3(randf_range(-0.233,0.233),0.31,0),"dmg":e.dmg,"id":e.id,"time":0.574,"crit":e.critical})
		"pop":kill_t=0.195
		"grounded":toast("Relay grounded","+250 score",TURQ,1.28)
		"guard":toast("Shield absorbed", "",ICE,0.88)
		"hurt":
			hurt_t=0.664
			damage_dirs.append([e.p,0.82])
		"perfect":perfection_t=0.693
		"revive":toast("Resuscitated","Failsafe spent",PINK,2.4)
		"heal":toast("+%s health"%e.amount,"",TURQ,1.3)
		"power":flare=0.4
		"equipped","switch":
			var item=C.GUNS[run.gun()]
			toast(item.name,item.tag,item.color,1.23)
		"wave":wave_t=1.3
		"incoming":incoming=1.15
		"clear":
			clear_t=1.51

			reward_message="Flawless    +%d credits"%e.tickets if e.perfect else "+%d credits"%e.tickets
			if e.regen>0:reward_message+="    +%d HP"%e.regen
		"phase":wave_t=1.07
		"reaction":toast(e.name,"",C.ZONES[e.zone].color,1.24)
		"jump_warning":hazard_t=1.26

func tick(dt:float):
	now+=dt
	if not g:return
	stage_t=maxf(0,stage_t-dt)
	logo_t=maxf(0,logo_t-dt)
	message_t=maxf(0,message_t-dt)
	hurt_t=maxf(0,hurt_t-dt)
	hit_t=maxf(0,hit_t-dt)
	kill_t=maxf(0,kill_t-dt)
	clear_t=maxf(0,clear_t-dt)
	wave_t=maxf(0,wave_t-dt)
	hazard_t=maxf(0,hazard_t-dt)
	if g.pos.y<0.7:
		for h in g.hazards:
			if h.kind in ["ring","return"]:
				var d=Vector2(g.pos.x-h.p.x,g.pos.z-h.p.z).length()
				var arrival=(d-h.r)/h.speed+maxf(0,h.get("time",0))
				if arrival>=0.0 and arrival<=0.51:hazard_t=0.11
			elif h.kind in ["laser","dipole"] and h.time<0.51:
				var p=Vector3(g.pos.x,h.a.y,g.pos.z)
				if p.distance_to(Geometry3D.get_closest_point_to_segment(p,h.a,h.b))<1.34:hazard_t=0.11
	perfection_t=maxf(0,perfection_t-dt)
	flare=maxf(0,flare-dt)
	update_ability_edge()
	incoming=maxf(0,incoming-dt)

	if dash_was<g.dash_charges:dash_filled=.51
	elif dash_was>g.dash_charges:dash_filled=0.
	else:dash_filled=maxf(0.,dash_filled-dt)
	if not ability_was and g.power_cd<=0.:power_filled=.51
	elif g.power_cd>0.:power_filled=0.
	else:power_filled=maxf(0.,power_filled-dt)
	if run.tickets>last_balance:credit_gain=.37
	else:credit_gain=maxf(0.,credit_gain-dt)
	last_balance=run.tickets
	dash_was=g.dash_charges
	ability_was=g.power_cd<=0.
	cross=move_toward(cross,0,dt*59)
	trail_hp=lerpf(trail_hp,run.hp,1.-exp(-dt*5.25))
	if absf(trail_hp-run.hp)<.01:trail_hp=run.hp
	if g.boss:trail_boss=lerpf(trail_boss,g.boss.hp/g.boss.max_hp,1.-exp(-dt*5.7))
	for i in range(numbers.size()-1,-1,-1):
		numbers[i].time-=dt
		if numbers[i].time<=0:numbers.remove_at(i)
	for i in range(damage_dirs.size()-1,-1,-1):
		damage_dirs[i][1]-=dt
		if damage_dirs[i][1]<=0:damage_dirs.remove_at(i)
	queue_redraw()

func _draw():
	if not main or not g or not camera or not visible:return
	begin(true)
	var top=full.position.y+36
	var base_y=full.end.y-44
	var right=full.end.x-43
	edges()
	indicators()
	entities()
	context()
	aimed_exit=-1
	door_marks.clear()
	if not inspected and g.cleared and not run.endless and not run.finished() and main.pending_screen.is_empty():doors()
	if g.reload_left>0:reload_arc()
	elif not inspected:reticle()
	if g.wing and main.lan.team:teammate_status()
	if g.boss and g.boss.hp>0:boss_bar(Vector2(800,top+18))
	momentum(Vector2(right,top+219))
	notices(Vector2(800,top+88))
	if cfg.show_fps:mono(Vector2(right,base_y),str(Engine.get_frames_per_second())+" FPS",17,MILK,2)
	for panel in panels:panel.refresh()

func update_ability_edge():
	active_left=g.power_left
	if run.hero==1:
		# The core can hit a wall immediately. Follow its children until the last blast.
		for b in g.orbs:
			if not b.friendly or b.ttl<=0.:continue
			if b.kind=="bomb":active_left=maxf(active_left,b.ttl+.56)
			elif b.kind=="cluster":active_left=maxf(active_left,b.ttl)
	elif run.hero==3:
		# Time effects can keep the specialist well alive after its nominal four seconds.
		for field in g.fields:
			if field.get("duration",0.)==C.DURATIONS[3]:active_left=field.time
	ability_edge.visible=active_left>0.
	if not ability_edge.visible:return
	var opening=flare/.4 if cfg.flashes else 0.
	var ending=1.-smoothstep(0.,.42,active_left)
	edge_material.set_shader_parameter("phase",g.time*cfg.motion)
	edge_material.set_shader_parameter("opening",opening*cfg.motion)
	edge_material.set_shader_parameter("ending",ending)
	edge_material.set_shader_parameter("strength",(.84+.16*opening if cfg.flashes else .65)*(1.-.7*ending))

func edges():
	var h=full.size.y
	var w=full.size.x
	grad(Rect2(full.position,Vector2(w,149)),Color("070f253a"),TRANSPARENT)
	grad(Rect2(full.position.x,full.end.y-148,w,148),TRANSPARENT,Color("060d214e"))
	var low=run.hp<float(run.max_hp)*0.27 and not g.cleared
	var blood=hurt_t*0.92+(0.105+0.078*sin(now*5.46) if low else 0.0)
	var pulse=0.0
	var color=PAIN
	if g.chilled>0:
		color=ICE
		pulse=minf(0.39,g.chilled)
	if blood>0:
		color=PAIN
		pulse=maxf(pulse,blood)
	if pulse<=0:return
	if not cfg.flashes:pulse*=0.41
	var edge=alpha(color,pulse)
	var clear=alpha(color,0)
	grad(Rect2(full.position,Vector2(w,h*0.124)),edge,clear)
	grad(Rect2(full.position.x,full.end.y-h*0.124,w,h*0.124),clear,edge)
	grad(Rect2(full.position,Vector2(w*0.08,h)),edge,clear,false)
	grad(Rect2(full.end.x-w*0.08,full.position.y,w*0.08,h),clear,edge,false)

func momentum(edge:Vector2):
	if g.combo<4 or g.combo_left<=0.0 or g.cleared:return
	var accent=YELLOW if g.combo>=9 else TURQ
	var a=minf(1.,g.combo_left*2.35)
	var spring=sin(PI*(kill_t/.195))*cfg.motion
	var base=edge+Vector2(-2,-3.5*spring)
	plate_cut(Rect2(base-Vector2(79,24),Vector2(81,37)),alpha(DEEP,.83*a),7)
	for i in 3:
		var b=base+Vector2(-66+5*i,-1.)
		line(b,b+Vector2(5,-11),alpha(accent,a*(.35+.3*i)),2.6)
	lettering(base+Vector2(-9,2),"×%d"%g.combo,24+roundi(2.*spring),alpha(accent,a),2,DISPLAY,44)
	line(base+Vector2(-5,8),base+Vector2(-5.-65.*g.combo_left/6.,8),alpha(accent,a),2.4)

func boss_bar(p:Vector2):
	var e=g.boss
	var value=clampf(e.hp/e.max_hp,0.,1.)
	var offset=1.35-e.spawn
	var open=smoothstep(.0,.36,offset)
	if open<=.013:return
	var hero=C.FOES[e.kind]
	var hue=hex(hero.color)
	var revealing=1.-smoothstep(.711,1.326,offset)
	var accent=VIOLET if g.linked_count>0 else PINK
	p+=Vector2(0,51*revealing*cfg.motion)
	var w=544.*open
	var x=Vector2.RIGHT
	var y=Vector2.DOWN
	var title_size=roundi(34.+18*revealing)
	var opacity=.63+.16*revealing
	grad(Rect2(p-Vector2(284,55),Vector2(284,94)),alpha(DEEP,0.),alpha(DEEP,opacity),false)
	grad(Rect2(p-Vector2(0,55),Vector2(284,94)),alpha(DEEP,opacity),alpha(DEEP,0.),false)
	if revealing>.01 and p.y-full.position.y>79.:
		var header=p-y*(53+6*revealing)
		var badge=revealing*smoothstep(79.,99.,p.y-full.position.y)
		plate_cut(Rect2(header-Vector2(101,18),Vector2(202,28)),alpha(DEEP,.84*badge),7.,alpha(YELLOW,.76*badge))
		spaced(header+y,"GUARDIAN",15,alpha(YELLOW,badge),3.7,1)
	var name_size=DISPLAY.get_string_size(hero.name.to_upper(),0,-1,title_size).x
	for sign_i in [-1,1]:
		var bearing=x*sign_i
		var point=p+bearing*(name_size*.5+32+revealing*25)-y*12
		gem(point,6+revealing*3,hue,false,2.)
		line(point+bearing*11,point+bearing*(23.+26*revealing),alpha(hue,.78),2.)
	lettering(p,hero.name.to_upper(),title_size,MILK,1,DISPLAY,446,4)
	var f=Rect2(p+Vector2(-w*.5,14),Vector2(w,10))
	plate_cut(f.grow(5),SMOKE,6,Color("eed2a480"))
	draw_rect(f,CARD)
	draw_rect(Rect2(f.position,Vector2(w*trail_boss,10)),YELLOW)
	if value>0:
		draw_rect(Rect2(f.position,Vector2(w*value,10)),accent)
		draw_rect(Rect2(f.position,Vector2(w*value,2)),alpha(PAPER,.47))
	for i in [.31,.66]:
		gem(f.position+Vector2(w*i,5),8,DEEP)
		gem(f.position+Vector2(w*i,5),4,YELLOW)
	if e.phase>1 and e.hp>0:
		var detail="PHASE   "+["I","II","III"][mini(2,e.phase-1)]
		var tint=PALE
		if g.linked_count>0:
			detail+="     /     BREAK THE LINKS   ×%d"%g.linked_count
			tint=hex("e6c1ff")
		var extent=MONO.get_string_size(detail,0,-1,16).x+32
		plate_cut(Rect2(p+Vector2(-extent*.5,33),Vector2(extent,29)),alpha(DEEP,.84),6)
		lettering(p+y*53,detail,16,tint,1,MONO,368)

func reticle():
	var p=MID
	var style=cfg.crosshair
	var gap=lerpf(6.5,4.7,main.vm.focus)+cross*(1.-main.vm.focus*.34)
	var type=TURQ if hit_t>0 else MILK
	if style==0:
		for i in 4:
			var v=Vector2.from_angle(PI*0.5*i)
			line(p+v*gap,p+v*(gap+8.5),Color("0c1a32da"),5.8)
			line(p+v*gap,p+v*(gap+8.5),type,2.46)
	elif style==1:
		arc(p,8.5+cross,1,alpha(INK,0.9),4.4)
		arc(p,8.5+cross,1,type,2.2)
	dot(p,3.24,Color("0a172ddc"))
	dot(p,1.83,type)
	if hit_t>0 or kill_t>0:
		var col=PINK if kill_t>0 else (YELLOW if critical else TURQ)
		for j in 4:
			var v=Vector2.from_angle(PI*(0.25+0.5*j))
			var a=p+v*(9.6+hit_t*28)
			var b=a+v*(12.0 if kill_t>0 else 8.0)
			line(a,b,alpha(INK,0.7),4.6)
			line(a,b,col,2.64)
	if perfection_t>0:
		lettering(MID+Vector2(0,67-perfection_t*8),"PERFECT",18,TURQ,1,MONO,0,3)

func reload_arc():
	var t=g.reload_progress()
	var hot=g.ready_to_reload()
	var offset=0.12*PI
	var sweep=0.76*PI
	dot(MID,3.8,SMOKE)
	dot(MID,2.1,TURQ if hot else MILK)
	draw_arc(MID,43,offset,offset+sweep,36,SMOKE,11,true)
	if not g.missed_reload:
		draw_arc(MID,43,offset+sweep*g.reload_low(),offset+sweep*g.reload_high(),18,TURQ,7.7,true)
	if t>.002:draw_arc(MID,43,offset,offset+t*sweep,28,alpha(PINK if g.missed_reload else MILK,.58),2.3,true)
	var d=Vector2.from_angle(offset+sweep*t)
	line(MID+d*33,MID+d*53,SMOKE,5.91)
	line(MID+d*34,MID+d*52,MILK,2.76)
	if hot:gem(MID+d*43,4.,TURQ)

func projected(p:Vector3) -> Vector2:
	return (camera.unproject_position(p)-origin)/unit

func bearing(p:Vector3) -> Vector2:
	var offset=Vector2(p.x-g.pos.x,p.z-g.pos.z).normalized()
	var view=Vector2(g.dir.x,g.dir.z).normalized()
	return Vector2(view.cross(offset),-view.dot(offset))

func indicators():
	if g.boss and g.boss.kind=="umbra":
		var wall_id=Guardians.next_wall(g)
		for h in g.hazards:
			if h.id!=wall_id:continue
			for sign_dir in [-1,1]:
				var gap=h.p+Vector3.BACK.rotated(Vector3.UP,h.angle)*sign_dir*h.r
				if not g.arena.free_point(gap,g.Arena.RADIUS):continue
				var d=bearing(gap)
				var tip=MID+d*107.
				var side=d.orthogonal()*8.
				var arrow=[tip+side-d*9.,tip,tip-side-d*9.]
				stroke_path(arrow,SMOKE,6.8)
				stroke_path(arrow,Color("65ffbd"),3.2)
			break
	for entry in damage_dirs:
		var d=bearing(entry[0])
		arc(MID,139,0.07,alpha(PAIN,minf(1,entry[1]*2.2)),6.9,d.angle()-0.22)
	var eye:Vector3=g.eye()
	var player:Vector3=g.pos
	var view=Vector2(g.dir.x,g.dir.z).normalized()
	for e:Bot in g.bots:
		if not e.ready():continue
		var offset=Vector2(e.pos.x-player.x,e.pos.z-player.z).normalized()
		var d=Vector2(view.cross(offset),-view.dot(offset))
		var center=e.center()
		if d.y< -0.5 and not camera.is_position_behind(center) and full.has_point(projected(center)):continue
		if g.bots.size()>2 and not e.linked and not g.arena.clear(eye,center):continue
		var dist=e.pos.distance_to(player)
		var radius=221.0 if e.wind>0 or dist<7 else 291.0
		var pos=MID+d*radius
		var hue=VIOLET if e.linked else (PAIN if e.wind>0 or e.charge>0 or dist<5 else YELLOW)
		var side=Vector2(d.y,-d.x)
		var poly=[pos+side*6.4,pos+d*7.4,pos-side*6.4]
		stroke_path(poly,alpha(INK,0.68),5.14)
		stroke_path(poly,alpha(hue,0.974),2.67)
	if hazard_t>0:
		var p=MID+Vector2(0,122)
		dot(p,22,SMOKE)
		arc(p,19,1,YELLOW,2.1)
		for i in 2:
			var a=p+Vector2(0,5-i*8-2.0*sin(now*21)*cfg.motion)
			stroke_path([a+Vector2(-8,4),a+Vector2(0,-3),a+Vector2(8,4)],YELLOW,2.8)

func entities():
	for e:Bot in g.bots:
		if e.hit_timer<=0 and not e.elite and not e.linked:continue
		if e.boss or not e.ready():continue
		var center=e.center()
		if camera.is_position_behind(center):continue
		var p=projected(e.pos+Yaxis(e.height+0.43))
		if not full.has_point(p) or not g.arena.clear(g.eye(),center):continue
		var fraction=maxf(0,e.hp/e.max_hp)
		var r=Rect2(p-Vector2(27,4),Vector2(54,4))
		card(r.grow(1.7),SMOKE,2)
		draw_rect(Rect2(r.position,Vector2(54*fraction,4)),VIOLET if e.linked else (YELLOW if e.elite else PINK))
	for hit in numbers:
		if camera.is_position_behind(hit.p):continue
		var p=projected(hit.p)-Vector2(0,36+49*(1-hit.time/0.574)*cfg.motion)
		if not full.has_point(p):continue
		var col=YELLOW if hit.crit else MILK
		var a=clampf(hit.time*5.9,0,1)
		txt(p,hit.dmg,31 if hit.crit else 23,alpha(col,a),1,4,alpha(INK,a*0.68))

func Yaxis(h:float):return Vector3.UP*h

func fixture_in_front(p:Vector3) -> bool:
	# A high reading on the portal can clear the low base of a prism while
	# still projecting squarely over the apparatus itself. Its active volume
	# remains a screen obstruction even after the test has discharged.
	var eye=g.eye()
	for device in g.arena.fixtures:
		var near=Geometry3D.get_closest_point_to_segment(device.p,eye,p)
		if near.distance_squared_to(device.p)<device.r*device.r*1.12:return true
	return false

func doors():
	var nearby=g.nearby_door()
	var best=-1
	var closest=243.
	if nearby>=0 and nearby<run.choices.size():aimed_exit=run.choices[nearby].target
	for i in run.choices.size()+int(run.is_boss()):
		if i==nearby:continue
		var lift=i==run.choices.size()
		var p=(g.arena.gate_to_sector if lift else g.arena.gates[i])+Vector3.UP*2.85
		var to=g.eye().direction_to(p)
		if camera.is_position_behind(p) or to.dot(g.dir)<0.51:continue
		if not g.arena.clear(g.eye(),p,.036) or fixture_in_front(p):continue
		if run.is_safe() and Geometry3D.get_closest_point_to_segment(Vector3(0,2.46,0),g.eye(),p).distance_to(Vector3(0,2.46,0))<1.88:continue
		var point=projected(p)
		if not full.grow(-23).has_point(point):continue
		var distance=MID.distance_to(point)
		var kind="transfer" if lift else run.choices[i].kind
		var label="Next sector" if lift else run.choices[i].name
		var color=TURQ
		var symbol="next"
		if not lift:
			var door=run.choices[i]
			color=room_edge(door.cleared)
			if door.cleared:
				symbol="check"
				label=door.name
			else:
				symbol=kind if kind in Sector.SAFE else door.reward
				label=C.REWARDS[door.reward].name if door.kind in ["combat","breach"] else door.name
				if door.reward=="charm" and door.kind=="combat":
					label=run.Draft.specialty_name(door.discipline)+" finding"
		var width=clampf(heavy.get_string_size(label,0,-1,19).x+57,100,251)
		var rect=door_bounds(point,width)
		if rect.size.x<=0:continue
		if nearby<0 and distance<closest:
			closest=distance
			best=door_marks.size()
			aimed_exit=run.choices[i].target if not lift else -1
		door_marks.append({"r":rect,"symbol":symbol,"color":color,"label":label,"idx":i})
	for i in door_marks.size():
		var marker=door_marks[i]
		var r=marker.r
		var aimed=i==best
		if aimed:
			var bottom=r.get_center()+Vector2(0,23)
			var nudge=cfg.motion*(1.-smoothstep(.0,.48,1.51-clear_t))
			bottom+=Vector2.UP*nudge*5.
			stroke_path([bottom-Vector2(6,1),bottom+Vector2(0,4),bottom+Vector2(6,-1)],DEEP,6.1)
			stroke_path([bottom-Vector2(6,1),bottom+Vector2(0,4),bottom+Vector2(6,-1)],YELLOW,2.73)
		var fill=room_fill(marker.symbol=="check").darkened(.23) if marker.symbol!="next" else MIDNIGHT
		plate_cut(r,alpha(fill,.96 if aimed else .9),7,YELLOW if aimed else alpha(marker.color,.87),2.04 if aimed else 1.24)
		icon(r.position+Vector2(20,17),marker.symbol,9,marker.color)
		bold(r.position+Vector2(37,23),marker.label,19,MILK,0,r.size.x-44)

func door_bounds(point:Vector2,width:float) -> Rect2:
	# Leave the sight, corner instruments, captions and the space on the
	# gun occupied by the magazine counter clear during jumps and turns.
	var x=clampf(point.x,full.position.x+width*.5+22,full.end.x-width*.5-22)
	var y=point.y
	var min_y=full.position.y+62
	if x-width*.5<full.position.x+495:min_y=full.position.y+164
	if x+width*.5>full.end.x-245:min_y=full.position.y+256
	if maxf(maxf(clear_t,message_t),stage_t)>0. and absf(x-MID.x)<410:min_y=maxf(min_y,full.position.y+219)
	if absf(x-MID.x)<width*.5+46. and absf(y-MID.y)<61.:y=MID.y-71.
	var max_y=full.end.y-189
	if x+width*.5>MID.x+153:max_y=full.end.y-346
	if x-width*.5<full.position.x+610:max_y=full.end.y-342
	for rect in [caption_box,prompt_box]:
		if rect.has_area() and x-width*.5<rect.end.x+10.:max_y=minf(max_y,rect.position.y-36.)
	if point.y<min_y-51 or point.y>max_y+67:return Rect2()
	var r=Rect2(Vector2(x-width*.5,clampf(y,min_y,max_y)-17),Vector2(width,34))
	for other in door_marks:
		if other.r.grow(9.).intersects(r):return Rect2()
	return r

func context():
	var drop=g.nearby_drop()
	var action=""
	var sub=""
	var key=main.key_text("interact")
	if drop:
		if drop.kind=="gun":
			var gear=C.GUNS[drop.id]
			if not g.actionable(drop):
				action=gear.name+(" already carried" if run.weapon_index(drop.id)>=0 else " unavailable to "+C.HEROES[run.hero].short)
				key=""
			else:
				action=("Trade "+C.GUNS[run.gun()].name+" for " if run.weapons.size()>1 else "Equip ")+gear.name
				var fitted=Notes.mod_parts(drop.get("mods",{}))
				sub=gear.desc if fitted.is_empty() else "Fitted with "+", ".join(fitted)
		else:
			action="Restore 16 HP" if run.hp<run.max_hp else "Health full"
			if run.hp==run.max_hp:key=""
	elif g.cleared and not run.finished() and main.pending_screen.is_empty():
		var ix=g.nearby_door()
		if ix==run.choices.size() and run.sector<C.SECTORS-1:
			action="Transfer to "+C.ZONES[run.itinerary[run.sector+1]].name
			sub="Leave this sector behind"
		elif ix>=0 and ix<run.choices.size():
			var d=run.choices[ix]
			action=("Return to " if d.cleared else "Enter ")+d.name
			sub="Chamber clear" if d.cleared else C.REWARDS[d.reward].desc
			if d.reward=="charm" and not d.cleared:sub=run.Draft.specialty_name(d.discipline)+" finding"
			if d.kind in Sector.SAFE:sub=C.REWARDS[d.kind].desc
			if not d.mutator.is_empty() and not d.cleared:sub=C.MUTATOR_INFO[d.mutator]+"   /   "+C.REWARDS[d.reward].name
		elif run.is_safe() and (not run.cell().claimed or run.is_shop()):
			var near=g.at_service()
			action=({"supply":"Open supply","clinic":"Recover health","archive":"Reveal sector map"}[run.cell().kind]) if near else "Approach the service platform"
			if not near:key=""
			if near and run.cell().kind=="clinic" and run.hp==run.max_hp:action="Health full";key=""
	elif not g.cleared:
		var d=g.Laws.intersect(g,g.eye(),g.eye()+g.dir*g.arena.trace(g.eye(),g.dir)) if cfg.hints and not g.arena.fixtures.is_empty() and g.time>1.3 else null
		if d and g.active_rigs.has(d.index):
			var state=g.active_rigs[d.index]
			key=""
			match run.zone():
				0:action="Shoot from a new angle to turn the beam"
				1:action="Shoot to attract" if state.push else "Shoot to repel"
				3:action="Shoot to slam"
				4:action="Shoot to play back"
				5:action="Fire through the linked portal"
		elif d and "experiment_"+str(run.zone()) not in run.obtained:
			key=""
			var notes=run.room_notes()
			action=notes[0]
			sub=notes[1]
	# Keep short-lived text in the same scan area as the vitals. A centred
	# strip would obscure pickups, the charm and the instrument on narrow
	# displays and when using steady aim.
	var edge=Vector2(full.position.x+43,full.end.y-150)
	var width=clampf(0.328*full.size.x,440,530)
	prompt_box=Rect2()
	caption_box=Rect2()
	if not action.is_empty() and not inspected:
		var key_w=clampf(MONO.get_string_size(key,0,-1,15).x+18,40,111) if key else 0.
		var inset=key_w+28 if key else 19.
		var needed=heavy.get_string_size(action,0,-1,22).x+inset+19
		if sub:needed=maxf(needed,body_font.get_string_size(sub,0,-1,18).x+38)
		var w=minf(width,needed)
		var lines=wrap_body(sub,w-38,18)
		var h=49.0 if lines.is_empty() else 50.+lines.size()*22
		var r=Rect2(edge-Vector2(0,h),Vector2(w,h))
		prompt_box=r
		plate_cut(r,SMOKE,10,alpha(TURQ,0.66),1.25)
		line(r.position+Vector2(1.5,11),r.position+Vector2(1.5,h-11),TURQ,3.)
		if key:keycap(r.position+Vector2(15+key_w*.5,24),key,key_w,28)
		bold(r.position+Vector2(inset,31),action,22,MILK,0,w-inset-15)
		for j in lines.size():body(r.position+Vector2(19,58+j*22),lines[j],18,PALE,0,w-37)
		edge.y=r.position.y-10
	var radio=main.audio.radio
	if not cfg.subtitles or radio.line.is_empty():return
	var who=radio.who.to_upper()
	var col=ICE if who=="MERIDIAN" else hex(C.HEROES[run.hero].light)
	var width_text=body_font.get_string_size(radio.line,0,-1,20).x
	var w=minf(width,maxf(width_text+38,214))
	var lines=wrap_body(radio.line,w-38,20)
	var h=43.+lines.size()*24
	var r=Rect2(edge-Vector2(0,h),Vector2(w,h))
	caption_box=r
	plate_cut(r,Color("071226eb"),10,alpha(col,.44),1.0)
	var pos=r.position+Vector2(19,23)
	for i in 7:
		var ht=2.+lerpf(1.-absf(i-3)*.255,radio.amplitude(i*2),cfg.motion)*6.
		var center=pos+Vector2(i*4,-5)
		line(center-Vector2(0,ht),center+Vector2(0,ht),col,2)
	mono(pos+Vector2(37,0),who,15,col)
	for i in lines.size():body(pos+Vector2(0,29+i*24),lines[i],20,MILK,0,w-37)

func notices(p:Vector2):
	var note=""
	var line2=""
	var c=TURQ
	var fade=1.0
	if clear_t>0:
		note="SECTOR CLEAR" if run.is_boss() else "CONTAINMENT LIFTED"
		if run.endless:note="CYCLE CLEAR" if run.is_boss() else "WAVE CLEARED"
		line2=reward_message
		fade=smoothstep(0,0.22,clear_t)
	elif g.boss and g.boss.ready() and g.boss.signature_left>0.:
		var tell=Guardians.TELLS[g.boss.kind]
		note=tell[0].to_upper()
		line2=tell[1]
		c=hex(C.FOES[g.boss.kind].color)
		fade=smoothstep(0.,.21,g.boss.signature_left)
	elif message_t>0:
		note=banner.to_upper()
		line2=message
		c=message_color
		fade=smoothstep(0,0.28,message_t)
	elif stage_t>0 and not run.is_boss():
		note=run.room_name().to_upper()
		c=hex(C.ZONES[run.zone()].color)
		line2=C.MUTATOR_INFO[run.mutator] if run.mutator else ""
		if run.is_safe():line2=C.REWARDS[run.cell().kind].desc
		elif run.endless and run.endless_wave==0:line2="Shoot an experiment to interrupt a charging relay."
		elif line2=="" and cfg.hints and not g.cleared:
			match g.arena.shape:
				"bridge":line2="Jump over a rail to ride the updraft."
				"warehouse":line2="Use the cross aisle to flank the racks."
				"reactor":line2="Shoot the instruments on either side of the reactor."
		fade=minf(1,stage_t*2.3)
	elif incoming>0:
		note="WAVE %02d"%((run.endless_wave if run.endless else g.wave)+1)
		c=YELLOW
		fade=smoothstep(0,0.22,incoming)
	if note:
		var t=p+Vector2(0,18*(1.-fade)*cfg.motion)
		if g.boss:t.y+=40
		var w=clampf(DISPLAY.get_string_size(note,0,-1,32).x+76,156,465)
		grad(Rect2(t.x-w*0.61,t.y-31,w*0.61,42),alpha(DEEP,0),alpha(DEEP,fade*0.76),false)
		grad(Rect2(t.x,t.y-31,w*0.61,42),alpha(DEEP,fade*0.76),alpha(DEEP,0),false)
		txt(t,note,31,alpha(MILK,fade),1,1,alpha(INK,fade),false,w-24)
		gem(t+Vector2(-w*0.5+11,-10),5.0,alpha(c,fade))
		gem(t+Vector2(w*0.5-11,-10),5.0,alpha(c,fade))
		if line2:txt(t+Vector2(0,31),line2,18,alpha(PAPER,fade),1,4,alpha(INK,fade*0.9),true,541)

func teammate_status():
	var other=g.partner()
	var name=C.HEROES[other.run.hero].short
	var light=PINK if other.downed else TURQ
	var mark=other.pos+Vector3.UP*(1.16 if other.downed else 2.26)
	if not camera.is_position_behind(mark) and g.pos.distance_to(other.pos)>1.3:
		var q=projected(mark)
		if full.grow(-24).has_point(q):
			gem(q,10,DEEP)
			gem(q,7,light)
			if other.downed:icon(q,"plus",4,DEEP)
	var note=""
	if g.downed:note="Downed    /    Return when your partner clears the room"
	elif main.lan.team.paused[1-g.pilot]:note=name+" paused"
	elif main.lan.team.deciding(1-g.pilot) and main.pending_screen.is_empty():note=name+" is choosing gear"
	if note:
		var box=Rect2(MID+Vector2(-302,99),Vector2(604,55))
		plate_cut(box,SMOKE,12,light,1.3)
		bold(box.get_center()+Vector2(0,7),note,21,MILK,1,578)
