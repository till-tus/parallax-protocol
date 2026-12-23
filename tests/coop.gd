extends SceneTree
const Lan=preload("res://game/lan.gd")
const Coop=preload("res://game/coop.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const A={"code":472751,"hero":0,"tier":0,"paint":0,"tech":{"vital":1}}
const B={"code":372190,"hero":1,"tier":2,"paint":1,"tech":{"fortune":1}}
var failures:=0
var checks:=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init():call_deferred("start")

func start():
	banking()
	combat()
	rewards()
	services()
	campaign()
	await network(true)
	await network(false)
	print("LAN co-op ",checks-failures,"/",checks)
	quit(int(failures>0))

func cmd(action=0,arg=0,room=1):
	return {"move":Vector2.ZERO,"look":Vector3.FORWARD,"focus":false,"buttons":0,"paused":false,"action":action,"arg":arg,"room":room}

func banking():
	var profile=Profile.new()
	profile.memory_only=true
	var solo=Run.new()
	solo.start(556389,1,1,false)
	profile.begin_run()
	profile.save_room(Sim.new(solo),0.,0.,"play",{})
	var slot=profile.saved.duplicate(true)
	var ledger=profile.total_credited.duplicate()
	var rewards=profile.rewards()
	var stats=profile.stats.duplicate(true)
	for i in 2:
		var g=Coop.new([A,B]).players[0]
		var r=g.run
		r.coop_carry=profile.lab(0).get("half_point",0)
		r.clears=3 if not i else 1
		r.kills=2000
		r.flawless=100
		r.perfects=1000
		r.experiments=range(140)
		r.damage=100000
		profile.save_room(g,0.,0.,"play",{})
		profile.credit(r)
		profile.finish(r,true,"Co-op")
		profile.finish(r,true,"Duplicate")
		check(profile.lab(0).data==4+i and r.data_earned()==(4 if not i else 1),"half grant, half point carry and no duplicate")
	check(profile.rewards()==rewards and profile.saved==slot and profile.total_credited==ledger,"solo slot and unlocks untouched")
	var guard=Coop.new([A,B]).players[0].run
	guard.bosses=Run.C.BOSS_IDS.slice(0,5)
	guard.clears=40
	profile.finish(guard,true,"Victory")
	check(guard.data_earned()==16 and profile.lab(0).data==21,"late expedition gives half data")
	for key in stats:
		if key not in ["earned","labs"]:check(stats[key]==profile.stats[key],"career "+key)
	var fresh=Run.new()
	fresh.start(999000,0,0,false)
	fresh.clears=3
	profile.begin_run()
	profile.credit(fresh)
	check(fresh.grant_amount==4 and profile.lab(0).data==26,"half grant left for solo")

func combat():
	var team=Coop.new([A,B])
	var g=team.players[0]
	var other=team.players[1]
	var solo=Sim.new(g.run)
	check(g.formation_size(1)==solo.formation_size(1)+1,"extra enemy")
	check(g.pos!=other.pos and g.run.max_hp==106 and other.run.free_rolls==1,"independent pilots")
	g.pos=Vector3(0,0,11)
	other.pos=Vector3(0,0,9)
	g.dir=Vector3.FORWARD
	var hp=other.run.hp
	g.blast(other.body(),5.,500.,true,"bomb")
	g.projectile("rocket",other.body(),Vector3.FORWARD,true,100.,.3)
	g.tick_orbs(.01,.01)
	g.Weapons.fire(g,g.C.GUNS[g.run.gun()])
	check(other.run.hp==hp and g.run.hp==106,"no explosive, projectile or hitscan friendly fire")
	g.projectile("ball",other.body(),Vector3.RIGHT,false,7.,.3)
	g.tick_orbs(.01,.01)
	check(other.run.hp==hp-7 and g.run.hp==106,"hostile projectile can hit guest")
	other.invuln=0
	g.shockwave(g.pos+Vector3.FORWARD,10.,11,"shock")
	g.tick_hazards(.05)
	check(other.run.hp==hp-18 and g.run.hp==95,"one ring hits both")
	other.invuln=0
	other.hurt(999,g.pos,"buzz")
	check(other.downed and not g.failed and g.nearest_pilot(other.pos)==g,"target living partner")
	g.clear_room()
	check(other.run.hp==23 and not other.downed and g.cleared and other.cleared,"return on clear")
	team=Coop.new([A,B])
	for player in team.players:player.hurt(999,Vector3.ZERO,"buzz")
	team.tick([cmd(),cmd()])
	check(team.players[0].failed and team.players[1].failed,"team wipe")

func rewards():
	var team=Coop.new([A,B])
	var g=team.players[0]
	var b=team.players[1]
	g.begin()
	g.wave=g.wave_count
	g.wave_wait=0.
	team.tick([cmd(),cmd()])
	check(team.deciding(0) and team.deciding(1),"each gets an opening charm")
	team.delay=0
	team.tick([cmd(Lan.PICK),cmd()])
	g.pos=g.arena.gates[0]
	team.tick([cmd(Lan.USE),cmd()])
	check(team.room==1 and not team.deciding(0) and team.deciding(1),"can't skip partner's choice")
	team.tick([cmd(),cmd(Lan.PICK,1)])
	check(g.run.keepsake!="" and b.run.keepsake!="","separate charm choices")
	team.tick([cmd(Lan.USE),cmd()])
	check(team.room==2 and team.players[0].run.at==team.players[1].run.at,"both travel")
	for reward in ["charm","gun"]:
		team=Coop.new([A,B])
		for player in team.players:
			player.run.clears=2
			player.run.reward=reward
			player.run.cell().reward=reward
			player.run.equip("jar")
		g=team.players[0]
		g.begin()
		g.wave=g.wave_count
		g.wave_wait=0.
		team.tick([cmd(),cmd()])
		team.delay=0
		team.tick([cmd(Lan.PICK),cmd(Lan.PICK)])
		if reward=="charm":
			for player in team.players:check(player.run.charms.size()==1,"independent finding")
		else:
			check(g.run.weapons.size()==2 and team.players[1].run.weapons.size()==1 and team.prizes[1].gun_taken,"one shared Arsenal weapon")
			team.tick([cmd(),cmd(Lan.PICK,1)])
			check(not team.deciding(1),"other pilot can fit a mod")
	team=Coop.new([A,A])
	g=team.players[0]
	b=team.players[1]
	b.pos=g.pos
	g.drops.append({"kind":"gun","id":g.run.reward_options("gun",1)[0],"p":g.pos,"uid":44,"since":-1.})
	team.tick([cmd(Lan.USE),cmd(Lan.USE)])
	check(g.drops.is_empty() and b.drops.is_empty() and g.run.weapons.size()+b.run.weapons.size()==3,"pickup race cannot duplicate")

func network(mismatch:bool):
	var host=Lan.new()
	var guest=Lan.new()
	if mismatch:guest.version="1.2"
	host.start(A)
	guest.start(B,"127.0.0.1")
	for i in 150:
		host.poll()
		guest.poll()
		if host.state in [Lan.PLAYING,Lan.IDLE] and guest.state in [Lan.PLAYING,Lan.IDLE]:break
		await process_frame
	if mismatch:
		check(host.state==Lan.IDLE and guest.state==Lan.IDLE and "version" in host.error.to_lower(),"reject different releases on both peers "+host.error+" / "+guest.error)
		host.close()
		guest.close()
		return
	check(host.state==Lan.PLAYING and guest.state==Lan.PLAYING and host.crew==guest.crew,"local TCP handshake "+host.error+" / "+guest.error)
	if host.state!=Lan.PLAYING or guest.state!=Lan.PLAYING:return
	check(not host.listener.is_listening(),"no third slot")
	var games=[Coop.new(host.crew),Coop.new(guest.crew)]
	var peers=[host,guest]
	for i in 1800:
		for p in peers:
			var team=games[p.seat]
			p.poll()
			if p.state!=Lan.PLAYING:
				check(false,p.error)
				return
			if p.local.size()<Lan.WINDOW:
				var mask=Sim.FIRE if p.sent%3 else Sim.DASH
				p.send(Vector2(.35,-.3),Vector3.FORWARD,mask,false,p.sent==46,Lan.NONE,0,team.room,team.digest(p.sent))
			var pair=p.take()
			if pair:
				team.tick(pair)
				for player in team.players:player.events.clear()
		if games[1].frames>=480:break
		if i%4==0:await process_frame
	check(games[1].frames>=480 and games[0].players[1].run.shots>0 and games[0].players[0].bots.size()>0,"480 synchronized frames plus periodic checks")
	guest.close()
	for i in 60:
		host.poll()
		if host.state==Lan.IDLE:break
		await process_frame
	check(host.state==Lan.IDLE and host.error!="","disconnect reported")
	host.close()

func services():
	for service in ["archive","supply","clinic"]:
		var team=Coop.new([A,B])
		var runs=[]
		for player in team.players:
			var r=player.run
			r.cell().kind=service
			r.cell().layout=9
			r.enter_cell(0,2)
			r.hp=15
			r.tickets=80
			runs.append(r)
		team.enter(runs)
		for player in team.players:player.pos=Vector3(0,0,4)
		team.tick([cmd(Lan.USE,0,2),cmd(0,0,2)])
		match service:
			"archive":
				for r in runs:
					check(r.cells.all(func(c):return c.seen) and r.cell().claimed,"scan shared")
					check(r.charms.is_empty() and r.tickets==80,"no archive reward")
			"clinic":check(runs[0].hp==63 and runs[1].hp==15,"personal treatment")
			"supply":
				team.tick([cmd(Lan.PICK,2,2),cmd(Lan.USE,0,2)])
				check(runs[0].hp==47 and runs[0].tickets==31 and runs[1].tickets==80,"personal shop payment")
				check(team.prizes[1].can_buy(2) and not team.prizes[0].can_buy(2),"independent stock")
				team.tick([cmd(Lan.SKIP,0,2),cmd(Lan.SKIP,0,2)])
				check(not team.deciding(0) and not team.deciding(1),"both leave shop")

func campaign():
	var team=Coop.new([A,B])
	for n in 55:
		var g=team.players[0]
		g.begin()
		g.wave=g.wave_count
		g.wave_wait=0.
		team.tick([cmd(0,0,team.room),cmd(0,0,team.room)])
		if g.run.finished():break
		team.delay=0
		for i in 2:team.tick([cmd(Lan.SKIP,0,team.room),cmd(Lan.SKIP,0,team.room)])
		for player in team.players:player.events.clear()
		var old=team.room
		var b=team.players[1]
		if g.run.is_boss():b.pos=b.arena.gate_to_sector
		else:
			for k in g.run.choices.size():
				if g.run.choices[k].target==g.run.at+1:b.pos=b.arena.gates[k]
		team.tick([cmd(0,0,old),cmd(Lan.USE,0,old)])
		check(team.room==old+1 and team.players[0].run.at==team.players[1].run.at,"guest door and lift")
	for i in 2:check(team.players[i].run.finished() and team.prizes[i].state.screen=="win","five guardians")
