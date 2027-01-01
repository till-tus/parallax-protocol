extends RefCounted

const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Bot=preload("res://game/bot.gd")
const Orb=preload("res://game/orb.gd")
const Checkpoint=preload("res://game/checkpoint.gd")
const VERSION=7
const PRIMARY="user://meridian.sav"
const PREVIEW="user://parallax.sav"
const MAX_RECORDS=8
const FOV_RANGE=[50.,110.,1.]
const MIN_FPS=30
const MAX_FPS=360
const DEFAULT_SETTINGS={
	"sound":0.84, "music":0.54, "master":0.85, "look":0.00185, "fov":72.0,
	"motion":0.82, "invert":false, "fullscreen":false, "quality":2, "vsync":true,
	"fps_limit":0, "limit_background":true, "world_scale":0, "hdr_output":false,
	"damage_text":true, "crosshair":0, "flashes":true, "film_grain":false,
	"weapon_size":1.0, "ui_scale":1, "hints":true, "paint":0, "hero":0, "difficulty":0,
	"voice_volume":0.92,"subtitles":true,"toggle_focus":false,"gamepad":1.0,"show_fps":false,"wheel_swap":true,
	"menu_volume":0.8,"threat_volume":1.0,"weapon_volume":0.93,"ambience":0.61,"mute_unfocused":true,
	"dynamic_range":0,"stereo":1.0,"cooldown_keys":true,"vibration":true,"swap_sticks":false
}
const DEFAULT_STATS={
	"attempts":0,"victories":0,"defeats":0,"best_score":0,"best_room":0,"kills":0,
	"fastest":0.0,"damage":0,"streak":0,"flawless":0,"combo":0,"perfect_reloads":0,
	"stations":0,"max_guardians":0,"best_wave":0,"arena_records":[],"arena_runs":0,"arena_best":0,"redline_wins":0,
	"labs":{},"prior_unlocks":[],
	"arena_longest":0.0,"arena_best_elims":0,"legacy_finish":false,
	"wins":[0,0,0,0,0,0,0,0],"champions":[0,0,0,0,0,0],"earned":0,"best_sector":0,"sectors":[],"enemies":[],"hard_wins":0,"seen":[],"daily_date":"","daily_best":0,
	"daily_wins":0,"records":[],"last_run":{}
}
var config=DEFAULT_SETTINGS.duplicate(true)
var stats=DEFAULT_STATS.duplicate(true)
var saved={}
var total_credited={}
var file_name:=PRIMARY
var recovering:=false
var notice:=""
var memory_only:=false
var save_error:=""
var unlocked=[]
var new_awards=[]
var keybinds={}

