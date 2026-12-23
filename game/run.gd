extends RefCounted

const C = preload("res://game/catalog.gd")
const Sector = preload("res://game/sector.gd")
const Continuum=preload("res://game/continuum.gd")
const Draft=preload("res://game/draft.gd")
const OPTIONAL_FIELDS=["keepsake","keepsake_rank","secondary","secondary_rank","gilded","loadout_rules","last_offers","apparatus","experiments","breakthroughs","damage_by_type","endless","endless_wave","max_stage","anomaly","endless_phases","scrap","launch_grant","grant_amount","data_adjustment"]
const SAVE_VERSION = 7
const SAVE_FIELDS = [
	"code","hero","difficulty","daily","daily_date","sector","itinerary","cells","at","entry","room",
	"hp","max_hp","tickets","score","kills","shots","hits","damage","flawless","elapsed","charms","weapons",
	"slot","rerolls","free_rolls","obtained","paint","perfects","clears","bosses","peak_combo","research",
	"revived","visited","purchases","reactions","discoveries","health_boosts","credits_gained","fixed_seed"]
var code := 123456
var hero := 0
var difficulty := 0
var daily := false
var settled:=false
var daily_date := ""
var fixed_seed:=false
var room := 1
var sector:=0
var itinerary: Array = []
var cells: Array = []
var at:=0
var entry:=2
var layout := 0
var mutator := ""
var reward := "charm"
var hp := 100
var max_hp := 100
var tickets := 0
var score := 0
var kills := 0
var shots := 0
var hits := 0
var damage := 0
var flawless := 0
var elapsed := 0.0
var charms: Dictionary = {}
var keepsake:=""
var keepsake_rank:=0
var secondary:=""
var secondary_rank:=0
var gilded:Array=[]
var loadout_rules:=2
var last_offers:Array=[]
var apparatus:=0
var experiments:Array=[]
var breakthroughs:Dictionary={}
var damage_by_type:Dictionary={}
var endless:=false
var endless_wave:=0
var max_stage:=0
var anomaly:=0
var endless_phases:Array=[]
var weapons: Array = []
var slot := 0
var loadout_version := 0
var rerolls := 0
var free_rolls := 0
var choices: Array = []
var obtained: Array = []
var paint := 0
var perfects := 0
var clears := 0
var bosses: Array = []
var peak_combo := 0
var research: Dictionary = {}
var revived:=false
var visited:=0
var purchases:=0
var reactions:=0
var discoveries: Array = []
var health_boosts:=0
var credits_gained:=0
var scrap:=0
var coop:=false
var coop_paid:=0
var coop_carry:=0
var grant_amount:=FIRST_FIELD_GRANT
var launch_grant:=false
var data_adjustment:=0
var rng := RandomNumberGenerator.new()

func start(run_code:int, character:int, tier:int, is_daily:bool, skin:int=0, upgrades:Dictionary={}, variant:String="random"):
	code = run_code
	hero = character
	difficulty = tier
	daily = is_daily
	endless=not daily and variant=="continuum"
	anomaly=int(not daily and variant=="redline")
	if anomaly>0:difficulty=maxi(1,difficulty)
	paint = skin
	# Daily crews all have the same baseline lab so that research cannot
	# determine their score. The chosen character remains a tactical choice.
	if not daily:research=upgrades.duplicate()
	if anomaly>0:research.erase("reserve")
	max_hp = C.HEROES[hero].hp + 6*tech("vital")
	hp=max_hp
	tickets=tech("economy")*C.GRANT_PER_RANK
	free_rolls=tech("fortune")
	add_gun(C.HEROES[hero].gun)
	itinerary = path_for(code)
	if anomaly>0:
		# Redline hands the launch bay to a random discipline. Optics
		# becomes the fourth, much more dangerous, containment circuit.
		itinerary=[itinerary[2],itinerary[3],itinerary[1],0,5]
	if endless:Continuum.open_arena(self)
	else:enter_sector(0)

static func path_for(seed_number:int) -> Array:
	var dice=RandomNumberGenerator.new()
	dice.seed=834725*seed_number+1
	var route=[0]
	var order=[1,2,3,4]
	while route.size()<4:
		route.append(order.pop_at(dice.randi_range(0,order.size()-1)))
	route.append(5)
	return route

func tech(id:String) -> int:
	return research.get(id,0)

func mode() -> String:
	if endless:return "continuum"
	if anomaly>0:return "redline"
	if daily:return "daily"
	return "seed" if fixed_seed else "random"

func zone() -> int:
	if endless and not cells.is_empty() and cell().has("zone"):return cell().zone
	return itinerary[sector]

