extends RefCounted

# Selection is seeded independently of combat, camera motion and visuals.
# Tags describe what the loadout can actually do. They only affect offers.
const C=preload("res://game/catalog.gd")
const PROVIDES={
	"ice":["cold"],"syrup":["cold"],"coolant":["cold","reload"],"vial":["cold","heat","reload"],
	"pepper":["heat"],"fire":["heat"],"plasma":["heat"],"fuse":["blast","kill"],
	"missile":["blast","volume"],"rocket":["blast","heat"],"snub":["blast","crit","empty"],
	"tesla":["arc"],"bolt":["arc"],"jar":["arc","movement"],"coil":["arc","movement"],
	"glove":["dash","blast"],"shoe":["movement","dash"],"micro":["well","dash","blast"],
	"anchor":["well","blast"],"mass":["group"],"clover":["crit"],"rail":["crit","pierce","empty"],
	"egg":["finish"],"ghost":["pierce"],"disc":["pierce","volume"],
	"scatter":["pellets","volume","empty"],"spinner":["volume"],"swarm":["volume"],
	"twin":["volume"],"mint":["volume"],"cavity":["rays"],"moth":["rays","volume"],
	"wing":["air"],"pulse":["land","blast"],"tooth":["near"],"donut":["reload"],
	"bell":["reload"],"glass":["time","reload"],
	"leak":["kill"],"lens":["kill","rays"],"resonator":["blast"]
}
const HERO_TAGS=[["dash","time"],["air","blast"],["reflect","ability"],["well","blast"],["cold"],["arc"],["dash","blast"],["volume","pierce"]]
const LIKES={
	"mint":["pellets","volume","rays"],"can":["volume"],"twin":["volume","pellets","blast"],
	"clover":["crit","pierce","rays"],"cavity":["crit","heat","cold"],"lens":["crit","group","well"],
	"ice":["heat","arc","blast"],"pepper":["cold","rays"],"plasma":["heat","well","group"],
	"coolant":["heat","reload","empty","near","arc"],"fuse":["well","group","kill","near"],
	"coil":["movement","cold","dash"],"link":["arc","group","well"],"bolt":["cold","group","well"],
	"glove":["dash","near","movement"],"shoe":["dash","movement","near"],"time":["ability"],
	"ball":["cold","heat","group"],"donut":["reload","time","empty"],"bell":["reload","empty"],
	"ghost":["well","group"],"tooth":["well","dash","near"],"mass":["blast"],"anchor":["empty","reload"],
	"wing":["air","land"],"pulse":["air","near"],"missile":["volume","group"],"leak":["crit","finish","blast"],
	"resonator":["pellets","volume","pierce"],"echoes":["pierce","blast","pellets"],
	"egg":["crit","kill"],"magnet":["volume"],"ufo":["time"],"shield":["near"],"crown":["kill"],
	"rocket":["well","group"],"tesla":["cold","group"],"syrup":["heat","arc"],"fire":["cold"],
	"rail":["crit","group"],"snub":["crit","reload"],"spinner":["volume"],"disc":["group"]
}

static func capability(run) -> Dictionary:
	var tags={}
	for key in HERO_TAGS[run.hero]:tags[key]=true
	var items=run.charms.keys()+run.pendants()
	for w in run.weapons:items.append(w.id)
	for id in items:
		for key in PROVIDES.get(id,[]):tags[key]=true
	return tags

static func fits(id:String,tags:Dictionary) -> bool:
	for key in LIKES.get(id,[]):
		if tags.has(key):return true
	return false

static func specialty(run,index:int=-1) -> int:
	var c=run.cell() if index<0 else run.cells[index]
	var held=run.pendants()
	if held.is_empty():return 5
	var local=RandomNumberGenerator.new()
	local.seed=c.seed*13+890121
	return C.STARTING_KEEPSAKES.find(held[local.randi_range(0,held.size()-1)])

static func specialty_name(index:int) -> String:
	if index not in range(C.STARTING_KEEPSAKES.size()):return "General"
	return C.KEEPSAKES[C.STARTING_KEEPSAKES[index]].short

static func pick(pool:Array,rng:RandomNumberGenerator,weights:Dictionary={}) -> String:
	if pool.is_empty():return ""
	if weights.is_empty():return pool[rng.randi_range(0,pool.size()-1)]
	var total=0.0
	for id in pool:total+=weights.get(id,1.0)
	var roll=total*rng.randf()
	for id in pool:
		roll-=weights.get(id,1.0)
		if roll<0:return id
	return pool.back()