func read(preview_path:String=""):
	if memory_only:return
	var paths=[file_name,file_name+".new",file_name+".backup"]
	var any_file=false
	for path in paths:
		if FileAccess.file_exists(path):any_file=true
	# Import once. A later launch of a saved preview should never write over
	# newer unlocks or load enemies its old code does not know.
	if not any_file:
		if preview_path=="" and file_name==PRIMARY:preview_path=PREVIEW
		if preview_path!="":paths.append_array([preview_path,preview_path+".new",preview_path+".backup"])
	var data={}
	var fallback={}
	var path_used=""
	notice=""
	recovering=false
	for candidate in paths:
		var old=Checkpoint.read_file(candidate,VERSION)
		if old.is_empty() or not valid_values(old):continue
		if not Checkpoint.valid_slot(old.run):
			if fallback.is_empty():fallback=old
			continue
		data=old
		path_used=candidate
		break
	if data.is_empty():
		if fallback.is_empty():
			if any_file:
				save_error="Profile unreadable. Original files kept."
				recovering=true
			return
		data=fallback
		data.run={}
		data.tallied={}
		notice="Recovered your progress. The suspended run was damaged."
		recovering=true
	elif preview_path!="" and path_used.begins_with(preview_path):
		notice="Imported your station preview progress"
	elif path_used!=file_name:
		notice="Recovered your last valid save"
		recovering=true
	config=DEFAULT_SETTINGS.duplicate(true)
	config.merge(data.settings,true)
	config.fov=clampf(config.fov,FOV_RANGE[0],FOV_RANGE[1])
	if config.fps_limit<MIN_FPS or config.fps_limit>MAX_FPS:config.fps_limit=0
	if config.world_scale not in [0,1,2]:config.world_scale=0
	for key in ["quality","crosshair","dynamic_range","ui_scale"]:config[key]=clampi(config[key],0,2)
	stats=DEFAULT_STATS.duplicate(true)
	stats.merge(data.stats,true)
	if stats.wins.size()==4 and stats.wins.min()>0:stats.legacy_finish=true
	while stats.wins.size()<C.HEROES.size():stats.wins.append(0)
	for entry in stats.arena_records:
		stats.arena_longest=maxf(stats.arena_longest,entry.time)
		stats.arena_best_elims=maxi(stats.arena_best_elims,entry.kills)
	stats.max_guardians=maxi(stats.max_guardians,5 if stats.victories>0 else stats.best_sector-1)
	if not data.stats.has("prior_unlocks"):honor_previous_milestones()
	if not data.stats.has("labs"):import_lab(data)
	if config.hero not in range(C.HEROES.size()) or not hero_available(config.hero):config.hero=0
	if config.paint not in range(C.PAINTS.size()) or not open_paints()[config.paint]:config.paint=0
	config.difficulty=clampi(config.difficulty,0,C.DIFFICULTIES.size()-1)
	new_awards=data.get("awards",[])
	keybinds=data.get("keybinds",{})
	saved=data.run
	total_credited=data.tallied if not saved.is_empty() else {}
	# The original station kit held five findings. A pending replacement
	# fits the expanded loadout directly. Return to the still-unpaid offer.
	if saved.get("phase")=="replace" and saved.state.charms.size()<C.MAX_CHARMS:
		var offer=saved.offer
		saved.phase=offer.from
		offer.state.screen=offer.from
		offer.pending=""
		offer.from=""
	save_error=""
	if not notice.is_empty():write()

func valid_values(data:Dictionary) -> bool:
	for section in ["settings","stats"]:
		var defaults=DEFAULT_SETTINGS if section=="settings" else DEFAULT_STATS
		var loaded=data[section]
		for key in loaded:
			if key not in defaults:continue
			if typeof(loaded[key])!=typeof(defaults[key]):return false
			if loaded[key] is float and not is_finite(loaded[key]):return false
	if data.stats.has("labs"):
		for id in data.stats.labs:
			if id not in C.CREW_IDS:return false
			var book=data.stats.labs[id]
			if not book is Dictionary or not book.get("data") is int or not book.get("earned") is int:return false
			if book.data<0 or book.earned<0 or not book.get("grant_claimed") is bool or not book.get("tech") is Dictionary:return false
			if book.get("half_point",0) not in [0,1] or not book.get("half_grant",false) is bool:return false
			for spec in C.RESEARCH:
				var rank=book.tech.get(spec.id,0)
				if not rank is int or rank<0 or rank>spec.cost.size():return false
	else:
		if not data.stats.get("tech",{}) is Dictionary or not data.stats.get("data",0) is int:return false
		if not data.stats.get("grant_claimed",false) is bool:return false
	for key in data.get("keybinds",{}):
		if not data.keybinds[key] is int:return false
	return true

func write() -> bool:
	if memory_only:return true
	var tmp=file_name+".new"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:
		save_error="Could not open the save folder"
		return false
	f.store_var({"schema":VERSION,"settings":config,"stats":stats,"run":saved,"awards":new_awards,"tallied":total_credited,"keybinds":keybinds},false)
	f.flush()
	var result=f.get_error()
	f.close()
	if result!=OK:
		save_error="Could not finish saving"
		return false
	var backup=file_name+(".damaged-"+str(Time.get_ticks_usec()) if recovering else ".backup")
	if FileAccess.file_exists(file_name):
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(file_name,backup)!=OK:
			save_error="Could not replace the previous save"
			return false
	if DirAccess.rename_absolute(tmp,file_name)!=OK:
		save_error="Could not save your progress"
		return false
	recovering=false
	save_error=""
	return true