func stage() -> int:
	return cell().depth+1

func cell() -> Dictionary:
	return cells[at]

func is_boss() -> bool:
	return cell().kind=="boss"

func is_safe() -> bool:
	return cell().kind in Sector.SAFE

func finished() -> bool:
	return not endless and bosses.size()>=C.SECTORS

func room_name(index:int=-1) -> String:
	if endless:return "Continuum   /   "+C.ZONES[zone()].name
	var data=cell() if index<0 else cells[index]
	if data.kind in Sector.SAFE:return C.REWARDS[data.kind].name
	match data.get("shape","lab"):
		"bridge":return "Transit bridge"
		"warehouse":return "Warehouse"
		"reactor":return "Reactor"
	return C.ZONES[zone()].layouts[data.layout]

func room_notes(index:int=-1) -> Array:
	var c=cell() if index<0 else cells[index]
	if c.kind in Sector.SAFE:return ["Service chamber",C.REWARDS[c.kind].desc]
	if not Sector.has_instruments(c):
		match c.get("shape","lab"):
			"bridge":return ["No instruments","Use cover on either bank. Jump the rails to catch an updraft over the gap."]
			"warehouse":return ["No instruments","Use the racks to break sightlines. The wide center aisle connects the flanks."]
		return ["No instruments","Fight from cover and use the launch pads to get above a crowd."]
	if c.get("design",0)<2:return C.LEGACY_LAWS[zone()]
	return [C.ZONES[zone()].law,C.ZONES[zone()].effect]

func is_shop() -> bool:
	return cell().kind=="supply"

func enemy_tier():
	return C.DIFFICULTIES[difficulty]

func stage_seed(offset:int=0) -> int:
	return int(cell().seed) + offset*92767

func enter_sector(index:int):
	sector=index
	cells=Sector.new().generate(code,sector,zone())
	if anomaly>0:
		for c in cells:
			if c.kind in Sector.SAFE:continue
			var conditions=["lattice","storm","fast"] if c.kind=="boss" else Sector.MODS
			if c.mutator=="":c.mutator=conditions[posmod(c.seed*197,conditions.size())]
			c.pressure=maxf(c.pressure,1.065)
	enter_cell(0,2)

func enter_cell(index:int, from:int):
	at=index
	entry=from
	var c=cell()
	if not c.visited:
		visited+=1
	c.seen=true
	c.visited=true
	if is_safe():c.cleared=true
	for n in c.links.values():cells[n].seen=true
	room=clears+int(not c.cleared)
	refresh()
	for w in weapons:w.ammo=capacity(w.id)

func refresh():
	var here=cell()
	layout=here.layout
	mutator=here.mutator
	reward=here.reward
	rng.seed=stage_seed(1)
	choices=[]
	for d in 4:
		if not here.links.has(d):continue
		var ix=here.links[d]
		var dest=cells[ix]
		choices.append({"dir":d,"target":ix,"kind":dest.kind,"name":room_name(ix),"reward":dest.reward,
			"discipline":discipline(ix),"mutator":dest.mutator,"cleared":dest.cleared,"code":dest.code})

func advance(door_index:int) -> bool:
	if not cell().cleared or door_index not in range(choices.size()):return false
	var door=choices[door_index]
	enter_cell(door.target,Sector.REVERSE[door.dir])
	return true

func transit(index:int) -> bool:
	if not cell().cleared or index==at or index not in range(cells.size()) or not cells[index].cleared:return false
	enter_cell(index,cells[index].links.keys()[0])
	return true

func advance_sector() -> bool:
	if endless or not is_boss() or not cell().cleared or sector>=C.SECTORS-1:return false
	enter_sector(sector+1)
	return true

func explored() -> int:
	var total=0
	for c in cells:
		if c.visited:total+=1
	return total

func completed() -> int:
	var total=0
	for c in cells:
		if c.cleared and not c.kind in Sector.SAFE:total+=1
	return total

# Resolve this once per fight, before opening the draft. Continuum uses
# its own cadence and does not award campaign room bonuses.
func secure_chamber(perfect:bool,loot:Array) -> Dictionary:
	assert(not endless and not cell().cleared)
	clears+=1
	cell().cleared=true
	cell().loot=loot.duplicate(true)
	var regen=heal(tech("sustain"))
	var bonus=2+int(sector>=3)+int(is_boss())*9
	if perfect:
		flawless+=1
		add_score(450)
		bonus+=2
	if reward=="gold":bonus+=7
	if reward=="credits":bonus+=3
	if is_boss():bosses.append(C.ZONES[zone()].boss)
	award_credits(bonus)
	add_score(500+50*room+int(is_boss())*1500)
	return {"tickets":bonus,"perfect":perfect,"regen":regen}

