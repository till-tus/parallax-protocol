extends RefCounted

# Facts for the field guide and the equipment bench. A rank is always
# the *resulting* rank. Values include permanent and always-on weapon
# modifiers, excluding temporary kill chains, active powers and crits.
const C=preload("res://game/catalog.gd")

static func decimal(value:float,precision=2) -> String:
	var blank=("%.*f"%[precision,value])
	while "." in blank and blank.ends_with("0"):blank=blank.left(-1)
	return blank.trim_suffix(".")

static func finding(id:String,n:=1) -> String:
	match id:
		"liner":return "Add %d maximum health. Each newly installed rank also restores 4 HP."%(4*n)
		"steady":return "Increase the damage of both weapons by %d%%."%(5*n)
		"aurora":return "Lightning chills burning targets and ignites chilled ones. The sudden change can cause thermal shock."
		"quench":return "Perfect reloads freeze burning foes and ignite chilled foes within 13 m, triggering thermal shock."
		"release":return "A collapsing gravity well turns up to six captured shots into seekers aimed at nearby enemies."
		"lens":return "A critical kill scatters 3 rays for %d damage each. They seek targets within 15 m."%(27*n)
		"cavity":return "Critical hits split into two rays at 58% power. Both carry your ammo effects."
		"coil":return "Move 16 m to charge your next hit. It sends a %d-damage arc through up to 3 targets."%(48*n)
		"link":return "Arc damage charges enemies for 3 s. Hit one to deal 55% of that hit to other charges within 12 m."
		"coolant":return "Reload to chill enemies within 6 m for %d damage. Time it perfectly to reach 12 m."%(21*n)
		"plasma":return "Burning enemies release 4 sparks on death. Each can ignite another target within 8 m."
		"mass":return "Blasts reach %d%% farther and pull survivors up to %s m toward the center."%[20*n,decimal(1.7*n)]
		"anchor":return "The last round in each magazine creates an 8.2 m gravity well for 2.4 s where it hits."
		"pulse":return "Hard landings repel shots and deal up to %d damage. The faster you fall, the harder you hit."%(90*n)
		"resonator":return "Every fourth hit on one target releases 42% of those hits as a blast. Pellets count separately."
		"leak":return "Send %d%% of a killing blow’s excess damage to another target within 14 m. Can leap again."%(45+15*n)
		"echoes":return "Every sixth shot replays your last three volleys at 65% power. Copies retain their elements."
		"mint":return "Fire %d%% faster. Rotary barrels also spin up faster."%(19*n)
		"can":return "Carry %d%% more rounds in each magazine. Round up to the next whole round."%(40*n)
		"star":return "Add %d%% to the damage of both weapons."%(18*n)
		"ice":return "Shots chill for 2 s. Chilled foes slow by %d%% and take %d%% more damage."%[11*n,8*n]
		"fuse":return "Enemies detonate on death for up to %d damage within 4 m. Nearby kills can set off a chain."%(42*n)
		"bolt":return "Arc to %d more %s at 45%% power, 72%% with Faraday. If alone, the target takes a %d%% return pulse."%[n,"target" if n==1 else "targets",14*n]
		"clover":return "Gain a %d%% chance to double a hit’s damage. This can stack with weak-point damage."%(14*n)
		"twin":return "Every third shot adds %d extra %s at 60%% power. The copies cost no ammo."%[n,"volley" if n==1 else "volleys"]
		"pepper":return "Shots ignite enemies for %d damage per second. The fire lasts 3 s."%(18*n)
		"crown":return "Each kill adds %d%% damage for 6 s. Keep the chain alive to reach +%d%%."%[7*n,35*n]
		"glove":return "Dashing deals up to %d damage and erases hostile shots within 5.3 m."%(55*n)
		"magnet":return "Each shot that connects has a %d%% chance to return one round to the magazine."%(20*n)
		"shoe":return "Move %d%% faster and recharge dashes %d%% faster."%[4*n,4*n]
		"ufo":return "A satellite fires a %d-damage seeker every 1.4 s. Faster ability recovery also speeds it up."%(25*n)
		"time":return "Recover your specialist ability %d%% faster."%(7*n)
		"donut":return "A perfect reload grants %s s of free ammo and raises its damage bonus to %d%% for 2.2 s."%[decimal(1.5*n),15*(n+1)]
		"wing":return "Gain %d midair %s and deal %d%% more damage while airborne."%[n,"jump" if n==1 else "jumps",24*n]
		"missile":return "Every ninth volley launches a guided rocket for %d damage plus %d%% of your base volley."%[30*n,80*n]
		"tooth":return "Deal %d%% more damage to enemies closer than 7 m."%(42*n)
		"ghost":return "Bypass shields and gain %d%% weapon damage. Single-target shots pierce %d extra %s."%[10*n,n,"target" if n==1 else "targets"]
		"ball":return "Impacts ricochet to %d extra %s within 14.5 m at 60%% power."%[n,"target" if n==1 else "targets"]
		"egg":return "Deal %d%% more damage once a target falls below 35%% health."%(50*n)
		"bell":return "Reload and swap weapons %d%% faster."%(30*n)
		"shield":return "Your first perfect reload each fight blocks the next hit, then grants %s s of immunity."%decimal(.65+.4*(n-1))
	return ""

