extends RefCounted

# IDs are permanent. Save files only store these keys and run-specific values.
const HEROES = [
	{"name":"Ayla Noor", "short":"Ayla", "type":"Quantum physicist", "color":"37dbc9", "light":"90fff4","skin":"bf754d","hp":100,"speed":8.0,"gun":"popper",
	"ability":"Time dilation","cooldown":13.4,"active":"Slow the chamber to 31% speed for 3.5 s. Move and fire at full speed.",
	"passive":"Two dashes. The second takes 50% longer to recharge. Each dash refills 25% of your magazine.",
	"quote":"Give me three seconds. I'll make it four."},
	{"name":"Ivo Kade","short":"Ivo","type":"Propulsion engineer","color":"ff994e","light":"ffd18b","skin":"793e2e","hp":92,"speed":8.8,"gun":"scatter",
	"ability":"Fusion cascade","cooldown":10.0,"active":"Launch a core that bursts into six charges. Each blast clears hostile shots.",
	"passive":"Double jump. Deal 25% more damage while airborne.",
	"quote":"You want a door? I'll make you one."},
	{"name":"Sora Venn","short":"Sora","type":"Containment chief","color":"679bff","light":"9ddfff","skin":"dea17e","hp":116,"speed":7.45,"gun":"spinner",
	"ability":"Mirror field","cooldown":15.2,"active":"Reflect incoming shots at triple power and block all damage for 2.5 s.",
	"passive":"Take 10% less damage. Each kill cuts your cooldown by 0.5 s.",
	"quote":"My crew's still in there. Open the airlock."},
	{"name":"PAX-9","short":"PAX","type":"Survey automaton","color":"c592fc","light":"e3cfff","skin":"403a65","hp":94,"speed":8.35,"gun":"bounce",
	"ability":"Gravity well","cooldown":11.0,"active":"Collapse a point in space for 4 s. It pulls enemies together and absorbs shots.",
	"passive":"Lower gravity. Every tenth kill recycles matter into 1 health.",
	"quote":"I ran the numbers. They should run too."},
	{"name":"Lumi Bell","short":"Lumi","type":"Cryobiologist","color":"79ccff","light":"a9efff","skin":"eeb18e","hp":100,"speed":7.92,"gun":"syrup",
	"ability":"Deep freeze","cooldown":10.8,"active":"Freeze nearby foes and break incoming shots for 3 s. Guardians turn brittle.",
	"passive":"Chilled enemies burst into two freezing shards and clear nearby shots on death.",
	"quote":"I need a live sample. Just one."},
	{"name":"Dr. Niko Sen","short":"Niko","type":"Field engineer","color":"b7d764","light":"def994","skin":"a16840","hp":102,"speed":7.65,"gun":"tesla",
	"ability":"Relay turret","cooldown":15.8,"active":"Deploy a turret at your position. It arcs electricity between enemies for 7 s.",
	"passive":"Perfect reloads discharge lightning through four nearby targets.",
	"quote":"If it sparks, I can work with it."},
	{"name":"Vega Rhee","short":"Vega","type":"Acoustics pilot","color":"f563a0","light":"ffb3da","skin":"8e452e","hp":100,"speed":8.82,"gun":"rail",
	"ability":"Phase return","cooldown":9.6,"active":"Stagger foes and return shots at triple power. Reflects incoming fire for 0.9 s.",
	"passive":"Dash to send out two shockwaves that stagger foes and push shots away.",
	"quote":"Hear that hum? That's my target."},
	{"name":"Mica","short":"Mica","type":"Parallel test pilot","color":"ff911c","light":"ffd18b","skin":"683725","hp":100,"speed":8.94,"gun":"disc",
	"ability":"Double exposure","cooldown":11.6,"active":"Copy shots at 60% power for 5.1 s. Each copy can cancel one incoming shot.",
	"passive":"Switching weapons replenishes a third of the magazine you stow.",
	"quote":"You called for backup? How many of me?"}
]
const DURATIONS=[3.5,1.0,2.5,4.0,3.0,7.0,0.9,5.1]
const CREW_IDS=["ayla","ivo","sora","pax","lumi","niko","vega","mica"]
const LUMI_GOAL=6
# About 57% of fights on the guardian route still offer instruments.
# Preserve career counts, including every activation in a legacy sector.
const NIKO_GOAL=40
const VEGA_GOAL=4
const MOTH_GOAL=18
const JAR_GOAL=20
const FORK_GOAL=4
const COMET_GOAL=100
const VERDIGRIS_GOAL=500
const OPALINE_GOAL=3
const COPPER_GOAL=2
const HERO_GOALS=["","","","","Defeat %d guardians in total."%LUMI_GOAL,"Activate instruments in %d chambers."%NIKO_GOAL,"Defeat %d guardians in one run."%VEGA_GOAL,"Complete a full expedition."]
const KEEPSAKE_GOALS={
	"moth":"Clear %d chambers without taking damage."%MOTH_GOAL,"jar":"Activate instruments in %d chambers."%JAR_GOAL,
	"vial":"Defeat %d different guardians."%FORK_GOAL,"glass":"Complete %d perfect reloads."%COMET_GOAL,"micro":"Complete a full expedition."
}
const ROOM_CLEARED="61b5ff"
const ROOM_PENDING="c3c6cb"
const LEGACY_LAWS=[
	["Refraction","Shoot the prism to split your energy into guided rays."],
	["Induction","Shoot a coil to discharge lightning through nearby enemies."],
	["Thermal shock","Strike a hot or cold cell to ignite or chill enemies. Combine both for a blast."],
	["Low gravity","Jump higher. Shoot a mass core to pull enemies and absorb projectiles."],
	["Resonance","Strike the tuning fork to damage and stagger nearby enemies."],
	["Gravitational lensing","Black holes curve enemy shots. Strike a core to trigger a collapse."]
]
const ZONES = [
	{"name":"Optics","short":"OPT","color":"61eaff","boss":"iris","mark":"λ","foes":["buzz","dart","fan","facet","hop","snipe","guard"],
	"law":"Beam steering","effect":"Shoot the prism to fire a laser along your shot. Shoot from another angle to turn it.",
	"layouts":["Prism hall","Mirror array","Aperture bay","Lens foundry","Focal plane","Caustic gallery","Laser bench","Photon vault","The Ocular"]},
	{"name":"Electromagnetism","short":"EM","color":"74a4ff","boss":"gauss","mark":"Ω","foes":["flux","dipole","guard","dart","bull","hop"],
	"law":"Polarity","effect":"Shoot a coil to pull in enemies and fire. Shoot again to push them away and move the shield.",
	"layouts":["Induction hall","Faraday cage","Anode array","Field lab","Dynamo well","Relay stack","Current loop","Coil works","The Solenoid"]},
	{"name":"Thermodynamics","short":"THM","color":"ff995c","boss":"sol","mark":"Δ","foes":["wisp","rime","lob","hop","guard","fan"],
	"law":"Thermal exchange","effect":"Shoot blue to freeze a screen against incoming fire. Shoot orange to melt it into scalding steam.",
	"layouts":["Heat exchange","Cryostat","Intake valves","Vacuum furnace","Fusion cell","Expansion bay","Condenser","Sublimation","The Crucible"]},
	{"name":"Gravity","short":"GRV","color":"bf9bff","boss":"atlas","mark":"G","foes":["well","gyro","bull","buzz","lob","fan"],
	"law":"Gravity inversion","effect":"Shoot a core to lift enemies. Shoot again to slam them down early. Jump higher throughout this sector.",
	"layouts":["Free fall","Inversion bay","Lagrange lab","Orbital mill","Tidal basin","Suspension","Counterweight","Lift shaft","The Pendulum"]},
	{"name":"Acoustics","short":"ACU","color":"57eab0","boss":"choir","mark":"ƒ","foes":["echo","chime","drum","hop","fan","bull"],
	"law":"Playback","effect":"Shoot a fork to record two seconds of gunfire. It replays your shots. Shoot it again to play early.",
	"layouts":["Wave tank","Overtone hall","Baffle array","Quiet room","Impulse lab","Echo gallery","Pressure vault","Choral chamber","The Amphitheatre"]},
	{"name":"The Singularity","short":"SGR","color":"ffac83","boss":"umbra","mark":"∞","foes":["vessel","well","eclipse","gyro","flux","echo","snipe"],
	"law":"Linked portals","effect":"Shoot into a portal to fire from its twin. While linked, both portals return enemy shots.",
	"layouts":["Tidal intake","Redshift","Accretion ring","Escape velocity","Elliptic orbit","Dark sector","Deep field","Photon sphere","The Observatory"]}
]
const DIFFICULTIES = [
	{"name":"Protocol","text":"Five sectors. Standard enemy pressure.","hp":1.0,"dmg":1.0,"speed":1.0,"extra":0,"score":1.0},
	{"name":"Overdrive","text":"More entities, faster shots and harder hits.","hp":1.13,"dmg":1.23,"speed":1.13,"extra":1,"score":1.45},
	{"name":"Meltdown","text":"Elite entities in every wave. Extreme pressure.","hp":1.25,"dmg":1.44,"speed":1.25,"extra":2,"score":2.0}
]

