extends "res://game/lan.gd"

# Bridge the menus and renderer to the ordered two-player simulation.
const Coop=preload("res://game/coop.gd")
var team
var address:=""
var selected:=false
var command:=NONE
var argument:=0
var waiting_until:=-1
var finishing:=0

func connect_crew(main,host:bool):
	if not host and address.is_empty():
		error="Enter the host’s LAN address."
		return
	var cfg={"hero":main.selected_hero,"paint":main.paint,"tier":main.difficulty,
		"code":randi_range(100000,999999),"tech":main.profile.lab(main.selected_hero).tech}
	start(cfg,"" if host else address)

func deploy(main):
	team=Coop.new(crew)
	main.run=team.players[seat].run
	main.run.coop_carry=main.profile.lab(main.run.hero).get("half_point",0)
	main.run.access(main.profile.mastered_charms())
	main.result_saved=false
	main.audio.radio.start(main.run)
	main.vm.version=-1
	main.audio.cue("power",.73)
	command=NONE
	waiting_until=-1
	finishing=0
	await main.enter_room()
	if main.loading:
		# Use an ordinary paused input as a ready signal. Leave it queued
		# for both peers to consume at tick zero so sequence IDs stay aligned.
		await main.loading.report("Waiting for teammate",4)
		deadline=Time.get_ticks_msec()+60000
		send(Vector2.ZERO,main.g.dir,0,false,true,NONE,0,team.room,0)
		while state==PLAYING and remote.is_empty() and not main.close_after_load:
			poll()
			await main.get_tree().process_frame
		if state==IDLE:end_session(main)

func leave():
	close()
	team=null
	selected=false

func end_session(main):
	if main.run.finished():main.finish_game(true,"Singularity contained")
	elif main.g.failed:main.finish_game(false,"Both pilots down")
	else:main.finish_game(false,error)

func queue(action:int,arg:int=0):
	if command!=NONE or team.frames<=waiting_until:return
	command=action
	argument=arg

func menu_action(id:String,index:int) -> bool:
	if id.begins_with("pick_"):queue(PICK,index)
	elif id.begins_with("replace_"):queue(REPLACE,index)
	elif id.begins_with("goto_"):queue(TRAVEL,index)
	elif id=="roll":queue(ROLL)
	elif id=="skip":queue(SKIP)
	elif id=="restock":queue(RESTOCK)
	else:return false
	return true

func advance(main,dt:float,movement:Vector2,focus:bool):
	elapsed=minf(elapsed+dt,TICK*WINDOW)
	while elapsed>=TICK and local.size()<WINDOW and state==PLAYING:
		elapsed-=TICK
		var look=Basis.from_euler(Vector3(main.pitch,main.yaw,0))*Vector3.FORWARD
		var frozen=main.phase!="play" and main.phase not in main.MODALS
		if command!=NONE:waiting_until=sent
		send(movement,look,main.buttons,focus,frozen,command,argument,team.room,team.digest(sent))
		command=NONE
		main.buttons&=main.Sim.FIRE
	while state==PLAYING:
		var pair=take()
		if pair.is_empty():break
		if not apply_pair(main,pair):return
	if state==IDLE:
		end_session(main)
		return
	if main.phase=="play":main.present_frame(dt)

func apply_pair(main,pair:Array) -> bool:
	# Drain one input window before retiring the socket. Receiving that
	# many new frames means the other PC has consumed the deciding tick.
	if finishing>0:
		finishing-=1
		if finishing==0:
			end_session(main)
			return false
		return true
	var room=team.room
	var g=main.g
	var before=main.offers.state.screen
	var delay=team.delay
	var old_hp=g.run.hp
	var old_charms=g.run.pendants()
	team.tick(pair)
	if team.room!=room:
		command=NONE
		main.audio.cue("door")
		main.enter_room()
		return false
	main.consume_events()
	partner_effects(main,g.partner())
	if g.failed:
		finishing=WINDOW+1
		return true
	if team.delay>0:
		main.pending_screen=main.offers.state.screen
		return true
	if team.scanned[seat]:
		main.audio.cue("power")
		main.open_map()
		return false
	var screen=main.offers.state.screen
	if delay>0 or screen!=before:
		main.pending_screen=""
		if screen=="win":
			finishing=WINDOW+1
			return true
		if old_hp<g.run.hp:main.audio.cue("heal")
		if g.run.pendants()!=old_charms:main.audio.radio.charm(g.run)
		main.handle_offer(screen)
		return false
	if pair[seat].action in [PICK,ROLL,RESTOCK]:
		main.menu.changed()
		if pair[seat].action==RESTOCK:main.menu.focus="back"
		if old_hp<g.run.hp:main.audio.cue("heal")
	return true

func partner_effects(main,other):
	for ev in other.events:
		match ev.tag:
			"tracer":main.world.partner_shots.append(ev)
			"sound":
				if ev.spatial:main.audio.event(ev)
				elif ev.key.begins_with("shot"):
					main.audio.event({"tag":"sound","key":ev.key,"volume":.52,"spatial":true,"p":other.eye()})
			"wave","incoming","phase","boss":
				main.hud.handle(ev)
				main.world.event(ev)
				main.audio.radio.event(ev,main.g)
			"pop","beam","blast","hit","enemy_shot","splatter","chain","reaction","gate_arc","ice_burst","split","displace","turret","shatter","deflect","spawn","pad","land","dash","revive","echo_shot":
				main.world.event(ev,other)
	other.events.clear()
