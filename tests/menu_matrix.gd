extends SceneTree
# Automated accessibility and layout exercise, rendered with the native
# canvas. Every screen uses the game itself, with a staged local profile.
const SubtitleProbe=preload("res://tests/probe_captions.gd")
const Game=preload("res://game/main.gd")
const Run=preload("res://game/run.gd")
const Probe=preload("res://tests/probe_menu.gd")
const C=preload("res://game/catalog.gd")
const Prizes=preload("res://game/prizes.gd")
const Sim=preload("res://game/combat.gd")
const Sheet=preload("res://game/lines.gd")
var m
var q
var args
var tag="mat"
var inspect_all=false
var all_content=false
var pictures=[]
var active_scale=1
var checks=0
var bad=0
var notes={}
var context=""
var layout_count=0
var photos=0
var measures=0
var hovers=0
var key_states=0
var arrow_gaps=0
var log_file
var stop_on_warning=false
var subtitles
var check_speech=false
var speech_frames=0
var inspect_controls=[]

func _init():call_deferred("test")

func issue(t,message):
	var key=t+" "+message
	if key in notes:return
	notes[key]=context
	log_file.store_line(context+"   "+key)
	if notes.size()<16:print("  ",context," ",key)
	if stop_on_warning:bad+=1

func ok(condition,reason):
	checks+=1
	if condition:return
	bad+=1
	if bad<10:printerr("FAIL ",context," ",reason)
	log_file.store_line("FAIL "+context+" "+reason)

func joy(k):
	var e=InputEventJoypadButton.new()
	e.pressed=true
	e.button_index=k
	m._input(e)

func key(k,reversed=false):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	e.shift_pressed=reversed
	m._input(e)

func point(p):
	return q.get_global_transform_with_canvas()*(p*q.unit+q.origin)

func mouse(p):
	var e=InputEventMouseMotion.new()
	e.position=point(p)
	e.relative=Vector2(12,-5)
	m._input(e)

func click(p):
	mouse(p)
	for pressed in [true,false]:
		var e=InputEventMouseButton.new()
		e.pressed=pressed
		e.position=point(p)
		e.button_index=MOUSE_BUTTON_LEFT
		m._input(e)

func point_for_id(id):
	for reg in q.regions:
		if reg.id==id:return reg.bounds.get_center()
	return Vector2.ZERO

func aim_at(id):
	for reg in q.regions:
		if reg.id==id:
			mouse(reg.bounds.get_center())
			ok(q.hovered==id and not q.on_keys,"mouse "+id+" got "+q.hovered)
			return true
	ok(false,"missing hover "+id)
	return false

func check_caption():
	var speaking=not m.audio.radio.line.is_empty() and m.profile.config.subtitles
	var eligible=m.phase in ["crew","lost","win","settings"]
	var panel=subtitles.panel
	if not speaking or not eligible:
		if panel.has_area():issue("CAPTION","panel on wrong screen")
		return
	speech_frames+=1
	if not panel.has_area() or subtitles.visible_line!=m.audio.radio.line:
		issue("CAPTION","missing text "+m.audio.radio.line)
		return
	if not q.full.encloses(panel):issue("CAPTION","outside safe area "+str(panel))
	for t in subtitles.small:issue("CAPTION",t)
	for region in q.regions:
		if region.bounds.intersects(panel):issue("CAPTION","over button "+region.id)
	for ink in q.labels:
		if ink.r.intersects(panel):issue("CAPTION","over menu text "+ink.t)

func diagnostic():
	if check_speech:check_caption()
	measures+=q.labels.size()
	for e in q.issues:issue("INK",e)
	for e in q.tiny:issue("SMALL",e)
	for e in q.clipped:issue("WIDTH",e)

func frame(count=1):
	q.age=1.2
	q.changed_t=0.
	q.update(.56)
	q.now=1.46
	for i in count:await RenderingServer.frame_post_draw
	diagnostic()

func picture(id,force_image=false):
	if not force_image and "--gallery" not in args and id not in pictures:return
	var image=root.get_texture().get_image()
	var fname="res://.work/%s%d_%s.png"%[tag,active_scale,id]
	ok(image.save_png(ProjectSettings.globalize_path(fname))==OK,"save "+id)
	photos+=1