static func trimmed(pool:Array,avoid:Array,needed:int) -> Array:
	var result=pool.duplicate()
	for id in avoid:
		if result.size()<=needed:break
		result.erase(id)
	return result

static func gun_pool(run) -> Array:
	var allowed=[]
	for id in C.ARSENALS[run.hero]:
		if run.can_carry(id):allowed.append(id)
	return allowed

static func options(run,kind:String,count:int=3,sequence:int=0,avoid:Array=[]) -> Array:
	if count<=0:return []
	var rng=RandomNumberGenerator.new()
	rng.seed=run.stage_seed(10+3*sequence+307*run.rerolls+int(kind=="gun")+781*int(kind=="keepsake"))
	var results=[]
	var tags=capability(run)
	var weights={}
	if kind=="gun":
		var guns=trimmed(gun_pool(run),avoid,count)
		for id in guns:weights[id]=1.57 if fits(id,tags) else 1.
		while not guns.is_empty() and results.size()<count:
			var id=pick(guns,rng,weights)
			results.append(id)
			guns.erase(id)
		return results
	if kind=="keepsake":
		# Fill both sockets before offering ranks. When both are full,
		# offer at most one attunement and leave two ways to change course.
		var loose=[]
		var empower=[]
		for key in C.KEEPSAKES:
			if not run.charm_rank(key):loose.append(key)
			elif run.charm_rank(key)<C.MAX_RANK:empower.append(key)
		if not run.secondary.is_empty() and not empower.is_empty():
			results.append(pick(trimmed(empower,avoid,1),rng))
		loose=trimmed(loose,avoid,count-results.size())
		while not loose.is_empty() and results.size()<count:
			var key=pick(loose,rng)
			results.append(key)
			loose.erase(key)
		return results
	var pool=[]
	var lab=specialty(run)
	for id in C.CHARMS:
		if not run.finding_allowed(id) or id in C.PAIRS or run.rank(id)>=C.max_rank(id):continue
		pool.append(id)
		var weight=1.0
		if id in C.NEUTRAL:weight*=.53
		if fits(id,tags):weight*=1.53
		if run.rank(id)>0:weight*=1.16
		if id in run.last_offers:weight*=.54
		if id in C.DIVISIONS[lab]:weight*=1.31
		weights[id]=weight
	var rare=run.pair()
	var chance=.071
	if run.cell().kind=="breach":chance=.149
	if run.is_shop():chance=.045
	if not avoid.is_empty():chance*=.54
	if rare!="" and not run.rank(rare) and rare not in avoid and rng.randf()<chance:
		results.append(rare)
	pool=trimmed(pool,avoid,count-results.size())
	var field=[]
	var invested=[]
	for id in pool:
		if id in C.DIVISIONS[lab]:field.append(id)
		if run.rank(id)>0:invested.append(id)
	if count>1 and results.size()<count and not field.is_empty():
		var first=pick(field,rng,weights)
		results.append(first)
		pool.erase(first)
		invested.erase(first)
	# Offer a chance to reinforce a choice or branch into a second theme.
	# The final slot draws widely, including items useful without a charm.
	if count>1 and results.size()<count-1 and not invested.is_empty() and rng.randf()<(.46 if run.charms.size()>=C.MAX_CHARMS else .28):
		var next=pick(invested,rng,weights)
		results.append(next)
		pool.erase(next)
	while results.size()<count and not pool.is_empty():
		var fresh=[]
		var wild=results.size()==count-1 and count>1
		if wild:
			for id in pool:
				if not run.rank(id):fresh.append(id)
		var draw=pick(pool if fresh.is_empty() else fresh,rng,{} if wild else weights)
		pool.erase(draw)
		results.append(draw)
	return results

# The weapon and both upgrades share one choice. The target is a weapon
# identifier, so switching slots or resuming never redirects an upgrade.
static func arsenal(run,step:int,avoid:Array=[]) -> Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=run.stage_seed(4729+step*17+307*run.rerolls)
	var cards=options(run,"gun",1,step,avoid)
	var groups=[]
	for w in run.weapons:
		var eligible=[]
		for key in C.FITTINGS:
			if run.can_fit(w.id,key):eligible.append("mod/"+w.id+"/"+key)
		groups.append(eligible)
	for i in 2:
		var pool=groups[i%groups.size()]
		if pool.is_empty() and groups.size()==2:pool=groups[1-i]
		if pool.is_empty():break
		var token=pick(trimmed(pool,avoid,1),rng)
		cards.append(token)
		pool.erase(token)
	return cards
