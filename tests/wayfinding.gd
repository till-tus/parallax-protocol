extends "res://tests/chart.gd"
const Lines=preload("res://game/lines.gd")
const Course=preload("res://ui/course.gd")
const Sight=Rect2(757,411,86,78)
var routes=0
var seals=0
var approaches=0
var markers=0
var color_samples=[0,0]
var specials=0
var snapped={}
var swaps=0
var occluded=0

func verify_graph():
	for i in 162:
		var r=Run.new()
		r.start(511872+i*127,i%8,1,false)
		r.enter_sector(i%5)
		var queue=[0]
		var behind={0:true}
		var depth=i%(r.cells.size()-1)+1
		for j in depth:
			if j>=queue.size():break
			var point=r.cells[queue[j]]
			point.seen=true
			point.cleared=true
			for c in point.links.values():
				r.cells[c].seen=true
				if behind.has(c):continue
				queue.append(c)
				behind[c]=true
		r.enter_cell(queue[depth-1],0)
		for c in r.cells:
			var path=Course.route(r,c.index)
			if not c.seen or c.index==r.at:
				check(path.is_empty(),"no route through unknown or already there")
				seals+=1
				continue
			routes+=1
			check(path.size()>=2,"found a way")
			if path.is_empty():continue
			check(path[0]==r.at and path[-1]==c.index,"endpoints")
			for j in path.size()-1:
				check(r.cells[path[j]].cleared and r.cells[path[j]].seen,"safe connection")
				check(path[j+1] in r.cells[path[j]].links.values(),"real doors")
		r.cell().cleared=false
		for c in r.cells:check(Course.route(r,c.index).is_empty(),"sealed chamber")

func shot(n):
	if quiet or snapped.has(n):return
	snapped[n]=true
	for j in 4:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	check(pic.save_png(ProjectSettings.globalize_path("res://.work/"+tag+n+".png"))==OK,"saved "+n)
	pics+=1

func gaze(direction:Vector3):
	m.g.dir=direction
	m.yaw=atan2(-direction.x,-direction.z)
	m.pitch=asin(direction.y)
	m.update_camera(.02)
	m.world.render(.02,true,m.profile.config.motion)
	m.vm.render(.02,m.g,Vector2.ZERO,m.profile.config.motion)
	m.hud.tick(.02)