func travel_paths():
	var routes={q.focus:[]}
	var work=[q.focus]
	var dirs=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
	var keys=[JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]
	while not work.is_empty():
		var from=work.pop_front()
		for i in 4:
			var id=q.neighbor(from,dirs[i])
			if id.is_empty() or routes.has(id):continue
			routes[id]=routes[from]+[keys[i]]
			work.append(id)
	return routes

func audit(id,explore):
	layout_count+=1
	if m.change_key!="":return
	var previous=q.focus
	var starting=q.on_keys
	var old_hover=q.hovered
	var onscreen=[]
	var unique=[]
	for r in q.regions:
		ok(r.id not in unique,"duplicate region "+r.id)
		unique.append(r.id)
		ok(q.full.encloses(r.bounds),"outside "+r.id+" rect "+str(r.bounds))
		if r.disabled:continue
		ok(q.target_at(r.bounds.get_center())==r.id,"covered "+r.id)
		onscreen.append(r.id)
	ok(not onscreen.is_empty() and previous in onscreen,"valid initial selection "+previous)
	if onscreen.is_empty():return
	var paths=travel_paths()
	var extra=[]
	for name in onscreen:
		if not paths.has(name):extra.append(name)
	if not extra.is_empty():
		arrow_gaps+=extra.size()
		issue("DIRECTION",id+" from "+previous+" to "+str(extra))
	var reachable=[]
	for i in onscreen.size():
		reachable.append(q.focus)
		joy(JOY_BUTTON_RIGHT_SHOULDER)
	ok(q.focus==previous,"controller focus loop")
	for j in onscreen:ok(j in reachable,"focusable "+j)
	if m.phase!="map" or m.key_code("map")!=KEY_TAB:
		for i in onscreen.size():
			key(KEY_TAB,true)
			ok(q.focus==reachable[onscreen.size()-1-i],"keyboard reverse tab")
	for token in onscreen:
		if not aim_at(token):continue
		hovers+=1
		if explore:
			await frame()
			ok(q.hovered==token and q.highlight(token),"drawn hover "+token+" got "+q.cursor()+" at "+str(q.last_pointer))
			if id+"."+token in inspect_controls:picture(id+".mouse."+token,true)
		q.focus=previous
		q.on_keys=true
		if token in paths:
			for k in paths[token]:joy(k)
		else:
			for j in reachable.find(token):joy(JOY_BUTTON_RIGHT_SHOULDER)
		ok(q.focus==token and q.on_keys,"controller navigation "+token)
		key_states+=1
		if explore:
			await frame()
			ok(q.highlight(token),"drawn focus "+token+" got "+q.cursor()+" at "+str(q.last_pointer))
			if id+"."+token in inspect_controls:picture(id+".pad."+token,true)
	q.on_keys=starting
	q.hovered=old_hover
	q.focus=previous
	log_file.flush()

func screen(id,phase,selection="",explore=true):
	context="%s %d / %s"%[phase,active_scale,id]
	m.go(phase,selection)
	q.on_keys=true
	await frame(2)
	picture(id)
	await audit(id,inspect_all and explore)
	if selection and q.enabled(selection):
		aim_at(selection)
		await frame()
		picture(id+"_mouse")
		ok(q.hovered==selection,"pointer persists")

func boards():
	var p=m.profile
	for i in 12:
		p.begin_run()
		var r=Run.new()
		r.start(316875+i,i%8,i%3,i==6,i%8,{},"redline" if i==8 else "random")
		r.score=607342+61322*i
		r.elapsed=945.8+278*i
		r.clears=31+i
		r.kills=540+13*i
		r.sector=i%5
		r.bosses=C.BOSS_IDS.slice(0,5)
		r.equip("micro")
		for k in 7:
			for n in 1+k%3:r._install_finding(C.CHARMS.keys()[i+k])
		r.perfects=41
		r.flawless=11
		r.experiments=range(22)
		r._install_gun(C.GUNS.keys()[i])
		var won=i<9
		p.finish(r,won,"Singularity contained" if won else "Centrifugal field")
		p.begin_run(true)
		var loop=Run.new()
		loop.start(379289+i,(i+2)%8,i%3,false,i%8,{},"continuum")
		loop.endless_wave=3*i+2
		loop.score=35623+153221*i
		loop.elapsed=2768.-139*i
		loop.kills=2187-13*i
		loop.equip("vial")
		for k in 7:loop._install_finding(C.CHARMS.keys()[35-i-k])
		p.finish(loop,false,"Orbital relay")
	for i in C.RESEARCH.size():
		var spec=C.RESEARCH[i]
		p.lab().tech[spec.id]=spec.cost.size()-int(i not in [0,5,7])
	p.lab().data=12583
	p.stats.earned=13468
	ok(p.rewards().size()==19,"all unlocks populated")
	p.stats.seen=C.GUNS.keys()+C.KEEPSAKES.keys()
	for group in C.DIVISIONS:p.stats.seen.append_array(group)
	for id in C.PAIRS:p.stats.seen.append("pair_"+id)
	for id in C.FITTINGS:p.stats.seen.append("mod_"+id)
	p.stats.sectors=range(C.ZONES.size())
	p.stats.enemies=C.FOES.keys()
	for z in C.ZONES.size():p.stats.seen.append("experiment_"+str(z))