func honor_previous_milestones():
	# Only for files written before the requirements changed. Preserve
	# earned items without inflating the player's career statistics.
	var old={"crew4":stats.champions.max()>0,"crew5":stats.stations>=20,"crew6":stats.max_guardians>=3,
		"moth":stats.flawless>=8,"jar":stats.stations>=12,"fork":defeated_types()>=3,"comet":stats.perfect_reloads>=32,
		"finish1":stats.kills>=100,"finish2":stats.champions[0]>0,"finish3":stats.champions[1]>0}
	for key in old:
		if old[key]:stats.prior_unlocks.append(key)

# The unlock screen and the launch bay read exactly the same counters.
func progress(id:String,current:int,required:int) -> Array:
	if current<required and id in stats.prior_unlocks:return [1,1,true]
	return [current,required,false]

func hero_progress(id:int) -> Array:
	match id:
		4:return progress("crew4",stats.champions.reduce(func(n,v):return n+v,0),C.LUMI_GOAL)
		5:return progress("crew5",stats.stations,C.NIKO_GOAL)
		6:return progress("crew6",stats.max_guardians,C.VEGA_GOAL)
		7:return [stats.victories,1,false]
	return [int(id in range(4)),1,false]

func hero_available(id:int) -> bool:
	var n=hero_progress(id)
	return n[0]>=n[1]

func paint_progress(id:int) -> Array:
	match id:
		1:return progress("finish1",stats.kills,C.VERDIGRIS_GOAL)
		2:return progress("finish2",stats.champions[0],C.OPALINE_GOAL)
		3:return progress("finish3",stats.champions[1],C.COPPER_GOAL)
		4:return [stats.victories,1,false]
		5:return [stats.hard_wins,1,false]
		6:
			if stats.legacy_finish:return [4,4,false]
			return [stats.wins.size()-stats.wins.count(0),C.HEROES.size(),false]
		7:return [stats.redline_wins,1,false]
		8:return [stats.best_wave,20,false]
	return [int(id==0),1,false]

func open_paints() -> Array:
	var open=[]
	for i in C.PAINTS.size():
		var n=paint_progress(i)
		open.append(n[0]>=n[1])
	return open

func defeated_types() -> int:
	var n=0
	for v in stats.champions:
		n+=int(v>0)
	return n

func charm_progress(id:String) -> Array:
	match id:
		"moth":return progress(id,stats.flawless,C.MOTH_GOAL)
		"jar":return progress(id,stats.stations,C.JAR_GOAL)
		"vial":return progress("fork",defeated_types(),C.FORK_GOAL)
		"glass":return progress("comet",stats.perfect_reloads,C.COMET_GOAL)
		"micro":return [stats.victories,1,false]
	return [0,1,false]

func mastered_charms() -> Array:
	var choices=[]
	for id in C.KEEPSAKE_GOALS:
		var n=charm_progress(id)
		if n[0]>=n[1]:choices.append(id)
	return choices

func rewards() -> Array:
	var ids=[]
	for i in range(4,C.HEROES.size()):
		if hero_available(i):ids.append(C.HEROES[i].name)
	if stats.victories>0:ids.append_array(["Continuum","Redline"])
	for id in mastered_charms():ids.append(C.KEEPSAKES[id].name+" • Gold clasp")
	var open=open_paints()
	for i in range(1,open.size()):
		if open[i]:ids.append(C.PAINTS[i].name)
	return ids

func tally_rewards(old:Array):
	var latest=rewards()
	for id in latest:
		if id not in old and id not in new_awards:new_awards.append(id)

# Each wallet is keyed by the stable crew ID. The career counter "earned"
# is read-only history. The lab can only spend the selected owner's data.
func lab(hero:int=-1) -> Dictionary:
	if hero==-1:hero=config.hero
	if hero not in range(C.HEROES.size()):return {}
	var key=C.CREW_IDS[hero]
	if not stats.labs.has(key):
		stats.labs[key]={"data":0,"earned":0,"tech":{},"grant_claimed":false}
	return stats.labs[key]