func play(z):
	var r=Run.new()
	r.start(331874+z*189,z,0,false)
	r.itinerary[1]=z
	r.enter_sector(1)
	m.run=r
	var index=0
	for c in r.cells:
		if c.links.size()>r.cells[index].links.size() and c.kind=="combat":index=c.index
	# Pick a real fork, reveal a route to it, and keep the remaining
	# branch rewards and anomalies as generated.
	for c in r.cells:
		if c.index<index and c.kind=="combat":
			c.seen=true
			c.visited=true
			c.cleared=true
	r.enter_cell(index,1)
	r.cell().cleared=true
	r.refresh()
	m.vm.version=-1
	m.enter_room()
	m.saved_in=100000
	var g=m.g
	m.pending_screen=""
	g.started=true
	g.cleared=true
	for i in 107:m.step_game(1./60.,Vector2.ZERO,0)
	hud.stage_t=0.
	hud.logo_t=0.
	hud.clear_t=.0
	hud.message_t=0.
	for f in g.arena.fixtures:
		var old=g.pos
		g.pos=f.p+Vector3.BACK*(f.r+2.)-Vector3.UP*1.56
		check(hud.fixture_in_front(f.p+Vector3.FORWARD*(f.r+2.)),"avoid marker on apparatus")
		g.pos=old
	for i in r.choices.size():
		var d=r.choices[i]
		var gateway=g.arena.gates[i]
		var dir=gateway.normalized()
		for scale_value in 3:
			m.profile.config.ui_scale=scale_value
			m.profile.config.motion=float(scale_value)*.5
			m.profile.config.flashes=scale_value!=0
			m.profile.config.cooldown_keys=scale_value>0
			m.profile.config.subtitles=scale_value!=0
			m.audio.radio.line=Lines.LINES.control[0]
			m.audio.radio.who="Meridian"
			# Pan a full label through the outer edges of the screen and
			# move up and down in front of the gate as for a jump or pad.
			for j in 12:
				var target=gateway+Vector3.UP*2.85
				g.pos=gateway-dir*7.7+Vector3.UP*([.0,1.26,3.98][j%3])
				if j==11:g.pos=gateway-dir*2.01
				if j in [2,3]:
					g.drops=[{"p":g.pos+dir*1.1,"id":"swarm","kind":"gun","uid":9999,"since":-1.}]
				else:g.drops=[]
				var angle=[-1.11,-.95,-.75,-.421,-.169,.0,.0,.0,.673,.905,1.12,.0][j]
				gaze(g.eye().direction_to(target).rotated(Vector3.UP,angle))
				await measure("approach "+str([z,i,j,scale_value]))
				check(hud.caption_box.has_area()==m.profile.config.subtitles,"captions")
				for mark in hud.door_marks:
					if mark.idx<r.choices.size():
						var resolved=r.cells[r.choices[mark.idx].target].cleared
						check(mark.color==Color(C.ROOM_CLEARED if resolved else C.ROOM_PENDING),"destination status tint")
						check((mark.symbol=="check")==resolved,"only cleared destinations have checks")
						color_samples[int(resolved)]+=1
					check(not mark.r.intersects(Sight),"unobstructed sight")
					check(not mark.r.intersects(hud.map_bounds),"no chart overlap")
					check(not mark.r.intersects(hud.prompt_box),"no action overlap")
					check(not mark.r.intersects(hud.caption_box),"no subtitle overlap")
					check(hud.full.encloses(mark.r),"safe bounds")
					markers+=1
				if j in [5,6,7,11]:
					if j!=11 and hud.fixture_in_front(target):
						check(hud.aimed_exit!=d.target,"no floating direction")
						occluded+=1
					else:
						check(hud.aimed_exit==d.target,"door direction %d %d %d %d"%[z,i,j,scale_value])
						approaches+=1
					if i==0:await shot("exit%d_%d_%d"%[z,scale_value,j])
	m.audio.radio.line=""
	# Use an actual recovered charge. Check a single completion for dash,
	# ability and money, and no spurious ready cue on room attachment.
	check(hud.power_filled==0 and hud.dash_filled==0,"no entry feedback")
	g.dash_charges=0
	g.dash_recharge=.154
	g.power_cd=.207
	hud.tick(.01)
	r.tickets+=18
	var fired=false
	for i in 80:
		m.step_game(1./74.,Vector2.ZERO,0)
		if i==24:
			if hud.power_filled>0 and hud.dash_filled>0 and hud.credit_gain>0:
				specials+=1
				fired=true
			await shot("ready"+str(z))
		if i%6==0:await RenderingServer.frame_post_draw
	check(fired,"cooldowns returned")
	check(hud.power_filled==0. and hud.dash_filled==0. and hud.credit_gain==0.,"settled")
	# Show a connected cleared layout and the door to its live guardian.
	var boss
	for cell in r.cells:
		cell.seen=true
		cell.cleared=cell.kind!="boss"
		cell.visited=cell.cleared
		if cell.kind=="boss":boss=cell.index
	r.at=0
	r.refresh()
	m.map_page=0
	m.set_phase("map","goto_"+str(boss))
	m.menu.on_keys=true
	m.menu.age=.611
	for i in 4:
		m.menu.update(.032)
		await RenderingServer.frame_post_draw
	var route=Course.route(r,boss)
	check(m.menu.connecting==route and route.size()>=7,"guardian path")
	await shot("course"+str(z))
	var loc=m.menu.focus
	for item in m.menu.regions:
		if item.id!=loc:continue
		var point=item.bounds.get_center()
		var e=InputEventMouseMotion.new()
		e.position=m.menu.get_global_transform_with_canvas()*(m.menu.origin+point*m.menu.unit)
		m.menu.mouse(e)
		swaps+=1
		break
	m.menu.update(.016)
	await RenderingServer.frame_post_draw
	check(not m.menu.on_keys and m.menu.connecting==route,"mouse path")
	m.set_phase("play")

func begin():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	quiet="--quiet" in args
	verify_graph()
	m=Main.new()
	m.hud.ability_edge.free()
	m.hud.free()
	hud=Probe.new()
	m.hud=hud
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	m.set_process(false)
	hud.watch=true
	m.profile.config.subtitles=false
	m.profile.config.quality=2
	for z in 6:
		await play(z)
		print("Waypoints ",z," ",passed,"/",passed+bad)
	m.audio.shutdown()
	await m.drain_audio()
	check(swaps==6 and specials==6,"all switches and dials")
	check(color_samples[0]>0 and color_samples[1]>0,"saw both unresolved and cleared destinations")
	print("Door marks by status ",color_samples)
	print("Wayfinding ",passed,"/",passed+bad," routes ",routes," withheld ",seals," approaches ",approaches," labels ",markers," blocked ",occluded," ready ",specials," rendered frames ",frames," images ",pics)
	quit(1 if bad>0 else 0)