func narration(actor,slot=0):
	m.audio.radio.line=Sheet.LINES[actor][slot] if actor else ""
	m.audio.radio.who="Meridian" if actor=="control" else (C.HEROES[m.selected_hero].short if actor else "")
	m.audio.radio.remaining=200.

func field_discovery():
	# A fresh file has the controls and general operating instructions only.
	for j in range(1,7):
		m.guide_page=j
		await screen("unseen"+str(j),"guide","book_"+str(j),false)
		ok(q.guide_entries(j).is_empty(),"clean guide "+str(j))
		label_shown("NO ENTRIES YET")
	var stats=m.profile.stats
	stats.seen=["glass","jar","mint","popper","clover","link","resonator"]
	stats.sectors=[2]
	ok(q.guide_entries(1)==[2] and q.guide_entries(2)==["popper"] and q.guide_entries(3)==["mint"],"discovered entries only")
	ok(q.guide_entries(4).size()==2 and q.guide_entries(5).is_empty(),"individual discoveries never spoil pairs")
	stats.seen.erase("resonator")
	m.guide_page=1
	await screen("sector_only","guide","index_0",false)
	for label in q.labels:
		ok(label.t!=C.ZONES[2].law and not label.t.contains(C.FOES.sol.name.to_upper()),"unvisited experiment and boss hidden")
	stats.seen.append("pair_resonator")
	m.guide_page=5
	await screen("pair_only","guide","index_0",false)
	ok(q.guide_entries(5)==["resonator"],"one discovered pair")
	for label in q.labels:ok(label.t!=C.CHARMS.resonator.name,"undiscovered rare hidden")
	stats.seen=[]
	stats.sectors=[]
	m.guide_page=0

func front():
	await screen("launch","home","new")
	await screen("empty","records")
	await field_discovery()
	await screen("nolabs","research","invest_6")
	m.selected_hero=6
	await screen("locked","crew","hero_6")
	await screen("lockroute","routes","redline")
	for j in 4:
		m.milestone_group=j
		await screen("lock"+str(j),"unlocks","milestone_0")
	m.selected_hero=0
	boards()
	await screen("research","research")
	for j in 2:
		m.board=j
		await screen("board"+str(j),"records","record_7")
	for j in 4:
		m.milestone_group=j
		await screen("milestones"+str(j),"unlocks","milestone_1")
	for id in ["random","seed","daily","continuum","redline"]:
		m.mode=id
		await screen("route"+id,"routes",id,id=="random")
	m.seed_draft=""
	await screen("emptyseed","seed")
	m.seed_draft="862115"
	await screen("seed","seed","apply_seed")
	m.seed_text=m.seed_draft
	for i in C.HEROES.size():
		m.mode=["random","seed","daily","redline","continuum"][i%5]
		m.difficulty=maxi(1 if m.mode=="redline" else 0,i%3)
		m.selected_hero=i
		m.paint=i+1
		narration(C.CREW_IDS[i])
		await screen("crew"+str(i),"crew","paint_"+str(i+1),i in [0,2,3])
	narration("")
	for j in 3:
		m.prefs_tab=j
		await screen("settings"+str(j),"settings",["slider_motion","cycle_dynamic_range","cycle_ui_scale"][j])
		if check_speech:
			narration("control",0)
			await screen("preview" if j==1 else ("preview"+str(j)),"settings",["slider_motion","slider_voice_volume","toggle_flashes"][j],true)
			narration("")
		if j==2 and all_content:
			for level in 3:
				m.profile.config.quality=level
				m.use_settings()
				await screen("preset"+str(level),"settings","cycle_quality",false)
	for pad in [false,true]:
		m.binding_pad=pad
		await screen("pad" if pad else "bindings","controls","bind_power")
		m.change_key="interact"
		await screen("bindpad" if pad else "bindkey","controls")
		m.change_key=""
	await screen("legal","legal")
	await screen("notices","notices","notice_next")
	for j in 7:
		m.guide_page=j
		m.book_item=[0,0,1,10,4,0,0][j]
		await screen("guide"+str(j),"guide","index_"+str(m.book_item))
		if all_content:
			for i in [6,6,12,39,5,10,4][j]:
				m.book_item=i
				q.on_keys=true
				q.focus="index_"+str(i)
				context="guide %d item %d"%[j,i]
				await frame()
	for name in ["exit","restart","retire","reset_keys","reset_settings"]:
		m.confirm_action=name
		await screen(name,"confirm","back")