func import_lab(data:Dictionary):
	# A legacy shared tree transfers once, with its remaining balance,
	# to the active specialist. Other crew start with an empty ledger.
	var owner=data.run.get("state",{}).get("hero",data.stats.get("last_run",{}).get("hero",config.hero))
	if owner not in range(C.HEROES.size()) or not hero_available(owner):owner=config.hero
	if owner not in range(C.HEROES.size()) or not hero_available(owner):owner=0
	var old=data.stats
	if old.get("data",0)>0 or old.get("earned",0)>0 or not old.get("tech",{}).is_empty() or old.get("grant_claimed",false):
		var target=lab(owner)
		target.data=old.get("data",0)
		target.earned=old.get("earned",0)
		target.tech=old.get("tech",{}).duplicate(true)
		target.grant_claimed=old.get("grant_claimed",target.earned>0)
		if notice.is_empty():notice="Previous research assigned to "+C.HEROES[owner].name
	for key in ["tech","data","grant_claimed"]:stats.erase(key)

func cost(index:int,hero:int=-1) -> int:
	if index not in range(C.RESEARCH.size()):return -1
	var spec=C.RESEARCH[index]
	var book=lab(hero)
	if book.is_empty():return -1
	var rank=book.tech.get(spec.id,0)
	return spec.cost[rank] if rank<spec.cost.size() else -1

func invest(index:int,hero:int=-1) -> bool:
	if hero<0:hero=config.hero
	if hero not in range(C.HEROES.size()) or not hero_available(hero):return false
	var book=lab(hero)
	var price=cost(index,hero)
	if price<0 or price>book.data:return false
	var id=C.RESEARCH[index].id
	book.data-=price
	book.tech[id]=book.tech.get(id,0)+1
	write()
	return true

func research_level(hero:int=-1) -> int:
	var total=0
	for v in lab(hero).tech.values():total+=v
	return total

func today() -> String:
	return Time.get_date_string_from_system()

func daily_code(date:String="") -> int:
	if date.is_empty():date=today()
	return 100000+posmod(date.hash()*4717+4523,900000)

func daily_best() -> int:
	return stats.daily_best if stats.daily_date==today() else 0

func variant_open(mode:String) -> bool:
	return mode not in ["continuum","redline"] or stats.victories>0

func begin_run(arena:bool=false):
	total_credited={}
	if arena:stats.arena_runs+=1
	else:stats.attempts+=1
	unlocked.clear()
	new_awards.clear()

# LAN has no suspended slot or career ledger. Only the local specialist's
# wallet is writable. Carry a half point across runs without rounding up.
func credit_coop(run):
	var book=lab(run.hero)
	if not book.grant_claimed and not book.get("half_grant",false) and run.clears>=Run.GRANT_CHAMBERS:
		run.launch_grant=true
		book.half_grant=true
	var gain=run.data_earned()-run.coop_paid
	book.data+=gain
	book.earned+=gain
	stats.earned+=gain
	run.coop_paid+=gain
	book.half_point=(run.raw_data()+run.coop_carry)%2