static func pendant(id:String,n:=1) -> String:
	var k=n-1
	match id:
		"glass":return "Perfect reloads slow foes and shots to 36%% speed for %s s, pausing your combo and reload bonus timers."%decimal(C.hour_duration(k+1))
		"micro":return "Dash to leave a %s m gravity well for 2 s. Each shot it absorbs fuels the blast. Recharges in %s s."%[decimal(7.8+k),decimal(4.4-.7*k)]
		"vial":return "Alternate burning and freezing rounds on reload. Each coating lasts %d s."%(4+2*k)
		"moth":return "Hits charge %d seeking blades that carry ammo effects. Heavy weapons need fewer hits."%(1+n)
		"jar":return "Move %d m to discharge lightning through up to four enemies. Cold extends each jump."%(24-5*k)
	return ""

static func summary(id:String,n:=1) -> String:
	match id:
		"liner":return "+%d max HP"%(4*n)
		"steady":return "+%d%% power"%(5*n)
		"aurora":return "Invert temperature"
		"quench":return "13 m shock front"
		"release":return "Up to 6 seekers"
		"lens":return "3 × %d damage"%(27*n)
		"cavity":return "2 rays at 58%"
		"coil":return "%d damage arc"%(48*n)
		"link":return "55% shared damage"
		"coolant":return "%d cold damage"%(21*n)
		"plasma":return "4 burning sparks"
		"mass":return "+%d%% blast radius"%(20*n)
		"anchor":return "2.4 s gravity well"
		"pulse":return "Up to %d damage"%(90*n)
		"resonator":return "42% released"
		"leak":return "%d%% overkill transfer"%(45+15*n)
		"echoes":return "3 echoes at 65%"
		"mint":return "+%d%% fire rate"%(19*n)
		"can":return "+%d%% capacity"%(40*n)
		"star":return "+%d%% weapon power"%(18*n)
		"ice":return "%d%% slow"%(11*n)
		"fuse":return "%d blast damage"%(42*n)
		"bolt":return "+%d arc %s"%[n,"jump" if n==1 else "jumps"]
		"clover":return "%d%% crit chance"%(14*n)
		"twin":return "+%d %s"%[n,"volley" if n==1 else "volleys"]
		"pepper":return "%d damage / s"%(18*n)
		"crown":return "+%d%% per kill"%(7*n)
		"glove":return "%d dash damage"%(55*n)
		"magnet":return "%d%% ammo return"%(20*n)
		"shoe":return "+%d%% move speed"%(4*n)
		"ufo":return "%d damage seeker"%(25*n)
		"time":return "+%d%% recovery"%(7*n)
		"donut":return "%s s free ammo"%decimal(1.5*n)
		"wing":return "+%d%% in air"%(24*n)
		"missile":return "%d + %d%% volley"%[30*n,80*n]
		"tooth":return "+%d%% up close"%(42*n)
		"ghost":return "+%d pierce"%n
		"ball":return "+%d %s"%[n,"bounce" if n==1 else "bounces"]
		"egg":return "+%d%% finisher"%(50*n)
		"bell":return "+%d%% handling"%(30*n)
		"shield":return "%s s immunity"%decimal(.65+.4*(n-1))
	return ""