func populate(r):
	r.access(C.KEEPSAKES.keys())
	r.weapons.clear()
	r.slot=0
	r._install_gun("tesla")
	r._install_gun("spinner")
	r.fit("tesla","tuner")
	r.fit("spinner","feed")
	r.fit("spinner","latch")
	r.equip("moth")
	r.equip("glass")
	r.equip("glass")
	for id in ["clover","twin","ball","lens","mint","shield","donut"]:
		for rank in C.max_rank(id):r.add_charm(id)
	r.tickets=6974
	r.hp=65
	r.max_hp=258
	r.elapsed=4161.68
	r.flawless=21
	r.kills=1074
	r.clears=35
	r.score=1998226
	r.health_boosts=11
	r.apparatus=177
	r.breakthroughs={"dynamo":214,"thermal_shock":672,"shatter":183}
	r.bosses=C.BOSS_IDS.slice(0,4)

func offer(kind,options,stage="reward"):
	var p=Prizes.new(m.run)
	p.state.kind=kind
	p.state.options=options
	p.state.screen=stage
	p.state.left=1
	p.state.bonus=37
	p.state.perfect=true
	m.offers=p
	return p

func chamber_examples(r):
	# A live chamber is sealed even when previously cleared rooms are visible.
	var old=r.cells.duplicate(true)
	var prior_clears=r.clears
	var old_drops=m.g.drops.duplicate(true)
	var drops=[{"kind":"gun","id":"spinner"},{"kind":"heal","id":""}]
	m.g.cleared=false
	r.cell().cleared=false
	m.g.drops=drops.duplicate(true)
	r.clears=0
	await screen("active_map","map","goto_0",false)
	r.clears=prior_clears
	m.g.cleared=true
	r.cell().cleared=true
	m.g.drops=old_drops
	r.cells[3].kind="combat"
	r.cells[3].loot=drops
	r.cells[3].cleared=true
	await screen("loot_map","map","goto_3",false)
	for spec in ["clinic","archive","supply"]:
		var cell=r.cells[4]
		cell.cleared=true
		cell.claimed=false
		cell.kind=spec
		cell.mutator=""
		cell.shop={}
		if spec=="supply":
			var stock=[{"id":"echoes","kind":"charm","price":100},{"id":"scatter","kind":"gun","price":85},{"id":"heart","kind":"heal","price":49},{"id":"heart","kind":"heart","price":150}]
			cell.shop={"state":{"bought":[],"refreshed":false,"shop":stock}}
		await screen(spec+"_map","map","goto_4",false)
		cell.claimed=true
		if spec=="supply":
			cell.shop.state.refreshed=true
			cell.shop.state.bought=[0,1,2,3]
		await screen(spec+"_spent","map","goto_4",false)
	r.cells=old
	r.refresh()

func label_shown(expected:String,count=1):
	var total=0
	for entry in q.labels:
		if entry.t==expected:total+=1
	ok(total>=count,"detail missing "+expected+" ["+q.cursor()+"]")

