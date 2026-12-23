extends SceneTree
# Regression tests for the five launch plans, both scoreboards and all rewards.
# Uses only a temporary profile, including when generating menu screenshots.
const Game=preload("res://game/main.gd")
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
var m
var checks:=0
var bad:=0
var pics:=0
var tag:="unlock"
var quiet=false
var all=false
var args

func _init():call_deferred("test")

func expect(condition,reason):
	checks+=1
	if condition:return
	bad+=1
	if bad<18:printerr("FAIL ",reason)

func screen(id="",frames=2):
	if m.phase!="play":
		for j in 14:m.menu.update(.024)
	for i in frames:await RenderingServer.frame_post_draw
	if id=="" or quiet:return
	var image=root.get_texture().get_image()
	var error=image.save_png(ProjectSettings.globalize_path("res://.work/"+tag+id+".png"))
	expect(error==OK,"export screenshot")
	pics+=1

func joy(k):
	var e=InputEventJoypadButton.new()
	e.button_index=k
	e.pressed=true
	m._input(e)

func key(k,digit=false):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	if digit:e.unicode=k
	m._input(e)

func hover(id):
	for r in m.menu.regions:
		if r.id==id:
			var p=r.bounds.get_center()
			var hot=m.menu.target_at(p)
			m.menu.on_keys=false
			m.menu.hovered=hot
			expect(hot==id,"mouse target %s got %s"%[id,hot])
			return
	expect(false,"missing hover %s in %s"%[id,m.phase])

func select(id):
	hover(id)
	m.menu.trigger(id)
	await screen()

func navigate_to(goal:String):
	var prev=m.menu.focus
	var paths={prev:[]}
	var todo=[prev]
	var keys=[JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT]
	var dirs=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	while not todo.is_empty() and not paths.has(goal):
		var pending=todo.pop_front()
		for i in dirs.size():
			m.menu.focus=pending
			m.menu.navigate(dirs[i])
			var to=m.menu.focus
			if paths.has(to):continue
			paths[to]=paths[pending]+[keys[i]]
			todo.append(to)
	m.menu.focus=prev
	if not paths.has(goal):
		expect(false,"No directional path in %s from %s to %s"%[m.phase,prev,goal])
		m.menu.focus=goal
		return
	for k in paths[goal]:joy(k)
	expect(m.menu.focus==goal,"directional path to "+goal)

func activate(id:String):
	navigate_to(id)
	joy(JOY_BUTTON_A)
	await screen()

func verify_progress():
	var groups=m.menu.achievement_groups()
	var n=0
	var seen=[]
	for group in groups:
		for item in group:
			n+=1
			var open=item.now>=item.need
			var reward=item.name in m.profile.rewards()
			expect(open==reward,"progress agrees with award for "+item.name)
			expect(item.name not in seen and item.need>=1,"unique nonempty milestone "+item.name)
			seen.append(item.name)
			if not open:continue
			if group==groups[0]:expect(m.profile.hero_available(item.id),"hero")
			if group==groups[1]:expect(item.id in m.profile.mastered_charms(),"charm")
			if group==groups[2]:expect(m.profile.open_paints()[item.id],"finish")
			if group==groups[3]:expect(m.profile.variant_open(item.id),"mode")
	expect(n==19,"19 rewards")

func profile_data():
	var p=m.profile
	expect(p.rewards().is_empty(),"none earned at launch")
	verify_progress()
	for value in 103:
		var s=p.stats
		s.kills=value*10
		s.stations=value
		s.flawless=int(value*.54)
		s.victories=int(value/5)
		s.hard_wins=maxi(0,value-14)
		s.redline_wins=maxi(0,value-30)
		s.best_wave=maxi(0,value-20)
		s.perfect_reloads=value
		s.max_guardians=mini(5,int(value/3))
		for j in 8:s.wins[j]=int(value>j*4)
		for j in 6:s.champions[j]=mini(4,maxi(0,value-j*5-1))
		verify_progress()
	expect(p.rewards().size()==19,"all 19 awards achievable")
	p.stats=p.DEFAULT_STATS.duplicate(true)

