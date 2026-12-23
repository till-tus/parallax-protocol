extends SceneTree
# End-to-end playthrough on the native scene. The pilot can only supply
# normal player input. No forced room clears, immunity or enemy edits.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const G=preload("res://game/combat.gd")
const Pilot=preload("res://tests/flight_control.gd")
var m
var bot
var tag="flight"
var args
var dt=1./55.
var ticks=0
var checks=0
var bad=0
var pics=0
var stride=8
var initial=0
var start=0
var doors=0
var medkits=0
var weapons=0
var seen={}
var restores=0
var hero=0
var code=129623
var level=0
var allow_loss=false
var brief=false
const UP=Vector3.UP

func _init():call_deferred("test")

func expect(condition,msg):
	checks+=1
	if condition:return
	bad+=1
	if bad<12:printerr("FAIL ",msg," screen=",m.phase," frame=",ticks)

func wait_render(n=2):
	if m.phase!="play":
		for _i in 10:m.menu.update(.028)
	for _i in n:await RenderingServer.frame_post_draw

func capture(id):
	if "--no-pics" in args:return
	await wait_render(4)
	var target=root.get_texture().get_image()
	var err=target.save_png(ProjectSettings.globalize_path("res://.work/"+tag+"_"+id+".png"))
	expect(err==OK,"write "+id)
	pics+=1

# A menu click pitches its sound using the engine RNG. Its debounce
# depends on rendered frame time. Never let it pick the arena layout.
func random_deploy():
	m.audio.last_played["click"]=m.audio.time
	seed(code)
	randf_range(.937,1.064) # Keep the original full-audio seed schedule.
	m.menu.trigger("deploy")

func press(id):
	await wait_render()
	for r in m.menu.regions:
		if r.id==id and not r.disabled:
			m.menu.focus=id
			m.menu.on_keys=true
			m.menu.accept()
			return
	expect(false,"missing control "+id)
	# Keep collecting other checks if one button is disabled unexpectedly.
	m.act(id)

func step(aim,move,buttons=0,focus=false):
	assert(m.phase=="play")
	m.yaw=atan2(-aim.x,-aim.z)
	m.pitch=asin(clampf(aim.y,-.995,.995))
	m.g.focussed=focus
	m.step_game(dt,move,buttons)
	if not m.g.pos.is_finite() or not m.camera.global_position.is_finite():expect(false,"nonfinite world")
	ticks+=1
	if ticks%stride==0:await RenderingServer.frame_post_draw

func visit_shop():
	var p=m.offers
	var r=m.run
	var old=r.tickets
	if not seen.has("supply"):
		await capture("store")
	for j in 2:
		if j==0:
			if p.can_buy(2) and r.hp<=r.max_hp-21:await press("pick_2")
			if p.can_buy(3):await press("pick_3")
		if p.can_buy(0) and not r.needs_swap(p.state.shop[0].id):await press("pick_0")
		if p.can_buy(1) and bot.gun_rating(r,p.state.shop[1].id)>bot.gun_rating(r,r.gun()):
			await press("pick_1")
			if m.phase=="swap_gun":await press("replace_"+str(1-r.slot))
		if j==1 or r.tickets<p.stock_price()+67:break
		var stock=p.state.shop.duplicate(true)
		await press("restock")
		expect(p.state.refreshed and stock[0].id!=p.state.shop[0].id and stock[1].id!=p.state.shop[1].id,"new stock")
		if not seen.has("refresh"):
			await capture("stock")
			seen.refresh=true
	expect(r.tickets>=0 and r.tickets<=old,"affordable")
	await press("back")
	expect(m.phase=="play","leave store")