func logbook_states(r):
	# A populated guide must use the active rank. Walk the complete list
	# while the run is suspended, including all ten one-off prototypes.
	var old=r.charms.duplicate()
	var second=r.secondary
	var level=r.secondary_rank
	r.secondary=""
	r.secondary_rank=0
	var pendant=r.keepsake
	var n=r.keepsake_rank
	var ids=[]
	for group in C.DIVISIONS:ids.append_array(group)
	for j in [3,4,5]:
		m.guide_page=j
		m.go("guide")
		var deck=ids if j==3 else (C.KEEPSAKES.keys() if j==4 else C.PAIRS.keys())
		for i in deck.size():
			var keys=[deck[i]] if j!=5 else C.owners(deck[i])
			for k in [1,2,3]:
				r.charms.clear()
				if j==3 and k>C.max_rank(keys[0]):continue
				for key in keys:
					if key in C.KEEPSAKES:
						if j==5 and key==keys[1]:
							r.secondary=key
							r.secondary_rank=k
						else:
							r.keepsake=key
							r.keepsake_rank=k
					else:r.charms[key]=mini(k,C.max_rank(key))
				context="equipped guide / %s / rank %d"%[str(keys),k]
				q.on_keys=true
				q.focus="index_"+str(i)
				await frame()
				if j==5:label_shown(C.PAIRS[deck[i]].name,2)
				else:
					label_shown("EQUIPPED")
					label_shown((C.CHARMS if j==3 else C.KEEPSAKES)[keys[0]].name,2)
	r.charms=old
	r.keepsake=pendant
	r.keepsake_rank=n
	r.secondary=second
	r.secondary_rank=level
	m.map_page=1
	m.go("map","map_1")

func full_bench(r):
	var old=r.charms.duplicate()
	var old_guns=r.weapons.duplicate(true)
	var slot=r.slot
	var second=r.secondary
	var level=r.secondary_rank
	r.secondary=""
	r.secondary_rank=0
	var pendant=r.keepsake
	var n=r.keepsake_rank
	q.on_keys=true
	for i in 18:
		r.weapons.clear()
		r._install_gun(C.GUNS.keys()[i%12])
		r._install_gun(C.GUNS.keys()[(i+1)%12])
		r.keepsake=C.KEEPSAKES.keys()[i%C.KEEPSAKES.size()]
		r.keepsake_rank=1+i%3
		r.charms.clear()
		for k in 7:
			var id=C.CHARMS.keys()[((i%6)*7+k)%36]
			for rank in mini(C.max_rank(id),1+i/6):r._install_finding(id)
		for part in C.FITTINGS:
			for n2 in C.MAX_RANK:r.fit(r.gun(),part)
		for j in 10:
			context="equipment %d / %d"%[i,j]
			if j<2:
				q.focus="inspect_gun_"+str(j)
				await frame()
				label_shown(C.GUNS[r.weapons[j].id].name,2)
			elif j==2:
				q.focus="inspect_charm"
				await frame()
				label_shown(C.KEEPSAKES[r.keepsake].name,2)
			else:
				q.focus="inspect_row_"+str(j-3)
				await frame()
				label_shown(C.CHARMS[r.charms.keys()[j-3]].name,2)
	r.charms=old
	r.weapons=old_guns
	r.slot=slot
	r.keepsake=pendant
	r.keepsake_rank=n
	r.secondary=second
	r.secondary_rank=level