static func fire_rate(id:String,hz:float) -> String:
	if id=="spinner":return decimal(hz*.42,1)+"–"+decimal(hz*1.12,1)+"/s"
	return decimal(hz,1)+(" bursts/s" if id=="fire" else "/s")

static func profile(id:String,r=null,power_rank:int=0) -> Dictionary:
	var weapon=C.GUNS[id]
	var base:float=weapon.dmg
	var hz:float=weapon.rate
	var cap=weapon.cap
	var reload=weapon.time
	if r:
		base*=1.+.05*r.tech("power")+.18*r.rank("star")+.1*r.rank("ghost")+.05*r.rank("steady")
		hz*=r.cycle_rate(id)
		cap=r.capacity(id)
		reload=r.reload_time(id)
	else:base*=1.+.05*power_rank
	var damage=decimal(base,1)
	var rate=fire_rate(id,hz)
	if "pellets" in weapon:damage+=" × "+str(weapon.pellets)
	return {"damage":damage,"rate":rate,"capacity":str(cap),"reload":decimal(reload)+" s"}

static func permanent(id:String,n:int) -> String:
	match id:
		"vital":return "+%d HP"%(6*n)
		"power":return "+%d%% damage"%(5*n)
		"mobility":return "+%d%% dash recovery"%(6*n)
		"sustain":return "%d HP per fight"%n
		"ability":return "+%d%% ability recovery"%(5*n)
		"fortune":return "%d free %s"%[n,"reroll" if n==1 else "rerolls"]
		"reserve":return "Revive with %d HP"%(20+15*(n-1)) if n else "No revive"
		"economy":return "+%d credits"%(C.GRANT_PER_RANK*n)
	return ""

static func charm_stat(id:String,n:=1) -> String:
	var k=n-1
	match id:
		"glass":return decimal(C.hour_duration(k+1))+" s slowdown"
		"micro":return "%s m well  /  %s s"%[decimal(7.8+k),decimal(4.4-.7*k)]
		"vial":return "%d s coating"%(4+2*k)
		"moth":return "%d seeking blades"%(1+n)
		"jar":return "%d m to charge"%(24-5*k)
	return ""

static func metric(id:String,n:=1) -> String:
	return charm_stat(id,n) if id in C.KEEPSAKES else summary(id,n)

static func details(id:String,n:=1) -> String:
	return pendant(id,n) if id in C.KEEPSAKES else finding(id,n)