const PAINTS = [
	{"name":"Porcelain","goal":"Standard issue", "color":"f1e4ce","accent":"234263"},
	{"name":"Verdigris","goal":"Destroy %d entities"%VERDIGRIS_GOAL, "color":"4fbaaa","accent":"faffbf"},
	{"name":"Opaline","goal":"Beat The Iris %d times"%OPALINE_GOAL, "color":"a7d8ff","accent":"53378e"},
	{"name":"Copper","goal":"Beat Magnetar %d times"%COPPER_GOAL, "color":"da834f","accent":"364764"},
	{"name":"Nebula","goal":"Win a run", "color":"7148ba","accent":"47fff6"},
	{"name":"Aurum","goal":"Win on Overdrive or higher", "color":"ffc56b","accent":"622d32"},
	{"name":"Eclipse","goal":"Win with all eight specialists", "color":"272538","accent":"fc9950"},
	{"name":"Supergiant","goal":"Complete Redline","color":"9e243c","accent":"ffc06f"},
	{"name":"Afterglow","goal":"Survive 20 Continuum waves","color":"322268","accent":"60fdde"}
]
const GUNS = {
	"popper":{"name":"Lumen","tag":"PHOTON PISTOL","desc":"A stable, accurate pulse of coherent light. Reliable at every distance.","color":"43ecff","trim":"265b7f","cap":18,"time":1.35,"rate":6.25,"dmg":20.25,"spread":0.012,"kick":0.065,"sound":0},
	"scatter":{"name":"Sunburst","tag":"SPECTRAL SHOTGUN","desc":"A diffraction array splits each pulse into seven high-energy beams.","color":"ff9a54","trim":"d96835","cap":6,"time":1.75,"rate":1.68,"dmg":13.6,"spread":0.086,"pellets":7,"kick":0.16,"sound":1},
	"spinner":{"name":"Cyclotron","tag":"ROTARY ACCELERATOR","desc":"Six magnetic rails build speed under sustained fire.","color":"62a7ff","trim":"345ed8","cap":54,"time":2.2,"rate":14,"dmg":9.8,"spread":0.043,"kick":0.042,"sound":2},
	"bounce":{"name":"Carom","tag":"KINETIC REPEATER","desc":"Guided impacts ricochet between up to three targets.","color":"67ffd6","trim":"159392","cap":12,"time":1.6,"rate":4.3,"dmg":30,"spread":0.018,"kick":0.078,"sound":3},
	"tesla":{"name":"Faraday","tag":"ARC PROJECTOR","desc":"Charge leaps between four nearby targets. Especially effective on ice.","color":"98afff","trim":"6476f2","cap":21,"time":1.7,"rate":6.8,"dmg":16.5,"spread":0.008,"kick":0.043,"sound":4},
	"rail":{"name":"Meridian","tag":"GAUSS RIFLE","desc":"Pierce a line of enemies. Weak points take double damage.","color":"ffa1c1","trim":"bc3653","cap":5,"time":1.68,"rate":1.6,"dmg":83,"spread":0,"kick":0.135,"sound":5},
	"rocket":{"name":"Nova","tag":"FUSION LAUNCHER","desc":"Plasma shells ignite a direct target before the blast reaches the crowd.","color":"ff864e","trim":"bc3c23","cap":5,"time":1.92,"rate":1.92,"dmg":89,"spread":0.015,"kick":0.145,"sound":6},
	"syrup":{"name":"Kelvin","tag":"CRYOGENIC JET","desc":"A stream of liquid helium chills targets and makes them brittle.","color":"8dedff","trim":"36a8e7","cap":38,"time":1.45,"rate":11.4,"dmg":10.0,"spread":0.045,"kick":0.034,"sound":7},
	"fire":{"name":"Solstice","tag":"PLASMA BURST","desc":"Three rounds per burst. Superheated gas keeps burning for 3 seconds.","color":"ff6945","trim":"e47427","cap":24,"time":1.5,"rate":3,"dmg":15.5,"spread":0.019,"kick":0.055,"sound":0},
	"disc":{"name":"Halo","tag":"RETURNING DISC","desc":"A spinning gravity blade passes through targets on both trips.","color":"d4a0ff","trim":"764db3","cap":9,"time":1.65,"rate":3.35,"dmg":36,"spread":0.008,"kick":0.084,"sound":3},
	"snub":{"name":"Quasar","tag":"MASS DRIVER","desc":"Double weak-point damage. The last round collapses into a blast.","color":"ffe082","trim":"b38b32","cap":6,"time":1.33,"rate":2.78,"dmg":47,"spread":0.006,"kick":0.12,"sound":1},
	"swarm":{"name":"Perseid","tag":"GUIDED MISSILES","desc":"A swarm of micro-thrusters tracks the target closest to your aim.","color":"90ff94","trim":"44885d","cap":24,"time":1.75,"rate":9.5,"dmg":16.4,"spread":0.16,"kick":0.05,"sound":8}
}
const CHARMS = {
	"liner":{"name":"Suit liner","tag":"VITALITY","color":"d3dce5","desc":"Add 4 maximum health per rank. Each new rank restores 4 HP."},
	"steady":{"name":"Fine focus","tag":"OUTPUT","color":"d3dce5","desc":"Deal 5% more weapon damage per rank."},
	"aurora":{"name":"Polar lights","tag":"ARC FLASH","color":"79e8ff","desc":"Lightning hits on burning targets chill them. Strikes on chilled targets ignite them. This can cause thermal shock."},
	"quench":{"name":"Snap temper","tag":"SHOCK FRONT","color":"ffbe8e","desc":"On a perfect reload, nearby burning enemies freeze and chilled enemies ignite. The temperature change can detonate them."},
	"release":{"name":"Escapement","tag":"REBOUND","color":"c394ff","desc":"Each gravity well returns up to six captured shots as seeking projectiles when it collapses."},
	"lens":{"name":"Cylindrical lens","tag":"FAN SHOT","color":"83ecff","desc":"Eliminating a target with a critical hit scatters 3 cutting rays toward nearby targets."},
	"cavity":{"name":"Lasing cavity","tag":"REFRACTION","color":"68faff","desc":"Critical hits split into two guided rays at 58% power. Rays carry ammunition effects."},
	"coil":{"name":"Moving coil","tag":"DYNAMO","color":"8cbcff","desc":"Moving 16 m charges your next hit. It sends a 48 damage arc through three targets."},
	"link":{"name":"Live wire","tag":"CONDUCTION","color":"9aa2ff","desc":"Arcs charge targets for 3 s. Striking one repeats 55% of that hit on other charged targets within 12 m."},
	"coolant":{"name":"Cold trap","tag":"VENT","color":"89f2ff","desc":"Reload to vent a 6 m freezing cloud. A perfect reload doubles its radius."},
	"plasma":{"name":"Wildfire","tag":"PROPAGATION","color":"ff7554","desc":"Burning enemies shed hot sparks as they die. The sparks ignite nearby targets and can start another fire."},
	"mass":{"name":"Gravity lens","tag":"IMPLOSION","color":"c097ff","desc":"Your blasts reach 20% farther and pull survivors toward the epicentre."},
	"anchor":{"name":"Tidal lock","tag":"GRAVITY WELL","color":"d4adff","desc":"The last round in your magazine drops a short-lived gravity well at the point of impact."},
	"pulse":{"name":"Seismometer","tag":"LANDING","color":"71e6cc","desc":"Hard landings emit a pulse that knocks back shots and deals up to 90 damage. Longer falls hit harder."},
	"resonator":{"name":"Standing wave","tag":"ECHO","color":"aaff99","desc":"Every fourth weapon hit on one enemy releases 42% of the four hits as a blast. Pellets count separately."},
	"leak":{"name":"Hawking leak","tag":"OVERKILL","color":"ff8655","desc":"Send 60% of excess killing damage to the nearest target within 14 m. Can leap again."},
	"echoes":{"name":"Many worlds","tag":"PARALLEL FIRE","color":"ffbe8e","desc":"Every sixth trigger pull, a parallel self fires copies of your last three volleys at 65% power."},
	"mint":{"name":"Flywheel","tag":"FIRE RATE","color":"15dfaf","desc":"Increase fire rate and rotary spin-up by 19%."},
	"can":{"name":"Capacitor","tag":"MAGAZINE","color":"32a6ff","desc":"Increase magazine capacity by 40%."},
	"star":{"name":"Dark matter","tag":"POWER","color":"ffbf24","desc":"Increase weapon damage by 18%."},
	"ice":{"name":"Dewar","tag":"CHILL","color":"5cdffd","desc":"Shots chill for 2s. Chilled targets move 11% slower and take 8% more damage."},
	"fuse":{"name":"Fission core","tag":"DETONATE","color":"ff464f","desc":"Destroyed targets detonate for 42 damage within 4 m."},
	"bolt":{"name":"Inductor","tag":"LIGHTNING","color":"ffcf28","desc":"Hits arc for 45% damage. Cold extends the jump. Isolated targets take a 14% return pulse."},
	"clover":{"name":"Isotope","tag":"CRITICAL","color":"53e146","desc":"Gain a 14% chance to double a hit's damage."},
	"twin":{"name":"Beam splitter","tag":"DIFFRACTION","color":"fc6ac7","desc":"Every third shot fires an extra volley at 60% power."},
	"pepper":{"name":"Solar flare","tag":"BURN","color":"ff491e","desc":"Hits ignite enemies for 18 damage per second for 3s."},
	"crown":{"name":"Cascade","tag":"MOMENTUM","color":"ffb321","desc":"Kills grant 7% extra damage for 6s. Chain up to five."},
	"glove":{"name":"Shock cone","tag":"DASH","color":"ef383f","desc":"Dashes deal 55 damage and erase nearby hostile shots."},
	"magnet":{"name":"Return flux","tag":"RECYCLE","color":"ff597e","desc":"Hits have a 20% chance to recharge one round."},
	"shoe":{"name":"Vector fin","tag":"SPEED","color":"ff8847","desc":"Move 4% faster and recover dashes 4% faster per rank."},
	"ufo":{"name":"Orbiter","tag":"SATELLITE","color":"65e2bd","desc":"A satellite fires a 25-damage seeker every 1.4s."},
	"time":{"name":"Time crystal","tag":"ABILITY","color":"28d9d3","desc":"Recharge your specialist ability 7% faster per rank."},
	"donut":{"name":"Toroid","tag":"RELOAD","color":"ff81ae","desc":"A perfect reload grants 1.5 s of free ammo and 15% more damage."},
	"wing":{"name":"Airfoil","tag":"AERIAL","color":"72baff","desc":"Get another midair jump and deal 24% more damage in the air."},
	"missile":{"name":"Pulsar","tag":"ROCKETS","color":"ff653b","desc":"Every ninth volley fires a guided rocket for 30 damage plus 80% of your base volley."},
	"tooth":{"name":"Near field","tag":"POINT BLANK","color":"78d3e2","desc":"Deal 42% more damage within 7 m."},
	"ghost":{"name":"Tunnelling","tag":"PHASE","color":"b0a7ff","desc":"Pierce an extra target and bypass shields. All weapons gain 10% damage."},
	"ball":{"name":"Newton cradle","tag":"BOUNCE","color":"f268cf","desc":"Hits ricochet to another target at 60% power."},
	"egg":{"name":"Half-life","tag":"FINISHER","color":"ffb532","desc":"Deal 50% more damage below 35% target health."},
	"bell":{"name":"Fast relay","tag":"HANDLING","color":"fab639","desc":"Reload and switch weapons 30% faster."},
	"shield":{"name":"Aegis","tag":"GUARD","color":"25c6ff","desc":"Your first perfect reload each fight blocks the next hit. +0.4 s immunity per extra rank."}
}
const FOES = {
	"hop":{"name":"Fleck","hp":46,"speed":4.6,"r":0.66,"h":1.5,"color":"8ae8ed","dmg":13,"cd":1.95,"wind":0.5},
	"dart":{"name":"Glimmer","hp":62,"speed":3,"r":0.7,"h":1.8,"color":"5da6eb","dmg":12,"cd":2.35,"wind":0.52},
	"fan":{"name":"Corona","hp":89,"speed":2.9,"r":0.78,"h":1.95,"color":"f69f49","dmg":11,"cd":2.7,"wind":0.68},
	"buzz":{"name":"Ray","hp":41,"speed":5.5,"r":0.58,"h":1.23,"color":"67dfff","dmg":10,"cd":2.1,"wind":0.44},
	"bull":{"name":"Anvil","hp":129,"speed":3.5,"r":0.91,"h":1.9,"color":"f7674e","dmg":21,"cd":2.9,"wind":0.88},
	"lob":{"name":"Censer","hp":89,"speed":2.6,"r":0.82,"h":1.8,"color":"ffa858","dmg":18,"cd":3.05,"wind":0.55},
	"snipe":{"name":"Needle","hp":70,"speed":3.3,"r":0.68,"h":2.15,"color":"e05783","dmg":20,"cd":3.55,"wind":1.15},
	"drum":{"name":"Resonator","hp":156,"speed":2.6,"r":0.95,"h":2,"color":"d48ee7","dmg":14,"cd":3.35,"wind":0.85},
	"guard":{"name":"Bastion","hp":141,"speed":3.2,"r":0.91,"h":2,"color":"6ea7ef","dmg":13,"cd":2.4,"wind":0.73},
	"flux":{"name":"Ferroform","hp":102,"speed":4.1,"r":0.83,"h":1.9,"color":"66c3fe","dmg":12,"cd":2.4,"wind":0.74},
	"wisp":{"name":"Helion","hp":66,"speed":4.7,"r":0.61,"h":1.3,"color":"ff9951","dmg":15,"cd":2.6,"wind":0.59},
	"well":{"name":"Planetoid","hp":118,"speed":2.4,"r":0.99,"h":2.35,"color":"ae90ff","dmg":14,"cd":3.8,"wind":0.85},
	"echo":{"name":"Overtone","hp":85,"speed":3.2,"r":0.74,"h":1.8,"color":"66ffbf","dmg":13,"cd":2.65,"wind":0.67},
	"vessel":{"name":"Null vector","hp":152,"speed":3.65,"r":0.89,"h":2.1,"color":"ffaa7a","dmg":18,"cd":2.7,"wind":0.8},
	"facet":{"name":"Splitter","hp":73,"speed":3.8,"r":0.74,"h":1.76,"color":"86efff","dmg":12,"cd":2.52,"wind":0.69},
	"dipole":{"name":"Dipole","hp":94,"speed":2.9,"r":0.78,"h":1.88,"color":"688dff","dmg":15,"cd":2.96,"wind":0.76},
	"rime":{"name":"Hoarfrost","hp":78,"speed":4.05,"r":0.74,"h":1.68,"color":"8ae9ff","dmg":13,"cd":2.6,"wind":0.71},
	"gyro":{"name":"Orbiter","hp":87,"speed":4.6,"r":0.75,"h":1.69,"color":"ca9bff","dmg":13,"cd":2.36,"wind":0.52},
	"chime":{"name":"Carillon","hp":110,"speed":3.1,"r":0.81,"h":2.05,"color":"72ffd4","dmg":15,"cd":3.91,"wind":0.87},
	"eclipse":{"name":"Penumbra","hp":124,"speed":4.8,"r":0.89,"h":2.15,"color":"ff9565","dmg":14,"cd":2.92,"wind":0.8},
	"iris":{"name":"The Iris","hp":1610,"speed":3.55,"r":1.85,"h":4.5,"color":"74e5ff","dmg":17,"cd":1.88,"wind":0.9},
	"gauss":{"name":"Magnetar","hp":1740,"speed":3.65,"r":1.97,"h":4.35,"color":"638afa","dmg":18,"cd":1.89,"wind":0.86},
	"sol":{"name":"The Binary","hp":1810,"speed":3.4,"r":1.94,"h":4.5,"color":"ff9364","dmg":19,"cd":1.86,"wind":0.89},
	"atlas":{"name":"Atlas","hp":1790,"speed":4.2,"r":2.04,"h":4.6,"color":"afa4ff","dmg":19,"cd":1.96,"wind":0.89},
	"choir":{"name":"The Choir","hp":1710,"speed":3.4,"r":1.89,"h":4.5,"color":"5cf3b6","dmg":18,"cd":1.81,"wind":0.94},
	"umbra":{"name":"Event Horizon","hp":2100,"speed":4.1,"r":2.09,"h":4.9,"color":"ff9e74","dmg":19,"cd":1.75,"wind":0.9}
}
const REWARDS = {
	"charm":{"name":"Research","desc":"Choose a finding compatible with your charms.","color":"ffcb78"},
	"gun":{"name":"Arsenal","desc":"Take a weapon or fit an upgrade to one you carry.","color":"68e7ff"},
	"heart":{"name":"Biogel","desc":"Gain 10 max health and restore 22 HP.","color":"ff8392"},
	"gold":{"name":"Bounty","desc":"Survive an anomaly for a large credit payout.","color":"ffd049"},
	"double":{"name":"Twin samples","desc":"Survive an anomaly for two findings.","color":"d5a4ff"},
	"boss":{"name":"Guardian","desc":"Defeat the guardian to reach the next sector.","color":"ff614f"},
	"standard":{"name":"Combat","desc":"Clear the chamber to open its doors.","color":"98bad3"},
	"credits":{"name":"Salvage","desc":"Recover extra credits to spend in supply rooms.","color":"98bad3"},
	"supply":{"name":"Supply","desc":"Trade credits for gear and medical supplies.","color":"ffe1a0"},
	"clinic":{"name":"Infirmary","desc":"Stabilise your suit and recover health.","color":"71efbd"},
	"archive":{"name":"Archive","desc":"Reveal every room and route in this sector.","color":"b99dff"}
}
const MUTATORS = {"":"Stable","fast":"Acceleration","storm":"Fallout","shields":"Armature","split":"Mitosis","heavy":"Overload","rush":"Convergence","lattice":"Laser grid"}
const MUTATOR_INFO = {
	"":"Standard containment field.",
	"fast":"Enemies move 24% faster.",
	"storm":"Marked spots erupt in bursts of shots.",
	"shields":"An elite Bastion joins every wave.",
	"split":"Three enemies split into smaller Flecks.",
	"heavy":"Enemies deal 18% more damage.",
	"rush":"Waves overlap.",
	"lattice":"Warning lines become high-energy laser beams."
}
const SECTORS = 5
const MAX_CHARMS = 7
const MAX_RANK = 3
const BOSS_IDS = ["iris","gauss","sol","atlas","choir","umbra"]
# A finding belongs to a single physical charm, a specific pair, or the
# neutral pool. Order is stable across saves and never depends on slot order.
const KEEPSAKES={
	"moth":{"name":"Prism moth","short":"Prism","tag":"OPTICS","color":"ffd06c","desc":"Hits charge two homing blades that carry ammo effects. Slower weapons charge more per hit.","rank":"Each rank adds one blade."},
	"jar":{"name":"Bottled storm","short":"Storm","tag":"ELECTRICITY","color":"62b6ff","desc":"Move 24 m to charge a lightning strike. It arcs across up to four targets.","rank":"Each rank reduces the distance by 5 m."},
	"vial":{"name":"Janus flask","short":"Janus","tag":"THERMAL","color":"ff8467","desc":"Alternate between burning and freezing ammunition with every reload. The first 4 s of each magazine carry the effect.","rank":"Each rank adds 2 s of elemental fire."},
	"micro":{"name":"Little infinity","short":"Infinity","tag":"GRAVITY","color":"c394ff","desc":"Dash to leave a gravity well for 2 s. It eats bullets to fuel its collapse. Recharges in 4.4 s.","rank":"Each rank adds 1 m of reach and cuts 0.7 s off the recharge."},
	"glass":{"name":"Stopped hour","short":"Hour","tag":"TIME","color":"55e6bd","desc":"Perfect reloads slow enemies and their shots to 36% speed for 2.4 s. Your combo and reload bonus timers stop.","rank":"Each rank extends the slowdown by 0.5 s."}
}
# Each volley charges the moth once. The common denominator keeps progress
# exact across swaps, including delayed hits from the previous weapon.
const PRISM_CHARGE=420
const PRISM_HITS={"popper":7,"scatter":3,"spinner":14,"bounce":5,"tesla":7,"rail":3,"rocket":3,"syrup":12,"fire":10,"disc":5,"snub":5,"swarm":10}
const MAX_PENDANTS=2
static func hour_duration(rank:int) -> float:
	return 2.4+.5*(rank-1)

