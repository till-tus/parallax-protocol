extends RefCounted

const C = preload("res://game/catalog.gd")

var uid:int
var kind:String
var pos:Vector3
var last_pos:Vector3
var vel:=Vector3.ZERO
var facing:=Vector3.BACK
var max_hp:float
var hp:float
var radius:float
var height:float
var speed:float
var damage:int
var windup:float
var period:float
var boss:=false
var elite:=false
var small:=false
var age:=0.0
var wind:=0.0
var cd:=0.0
var hit_timer:=0.0
var flash:=0.0
var slow:=0.0
var vibration:=0.0
var vibration_hits:=0
var charged:=0.0
var locked_ice:=0.0
var shatter_cd:=0.0
var freeze:=0.0
var burn:=0.0
var burn_dps:=0.0
var burn_tick:=0.0
var path_timer:=0.0
var path_target:=Vector3.ZERO
var strafe:=1.0
var charge:=0.0
var recover:=0.0
var jumping:=0.0
var leap_start:=Vector3.ZERO
var aim:=Vector3.ZERO
var locked_dir:=Vector3.FORWARD
var pattern:=0
var variant:=0
var attack:=""
var burst:=0
var burst_time:=0.0
var phase:=1
var spawn:=0.78
var flier:=false
var stagger:=0.0
var shielded:=false
var spawn_wave:=0
var linked:=false
var burst_lock:=0.0
var arc_lock:=0.0
var phase_lock:=0.0
var phase_age:=0.0
var aux_cd:=3.4
var signature_count:=0
var signature_left:=0.0

func _init(id:int,species:String,p:Vector3,run,rng:RandomNumberGenerator,is_elite:bool,is_small:bool):
	uid = id
	kind = species
	pos = p
	last_pos = p
	var data = C.FOES[kind]
	boss = kind in C.BOSS_IDS
	elite = is_elite and not boss and not is_small
	small = is_small
	flier = kind in ["buzz","wisp","iris","umbra","choir","well","vessel","facet","rime","gyro","eclipse"]
	var size = 0.67 if small else (1.18 if elite else 1.0)
	radius = data.r*size
	height = data.h*size
	var tier = run.enemy_tier()
	var scale = (1.0+run.sector*0.54+run.sector*run.sector*0.052) if boss else (1.0+run.sector*0.33+minf(9,run.stage()-1)*0.036)
	if not boss:scale*=run.cell().pressure
	max_hp = data.hp * tier.hp * scale * (1.65 if elite else (0.46 if small else 1.0))
	if boss:
		max_hp*=1.05*(1.+.0125*run.sector*run.sector)
	if run.endless:
		var cycle=run.cell().get("cycle",0)
		# The fifth circuit exhausts the campaign's difficulty curve.
		# After that, pressure grows continuously but tell times stay fair.
		max_hp*=(.73 if boss else .986)*(1.+.135*maxi(0,cycle-4))
	hp = max_hp
	speed = data.speed * (1.0+run.sector*0.06) * sqrt(tier.speed) * (1.17 if elite else (1.22 if small else 1.0))
	if run.mutator == "fast":
		speed *= 1.24
	var pressure=1.14-.0225*run.sector
	damage = roundi(pressure * data.dmg * tier.dmg * (1.0+run.sector*0.162+maxi(0,run.sector-2)*.025+minf(9,run.stage()-1)*0.012) * (1.18 if run.mutator == "heavy" else 1.0) * (1.16 if elite else (0.70 if small else 1.0)))
	windup = data.wind / sqrt(tier.speed)
	period = data.cd / (tier.speed * (1.0 + run.sector*0.068+maxi(0,run.sector-2)*.014) * (1.17 if elite else 1.0))
	if run.endless:
		damage=roundi(damage*(1.+.064*maxi(0,run.endless_wave/5-4)))
		period/=minf(1.33,1.+run.endless_wave*.0073)
		speed*=minf(1.213,1.+run.endless_wave*.0048)
	cd = rng.randf_range(0.35,1.2) if not boss else 0.9
	strafe = -1.0 if rng.randf()<0.5 else 1.0
	if flier:
		pos.y = 1.5 if kind in ["buzz","wisp"] else (0.32 if kind=="well" else 0.9)
	if boss:
		spawn = 1.35
		aux_cd=1.44-.17*run.sector
		variant = posmod(run.stage_seed(763),3)
	if small:
		spawn = 0.46

func center() -> Vector3:
	return pos + Vector3.UP*height*0.52

func weak() -> Vector3:
	return pos + Vector3.UP*height*(0.66 if boss else 0.73)

func dead() -> bool:
	return hp <= 0

func ready() -> bool:
	return hp>0 and spawn<=0.0

func wind_ratio() -> float:
	return clampf(1.0-wind/windup,0.0,1.0)
