extends "res://tests/flight.gd"
# Exercise the endless mode using the same closed loop pilot as a campaign.
# Only the pre-run profile is a fixture. No alterations to live combat.
var waves:=0
var peak:=0
var cycles:=0
var limit:=50
var panels:=0
var last_frame:=0

func checkpoint():
	var old=m.g
	var previous=[m.run.room,m.run.kills,m.run.score,m.g.pos,m.g.rng.state,m.g.bots.size(),m.g.orbs.size(),m.g.relay.duplicate(true)]
	m.back()
	await press("save_exit")
	m.profile.read()
	await press("continue")
	expect(m.phase=="pause","pause on return")
	await press("resume")
	var restored=[m.run.room,m.run.kills,m.run.score,m.g.pos,m.g.rng.state,m.g.bots.size(),m.g.orbs.size(),m.g.relay]
	expect(restored==previous and m.g!=old,"wave including in-flight bullets and relay survives disk restart")
	restores+=1

func test():
	args=OS.get_cmdline_user_args()
	tag="survival"
	if "--tag" in args:tag=args[args.find("--tag")+1]
	if "--hero" in args:hero=int(args[args.find("--hero")+1])
	if "--seed" in args:code=int(args[args.find("--seed")+1])
	if "--tier" in args:level=int(args[args.find("--tier")+1])
	if "--stride" in args:stride=int(args[args.find("--stride")+1])
	if "--limit" in args:limit=int(args[args.find("--limit")+1])
	stride=maxi(1,stride)
	start=Time.get_ticks_msec()
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.profile.file_name="res://.work/profile_"+tag+".sav"
	m.profile.memory_only=false
	m.profile.stats.victories=1
	m.profile.stats.max_guardians=5
	m.profile.stats.stations=C.NIKO_GOAL
	m.profile.stats.champions=[1,1,1,1,1,1]
	m.profile.stats.kills=721
	if "--lab" in args:
		m.profile.lab(hero).data=1477
		for i in C.RESEARCH.size():
			while m.profile.cost(i,hero)>0:m.profile.invest(i,hero)
	bot=Pilot.new(code)
	await press("new")
	await press("hero_"+str(hero))
	await press("tier_"+str(level))
	await press("routes")
	await press("continuum")
	await wait_render()
	random_deploy()
	expect(m.phase=="play" and m.run.endless and m.g.arena.edge==25.,"deploy arena")
	var last_score=0
	var last_elapsed=0.
	var seen_relay={}
	while waves<limit and bad==0:
		if m.phase=="lost":break
		if m.phase in ["reward","shop","replace","swap_gun","swap_charm"]:
			panels+=1
			await take_reward()
			continue
		if m.phase!="play":
			expect(false,"unexpected menu")
			break
		var g=m.g
		var r=g.run
		var action=bot.tick(g,dt)
		if not g.cleared:
			var d=g.nearby_drop()
			if d and d.kind=="heal" and g.actionable(d):m.play_action("interact")
		if g.relay.is_empty()==false:
			var phase=g.relay.shape
			if not seen_relay.has(phase):
				await capture("relay"+str(phase))
				seen_relay[phase]=true
		await step(action[0],action[1],action[2],action[3])
		if m.phase=="lost":break
		if waves==1 and restores==0 and g.orbs.size()>=4 and not g.cleared:
			await checkpoint()
			continue
		peak=maxi(peak,g.orbs.size())
		if ticks-last_frame>165*55:
			expect(false,"formation lasted more than 165 seconds")
			break
		if r.endless_wave==waves:continue
		waves+=1
		last_frame=ticks
		expect(waves==r.endless_wave and r.clears==waves,"wave advanced once")
		expect(r.score>last_score and r.elapsed>last_elapsed,"time and score increase")
		if waves%5==0:
			cycles+=1
			expect(r.bosses.size()==cycles and g.cleared and r.cell().cleared,"guardian opens shop")
			await capture("clear"+str(waves))
		print("Wave ",waves," ",C.ZONES[r.zone()].short," ",snappedf(r.elapsed-last_elapsed,.1)," s / ",r.hp," health / ",r.kills," eliminations / ",r.score," points / ",r.gun()," ",r.keepsake," ",r.charms.size())
		last_score=r.score
		last_elapsed=r.elapsed
	if m.phase=="lost":
		await capture("lost")
		expect(m.profile.saved.is_empty(),"no spare life")
		expect(m.profile.stats.best_wave==waves and m.profile.stats.arena_records.size()==1,"wave record")
		expect(m.profile.stats.records.is_empty(),"arena score does not alter campaign records")
	elif waves>=limit:
		m.save_now()
		expect(m.profile.restore()!=null,"continue beyond test horizon")
	expect(waves>0,"at least one full wave")
	print("SURVIVAL ",checks-bad,"/",checks," checks, ",ticks," input frames, ",waves," waves, ",cycles," bosses, ",panels," choices, ",restores," restores, ",peak," peak live projectiles, ",m.run.code," / ",m.result_reason)
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