const STARTING_KEEPSAKES=["moth","jar","vial","micro","glass"]
const RETIRED={"orrery":"moth","fork":"jar","comet":"micro","cat":"glass","horizon":"glass"}
const NEUTRAL=["liner","steady","shoe","time"]
const NEUTRAL_COLOR="d3dce5"
const PAIRS={
	"link":{"a":"moth","b":"jar","name":"Arc light","effect":"Blades recharge the storm and arc to a nearby enemy. If a charged target is alone, the arc strikes it again."},
	"cavity":{"a":"moth","b":"vial","name":"Split spectrum","effect":"While your magazine is coated, the blades split into hot and cold pairs. Land both on one target for thermal shock."},
	"leak":{"a":"moth","b":"micro","name":"Gravitational lens","effect":"Feed an enemy shot into a gravity well. Its collapse launches two homing blades."},
	"echoes":{"a":"moth","b":"glass","name":"Afterimage","effect":"Blades released during a perfect reload slowdown can each intercept an incoming round."},
	"aurora":{"a":"jar","b":"vial","name":"Ion exchange","effect":"Reload near a burning or chilled target to send an arc from it to a second enemy."},
	"anchor":{"a":"jar","b":"micro","name":"Induction","effect":"Every hostile shot swallowed by a well supplies 4 m of charge to Bottled storm."},
	"resonator":{"a":"jar","b":"glass","name":"Stored current","effect":"A perfect reload releases a partially charged storm. More distance adds damage and jumps."},
	"plasma":{"a":"vial","b":"micro","name":"Convection","effect":"A collapsing well spreads your active fire or ice coating before it detonates."},
	"quench":{"a":"vial","b":"glass","name":"Phase lock","effect":"A perfect reload stops the coating timer until normal time resumes."},
	"release":{"a":"micro","b":"glass","name":"Time dilation","effect":"A perfect reload holds wells open while time is slow. They keep pulling in enemies and bullets."}
}
const PROTOTYPES=["link","cavity","leak","echoes","aurora","anchor","resonator","plasma","quench","release"]
const DIVISIONS=[
	["clover","twin","ghost","lens","ball"],
	["bolt","magnet","ufo","coil","glove"],
	["ice","pepper","fuse","coolant","missile"],
	["star","wing","pulse","tooth","mass"],
	["mint","donut","egg","crown","shield"],
	NEUTRAL, PROTOTYPES
]
# These two old universal effects remain readable in suspended 1.1 runs.
const LEGACY_FINDINGS=["can","bell"]
const ART={"liner":"biogel","steady":"comet","aurora":"orrery","quench":"fork","release":"horizon",
	"feed":"can","latch":"bell","tuner":"cat","drive":"mint"}
