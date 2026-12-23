extends SceneTree
# Economic contracts, separate from the distribution and campaign studies.
# All profiles are in memory. Never open the player's save here.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Sector=preload("res://game/sector.gd")
const Profile=preload("res://game/profile.gd")
const Prizes=preload("res://game/prizes.gd")
var checks:=0
var bad:=0

func check(ok,message:String):
	checks+=1
	if ok:return
	if bad<10:printerr("FAIL ",message)
	bad+=1

func pilot():
	var p=Profile.new()
	p.memory_only=true
	return p

func launch(p):
	p.begin_run()
	var r=Run.new()
	r.start(481215,0,0,false,0,p.lab().tech)
	return r

func ledger():
	var p=pilot()
	var r=launch(p)
	r.kills=500
	r.perfects=60
	r.flawless=2
	p.finish(r,false,"No clears")
	check(p.lab().data==0 and not p.lab().grant_claimed,"raw kill farming gives no research data")
	r=launch(p)
	r.clears=2
	p.finish(r,false,"Short run")
	check(p.lab().data==1 and not p.lab().grant_claimed,"a quick defeat preserves the grant")
	p=pilot()
	r=launch(p)
	r.clears=3
	var g=Sim.new(r)
	for _n in 3:
		p.save_room(g,.0,.0,"play",{})
		check(p.lab().data==9 and p.stats.earned==9 and p.lab().grant_claimed,"one field grant")
		g=p.restore()
		check(g.run.launch_grant and g.run.data_earned()==9,"reloaded progress and grant")
	r=g.run
	r.clears=7
	r.bosses=["iris"]
	r.kills=105
	r.flawless=7
	p.credit(r)
	check(p.lab().data==11,"opening guardian supports two starter ranks")
	r.clears=17
	r.sector=1
	r.kills=213
	r.experiments=range(15)
	r.perfects=40
	p.finish(r,false,"Second sector")
	check(p.lab().data==13 and p.stats.last_run.data==13,"sector two ledger and summary")
	check(p.invest(0) and p.invest(1) and p.research_level()==2 and p.lab().data==2,"two common upgrades")
	check(p.rewards().is_empty(),"no early permanent unlocks")
	for id in C.RESEARCH.size():check(not p.invest(id),"cannot afford a third rank")
	p.credit(r)
	p.finish(r,false,"Duplicate")
	check(p.lab().data==2 and p.stats.defeats==1 and p.stats.earned==13,"no duplicate settlement")
	r=launch(p)
	check(r.max_hp==106 and r.tech("power")==1,"purchases follow the player")
	r.clears=17
	r.bosses=["iris"]
	r.sector=1
	p.finish(r,false,"Second sector")
	check(not r.launch_grant and r.data_earned()==5 and p.lab().data==7,"one-time grant stays spent")
	check(p.invest(0) and p.lab().data==0 and p.research_level()==3,"normal subsequent purchase")
	r=launch(p)
	r.clears=15
	var prior=r.data_earned()
	for id in C.BOSS_IDS.slice(0,5):
		r.bosses.append(id)
		var total=r.data_earned()
		check(total>prior,"guardians pay for progression")
		prior=total
	r.clears=42
	check(r.data_earned()==33,"full clear grows with depth")
	r=Run.new()
	r.start(120045,0,0,false,0,{},"continuum")
	r.endless_wave=5
	r.bosses=["sol"]
	check(r.data_earned()==4,"Continuum uses wave progress")
	r.endless_wave=30
	r.bosses=C.BOSS_IDS.duplicate()
	check(r.data_earned()==27,"endless guardians do not index past campaign")
	p=pilot()
	r=launch(p)
	r.clears=9
	p.save_room(Sim.new(r),0.,0.,"play",{})
	p.saved.state.erase("data_adjustment")
	p.total_credited.data=41
	p.lab().data=41
	p.stats.earned=41
	var saved_run=p.restore().run
	for _i in 3:p.credit(saved_run)
	check(saved_run.data_earned()==41 and p.lab().data==41,"pre-patch checkpoints retain the bank")
	saved_run.clears=10
	p.credit(saved_run)
	check(p.lab().data==42,"old run earns new awards incrementally")