func take_reward():
	for n in 14:
		if m.phase=="play" or m.phase in ["win","lost"]:return
		if m.phase=="shop":
			await visit_shop()
			return
		var r=m.run
		var p=m.offers
		if m.phase=="swap_gun":
			var replace=0 if bot.gun_rating(r,r.weapons[0].id)<bot.gun_rating(r,r.weapons[1].id) else 1
			await press("replace_"+str(replace))
		elif m.phase=="swap_charm":
			await press("replace_"+str(0 if r.lost_findings(r.keepsake).size()<r.lost_findings(r.secondary).size() else 1))
		elif m.phase=="replace":
			var weakest=50.
			var which=0
			for i in r.charms.size():
				var id=r.charms.keys()[i]
				var value=bot.rating(r,id)+r.rank(id)*1.3+(36. if id=="shield" else .0)
				if value<weakest:weakest=value;which=i
			await press("replace_"+str(which))
		elif m.phase=="reward":
			var k=p.state.kind
			if not seen.has(k):
				await capture(k)
				seen[k]=true
			var idx=0
			var best=-INF
			for i in p.state.options.size():
				var value=bot.rating(r,p.state.options[i])
				if value>best:best=value;idx=i
			var choice=p.state.options[idx]
			if k=="charm" and r.needs_swap(choice) and best<10.21:
				await press("roll" if p.rolls_left() and r.tickets>=p.reroll_cost() else "skip")
			elif k=="gun" and p.option(idx).kind=="gun" and r.weapons.size()>1 and best<=bot.gun_rating(r,r.gun()):await press("skip")
			elif k=="keepsake" and r.needs_charm_swap(choice):await press("skip")
			else:await press("pick_"+str(idx))
		else:
			expect(false,"unhandled choice")
			return
	expect(false,"reward loop")

func play_combat():
	var r=m.run
	var was_boss=r.is_boss()
	var id=str(r.sector+1)
	var t=0
	var g=m.g
	var before=r.kills
	var suspended=false
	var gun=r.gun()
	while m.phase=="play" and not g.cleared and t<7600:
		var action=bot.tick(g,dt)
		await step(action[0],action[1],action[2],action[3])
		t+=1
		if r.at==0 and t==172:await capture("sector"+id)
		if was_boss and t==147:await capture("guardian"+id)
		if r.room==3 and t==182 and not suspended and not g.cleared and m.phase=="play":
			var prev=m.g.pos
			var kills=r.kills
			var credits=r.tickets
			var random_state=g.rng.state
			m.back()
			await press("save_exit")
			await capture("continue")
			expect(m.g==null and not m.profile.saved.is_empty(),"return to title")
			var bank=m.profile.lab(r.hero).data
			m.profile.read()
			await press("continue")
			expect(m.phase=="pause" and m.g.pos==prev and bank==m.profile.lab(r.hero).data,"suspend and restore")
			await press("resume")
			g=m.g
			r=m.run
			expect(g.rng.state==random_state and r.kills==kills and r.tickets==credits,"restore exact simulation")
			restores+=1
			suspended=true
	expect(t<7600,"fight stalled")
	if t>=7600:return false
	if m.phase=="lost":return false
	expect(g.bots.is_empty() and not g.failed,"clear by defeating all enemies")
	var wait=0
	while m.phase=="play" and not m.pending_screen.is_empty() and wait<111:
		await step(g.dir,Vector2.ZERO)
		wait+=1
	await take_reward()
	print("Flight ",r.sector+1," room ",r.room," ",r.cell().code," ",r.zone()," ",gun," ",r.kills-before," kills, ",g.hurt_total," damage / ",r.hp," HP, ",r.tickets," credits, ",r.charms.size()," findings, ",r.keepsake,":",r.keepsake_rank,". ",snappedf(t*dt,.1),"s")
	return true

func walk(goal:Vector3,reach:float):
	var last=m.g.pos
	var still=0
	var g=m.g
	for i in 560:
		if g.pos.distance_to(goal)<reach:return true
		var waypoint=g.arena.waypoint(g.pos,goal,.436)
		var heading=bot.flat(waypoint-g.pos).normalized()
		var look=bot.flat(goal-g.pos).normalized()
		var move=Vector2(heading.dot(look.cross(UP)),-look.dot(heading))
		var jump=G.JUMP if still>7 and g.grounded else 0
		await step(look,move,jump)
		if last.distance_to(g.pos)<.018:still+=1
		else:still=0
		last=g.pos
	return g.pos.distance_to(goal)<reach+.118