const ARSENALS=[
	["popper","rail","fire","bounce"],
	["scatter","rocket","fire","snub"],
	["spinner","tesla","swarm","snub"],
	["bounce","disc","rocket","tesla"],
	["syrup","popper","scatter","swarm"],
	["tesla","spinner","swarm","rocket"],
	["rail","snub","scatter","syrup"],
	["disc","popper","bounce","fire"]
]
const FITTINGS={
	"feed":{"name":"Deep cell","tag":"MAGAZINE","color":"6acaff","desc":"Store 30% more ammunition per rank. Reloads still fill the whole magazine."},
	"latch":{"name":"Quick latch","tag":"RELOAD","color":"ffbf69","desc":"Increase reload speed by 25% per rank. A faster reload also moves the timing marker faster."},
	"tuner":{"name":"Wide catch","tag":"TIMING","color":"7ef1cd","desc":"Open the perfect reload window earlier and close it later. Adds eight percentage points per rank."},
	"drive":{"name":"Pulse drive","tag":"FIRE RATE","color":"ff9ca6","desc":"Increase fire rate by 10% per rank. Reach full spin faster on a rotary weapon."}
}

static func current_charm(id:String) -> String:
	return RETIRED.get(id,id)

static func pair_id(a:String,b:String) -> String:
	if a==b or a.is_empty() or b.is_empty():return ""
	for id in PAIRS:
		var pair=PAIRS[id]
		if (a==pair.a and b==pair.b) or (a==pair.b and b==pair.a):return id
	return ""