func award_credits(n:int):
	tickets+=n
	credits_gained+=n

# Carry partial salvage across encounters and checkpoints. A shattered
# enemy's fragments cannot pay again. Guardians pay on containment.
func salvage(regular:int,elites:int) -> int:
	scrap+=regular
	var payout=scrap/6+elites
	scrap%=6
	award_credits(payout)
	return payout

# Research data is banked incrementally in the profile. Re-entering a
# cleared chamber, resuming a save or swapping a weapon never awards data.
const FIRST_FIELD_GRANT=8
const GRANT_CHAMBERS=3
const GUARDIAN_DATA=[0,1,3,7,14,24]
func data_earned() -> int:
	if endless:
		return maxi(0,data_adjustment+endless_wave/2+bosses.size()*2)
	var earned=raw_data()
	return (earned+coop_carry)/2 if coop else earned

func raw_data() -> int:
	var grant=grant_amount if launch_grant else 0
	return maxi(0,data_adjustment+grant+int(clears>0)+clears/5+GUARDIAN_DATA[mini(bosses.size(),C.SECTORS)])

func reward_options(kind:String,count:int=3,sequence:int=0,avoid:Array=[]) -> Array:
	return Draft.options(self,kind,count,sequence,avoid)

func discipline(index:int=-1) -> int:
	return Draft.specialty(self,index)

func access(gold:Array):
	# Previously unlocked pendants now grant a cosmetic clasp. Every crew
	# member can draw the same five charms from their first expedition.
	gilded=[]
	for id in gold:
		if id in C.KEEPSAKES and id not in gilded:gilded.append(id)

func pendants() -> Array:
	if keepsake.is_empty():return []
	return [keepsake] if secondary.is_empty() else [keepsake,secondary]

func charm_rank(id:String) -> int:
	if id.is_empty():return 0
	if id==keepsake:return keepsake_rank
	if id==secondary:return secondary_rank
	return 0

func pair() -> String:
	return C.pair_id(keepsake,secondary)

func finding_allowed(id:String) -> bool:
	if id not in C.CHARMS or id in C.LEGACY_FINDINGS:return false
	for key in C.owners(id):
		if not charm_rank(key):return false
	return true

func lost_findings(outgoing:String) -> Array:
	var lost=[]
	for id in charms:
		if outgoing in C.owners(id):lost.append(id)
	return lost

func needs_charm_swap(id:String) -> bool:
	return not secondary.is_empty() and not charm_rank(id)

func equip(id:String,index:int=-1) -> bool:
	if id not in C.KEEPSAKES:return false
	var level=charm_rank(id)
	if level>=C.MAX_RANK:return false
	if level:
		if index!=-1:return false
		if id==keepsake:keepsake_rank+=1
		else:secondary_rank+=1
	else:
		var slots=pendants()
		if slots.size()==C.MAX_PENDANTS:
			if index not in [0,1]:return false
			# Compute the complete set before mutating either slot. This
			# includes the pair's prototype and leaves neutral items intact.
			for key in lost_findings(slots[index]):remove_finding(key)
		elif index==-1:index=slots.size()
		else:return false
		if index==0:
			keepsake=id
			keepsake_rank=1
		else:
			secondary=id
			secondary_rank=1
	loadout_version+=1
	discover(id)
	if not secondary.is_empty():discover("pair_"+pair())
	if not cells.is_empty():refresh()
	return true

func discover(id:String):
	if id not in obtained:obtained.append(id)

func gun() -> String:
	return weapons[slot].id

func ammo() -> int:
	return weapons[slot].ammo

func can_carry(id:String) -> bool:
	if id not in C.ARSENALS[hero]:return false
	return weapon_index(id)<0

func weapon_index(id:String) -> int:
	for i in weapons.size():
		if weapons[i].id==id:return i
	return -1

func fitting(key:String,id:String="") -> int:
	if weapons.is_empty():return 0
	var ix=slot if id.is_empty() else weapon_index(id)
	return weapons[ix].get("mods",{}).get(key,0) if ix>=0 else 0

func can_fit(id:String,key:String) -> bool:
	return weapon_index(id)>=0 and key in C.FITTINGS and fitting(key,id)<C.MAX_RANK

func fit(id:String,key:String) -> bool:
	if not can_fit(id,key):return false
	var w=weapons[weapon_index(id)]
	if not w.has("mods"):w.mods={}
	w.mods[key]=fitting(key,id)+1
	if key=="feed":w.ammo=capacity(id)
	discover("mod_"+key)
	loadout_version+=1
	return true