func credit(run):
	if run.settled:return
	if run.coop:
		credit_coop(run)
		return
	var old=open_paints()
	var prev_rewards=rewards()
	stats.stations+=maxi(0,run.experiments.size()-total_credited.get("stations",0))
	total_credited.stations=run.experiments.size()
	if not run.endless:stats.max_guardians=maxi(stats.max_guardians,run.bosses.size())
	var book=lab(run.hero)
	if not run.endless and not book.grant_claimed and run.clears>=Run.GRANT_CHAMBERS:
		run.launch_grant=true
		if book.get("half_grant",false):run.grant_amount=Run.FIRST_FIELD_GRANT/2
		book.grant_claimed=true
	var bank=run.data_earned()
	var gain=maxi(0,bank-total_credited.get("data",0))
	book.data+=gain
	book.earned+=gain
	stats.earned+=gain
	total_credited.data=maxi(bank,total_credited.get("data",0))
	if not run.endless:stats.best_sector=maxi(stats.best_sector,run.sector+1)
	if run.zone() not in stats.sectors:stats.sectors.append(run.zone())
	for id in run.discoveries:
		if id not in stats.enemies:stats.enemies.append(id)
	for key in ["kills","damage","flawless","perfects"]:
		var current=run.get(key)
		var prev=total_credited.get(key,0)
		var target="perfect_reloads" if key=="perfects" else key
		stats[target]+=maxi(0,current-prev)
		total_credited[key]=current
	var actual=run.bosses.size()
	for i in range(total_credited.get("bosses",0),actual):
		var idx=C.BOSS_IDS.find(run.bosses[i])
		if idx>=0:stats.champions[idx]+=1
	total_credited.bosses=actual
	stats.combo=maxi(stats.combo,run.peak_combo)
	if run.endless:
		stats.arena_longest=maxf(stats.arena_longest,run.elapsed)
		stats.arena_best_elims=maxi(stats.arena_best_elims,run.kills)
		stats.arena_best=maxi(stats.arena_best,run.score)
		stats.best_wave=maxi(stats.best_wave,run.endless_wave)
	else:
		stats.best_room=maxi(stats.best_room,run.room)
		stats.best_score=maxi(stats.best_score,run.score)
	for item in run.obtained:
		if not item in stats.seen:
			stats.seen.append(item)
	if run.daily and not run.daily_date.is_empty():
		if run.daily_date!=stats.daily_date:
			stats.daily_best=0
			stats.daily_date=run.daily_date
		stats.daily_best=maxi(stats.daily_best,run.score)
	remember_unlocks(old)
	tally_rewards(prev_rewards)

func remember_unlocks(old:Array):
	var latest=open_paints()
	for i in latest.size():
		if latest[i] and not old[i] and i not in unlocked:
			unlocked.append(i)

func finish(run,won:bool,reason:String):
	if run.settled:return
	credit(run)
	run.settled=true
	if run.coop:
		write()
		return
	var before=open_paints()
	var prev_rewards=rewards()
	if run.endless:won=false
	elif won:
		if run.anomaly>0:stats.redline_wins+=1
		stats.victories+=1
		stats.wins[run.hero]+=1
		stats.streak+=1
		if run.daily:stats.daily_wins+=1
		if run.difficulty>0:stats.hard_wins+=1
		if stats.fastest<=0 or stats.fastest>run.elapsed:stats.fastest=run.elapsed
	else:
		stats.defeats+=1
		stats.streak=0
	var record={
		"code":run.code,"paint":run.paint,"mode":run.mode(),"wave":run.endless_wave,"hero":run.hero,"score":run.score,"room":run.room,"won":won,
		"time":run.elapsed,"difficulty":run.difficulty,"date":today(),"why":reason,"daily":run.daily,
		"kills":run.kills,"charms":run.charms.duplicate(),"keepsake":run.keepsake,"keepsake_rank":run.keepsake_rank,"secondary":run.secondary,"secondary_rank":run.secondary_rank,"gear":run.weapons.duplicate(true),"discoveries":run.breakthroughs.duplicate(),"gun":run.gun(),"sector":run.sector,"zone":run.zone(),"bosses":run.bosses.size(),"data":run.data_earned(),"clears":run.clears,"explored":run.visited,"reactions":run.reactions,"path":run.itinerary.duplicate()
	}
	stats.last_run=record
	var board=stats.arena_records if run.endless else stats.records
	board.append(record)
	board.sort_custom(func(a,b):return a.score>b.score)
	if board.size()>MAX_RECORDS:board.resize(MAX_RECORDS)
	remember_unlocks(before)
	tally_rewards(prev_rewards)
	saved={}
	total_credited={}
	write()

# Snapshots contain plain data only. Projectiles refer to a target by stable
# local bot ID, never by a live object or instance ID.
static func properties(obj,skip:Array=[]) -> Dictionary:
	var data={}
	for field in obj.get_property_list():
		if not field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or field.name in skip:
			continue
		var value=obj.get(field.name)
		if value is Object:continue
		data[field.name]=value.duplicate(true) if value is Array or value is Dictionary else value
	return data

static func apply_data(obj,data:Dictionary):
	for key in data:obj.set(key,data[key])

