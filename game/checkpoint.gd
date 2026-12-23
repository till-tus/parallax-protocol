extends RefCounted

# Validate the shape of the plain Variant data before restoring in-memory
# entities. Preview saves use the same schema with fewer optional fields.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const LIMIT=16777216

static func read_file(path:String,version:int) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<8 or file.get_length()>LIMIT:return {}
	# store_var writes a length prefix. A partial write is not a checkpoint.
	if file.get_32()!=file.get_length()-4:return {}
	file.seek(0)
	var data=file.get_var(false)
	file.close()
	if not data is Dictionary or data.get("schema",0)!=version:return {}
	for key in ["settings","stats","run","tallied"]:
		if not data.get(key) is Dictionary:return {}
	if not data.get("keybinds",{}) is Dictionary or not data.get("awards",[]) is Array:return {}
	var stats=data.stats
	if not stats.get("wins") is Array or not stats.wins.size() in [4,C.HEROES.size()]:return {}
	if not stats.get("champions") is Array or stats.champions.size()!=C.ZONES.size():return {}
	for n in stats.wins+stats.champions:
		if not n is int or n<0:return {}
	for key in ["records","arena_records"]:
		if not stats.get(key,[]) is Array:return {}
		for row in stats.get(key,[]):
			if not valid_record(row):return {}
	return data

static func valid_record(row) -> bool:
	if not row is Dictionary or not row.has_all(["code","date","hero","zone","sector","won","difficulty","time","score","daily"]):return false
	if row.hero not in range(C.HEROES.size()) or row.zone not in range(C.ZONES.size()):return false
	if row.difficulty not in range(C.DIFFICULTIES.size()) or not C.GUNS.has(row.get("gun","")):return false
	return (row.get("keepsake","")=="" or C.KEEPSAKES.has(C.current_charm(row.keepsake))) and row.get("secondary","") in ([""]+C.STARTING_KEEPSAKES)

static func valid_room(c,i:int,cells:Array,arena:bool) -> bool:
	if not c is Dictionary or not c.has_all(["index","pos","links","kind","layout","seed","depth","pressure","seen","visited","cleared","reward","mutator","code","claimed","loot","shop"]):return false
	if c.index!=i or not c.pos is Vector2i or not c.links is Dictionary:return false
	if not c.loot is Array or not c.shop is Dictionary:return false
	if arena:
		if c.get("zone",-1) not in range(C.ZONES.size()) or c.kind not in ["continuum","boss"]:return false
	elif c.kind not in ["combat","breach","boss","clinic","archive","supply"] or c.links.is_empty():return false
	if c.layout not in range(10) or (c.layout>=8 and c.kind in ["combat","breach"]):return false
	for d in c.links:
		if d not in range(4) or c.links[d] not in range(cells.size()) or c.links[d]==i:return false
	return true

static func valid_equipment(s:Dictionary) -> bool:
	var legacy=not s.has("loadout_rules")
	if not legacy and s.loadout_rules not in [1,2]:return false
	var first=s.get("keepsake","")
	var second=s.get("secondary","")
	if first!="" and first not in C.KEEPSAKES and (not legacy or first not in C.RETIRED):return false
	if second!="" and (second not in C.KEEPSAKES or second==first or first==""):return false
	for key in ["keepsake","secondary"]:
		var id=s.get(key,"")
		if s.get(key+"_rank",0) not in ([0] if id=="" else [1,2,3]):return false
	if not s.get("gilded",[]) is Array or s.charms.size()>C.MAX_CHARMS:return false
	for id in s.charms:
		if id not in C.CHARMS:return false
		var highest=3 if legacy and id=="leak" else C.max_rank(id)
		if s.charms[id] not in range(1,highest+1):return false
		if s.get("loadout_rules",1)==2:
			if id in C.LEGACY_FINDINGS:return false
			for owner in C.owners(id):
				if owner!=first and owner!=second:return false
	if s.weapons.size() not in [1,2]:return false
	var seen=[]
	for w in s.weapons:
		if not w is Dictionary or not C.GUNS.has(w.get("id","")) or not w.get("ammo") is int or w.ammo<0:return false
		if s.get("loadout_rules",1)==2 and (w.id not in C.ARSENALS[s.hero] or w.id in seen):return false
		seen.append(w.id)
		if not w.get("mods",{}) is Dictionary:return false
		for k in w.get("mods",{}):
			if k not in C.FITTINGS or w.mods[k] not in [1,2,3]:return false
	return true

static func valid_slot(slot:Dictionary) -> bool:
	if slot.is_empty():return true
	if not slot.has_all(["state","combat","bots","orbs","random_state","phase","offer","yaw","pitch"]):return false
	if not slot.state is Dictionary or not slot.combat is Dictionary or not slot.offer is Dictionary:return false
	if not slot.bots is Array or not slot.orbs is Array:return false
	if slot.phase not in ["play","reward","shop","replace","swap_gun","swap_charm"]:return false
	if slot.phase!="play":
		if not slot.offer.has_all(["state","pending","from"]):return false
		if not slot.offer.state is Dictionary or slot.offer.state.get("screen")!=slot.phase:return false
	var s=slot.state
	if s.get("version")!=Run.SAVE_VERSION or not s.has_all(Run.SAVE_FIELDS):return false
	for key in ["itinerary","cells","weapons","bosses","obtained","discoveries"]:
		if not s[key] is Array:return false
	if s.hero not in range(C.HEROES.size()) or s.difficulty not in range(C.DIFFICULTIES.size()):return false
	if s.sector not in range(C.SECTORS) or s.itinerary.size()!=C.SECTORS or s.entry not in range(4):return false
	for z in s.itinerary:
		if z not in range(C.ZONES.size()):return false
	if not s.charms is Dictionary or not s.research is Dictionary:return false
	if not valid_equipment(s):return false
	if slot.phase=="swap_charm":
		var next=slot.offer.get("pending","")
		if next not in C.KEEPSAKES or s.get("secondary","")=="" or next in [s.keepsake,s.secondary]:return false
		if slot.offer.from!="reward" or next not in slot.offer.state.get("options",[]):return false
	if s.paint not in range(C.PAINTS.size()) or s.slot not in range(s.weapons.size()):return false
	if s.at not in range(s.cells.size()) or s.hp<=0 or s.max_hp<s.hp:return false
	var arena=s.get("endless",false)
	if arena and s.get("endless_phases",[]).size()!=C.ZONES.size():return false
	if not arena and s.bosses.size()>=C.SECTORS:return false
	for i in s.cells.size():
		if not valid_room(s.cells[i],i,s.cells,arena):return false
	if not slot.combat.get("pos") is Vector3 or not slot.combat.pos.is_finite():return false
	for b in slot.bots:
		if not b is Dictionary or not b.has_all(["uid","kind","pos","elite","small"]) or b.kind not in C.FOES:return false
		if not b.pos is Vector3 or not b.pos.is_finite():return false
	for b in slot.orbs:
		if not b is Dictionary or not b.has_all(["uid","kind","pos","vel","friendly","damage","radius","lock"]):return false
	return true