func collect():
	var g=m.g
	var r=m.run
	for obj in g.drops.duplicate():
		if not g.actionable(obj):continue
		if obj.kind=="gun" and r.weapons.size()>1 and bot.gun_rating(r,obj.id)<=bot.gun_rating(r,r.gun()):continue
		if not await walk(obj.p,1.42):continue
		var d=g.nearby_drop()
		if not d or d.uid!=obj.uid:continue
		if not seen.has("drop_"+obj.kind):
			await capture("drop_"+obj.kind)
			seen["drop_"+obj.kind]=true
		var was=r.gun()
		var hp=r.hp
		m.play_action("interact")
		if was!=r.gun():
			weapons+=1
			if bot.gun_rating(r,was)>bot.gun_rating(r,r.gun()) and r.weapons[1-r.slot].id==was:
				for _i in 17:await step(g.dir,Vector2.ZERO)
				await step(g.dir,Vector2.ZERO,G.SWAP)
		if r.hp>hp:medkits+=1

func gate(index:int):
	var g=m.g
	var r=m.run
	if index<0 or index>r.choices.size():
		expect(false,"unknown door")
		return false
	var transfer=index==r.choices.size()
	var goal=g.arena.gate_to_sector if transfer else g.arena.gates[index]
	var passed=await walk(goal,1.88)
	if not passed and g.nearby_door()!=index:
		expect(false,"cannot reach exit %s from %s"%( [goal,g.pos] ))
		return false
	expect(g.nearby_door()==index,"door interaction ready")
	var at=r.at
	var room=r.room
	var sector=r.sector
	for _i in 4:
		if g!=m.g:break
		m.play_action("interact")
		if m.g==g and m.phase=="play":await step(g.dir,Vector2.ZERO)
	var moved=(m.g!=g and (m.run.at!=at or m.run.sector!=sector))
	if moved:doors+=1
	expect(moved,"gate room %d"%room)
	return moved