func capacity(id:String="",extra:int=0) -> int:
	if id.is_empty():id=gun()
	return ceili(C.GUNS[id].cap*(1.0+.30*(fitting("feed",id)+extra)+.4*rank("can"))-.00001)

func reload_time(id:String="",extra:int=0) -> float:
	if id.is_empty():id=gun()
	return C.GUNS[id].time/(1.+.25*(fitting("latch",id)+extra)+.30*rank("bell"))

func reload_margin(id:String="",extra:int=0) -> float:
	return .04*(fitting("tuner",id)+extra)

func cycle_rate(id:String="",extra:int=0) -> float:
	return 1.+.10*(fitting("drive",id)+extra)+.19*rank("mint")

func add_gun(id:String) -> bool:
	if not can_carry(id):return false
	_install_gun(id)
	return true

func _install_gun(id:String):
	var w={"id":id,"ammo":0,"mods":{}}
	if weapons.size()<2:
		slot=weapons.size()
		weapons.append(w)
	else:weapons[slot]=w
	w.ammo=capacity(id)
	loadout_version+=1
	discover(id)

func switch():
	if weapons.size() < 2:
		return
	if hero==7:
		weapons[slot].ammo=mini(capacity(),ammo()+ceili(capacity()*0.33))
	slot = 1-slot
	loadout_version += 1

func rank(id:String) -> int:
	return charms.get(id, 0)

func needs_swap(id:String) -> bool:
	return rank(id) == 0 and charms.size() >= C.MAX_CHARMS

# A late expedition offers stronger research in the same seven slots.
# Prototypes, equipped pendants and Continuum retain their own rules.
func offered_rank(id:String) -> int:
	var gain=2 if sector>=2 and not endless else 1
	return mini(C.max_rank(id),rank(id)+gain)

func remove_finding(id:String):
	if id=="liner":
		max_hp-=4*rank(id)
		hp=mini(max_hp,hp)
	charms.erase(id)
	for w in weapons:w.ammo=mini(w.ammo,capacity(w.id))

func add_charm(id:String, remove:String="",from_offer:bool=false) -> bool:
	if not finding_allowed(id):return false
	return _install_finding(id,remove,from_offer)

# Only the combat lab uses this entry point directly. It also checks
# retired modifiers and deliberately impossible stacks for regressions.
func _install_finding(id:String,remove:String="",from_offer:bool=false) -> bool:
	if not C.CHARMS.has(id) or rank(id)>=C.max_rank(id):return false
	if needs_swap(id):
		if not charms.has(remove):return false
		remove_finding(remove)
	var previous=rank(id)
	charms[id]=offered_rank(id) if from_offer else previous+1
	if id=="liner":
		var gain=4*(charms[id]-previous)
		max_hp+=gain
		heal(gain)
	for w in weapons:w.ammo=capacity(w.id)
	loadout_version+=1
	discover(id)
	return true

func heal(amount:int) -> int:
	var prev = hp
	hp = mini(max_hp,hp+amount)
	return hp-prev

func heart():
	max_hp += 10
	health_boosts+=1
	heal(22)

func add_score(amount:int):
	score += roundi(amount * enemy_tier().score * (1.25 if anomaly>0 else 1.))

func for_save() -> Dictionary:
	var data={"version":SAVE_VERSION}
	for key in SAVE_FIELDS+OPTIONAL_FIELDS:
		var v=get(key)
		data[key]=v.duplicate(true) if v is Dictionary or v is Array else v
	return data

func load_save(data:Dictionary) -> bool:
	if data.get("version")!=SAVE_VERSION or not data.has_all(SAVE_FIELDS):return false
	if data.hero not in range(C.HEROES.size()) or data.difficulty not in range(C.DIFFICULTIES.size()):return false
	if data.sector not in range(C.SECTORS) or data.itinerary.size()!=C.SECTORS:return false
	if data.slot not in range(data.weapons.size()) or data.hp<=0 or data.at not in range(data.cells.size()):return false
	for w in data.weapons:
		if w.id not in C.GUNS:return false
	for key in SAVE_FIELDS+OPTIONAL_FIELDS:
		if not data.has(key):continue
		var v=data[key]
		set(key,v.duplicate(true) if v is Dictionary or v is Array else v)
	if not data.has("loadout_rules"):
		# Keep gear earned under the old rules through this expedition.
		# New drops, shops and choices always use the current roster.
		keepsake=C.current_charm(keepsake)
		if keepsake:discover(keepsake)
		for w in weapons:
			if not w.has("mods"):w.mods={}
		for key in charms:
			if key in C.PAIRS:charms[key]=1
		loadout_rules=1
	refresh()
	loadout_version+=1
	return not finished()