static func division(id:String) -> int:
	for i in DIVISIONS.size():
		if id in DIVISIONS[i]:return i
	return -1

static func owners(id:String) -> Array:
	if id in PAIRS:return [PAIRS[id].a,PAIRS[id].b]
	var lab=division(id)
	if lab>=0 and lab<STARTING_KEEPSAKES.size():return [STARTING_KEEPSAKES[lab]]
	return []

static func finding_color(id:String,secondary:bool=false) -> String:
	var keys=owners(id)
	if keys.is_empty():return NEUTRAL_COLOR
	return KEEPSAKES[keys[1 if secondary and keys.size()==2 else 0]].color

static func family(id:String) -> String:
	var keys=owners(id)
	if keys.is_empty():return "General" if id in NEUTRAL else "Legacy"
	if keys.size()==1:return KEEPSAKES[keys[0]].short
	return KEEPSAKES[keys[0]].short+" + "+KEEPSAKES[keys[1]].short

static func max_rank(id:String) -> int:
	return 1 if id in PROTOTYPES else MAX_RANK

const INTERACTIONS=[
	["Thermal shock","Ignite chilled matter. The rapid temperature change detonates the target and nearby matter.","ice","pepper"],
	["Flash freezing","Reload near burning enemies. Venting coolant chills everyone in the cloud.","coolant","pepper"],
	["Conduction","Discharge into chilled enemies. The arc stuns them and travels farther through the group.","bolt","ice"],
	["Chain fission","Group enemies in a well. Their death blasts overlap and set off the rest of the group.","micro","fuse"],
	["Feedback","Against one isolated target, the returning current counts as another hit. Two clean shots can trigger the shockwave.","resonator","bolt"],
	["Air brake","Land hard to release a shockwave. High jumps and launch platforms make a harder impact.","pulse","wing"],
	["Outrun the clock","Slow the chamber on a perfect reload. Your free shots still run at full speed.","glass","donut"],
	["Runaway reaction","Strike weak points inside a cluster. Refracted rays spread your impact effects.","cavity","clover"],
	["Deep orbit","Dash into an incoming volley. A collapsing gravity well turns captured shots into blast energy.","micro","shoe"],
	["Arc relay","An arc charges its victims. Their next hits are shared across live electrical connections.","link","bolt"],
	["Redshift","Pierce a line of enemies. Each kill can send its leftover energy to a new target.","ghost","leak"],
	["Shatter","Reload near a group to freeze it. Land a Pulsar rocket before the ice thaws to scatter shards.","coolant","missile"]
]
const GRANT_PER_RANK=8
const RESEARCH=[
	{"id":"vital","name":"Biosuit","effect":"+6 starting health per rank","cost":[5,7,10,14,19,25],"color":"ff8392"},
	{"id":"power","name":"Amplifier","effect":"+5% weapon damage per rank","cost":[6,8,11,15,20,26],"color":"ffbd74"},
	{"id":"mobility","name":"Thrusters","effect":"+6% dash recovery per rank","cost":[5,7,10,14,19],"color":"85d8ff"},
	{"id":"sustain","name":"Nanotherapy","effect":"Restore 1 HP per rank after each fight","cost":[10,12,17,24],"color":"62e8b3"},
	{"id":"ability","name":"Oscillator","effect":"+5% ability recovery per rank","cost":[5,8,11,15,20],"color":"b99aff"},
	{"id":"fortune","name":"Calibration","effect":"One free reward reroll per rank each run","cost":[5,8,12,17],"color":"ffe299"},
	{"id":"reserve","name":"Resuscitator","effect":"Survive one fatal hit per run at 20 HP, then +15 HP per rank","cost":[20,27,36],"color":"ff9298"},
	{"id":"economy","name":"Grant","effect":"+8 starting credits per rank","cost":[5,8,12,17],"color":"53e0dc"}
]

static func clock_text(t:float) -> String:
	return "%02d:%02d" % [int(t/60.0), int(t)%60]

static func color(c) -> Color:
	return Color.from_string(c, Color.WHITE)