func offer_sweep(r,findings_only:bool=false):
	var old=r.charms.duplicate()
	var second=r.secondary
	var level=r.secondary_rank
	r.secondary=""
	r.secondary_rank=0
	var pendant=r.keepsake
	var n=r.keepsake_rank
	q.on_keys=true
	var current=q.guide_entries(3)
	var decks=[current] if findings_only else [current,C.GUNS.keys(),C.KEEPSAKES.keys()]
	for deck in decks:
		for i in range(0,deck.size(),3):
			var ids=[deck[i],deck[(i+1)%deck.size()],deck[(i+2)%deck.size()]]
			var is_gear=ids[0] in C.GUNS
			var finding=ids[0] in C.CHARMS
			var catalog=C.GUNS if is_gear else (C.CHARMS if finding else C.KEEPSAKES)
			offer("charm" if finding else ("gun" if is_gear else "keepsake"),ids)
			for index in 3:
				var key=ids[index]
				for rank in (1 if is_gear else C.max_rank(key)):
					r.charms=old.duplicate()
					r.charms.erase(key)
					r.keepsake=pendant if pendant!=key else ("vial" if key!="vial" else "glass")
					r.keepsake_rank=1
					if rank>0:
						if finding:
							if r.charms.size()==C.MAX_CHARMS:r.charms.erase(r.charms.keys()[0])
							r.charms[key]=rank
						else:
							r.keepsake=key
							r.keepsake_rank=rank
					q.focus="pick_"+str(index)
					context="reward %s / held %d / sector %d"%[key,rank,r.sector+1]
					await frame()
					label_shown(catalog[key].name)
					if not is_gear:
						var after=rank+1
						if finding:
							# Claim the card in a separate loadout, including replacement,
							# then compare the rendered preview to the actual change.
							var copy=Run.new()
							copy.start(r.code,r.hero,0,false)
							if r.sector>0:copy.enter_sector(r.sector)
							for id in C.owners(key):copy.equip(id)
							copy.charms=r.charms.duplicate()
							var trade=Prizes.new(copy)
							trade.restore(m.offers.checkpoint())
							var action=trade.choose(index)
							if action=="replace":action=trade.replace(0)
							after=copy.rank(key)
							ok(action=="doors" and after==mini(rank+(2 if r.sector>=2 else 1),C.max_rank(key)),"finding rank awarded")
						var target=Probe.Notes.metric(key,after)
						if rank:target=Probe.Notes.metric(key,rank)+"    →    "+target
						label_shown(target)
	r.charms=old
	r.keepsake=pendant
	r.keepsake_rank=n
	r.secondary=second
	r.secondary_rank=level

func field():
	m.mode="seed"
	m.seed_text="129623"
	m.selected_hero=5
	m.difficulty=2
	m.paint=8
	m.deploy()
	m.g.cleared=true
	m.g.started=true
	var r=m.run
	for j in 59:m.step_game(1./75,Vector2.ZERO,0)
	m.pause_game()
	m.map_page=1
	await screen("early","map","map_1")
	populate(r)
	r.enter_sector(3)
	for cell in r.cells:
		cell.seen=true
		cell.cleared=cell.index%3!=1
		cell.visited=cell.cleared
	r.cells[0].cleared=true
	r.enter_cell(0,r.cells[0].links.keys()[0])
	m.enter_room()
	for i in 63:m.step_game(1./78.,Vector2.ZERO,0)
	m.save_now()
	await screen("pause","pause","save_exit")
	m.map_page=0
	await screen("map","map","goto_3")
	if all_content:await chamber_examples(r)
	m.map_page=1
	await screen("equipment","map","map_1")
	if all_content:
		m.guide_page=6
		await screen("installed","guide","index_2")
		label_shown("27% window")
		await logbook_states(r)
		await full_bench(r)
	var p=offer("charm",["time","crown","echoes"])
	p.state.left=2
	await screen("finding","reward","pick_2")
	ok(p.choose(2)=="replace","replace an item")
	await screen("replace","replace","replace_5")
	p=offer("gun",["rocket","mod/tesla/tuner","mod/spinner/latch"])
	await screen("weapon","reward","pick_0")
	await screen("tuner","reward","pick_1")
	label_shown("Upgrade Faraday")
	ok(p.choose(0)=="swap_gun","switch a gun")
	await screen("swap","swap_gun","replace_1")
	p=offer("keepsake",["glass","vial","jar"])
	await screen("pendant","reward","pick_0")
	ok(p.choose(1)=="swap_charm","review charm exchange")
	var cache=r.charms.duplicate()
	r.charms={"clover":2,"twin":3,"lens":1,"ball":3,"ghost":1,"echoes":1,"liner":2}
	await screen("replace_charm","swap_charm","replace_0")
	label_shown(C.CHARMS.echoes.name,2)
	label_shown(C.PAIRS.quench.name)
	label_shown(C.PAIRS.cavity.name)
	ok(p.cancel()=="reward","charm trade cancelled")
	r.charms=cache
	m.go("reward")
	if all_content:
		await offer_sweep(r)
		var stage=r.sector
		r.sector=0
		await offer_sweep(r,true)
		r.sector=stage
	for c in r.cells:
		if c.kind=="supply":
			r.enter_cell(c.index,c.links.keys()[0])
			break
	if not r.is_shop():
		r.cell().kind="supply"
		r.cell().cleared=true
	p=Prizes.new(r)
	m.offers=p
	ok(p.service()=="shop","enter supply")
	p.state.shop[0].id="echoes"
	p.state.shop[1].id="rocket"
	await screen("supply","shop","pick_0")
	ok(p.choose(1)=="swap_gun","paid trade")
	await screen("trade","swap_gun","replace_1")
	p.cancel()
	ok(p.choose(0)=="replace","paid finding")
	await screen("exchange","replace","replace_1")
	p.cancel()
	p.choose(2)
	p.refresh_stock()
	await screen("refreshed","shop","pick_3")
	r.tickets=20
	await screen("broke","shop","back")
	p=Prizes.new(r)
	r.cell().shop={}
	m.offers=p
	p.service()
	r.hp=r.max_hp
	r.tickets=317
	await screen("full","shop","back")
	m.profile.new_awards=["Continuum","Redline",C.HEROES[7].name,C.KEEPSAKES.micro.name+" • Gold clasp"]
	var live=r
	var debrief=Run.new()
	debrief.start(129623,5,2,false,8)
	populate(debrief)
	debrief.enter_sector(4)
	for room in debrief.cells:
		if room.kind=="boss":
			debrief.enter_cell(room.index,room.links.keys()[0])
			debrief.cell().cleared=true
			break
	debrief.bosses.append("umbra")
	m.run=debrief
	m.result_reason="Singularity contained"
	narration("control",6)
	await screen("win","win","retry")
	if all_content:
		var label=q.showing_award()
		click(point_for_id("unlocks"))
		await frame()
		ok(m.phase=="unlocks","new unlock opened")
		label_shown(label,2)
		joy(JOY_BUTTON_B)
		await frame()
		ok(m.phase=="win","return from award")
	m.run=live
	r.anomaly=1
	m.result_reason="Centrifugal field"
	narration("control",8)
	await screen("lost","lost","crew")
	narration("")
	m.profile.new_awards=[]
	m.home()
	await screen("resumable","home","continue")
	m.mode="continuum"
	m.deploy()
	r=m.run
	populate(r)
	r.room=36
	r.endless_wave=35
	p=offer("charm",["crown","ufo","time"])
	p.state.left=2
	await screen("loopreward","reward","pick_1")
	await screen("loopmap","map","map_1")
	await screen("looppause","pause","resume")
	m.result_reason="Orbital relay"
	await screen("loopend","lost","retry")
	m.home()
	await screen("savedloop","home","continue")