func boards():
	var p=m.profile
	var awarded=[]
	for i in 12:
		p.begin_run()
		var r=Run.new()
		r.start(316875+i,i%8,i%3,i==2,i%8,{},"redline" if i==8 else "random")
		r.score=607342+61322*i
		r.elapsed=945.8+278*i
		r.clears=23
		r.kills=540+13*i
		r.sector=i%5
		r.bosses=C.BOSS_IDS.slice(0,5)
		r.equip("micro")
		r.perfects=41
		r.flawless=11
		r.experiments=range(22)
		r.add_gun(C.GUNS.keys()[i])
		var won=i<9
		p.finish(r,won,"Singularity contained" if won else "Centrifugal field")
		if i==0:
			expect("Continuum" in p.new_awards and "Redline" in p.new_awards,"post-clear milestones awarded")
			expect(C.HEROES[7].name in p.new_awards,"late specialist")
		for entry in p.new_awards:
			expect(entry not in awarded,"one-time award")
			awarded.append(entry)
		p.begin_run(true)
		var loop=Run.new()
		loop.start(379289+i,(i+2)%8,i%3,false,i%8,{},"continuum")
		loop.endless_wave=3*i+2
		loop.score=35623+153221*i
		loop.elapsed=2768.-139*i
		loop.kills=2187-13*i
		p.finish(loop,false,"Orbital relay")
		for entry in p.new_awards:
			expect(entry not in awarded,"arena one-time award")
			awarded.append(entry)
	expect(p.stats.attempts==12 and p.stats.arena_runs==12,"separate attempts")
	expect(p.stats.victories==9 and p.stats.defeats==3,"arena never counts as campaign")
	expect(p.stats.best_wave==35 and p.stats.arena_longest==2768. and p.stats.arena_best_elims==2187,"best values outside board")
	expect(awarded.size()==19,"19 awards once")
	verify_progress()
	for board in [p.stats.records,p.stats.arena_records]:
		expect(board.size()==8,"top 8")
		for j in range(1,8):expect(board[j].score<board[j-1].score,"score order")

func gallery(label):
	await activate("unlocks")
	var groups=m.menu.achievement_groups()
	for i in 4:
		await activate("category_"+str(i))
		for j in groups[i].size():
			var id="milestone_"+str(j)
			if j%2==0:await activate(id)
			else:await select(id)
			expect(m.milestone_group==i and m.milestone_item==j,"select "+id)
			await screen(label+str(i)+"_"+str(j) if all or j==groups[i].size()-1 else "")
	joy(JOY_BUTTON_B)
	await screen()

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	quiet="--quiet" in args
	all="--all" in args
	m=Game.new()
	m.testing=true
	m.scripted_inputs=true
	root.add_child(m)
	# Only the explicit m._input() calls below drive this offscreen pilot.
	m.set_process_input(false)
	await screen("home")
	profile_data()
	await gallery("locked")
	await activate("new")
	await screen("crew0")
	await activate("routes")
	for id in ["random","seed","daily","redline","continuum"]:
		navigate_to(id)
		await screen(id)
		if id in ["redline","continuum"]:
			joy(JOY_BUTTON_A)
			expect(m.phase=="routes" and m.mode=="random","can't play locked "+id)
			m.message_life=0.
	await activate("seed")
	await screen("seedbase")
	for i in [3,0,9,7,5,4]:await activate("digit_"+str(i))
	expect(m.menu.focus=="apply_seed","seed completion selects apply")
	await screen("seeded")
	joy(JOY_BUTTON_A)
	await screen()
	expect(m.seed_text=="309754" and m.mode=="seed" and m.phase=="crew","controller seed")
	await activate("routes")
	await activate("seed")
	await select("reset_digits")
	for i in [2,3,7,8,2,7]:key(KEY_0+i,true)
	key(KEY_BACKSPACE)
	key(KEY_2,true)
	await screen("seedtyped")
	key(KEY_ENTER)
	await screen()
	expect(m.seed_text=="237822" and m.phase=="crew","typed seed")
	await activate("routes")
	await select("daily")
	expect(m.mode=="daily" and m.phase=="crew","mouse selects daily")
	await screen("dailycrew")
	joy(JOY_BUTTON_B)
	await screen()
	boards()
	await screen("all")
	await gallery("open")
	await activate("records")
	navigate_to("record_6")
	await screen("record")
	await activate("board_1")
	await select("record_4")
	m.menu.hovered=""
	await screen("endless")
	expect(m.detail_record==4,"hold record detail")
	joy(JOY_BUTTON_B)
	await screen()
	await activate("new")
	await activate("routes")
	navigate_to("continuum")
	await screen("continuumok")
	await select("continuum")
	expect(m.phase=="crew" and m.mode=="continuum","mouse continue")
	for j in 9:
		await select("paint_"+str(j))
		expect(m.paint==j,"paint visible "+str(j))
		await activate("hero_"+str(j%8))
		if all or j==8:await screen("finish"+str(j))
	await activate("routes")
	await activate("redline")
	expect(m.phase=="crew" and m.difficulty>=1,"redline open")
	m.act("tier_0")
	expect(m.difficulty>=1 and m.mode=="redline","minimum tier enforced")
	await screen("redcrew")
	await activate("deploy")
	for _step in 173:m.step_game(1./60.,Vector2.ZERO,0)
	expect(m.run.mode()=="redline" and m.run.paint==8,"deploy chosen finish")
	await screen("redflight")
	print("Milestones ",checks-bad,"/",checks," checks, ",pics," GPU captures")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad>0 else 0)