func save_room(g,yaw:float,pitch:float,phase:String,offer:Dictionary):
	var run=g.run
	if run.coop:
		credit(run)
		write()
		return
	if run.settled or run.hp<=0 or g.failed or run.finished():return
	credit(run)
	run.cell().loot=g.drops.duplicate(true)
	var snap=properties(g,["run","arena","rng","bots","boss","orbs","events","emit_fx"])
	var bots=[]
	var orbs=[]
	for bot in g.bots:
		bots.append(properties(bot))
	for orb in g.orbs:
		var item=properties(orb,["locked"])
		item.lock=orb.locked.uid if orb.locked and not orb.locked.dead() else -1
		orbs.append(item)
	saved={"state":run.for_save(),"combat":snap,"bots":bots,"orbs":orbs,"combat_rules":2,
		"random_state":g.rng.state,"yaw":yaw,"pitch":pitch,"phase":phase,"offer":offer.duplicate(true)}
	write()

func restore():
	if not saved.has_all(["state","combat","bots","orbs","random_state","phase","offer","yaw","pitch"]):return null
	var run=Run.new()
	if not run.load_save(saved.state):return null
	# An old checkpoint can already have banked more than the revised
	# formula awards. Keep its original balance and never pay twice.
	if not saved.state.has("data_adjustment"):
		run.data_adjustment=total_credited.get("data",0)-run.data_earned()
	if not saved.state.has("gilded") and not run.daily:run.access(mastered_charms())
	var g=Sim.new(run)
	apply_data(g,saved.combat.duplicate(true))
	# Original checkpoints stored seconds for two equally fast charges.
	# Convert only the restored objects so repeated Continue never compounds.
	var old_timing=saved.get("combat_rules",1)<2
	if old_timing and run.hero==0 and g.dash_charges==1:
		g.dash_recharge*=Sim.SECOND_DASH_TIME_SCALE
	# Earlier builds granted Aegis at room entry. Do not grant a second block.
	if not saved.combat.has("aegis_used") and run.rank("shield")>0:g.aegis_used=true
	# Recover players in old service stands or on the far side of a
	# gallery wall. The remainder of the fight and RNG stream stay intact.
	if not g.arena.free_point(g.pos,Sim.Arena.RADIUS-.003):
		g.pos=g.arena.start
		g.vel=Vector3.ZERO
	var ids={}
	for data in saved.bots:
		var bot=Bot.new(data.uid,data.kind,data.pos,run,g.rng,data.elite,data.small)
		var guardian_hp=bot.max_hp
		apply_data(bot,data.duplicate(true))
		if bot.boss and not data.has("signature_count"):
			# Keep the phase and fraction of health in an older live encounter.
			bot.hp=guardian_hp*(bot.hp/bot.max_hp)
			bot.max_hp=guardian_hp
			bot.aux_cd=clampf(bot.aux_cd,.75,1.65)
		if maxf(absf(bot.pos.x),absf(bot.pos.z))>g.arena.edge-bot.radius+.004:
			var best=INF
			var recovery=Vector3.ZERO
			for p in g.arena.spawns:
				var distance=p.distance_squared_to(bot.pos)
				if distance>=best or p.distance_to(g.pos)<5.0 or not g.arena.free_point(p,bot.radius):continue
				best=distance
				recovery=p
			bot.pos=recovery
			bot.last_pos=recovery
			bot.path_timer=0.
			bot.charge=0.
			bot.vel=Vector3.ZERO
			bot.spawn=maxf(.6,bot.spawn)
		ids[bot.uid]=bot
		g.bots.append(bot)
		if bot.boss:g.boss=bot
	for data in saved.orbs:
		var orb=Orb.new(data.uid,data.kind,data.pos,data.vel,data.friendly,data.damage,data.radius)
		var copy=data.duplicate(true)
		copy.erase("lock")
		apply_data(orb,copy)
		if old_timing and not orb.friendly and not (orb.kind=="satellite" and orb.delay>0):
			orb.vel*=Sim.HOSTILE_SPEED
		orb.locked=ids.get(data.lock,null)
		g.orbs.append(orb)
	g.rng.state=saved.random_state
	return g