func setup_game():
	m=Game.new()
	m.menu.free()
	m.menu=Probe.new()
	m.testing=true
	m.scripted_inputs=true
	root.add_child(m)
	# Only the explicit m._input() calls below drive this offscreen pilot.
	m.set_process_input(false)
	m.set_process(false)
	if check_speech:
		for ui in m.overlay.get_children():
			if ui.get_script()==Game.Subtitles:
				ui.free()
				break
		subtitles=SubtitleProbe.new()
		subtitles.main=m
		m.overlay.add_child(subtitles)
	q=m.menu
	q.watch=true
	m.profile.config.ui_scale=active_scale
	await RenderingServer.frame_post_draw

func test():
	args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	var list=[0,1,2]
	if "--scale" in args:list=[int(args[args.find("--scale")+1])]
	inspect_all="--hover" in args
	all_content="--all" in args
	stop_on_warning="--strict" in args
	check_speech="--captions" in args
	if "--details" in args:inspect_controls=Array(args[args.find("--details")+1].split(","))
	if "--pics" in args:pictures=Array(args[args.find("--pics")+1].split(","))
	log_file=FileAccess.open("res://.work/"+tag+"_issues.txt",FileAccess.WRITE)
	for scale_id in list:
		active_scale=scale_id
		await setup_game()
		await front()
		await field()
		print("Scale ",scale_id," ",root.size," canvas ",q.size," safe ",q.full," cards ",layout_count)
		m.audio.shutdown()
		await m.drain_audio()
		m.queue_free()
		await process_frame
		await process_frame
	print("MATRIX ",checks-bad,"/",checks," screens ",layout_count," measured ",measures," hover ",hovers," focus ",key_states," warnings ",notes.size()," indirect ",arrow_gaps," images ",photos," captions ",speech_frames)
	log_file.close()
	for i in 4:await process_frame
	quit(1 if bad>0 else 0)