func inventory():
	var p=pilot()
	var r=launch(p)
	check(r.salvage(3,0)==0 and r.scrap==3,"partial salvage")
	p.save_room(Sim.new(r),0.,0.,"play",{})
	r=p.restore().run
	check(r.salvage(3,1)==2 and r.tickets==2 and r.scrap==0,"salvage and elite payments survive a reload")
	r.clears=1
	r.reward="gold"
	var a=Prizes.new(r)
	check(a.finish_room(r.secure_chamber(false,[]))=="doors" and r.tickets==11,"a bounty pays only credits")
	for level in 5:
		r=launch(p)
		r.enter_sector(level)
		r.equip("vial")
		r.equip("micro")
		var s=Prizes.new(r)
		s.state.kind="charm"
		s.state.left=1
		s.next_screen()
		s.state.options=["ice"]
		var start=2 if level>=2 else 1
		check(r.offered_rank("ice")==start and s.choose(0)=="doors" and r.rank("ice")==start,"visible and awarded rank match")
		check(r.offered_rank("ice")==mini(3,start*2),"upgrade ceiling")
		check(r.offered_rank("echoes")==1,"prototype cannot double")
		r.add_charm("pepper")
		check(r.offered_rank("pepper")==(3 if level>=2 else 2),"owned finding previews the real rank")
		for id in ["shoe","wing","fuse","time","coolant"]:r.add_charm(id)
		s.state.kind="charm"
		s.state.left=1
		s.next_screen()
		s.state.options=["star"]
		check(s.choose(0)=="replace" and r.rank("star")==0,"review before trade")
		var save=s.checkpoint()
		s=Prizes.new(r)
		s.restore(save)
		check(s.replace(0)=="doors" and r.rank("star")==start and r.rank("ice")==0,"replacement honors offered rank")
		check(r.charms.size()==7,"no additional slots")

func milestones():
	var p=pilot()
	check(p.rewards().is_empty() and not p.hero_available(4) and not p.hero_available(-1),"fresh unlocks")
	p.stats.champions=[2,1,1,1,0,0]
	p.stats.stations=C.NIKO_GOAL-1
	p.stats.max_guardians=3
	check(not p.hero_available(4) and not p.hero_available(5) and not p.hero_available(6),"crew before thresholds")
	check("vial" in p.mastered_charms() and "jar" in p.mastered_charms(),"distinct guardian and apparatus milestones")
	p.stats.champions[0]+=1
	p.stats.stations+=1
	p.stats.max_guardians+=1
	check(p.hero_available(4) and p.hero_available(5) and p.hero_available(6) and not p.hero_available(7),"career versus single-run unlocks")
	p.stats.flawless=17
	p.stats.perfect_reloads=99
	p.stats.kills=499
	check("moth" not in p.mastered_charms() and "glass" not in p.mastered_charms() and not p.open_paints()[1],"charm and finish thresholds")
	p.stats.flawless+=1
	p.stats.perfect_reloads+=1
	p.stats.kills+=1
	check("moth" in p.mastered_charms() and "glass" in p.mastered_charms() and p.open_paints()[1],"charm and finish awarded")
	p=pilot()
	p.stats.champions[0]=1
	p.stats.stations=20
	p.stats.perfect_reloads=32
	p.honor_previous_milestones()
	check(p.hero_available(4) and p.hero_available(5) and "glass" in p.mastered_charms(),"retain previously earned awards")

func layouts():
	var extra=0
	var direct=0
	for i in 512:
		var seed_number=100000+posmod(81929*i+317361,900000)
		var floor_plan=Sector.new()
		var cells=floor_plan.generate(seed_number,0,0)
		var rerun=Sector.new().generate(seed_number,0,0)
		check(cells==rerun,"deterministic reward deal")
		var drafts=0
		var spine=0
		var caches=0
		var services=0
		for c in cells:
			if not c.index or c.kind=="boss":continue
			if c.kind in Sector.SAFE:
				services+=2*int(c.kind=="supply")
				continue
			var draws=int(c.reward=="charm")+2*int(c.reward=="double")
			drafts+=draws
			if c.index<floor_plan.spine:
				spine+=draws
				direct+=int(c.reward=="gun")
			caches+=int(c.reward=="gun")
			check(c.reward!="double" or c.kind=="breach","twins require risk")
		check(spine==1,"guaranteed early choice")
		check(drafts<=2 and drafts+services<C.MAX_CHARMS,"first sector cannot saturate slots")
		check(caches<=1,"limited marked weapons")
		extra+=int(drafts==2)
	check(extra>190 and extra<340 and direct>150 and direct<460,"layout diversity")

func _init():
	ledger()
	inventory()
	milestones()
	layouts()
	print("Pacing ",checks-bad,"/",checks," across 512 opening sectors")
	quit(int(bad>0))