# Each note describes an event or state the encounter actually uses.
# Nothing here unlocks an effect or adds a damage coefficient.
const TIPS={
	"liner":"This health stays when you change charms. Removing the liner lowers your maximum.",
	"steady":"The boost follows both guns, including weapons you pick up later.",
	"aurora":"Prime a group with one temperature. Let the next arc supply the other.",
	"quench":"Change temperatures at close range. Hold the reload until the group comes into reach.",
	"release":"Dash through a barrage. The well returns more shots when it catches a dense volley.",
	"lens":"A low-health target is a good starting point. Aim for its weak point.",
	"cavity":"Ricocheting light can carry a chill or set more targets on fire.",
	"coil":"Build charge while circling cover, then strike the nearest enemy.",
	"link":"Tag a group with an arc before firing a heavier weapon.",
	"coolant":"Vent near a burning group to set off a thermal shock.",
	"plasma":"Start a fire at the edge of a cluster and let it spread.",
	"mass":"Pull survivors into the radius of the next explosion.",
	"anchor":"A short magazine gives you more chances to create wells.",
	"pulse":"Strike from a launch pad for a longer fall and a stronger pulse.",
	"resonator":"A shotgun can trigger a pulse with a single close-range volley.",
	"leak":"Aim your biggest shot at a weak enemy beside a strong one.",
	"echoes":"A replay keeps the original shot’s stored energy, even after a swap.",
	"mint":"More shots also mean more chances to trigger effects based on volley count.",
	"can":"Bigger magazines give a rotary barrel more time at full speed.",
	"star":"Copied volleys and guided rockets use the higher power too.",
	"ice":"Electricity jumps farther when it hits chilled matter.",
	"fuse":"Cluster a group in a gravity well before the first kill.",
	"bolt":"A jump from a chilled target can bridge a wider gap.",
	"clover":"Aim for weak points. A lucky critical hit can amplify a precision hit.",
	"twin":"Extra volleys can trigger other volley-based effects.",
	"pepper":"Fire on a chilled target to set off a thermal shock.",
	"crown":"Keep six seconds or less between kills to hold the damage bonus.",
	"glove":"Dash into a group to clear a way through its first volley.",
	"magnet":"Each shot gets one roll, even when several pellets connect.",
	"shoe":"Keep moving to charge distance-based effects.",
	"ufo":"Ability recovery upgrades also shorten the satellite’s firing cycle.",
	"time":"Use your ability early so it can recover before the next wave.",
	"donut":"Time a reload, then hold fire to make the most of free ammunition.",
	"wing":"Use the extra jump to keep firing above low cover.",
	"missile":"Fast weapons trigger more rockets. Heavy volleys make stronger ones.",
	"tooth":"A dash can close the gap before you fire.",
	"ghost":"Shoot through an enemy’s frontal plate. Guardian links still protect it.",
	"ball":"A ricochet can carry both heat and cold to the next enemy.",
	"egg":"Switch to a fast weapon as the guardian enters its final phase.",
	"bell":"A quicker reload also means a shorter timing window.",
	"shield":"Take the first perfect reload early. The guard lasts until hit.",
	"glass":"Reload before an incoming wave so you have time to aim.",
	"micro":"Dash across a volley. Fire into the group as the well contracts.",
	"vial":"Reload after a few rounds to mix heat and cold on one enemy.",
	"moth":"A charged shot survives a weapon swap. Pellets count as one volley.",
	"jar":"Circle a group to build charge and connect the next bolt.",
}

static func tip(id:String) -> String:
	return TIPS.get(id,"")

static func pair(id:String,run=null,known:Array=[]) -> Array:
	var first=[]
	for example in C.INTERACTIONS:
		if id!=example[2] and id!=example[3]:continue
		var second=example[2] if id==example[3] else example[3]
		var name=(C.KEEPSAKES if second in C.KEEPSAKES else C.CHARMS)[second].name
		if run and (run.rank(second)>0 or run.charm_rank(second)>0):
			return [name,example[1],true]
		if second in known and first.is_empty():first=[name,example[1],false]
	return first

static func mod_value(run,weapon:String,key:String,extra:int=0) -> String:
	match key:
		"feed":return "%d rounds"%run.capacity(weapon,extra)
		"latch":return decimal(run.reload_time(weapon,extra))+" s"
		"tuner":return "%d%% window"%roundi(19+200.*run.reload_margin(weapon,extra))
		"drive":return fire_rate(weapon,C.GUNS[weapon].rate*run.cycle_rate(weapon,extra))
	return ""

static func mod_parts(mods:Dictionary) -> PackedStringArray:
	var pieces=PackedStringArray()
	for id in C.FITTINGS:
		var n=mods.get(id,0)
		if n>0:pieces.append(C.FITTINGS[id].name+" "+str(n))
	return pieces
