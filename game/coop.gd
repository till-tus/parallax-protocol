extends RefCounted

const Lan=preload("res://game/lan.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
const DECISIONS=["reward","replace","swap_gun","swap_charm","shop"]
var players:=[]
var prizes:=[]
var room:=0
var frames:=0
var checks:={}
var delay:=0
var paused:=[false,false]
var scanned:=[false,false]

func _init(crew:Array):
	var runs=[]
	for cfg in crew:
		var r=Run.new()
		r.coop=true
		r.start(crew[0].code,cfg.hero,crew[0].tier,false,cfg.paint,cfg.tech)
		runs.append(r)
	enter(runs)

func enter(runs:Array):
	room+=1
	delay=0
	players.clear()
	prizes.clear()
	for r in runs:
		players.append(Sim.new(r))
		prizes.append(Prizes.new(r))
	players[0].pair_with(players[1])

func deciding(i:int) -> bool:
	return prizes[i].state.screen in DECISIONS

func travel(index:int,transit:bool):
	var runs=[]
	for g in players:
		g.stash()
		var r=g.run
		var changed=false
		if transit:changed=r.transit(index)
		elif index==r.choices.size():changed=r.advance_sector()
		else:changed=r.advance(index)
		if not changed:return
		runs.append(r)
	enter(runs)

func decide(i:int,cmd:Dictionary):
	var p=prizes[i]
	var g=players[i]
	var before=g.run.loadout_version
	var old_gun=g.run.gun()
	match cmd.action:
		Lan.PICK:
			if p.state.screen in ["reward","shop"]:p.choose(cmd.arg)
		Lan.REPLACE:p.replace(cmd.arg)
		Lan.SKIP:p.skip()
		Lan.CANCEL:p.cancel()
		Lan.ROLL:p.roll()
		Lan.RESTOCK:
			if p.state.screen=="shop":p.refresh_stock()
	if before!=g.run.loadout_version:
		g.reload_left=0.
		g.burst=0
		g.spin=0.
		g.swap_left=.17
		g.sound("charm")
		if g.run.reward=="gun" and old_gun!=g.run.gun():
			var partner=prizes[1-i]
			partner.gun_taken=true
			if partner.state.screen=="swap_gun":partner.cancel()

func process_actions(pair:Array):
	# A matching frame resolves a contested pickup once, host first.
	# Always finish both players' choices before allowing a room change.
	var door=-1
	var transit=false
	for i in 2:
		var cmd=pair[i]
		var g=players[i]
		if cmd.action==Lan.NONE or g.downed:continue
		if deciding(i):
			decide(i,cmd)
		elif cmd.action==Lan.USE:
			if g.take_drop():continue
			if g.at_service():
				var archive=g.run.cell().kind=="archive" and not g.run.cell().claimed
				var hp=g.run.hp
				prizes[i].service()
				if g.run.hp>hp:g.fx("heal",{"amount":g.run.hp-hp})
				if archive:
					scanned[i]=true
					prizes[1-i].service()
			elif door<0 and not paused[1-i]:door=g.nearby_door()
		elif cmd.action==Lan.TRAVEL and door<0 and not paused[1-i]:
			door=cmd.arg
			transit=true
	if door>=0 and players[0].cleared and not deciding(0) and not deciding(1) and not scanned.has(true):
		travel(door,transit)

func tick(pair:Array):
	frames+=1
	# Both sides can have up to WINDOW frames already in flight.
	if frames%120==0:
		var values=[room,delay,players[0].bots.size(),players[0].orbs.size()]
		for g in players:
			values.append_array([g.pos,g.run.hp,g.run.damage,g.run.tickets,g.run.gun(),g.run.charms,g.rng.state])
		checks[frames+Lan.WINDOW]=hash(values)
	scanned.fill(false)
	for i in 2:paused[i]=pair[i].paused
	if pair[0].room!=room or pair[1].room!=room:return
	if delay>0:
		if not paused.has(true):delay-=1
		return
	var current=room
	if not paused.has(true) or players[0].cleared:process_actions(pair)
	if current!=room or paused.has(true) or deciding(0) or deciding(1):return
	var first=players[0]
	var cleared=first.cleared
	for sub in 2:
		first.step_pair(Lan.TICK*.5,pair[0],pair[1])
		for input in pair:input.buttons&=Sim.FIRE
		if first.failed or first.cleared!=cleared:break
	if not cleared and first.cleared:
		for i in 2:
			for ev in players[i].events:
				if ev.tag=="clear":prizes[i].finish_room(ev)
		delay=81 if first.run.is_boss() else 56

func digest(sequence:int) -> int:
	var value=checks.get(sequence,0)
	checks.erase(sequence)
	return value