func leave():
	var r=m.run
	if r.is_boss():return await gate(r.choices.size())
	var selected=-1
	var from=r.at
	for i in r.choices.size():
		var d=r.choices[i]
		if d.target==from+1:selected=i
		if d.kind not in ["archive","supply","clinic"]:continue
		if not await gate(i):return false
		var g=m.g
		expect(r.is_safe() and g.cleared,"no fight in "+d.kind)
		if not g.at_service():
			await walk(g.arena.service,4.52)
		expect(g.at_service(),"reachable attendant in "+d.kind)
		if not seen.has(d.kind):await capture("service_"+d.kind)
		m.play_action("interact")
		if d.kind=="archive":
			expect(m.phase=="map" and r.cells.all(func(c):return c.seen),"complete archive scan")
			m.back()
		elif m.phase!="play":await take_reward()
		seen[d.kind]=true
		if not seen.has("transit"):
			m.play_action("map")
			await capture("transit")
			await press("goto_"+str(from))
			expect(m.phase=="play" and m.run.at==from,"map return")
			seen.transit=true
		else:
			if not await gate(0):return false
		expect(m.g.cleared and r.at==from and r.cell().claimed,"return to collected chamber")
	return await gate(selected)

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	if "--hero" in args:hero=int(args[args.find("--hero")+1])
	if "--seed" in args:code=int(args[args.find("--seed")+1])
	if "--tier" in args:level=int(args[args.find("--tier")+1])
	if "--stride" in args:stride=int(args[args.find("--stride")+1])
	brief="--brief" in args
	allow_loss="--loss" in args
	start=Time.get_ticks_msec()
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.profile.file_name="res://.work/profile_"+tag+".sav"
	m.profile.memory_only=false
	var redline="--redline" in args
	var daily="--daily" in args
	if redline or hero>=4:
		m.profile.stats.victories=1
		m.profile.stats.max_guardians=5
		m.profile.stats.stations=C.NIKO_GOAL
		m.profile.stats.champions=[1,1,1,1,1,1]
		m.profile.stats.kills=721
	var prior_wins=m.profile.stats.victories
	if "--lab" in args:
		m.profile.lab(hero).data=1477
		for i in C.RESEARCH.size():
			while m.profile.cost(i,hero)>0:m.profile.invest(i,hero)
	bot=Pilot.new(code)
	if "--starter" in args:bot.preferred_firearm=C.HEROES[hero].gun
	await press("new")
	await press("hero_"+str(hero))
	await press("tier_"+str(level))
	await press("routes")
	if daily or redline:
		await press("redline" if redline else "daily")
		await wait_render()
		random_deploy()
		code=m.run.code
		if daily:
			expect(m.run.mode()=="daily" and code==m.profile.daily_code() and m.run.daily_date==m.profile.today(),"daily seed and date")
			expect(m.run.research.is_empty() and m.run.difficulty==0,"daily rules")
		if redline:
			expect(m.run.mode()=="redline" and m.run.difficulty>=1 and m.run.tech("reserve")==0,"Redline difficulty")
			expect(m.run.itinerary[3]==0 and m.run.zone()!=0,"Redline route")
	else:
		await press("seed")
		for chr0 in str(code):await press("digit_"+chr0)
		await press("apply_seed")
		await press("deploy")
	expect(m.phase=="play" and m.run.code==code,"fresh deployment via menus")
	for fight in 68:
		if bad>0:break
		if redline:expect(m.run.mutator!="" and m.run.tech("reserve")==0 and m.run.mode()=="redline","active anomaly in every encounter")
		if daily:expect(m.run.research.is_empty() and m.run.mode()=="daily","daily restrictions persist")
		if not await play_combat():break
		if m.phase=="win":break
		await collect()
		if fight==5 or (m.run.sector==4 and m.run.at==4):
			m.play_action("map")
			await capture("map"+str(fight))
			await press("map_1")
			await capture("loadout"+str(fight))
			m.back()
		if brief and fight>=5:break
		if not await leave():break
	var r=m.run
	if brief:expect(r.clears>=6 and restores>0,"brief run")
	elif m.phase=="lost":
		print("Defeated by ",m.result_reason)
		expect(allow_loss and m.profile.saved.is_empty(),"expedition lost")
		await capture("lost")
	else:
		expect(m.phase=="win" and r.bosses.size()==5 and r.sector==4,"five guardians")
		expect(m.profile.stats.victories==prior_wins+1 and m.profile.saved.is_empty(),"victory recorded")
		if redline:expect(m.profile.stats.redline_wins==1 and m.profile.open_paints()[7],"Redline unlock")
		if daily:expect(m.profile.stats.daily_wins==1 and m.profile.daily_best()==r.score,"daily victory and score")
		await capture("won")
		if m.phase=="win":
			await press("unlocks")
			await press("category_3")
			await capture("unlocked")
			expect(m.profile.variant_open("continuum") and m.profile.variant_open("redline"),"post-clear modes")
			m.back()
			await press("home")
			await press("records")
			await capture("record")
			expect(m.profile.stats.records[0].won,"records from debrief")
			m.back()
			await press("research")
			if m.profile.cost(0)>0:await press("invest_0")
			await capture("research")
	print("FLIGHT ",checks-bad,"/",checks," checks, ",ticks," ticks, ",pics," frames saved, real seconds ",snapped((Time.get_ticks_msec()-start)*.001,.01))
	print("Pilot ",r.code," (",r.hero,"), ",r.clears," fights, ",r.bosses.size()," guardians, ",r.kills," eliminations, ",r.shots," shots, ",r.perfects," reloads, ",r.apparatus," apparatus, ",doors," doors, ",medkits," medkits, ",weapons," guns, ",restores," resumes, ",m.profile.stats.earned," data. ",seen.keys())
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
