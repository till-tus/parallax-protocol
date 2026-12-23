extends SceneTree
# Paired Optics budgets. Play either the backbone plus adjacent services or
# every encounter. Force all formations dead to isolate supply from survival.
# Favor a new finding over a rank and spend only on findings, including the
# one paid restock. This deliberately pressures the seven-slot limit.
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
const Profile=preload("res://game/profile.gd")
const C=preload("res://game/catalog.gd")
var r
var t
var failures:=0
var file

func _init():
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if args.size() else 24
	if args.size()>1:
		var folder=args[2] if args.size()>2 else "res://.work"
		file=FileAccess.open(folder.path_join(args[1].get_file()+".csv"),FileAccess.WRITE)
		if not file:
			printerr("FAIL cannot open output CSV")
			quit(1)
			return
	for sweep in [false,true]:
		var totals={}
		for i in count:
			sample(100000+posmod(81929*i+317361,900000),i%4,sweep)
			for key in t:totals[key]=totals.get(key,0)+t[key]
			if file:
				if not i and not sweep:file.store_csv_line(PackedStringArray(["seed","sweep"]+t.keys()))
				file.store_csv_line(PackedStringArray([r.code,int(sweep)]+t.values()))
		for key in totals:totals[key]=snappedf(float(totals[key])/count,.001)
		print("Sweep" if sweep else "Direct"," / ",count," routes | ",totals)
	if file:file.close()
	print("Sector loot ",2*count," attempts, ",failures," failures")
	quit(int(failures>0))

func sample(code:int,hero:int,sweep:bool):
	r=Run.new()
	r.start(code,hero,0,false)
	t={"kills":0,"clears":0,"credit":0,"drafts":0,"archive":0,"shop":0,"floor_guns":0,"gun_rooms":0,"opening_drop":0,"slots":0,"full":0,"data":0}
	var guardian=-1
	var supply=-1
	var archive=-1
	for c in r.cells:
		if c.kind=="boss":
			guardian=c.index
			continue
		if guardian>=0 and not sweep:
			if not c.kind in ["supply","archive"] or c.links.values()[0]>=guardian:continue
		if c.kind=="supply":supply=c.index
		elif c.kind=="archive":archive=c.index
		elif c.kind!="clinic":fight(c.index)
	if archive>=0:
		r.enter_cell(archive,0)
		var prize=Prizes.new(r)
		t.archive=1
		take(prize,prize.service())
	if supply>=0:
		r.enter_cell(supply,0)
		var merchant=Prizes.new(r)
		merchant.service()
		for _item in 2:
			if not merchant.can_buy(0):break
			t.shop+=1
			if merchant.choose(0)=="replace":merchant.replace(0)
			if r.tickets<merchant.stock_price()+merchant.state.shop[0].price or not merchant.refresh_stock():break
	fight(guardian)
	t.kills=r.kills
	t.clears=r.clears
	t.credit=r.credits_gained
	t.slots=r.charms.size()
	t.full=int(t.slots==C.MAX_CHARMS)
	var profile=Profile.new()
	profile.memory_only=true
	profile.begin_run()
	profile.finish(r,false,"Optics budget")
	t.data=profile.stats.data if profile.stats.has("data") else profile.lab(hero).data
	if r.bosses.size()!=1 or r.tickets<0 or t.slots>C.MAX_CHARMS:failures+=1

func fight(index:int):
	r.enter_cell(index,0)
	var g=Sim.new(r)
	g.emit_fx=false
	for formation in g.wave_count:
		g.next_wave()
		var i=0
		while i<g.bots.size():
			var e=g.bots[i]
			e.spawn=0.
			e.phase=3
			g.hit(e,100000.,e.center(),false,"",true)
			i+=1
		g.bots.clear()
	for d in g.drops:
		if d.kind!="gun":continue
		t.floor_guns+=1
		if not index:t.opening_drop+=1
		if r.weapons.size()<2:r.add_gun(d.id)
	var p=Prizes.new(r)
	var result=r.secure_chamber(r.stage_seed()%4==0,[])
	take(p,p.finish_room(result))

func take(p,action:String):
	var left=4
	while action=="reward" and left>0:
		left-=1
		var choice=0
		if p.state.kind=="charm":
			if not r.is_safe():t.drafts+=1
			for i in p.state.options.size():
				if not r.rank(p.state.options[i]):
					choice=i
					break
		elif p.state.kind=="gun":t.gun_rooms+=1
		action=p.choose(choice)
		if action in ["replace","swap_gun"]:action=p.replace(0)
	if action!="doors":failures+=1
