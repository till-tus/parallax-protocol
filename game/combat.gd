extends RefCounted

# A renderer-independent combat simulation. The same step drives the Windows
# build, deterministic replays in the test suite, and the balance harness.
const C = preload("res://game/catalog.gd")
const Laws = preload("res://game/physics_laws.gd")
const Arena = preload("res://game/arena.gd")
const Bot = preload("res://game/bot.gd")
const Orb = preload("res://game/orb.gd")
const Encounters=preload("res://game/encounters.gd")
const Continuum=preload("res://game/continuum.gd")
const Signs=preload("res://game/manifestations.gd")
const Assault = preload("res://game/assault.gd")
const Guardians = preload("res://game/guardians.gd")
const Reactions=preload("res://game/reactions.gd")
const Weapons = preload("res://game/weapons.gd")
const PilotContact=preload("res://game/pilot_contact.gd")
const FIRE = 1
const DASH = 2
const JUMP = 4
const POWER = 8
const RELOAD = 16
const SWAP = 32
const TRIGGER = 64  # New press edge, separate from continuing automatic fire.
const RELOAD_LOW = 0.53
const RELOAD_HIGH = 0.72
const MAX_BOTS = 26
const MAX_SHOTS = 310
const HOSTILE_SPEED = 1.10
const SECOND_DASH_TIME_SCALE = 1.5

# Each pilot keeps their own movement, weapons and effects. The leader
# advances the shared room once, in host then guest order on both PCs.
var wing:WeakRef
var pilot:=0
var downed:=false

func partner():
	return wing.get_ref() if wing else null

func pilots() -> Array:
	return [self,partner()] if wing else [self]

func nearest_pilot(p:Vector3):
	if not wing:return self
	var other=partner()
	if downed or (not other.downed and other.pos.distance_squared_to(p)<pos.distance_squared_to(p)):return other
	return self

func pair_with(other):
	wing=weakref(other)
	other.wing=weakref(self)
	other.pilot=1
	other.next_id=1000000
	other.bots=bots
	other.orbs=orbs
	other.fields=fields
	other.hazards=hazards
	other.device_timers=device_timers
	other.active_rigs=active_rigs
	other.drops=drops
	other.arena=arena
	other.pos=arena.move(pos,dir.cross(Vector3.UP)*1.6,Arena.RADIUS)

var run
var charge_hits:=0
var charm_cd:=0.0
var parallel_left:=0.0
var slow_clock:=0.0
var coil_dist:=0.0
var jar_dist:=0.0
var coating:=""
var coating_left:=0.0
var memory:Array=[]
var turret_pos:=Vector3.ZERO
var turret_cd:=0.0
var total_volleys:=0
var well_volley:=-1
var dashes_used:=0
var arena := Arena.new()
var rng = RandomNumberGenerator.new()
var events:Array = []
var emit_fx := true
var bots:Array = []
var orbs:Array = []
var hazards:Array = []
var device_timers:Array=[]
# Indexed by fixture, shared by both pilots. Only plain values and stable
# enemy IDs go here so a live experiment survives a checkpoint.
var active_rigs:Dictionary={}
var fields:Array=[]
var relay:Dictionary={}
var relay_wait:=.0
var relay_bursts:=0
var focussed:=false
var revive_flash:=0.0
var door_touched:=false
var next_lattice:=4.1
var walking_time:=0.0
var active_pad:=-1
var drops:Array = []
var offered_weapon:=false
var med_given:=false
var landed_blast:=0.0
var drop_seed:=0
var linked_count:=0
var last_thud:=-1.0
var next_id:=1
var time:=0.0
var world_time:=0.0
var time_scale:=1.0
var pos:=Arena.START
var dir:=Vector3.FORWARD
var vel:=Vector3.ZERO
var grounded:=true
var jumps:=1
var jump_grace:=0.09
var jump_buffer:=0.0
var dash_buffer:=0.0
var trigger_buffer:=0.0
var ability_buffer:=0.0
var reload_buffer:=0.0
var chilled:=0.0
var dash_dir:=Vector3.FORWARD
var dash_left:=0.0
var dash_charges:=1
var dash_recharge:=0.0
var pad_lock:=0.0
var power_cd:=0.0
var power_left:=0.0
var invuln:=0.0
var guard:=0
var aegis_used:=false
var reload_left:=0.0
var reload_length:=1.0
var missed_reload:=false
var ammo_free:=0.0
var perfect_buff:=0.0
var swap_left:=0.0
var fire_cd:=0.0
var spin:=0.0
var gun_ticks:=0
var burst:=0
var stagger:=0.0
var combo:=0
var combo_left:=0.0
var streak:=0
var bot_cd:=0.0
var wave:=0
var wave_count:=2
var wave_wait:=0.5
var wave_age:=0.0
var storm_cool:=3.6
var boss=null
var boss_defeated:=false
var started:=false
var cleared:=false
var failed:=false
var death_cause:=""
var hurt_total:=0
var kills_start:=0
var splits_left:=3
var last_hurt_dir:=Vector3.ZERO
var last_kill_pos:=Vector3.ZERO
var last_pad:=0.0
var last_effect:=0.0
var last_enemy_sound:=0.0
var last_coin_sound:=0.0
var last_shot_hit:=false
var volley_hits:Dictionary={}

func _init(state):
	run = state
	rng.seed = run.stage_seed(5)
	drop_seed=run.stage_seed(56)
	arena.configure(run)
	device_timers.resize(arena.fixtures.size())
	device_timers.fill(0.0)
	pos=arena.start
	dir=-pos.normalized()
	cleared=run.cell().cleared
	if cleared:
		started=true
		drops=run.cell().loot.duplicate(true)
		for d in drops:
			d.since=-1.0
			next_id=maxi(next_id,d.uid+1)
	dash_charges = max_dashes()
	if run.charm_rank("vial"):
		coating="fire"
		coating_left=4.0+(run.charm_rank("vial")-1)*2
	kills_start = run.kills
	wave_count = 1 if run.is_boss() else (2+int(run.cell().kind=="breach" or (run.sector>1 and run.cell().pressure>1.0)))
	if run.at==0 and run.sector==0:wave_count=2
	if cleared:wave_count=0
	if run.endless:Continuum.prepare(self)
	if run.mutator=="split":
		splits_left+=run.sector

func fx(tag:String,data:Dictionary={}):
	if emit_fx:
		data["tag"]=tag
		events.append(data)

func sound(key:String,p:Vector3=Vector3.ZERO,volume:float=1.0,spatial:bool=false):
	if emit_fx:
		fx("sound",{"key":key,"p":p,"volume":volume,"spatial":spatial})

func max_dashes() -> int:
	return 2 if run.hero == 0 else 1

func dash_time() -> float:
	var base=1.72/(1.0+run.tech("mobility")*0.06+0.04*run.rank("shoe"))
	return base*SECOND_DASH_TIME_SCALE if run.hero==0 and dash_charges==1 else base

func dash_progress() -> float:
	return clampf(1.0-dash_recharge/dash_time(),0.,1.)

func eye() -> Vector3:
	return pos + Vector3.UP*Arena.EYE

func body() -> Vector3:
	return pos + Vector3.UP*1.03

func cooldown() -> float:
	return C.HEROES[run.hero].cooldown/(1.0+run.tech("ability")*0.05+0.07*run.rank("time"))

func reload_low() -> float:
	return RELOAD_LOW-run.reload_margin()

func reload_high() -> float:
	return RELOAD_HIGH+run.reload_margin()

func ready_to_reload() -> bool:
	return reload_left>0 and not missed_reload and reload_progress()>=reload_low() and reload_progress()<=reload_high()

func reload_progress() -> float:
	return 1.0-reload_left/reload_length

func begin():
	if started:
		return
	started=true
	wave_wait = 0.55 if not run.is_boss() else 0.35

func step(dt:float, input:Vector2, look:Vector3, buttons:int):
	if failed:return
	step_pilot(dt,input,look,buttons)
	tick_world(dt,dt*time_scale)

func step_pair(dt:float,a:Dictionary,b:Dictionary):
	var other=partner()
	if failed:return
	var start=pos
	var other_start=other.pos
	focussed=a.focus
	other.focussed=b.focus
	step_pilot(dt,a.move,a.look,a.buttons)
	other.step_pilot(dt,b.move,b.look,b.buttons)
	PilotContact.resolve(self,other,start,other_start)
	if started or other.started:
		begin()
		other.begin()
	time_scale=minf(time_scale,other.time_scale)
	other.time_scale=time_scale
	start=pos
	other_start=other.pos
	tick_world(dt,dt*time_scale)
	# Field forces and boss attacks can pull pilots together again.
	if pos!=start or other.pos!=other_start:PilotContact.resolve(self,other,start,other_start)
	other.world_time=world_time
	other.wave=wave
	other.wave_wait=wave_wait
	other.wave_age=wave_age
	other.boss=boss
	other.linked_count=linked_count
	if downed and other.downed:
		failed=true
		other.failed=true

func step_pilot(dt:float,input:Vector2,look:Vector3,buttons:int):
	dir = look.normalized()
	time += dt
	landed_blast=maxf(0,landed_blast-dt)
	revive_flash=maxf(0,revive_flash-dt)
	if not started and (time>0.42 or input.length_squared()>0.05 or buttons&(FIRE|DASH|POWER|JUMP)):
		begin()
	if started and not cleared:
		run.elapsed += dt
	time_scale = 0.31 if run.hero==0 and power_left>0 else (0.36 if slow_clock>0 else 1.0)
	if downed:
		time_scale=1.
		return
	invuln = maxf(0, invuln-dt)
	if slow_clock<=0:combo_left = maxf(0, combo_left-dt)
	if combo_left<=0:
		combo = 0
		streak = 0
	power_left=maxf(0,power_left-dt)
	if power_cd>0:
		power_cd=maxf(0,power_cd-dt)
		if power_cd==0:
			sound("ready",Vector3.ZERO,0.42)
	ability_buffer=.094 if buttons&POWER and not cleared else maxf(ability_buffer-dt,0.)
	if ability_buffer>0. and power_cd<=0.0 and not cleared:
		ability_buffer=0.
		use_power()
	var old_pos=pos
	move_player(dt,input,buttons)
	Reactions.tick(self,dt,Vector2(pos.x-old_pos.x,pos.z-old_pos.z).length())
	Weapons.update(self,dt,buttons)

func tick_world(dt:float,wdt:float):
	world_time+=wdt
	if not started or cleared:
		# A last-hit discharge still has to settle while doors are open.
		# Continuum intermissions keep their exact simulation state.
		if cleared and not run.endless:Laws.reset_instruments(self,wdt)
		tick_orbs(wdt,dt)
		return
	Laws.tick(self,wdt)
	if not downed:tick_drone(dt)
	if wing and not partner().downed:partner().tick_drone(dt)
	linked_count=0
	if boss:
		for enemy in bots:
			if enemy.linked and enemy.hp>0:
				linked_count+=1
	for e:Bot in bots.duplicate():
		if e.dead():
			continue
		Assault.tick(nearest_pilot(e.pos),e,wdt)
		if failed:
			return
	tick_orbs(wdt,dt)
	tick_hazards(wdt)
	if failed:
		return
	for i in range(bots.size()-1,-1,-1):
		if bots[i].dead():
			bots.remove_at(i)
	direct(wdt)

func tick_drone(dt:float):
	if run.rank("ufo")>0:
		bot_cd-=dt
		if bot_cd<=0:
			var e = target(eye(),[],40)
			if e:
				bot_cd=1.4/(1.0+0.07*run.rank("time")+0.05*run.tech("ability"))
				var origin = eye()+Vector3.UP*0.42+dir.cross(Vector3.UP).normalized()*0.72
				if not arena.free_point(origin,0.14):
					origin=eye()
				var shot = projectile("drone",origin,origin.direction_to(e.center())*25,true,25.0*run.rank("ufo"),0.14)
				if shot:
					shot.homing=true
					shot.locked=e

func move_player(dt:float,input:Vector2,buttons:int):
	var heading = Vector3(dir.x,0,dir.z).normalized()
	var wish = (heading * -input.y + heading.cross(Vector3.UP)*input.x).limit_length()
	pad_lock=maxf(0,pad_lock-dt)
	if dash_charges<max_dashes():
		dash_recharge-=dt
		if dash_recharge<=0:
			dash_charges+=1
			dash_recharge=dash_time()+dash_recharge if dash_charges<max_dashes() else 0.0
	jump_buffer=0.135 if buttons&JUMP else maxf(jump_buffer-dt,0.)
	dash_buffer=0.11 if buttons&DASH else maxf(dash_buffer-dt,0.)
	chilled=maxf(0,chilled-dt)
	if dash_buffer>0 and dash_charges>0 and dash_left<=0:
		dash_buffer=0
		chilled=0
		dash_dir = wish.normalized() if wish.length_squared()>0.04 else heading
		dash_left=0.185
		invuln=maxf(invuln,0.27)
		# Spending the reserve changes the duration, but keeps the fraction earned.
		var progress=0.0 if dash_charges==max_dashes() else dash_progress()
		dash_charges-=1
		dash_recharge=(1.0-progress)*dash_time()
		if run.hero==0:
			run.weapons[run.slot].ammo=mini(run.capacity(), run.ammo()+ceili(run.capacity()*0.25))
		if run.rank("glove")>0:
			blast(body(),4.3,55*run.rank("glove"),true,"punch")
			clear_shots(body(),5.3)
		dashes_used+=1
		Reactions.on_dash(self)
		sound("dash")
		fx("dash")
	var speed:float=C.HEROES[run.hero].speed*(1.0+0.04*run.rank("shoe"))
	if focussed:speed*=0.78
	if chilled>0:speed*=1.0-0.31*minf(1.,chilled*4.)
	var plane = Vector3(vel.x,0,vel.z)
	var arrival=false
	if dash_left>0:
		dash_left=maxf(0,dash_left-dt)
		arrival=dash_left<=0 and run.hero==6
		plane=dash_dir*27.5
	else:
		# Fast counter-strafing and a positive stop on the deck. A little
		# retained momentum in the air gives pad jumps a steerable arc.
		var braking=wish.length_squared()<.006
		var reverse=plane.dot(wish)<0.
		var acceleration=88. if braking or reverse else 73.
		if not grounded:acceleration=18. if braking else (46. if reverse else 37.)
		plane=plane.move_toward(wish*speed,dt*acceleration)
	plane=plane.limit_length(27.5 if dash_left>0 else speed*1.12)
	vel.x=plane.x
	vel.z=plane.z
	if grounded:
		jump_grace=0.1
		jumps = int(run.hero==1)+run.rank("wing")
	else:
		jump_grace=maxf(0,jump_grace-dt)
	if grounded and pad_lock<=0 and arena.on_pad(pos):
		# Carry the unused ground jump into the air alongside hero and Airfoil jumps.
		jumps+=1
		vel.y=15.5
		jump_buffer=0.0
		pad_lock=1.4
		jump_grace=0.0
		grounded=false
		last_pad=time
		sound("bounce")
		fx("pad",{"p":pos})
	elif jump_buffer>0 and (jump_grace>0 or jumps>0):
		jump_buffer=0
		if jump_grace<=0:
			jumps-=1
		jump_grace=0.0
		vel.y=9.9
		grounded=false
		sound("jump",Vector3.ZERO,0.63)
		fx("jump")
	pos=arena.move_pilot(pos,vel*dt)
	var gravity=0.63 if run.zone()==3 else 1.0
	if run.hero==3:gravity*=0.83
	vel.y-=24.7*gravity*dt
	if grounded:walking_time+=dt*plane.length()
	pos.y+=vel.y*dt
	if pos.y>Arena.CEILING-Arena.BODY:
		pos.y=Arena.CEILING-Arena.BODY
		vel.y=0
	var floor_y=arena.floor_at(pos,Arena.RADIUS-0.002)
	# A low guard rail catches ground dashes. A jump can clear it, and
	# the blue updraft in a trench carries a missed crossing back up.
	if pos.y<=.20 and vel.y<=0. and arena.over_gap(pos,Arena.RADIUS-.002):
		pos.y=.20
		vel.y=14.5
		grounded=false
		last_pad=time
		sound("bounce")
		fx("pad",{"p":pos})
	elif pos.y<=floor_y+0.004 and vel.y<=0:
		if not grounded and vel.y< -4:
			Reactions.on_landing(self,-vel.y)
			sound("land",Vector3.ZERO,0.48)
			fx("land",{"force":clampf(-vel.y/13.0,0.0,1.3)})
		pos.y=floor_y
		vel.y=0
		grounded=true
	else:
		grounded=false
	if arrival:Reactions.dash_wave(self)

func use_power():
	power_cd=cooldown()
	match run.hero:
		0:
			power_left=C.DURATIONS[0]
			sound("freeze")
		1:
			var b = projectile("bomb",eye(),dir*22.0+Vector3.UP*2.7,true,174+run.sector*52,0.26)
			if b:
				b.gravity=14.0
				b.blast=5.8
				b.ttl=1.22
			sound("shot6")
		2:
			power_left=C.DURATIONS[2]
			sound("shield")
		3:
			var p=Laws.well_target(self)
			Laws.well(self,p,C.DURATIONS[3],false,12.0)
			power_left=C.DURATIONS[3]
			sound("freeze")
		4:
			power_left=C.DURATIONS[4]
			clear_shots(body(),8.)
			fx("blast",{"p":body(),"r":14.0,"good":true,"kind":"cold"})
			for e in bots.duplicate():
				if e.ready() and e.center().distance_to(body())<14 and arena.clear(eye(),e.center()):
					Reactions.chill(e,3.8,3.0)
					if not e.boss:
						e.locked_ice=3.0
						e.wind=0
						e.burst=0
						e.charge=0
					hit(e,27+run.sector*5,e.center(),false,"ice")
			sound("freeze")
		5:
			power_left=C.DURATIONS[5]
			turret_cd=0.13
			turret_pos=eye()+Vector3.UP*0.22
			var desired=turret_pos+dir.cross(Vector3.UP).normalized()*1.74+Vector3(dir.x,0,dir.z)*1.75
			if arena.free_point(desired,0.89) and arena.clear(eye(),desired,.36):turret_pos=desired
			else:turret_pos.y+=1.38
			sound("switch")
		6:
			power_left=C.DURATIONS[6]
			Reactions.surge(self,body(),12.5,92+run.sector*21)
			for b in orbs:
				if b.friendly or b.ttl<=0 or b.pos.distance_to(body())>14.0:continue
				reflect(b,3.0)
			sound("stomp")
		7:
			power_left=C.DURATIONS[7]
			sound("charge")
	fx("power",{"hero":run.hero})
	sound("power",Vector3.ZERO,0.68)

func hurt(amount:int,origin:Vector3,source:String):
	if downed or invuln>0 or cleared or failed or (power_left>0 and run.hero==2):
		return
	if guard>0:
		guard-=1
		invuln=0.65+0.4*(run.rank("shield")-1)
		clear_shots(body(),4.8)
		fx("guard")
		sound("shield")
		return
	if run.hero==2:
		amount=roundi(amount*0.90)
	invuln=0.54
	hurt_total+=amount
	run.hp=maxi(0,run.hp-amount)
	last_hurt_dir=pos.direction_to(origin)
	fx("hurt",{"p":origin,"amount":amount})
	sound("hurt")
	if run.hp<=0 and not run.revived and run.tech("reserve")>0:
		run.revived=true
		run.hp=mini(run.max_hp,20+15*(run.tech("reserve")-1))
		invuln=2.6
		revive_flash=2.6
		clear_shots(body(),12)
		fx("revive")
		sound("heal")
	elif run.hp<=0:
		downed=wing!=null
		failed=not downed
		power_left=0.
		death_cause=C.FOES[source].name if source in C.FOES else source
		fx("dead")

func direct(dt:float):
	if run.mutator=="lattice" and not bots.is_empty():
		next_lattice-=dt
		if next_lattice<=0:
			next_lattice=4.8
			var axis=Vector3.RIGHT if rng.randf()<0.5 else Vector3.FORWARD
			for i in [-1,0,1]:
				var p=pos+axis.cross(Vector3.UP)*5.8*i
				laser(p,axis,1.35+0.12*abs(i),16+run.sector*2,"Laser grid")
	if run.mutator=="storm" and not bots.is_empty():
		storm_cool-=dt
		if storm_cool<0:
			storm_cool=4.5
			mark(pos+Vector3(vel.x,0,vel.z).limit_length(3.8)*0.43,2.7,1.48,15,"Fallout",true)
	if wave_wait>0:
		wave_wait-=dt
		if wave_wait<=0:
			next_wave()
		return
	wave_age+=dt
	if run.endless:
		Continuum.tick(self,dt)
		return
	if bots.is_empty() and wave>=wave_count:
		clear_room()
	elif wave<wave_count:
		var rush = run.mutator=="rush"
		if bots.is_empty() or (wave_age>(9.0 if rush else 17.0) and bots.size() <= (4 if rush else 2)) or wave_age>32:
			wave_wait=1.15 if bots.is_empty() else 0.82
			fx("incoming",{"wave":wave+1})

func formation_size(number:int) -> int:
	if run.endless:return Continuum.formation_size(run,number)
	var tier = run.enemy_tier()
	var first=run.at==0 and run.sector==0
	var depth=run.stage()-1
	var count=4+int(run.sector*0.85)+tier.extra+int(number>1)+int(depth>2)+int(run.cell().pressure>1.085)
	if run.cell().kind=="breach":count+=1
	if first:count=4+int(number>1)+tier.extra
	if run.mutator=="rush":count-=1
	# Without a working rig, soften the reinforcement spike by one enemy.
	# Keep the opening formation, small waves and co-op bonus intact.
	if number==2 and count>=5 and arena.fixtures.is_empty() and run.cell().get("design",0)>=2:
		count-=1
	return count+int(wing!=null)

func next_wave():
	wave+=1
	wave_age=0.0
	if run.endless:
		Continuum.start_wave(self)
		return
	if run.is_boss():
		boss=spawn(C.ZONES[run.zone()].boss,-arena.start.normalized()*5.5)
		if wing:
			partner().boss=boss
			spawn(C.ZONES[run.zone()].foes[0],spawn_point(9.))
		fx("boss")
		sound("bossintro")
		return
	var count=formation_size(wave)
	Encounters.wave(self,count)
	fx("wave",{"wave":wave})
	sound("alert",Vector3.ZERO,0.42)

func spawn_point(min_dist:float) -> Vector3:
	var best=arena.spawns[0]
	var best_score=-INF
	for p in arena.spawns:
		var score = rng.randf_range(0,5)
		var dist:float=p.distance_to(nearest_pilot(p).pos)
		if dist<min_dist:
			score-=(min_dist-dist)*3.0
		if dist>23:
			score-=2.0
		for other in bots:
			if p.distance_squared_to(other.pos)<11.0:
				score-=10.0
		if score>best_score:
			best=p
			best_score=score
	return best

func spawn(kind:String,p:Vector3,elite:bool=false,small:bool=false):
	if bots.size()>=MAX_BOTS:
		return null
	var e=Bot.new(next_id,kind,p,run,rng,elite,small)
	next_id+=1
	e.spawn_wave=wave
	bots.append(e)
	for player in pilots():
		if kind not in player.run.discoveries:player.run.discoveries.append(kind)
	return e

func clear_room():
	if cleared or failed:
		return
	if run.endless:
		if wave_wait<=0 and bots.is_empty():Continuum.finish_wave(self)
		return
	if downed and partner().downed:return
	for player in pilots():
		player.secure()
	bots.clear()
	orbs.clear()
	hazards.clear()
	fields.clear()
	active_rigs.clear()

func secure():
	cleared=true
	power_left=0
	if downed:
		downed=false
		run.hp=ceili(run.max_hp*.25)
		fx("heal",{"amount":run.hp})
	var result=run.secure_chamber(hurt_total==0,drops)
	sound("clear")
	fx("clear",result)

func nearby_door() -> int:
	if not cleared or run.endless:return -1
	for i in arena.gates.size():
		if pos.distance_squared_to(arena.gates[i])<10.9:return i
	if run.is_boss() and arena.gate_to_sector.distance_squared_to(pos)<10.9:return arena.gates.size()
	return -1

func at_service() -> bool:
	return run.is_safe() and pos.distance_squared_to(arena.service)<27.05

func stash():
	run.cell().loot=drops.duplicate(true)

func target(p:Vector3,skip:Array,max_range:float,allow_obstructed:bool=false):
	var best=null
	var limit=max_range*max_range
	for e in bots:
		if not e.ready() or e.uid in skip:
			continue
		var d=p.distance_squared_to(e.center())
		if d<limit and (allow_obstructed or arena.clear(p,e.center())):
			best=e
			limit=d
	return best

func hit(e,amount:float,spot:Vector3,critical:bool=false,elem:String="",silent:bool=false):
	if not e.ready() or amount<=0:
		return
	if e.boss and (e.phase_lock>0 or linked_count>0):
		amount*=0.12 if e.phase_lock>0 else 0.28
		if e.flash<=0.01:
			fx("block",{"p":spot})
	var bypass=run.rank("ghost")>0
	if e.shielded and not bypass and e.facing.dot(e.pos.direction_to(pos))>0.42 and not critical and elem not in ["blast","burn","arc","discharge"]:
		amount*=0.27
		if e.flash<=0.01:
			fx("block",{"p":spot})
	amount=Reactions.change(self,e,amount,elem)
	if elem=="discharge":elem="arc"
	if e.boss and e.phase<3:
		# Never skip the whole second act with one giant volley.
		var floor_hp=e.max_hp*(0.659 if e.phase==1 else 0.309)
		amount=minf(amount,maxf(0,e.hp-floor_hp))
	var actual=minf(amount,e.hp)
	e.hp-=amount
	var excess=maxf(0,-e.hp)
	var dead_now=e.hp<=0
	e.flash=0.075 if elem!="burn" else 0.03
	e.hit_timer=1.45
	run.damage+=roundi(actual)
	var key="direct" if elem=="" else elem
	run.damage_by_type[key]=run.damage_by_type.get(key,0.)+actual
	if not silent and actual>0:
		fx("hit",{"p":spot,"dmg":roundi(amount),"critical":critical,"kind":elem,"id":e.uid})
	# A reaction may kill e inside this call. Only the exact damage
	# instance that crossed zero can award its death.
	Reactions.impact(self,e,amount,critical,elem)
	if not dead_now:return
	run.kills+=1
	if run.hero==3 and run.kills%10==0:
		var gain=run.heal(1)
		if gain>0:fx("heal",{"amount":gain})
	combo=mini(99,combo+1)
	run.peak_combo=maxi(run.peak_combo,combo)
	streak=mini(5,streak+1)
	combo_left=6.0
	run.add_score(roundi((100+int(e.elite)*75+int(e.boss)*1600)*(1.0+minf(combo-1,12)*0.1)))
	var payout=0 if e.small or e.boss else run.salvage(int(not e.elite),int(e.elite))
	if run.hero==2:
		power_cd=maxf(0,power_cd-0.5)
	last_kill_pos=e.center()
	spawn_drop(e)
	var push=spot.direction_to(e.center())
	if push.is_zero_approx():push=eye().direction_to(e.center())
	fx("pop",{"p":e.center(),"color":C.FOES[e.kind].color,"size":e.radius,"amount":payout,"kind":e.kind,
		"id":e.uid,"impulse":push,"ice":e.locked_ice>0. or elem in ["ice","shatter"]})
	sound("pop",e.center(),0.89,true)
	if e.boss:
		boss_defeated=true
		if wing:partner().boss_defeated=true
		clear_shots(e.center(),70)
		hazards.clear()
	if run.mutator=="split" and splits_left>0 and not e.small and not e.boss and e.kind!="hop":
		splits_left-=1
		if wing:partner().splits_left=splits_left
		for sign_x in [-1,1]:
			var p=Vector3(e.pos.x+sign_x*0.9,0,e.pos.z)
			if not arena.free_point(p,0.55):
				p=spawn_point(5)
			spawn("hop",p,false,true)
	Reactions.on_death(self,e,critical,excess)

func reflect(b,factor:float):
	b.friendly=true
	b.pilot=pilot
	b.homing=true
	b.kind="return"
	b.vel=-b.vel*1.9
	b.damage*=factor
	b.payload="return"
	b.ttl=2.8
	b.gravity=0
	sound("shield",Vector3.ZERO,0.44)
	fx("deflect",{"p":b.pos})

func place_anchor(volley:int,p:Vector3):
	if cleared or volley<=0 or volley==well_volley or run.rank("anchor")==0:return
	well_volley=volley
	var q=p
	q.y=clampf(q.y,1.3,4.0)
	Laws.well(self,q,2.4,false,8.2)
	Reactions.note(self,"tidal_lock")

func projectile(kind:String,p:Vector3,v:Vector3,friendly:bool,dmg:float,r:float):
	if orbs.size()>=MAX_SHOTS or (not friendly and orbs.size()>=MAX_SHOTS-28):
		return null
	var b = Orb.new(next_id,kind,p,v,friendly,dmg,r)
	next_id+=1
	if friendly:b.pilot=pilot
	orbs.append(b)
	return b

func shoot_enemy(e,origin:Vector3,direction:Vector3,speed:float,kind:String="ball",r:float=0.235):
	var s:float=speed*run.enemy_tier().speed*(1.0+run.sector*0.06)*HOSTILE_SPEED
	var b=projectile(kind,origin,direction.normalized()*s,false,e.damage,r)
	if b:
		b.source=e.kind
		if kind=="gum":
			b.ricochet=1
	if time-last_enemy_sound>0.085:
		last_enemy_sound=time
		sound("shot8",origin,0.55,true)
	fx("enemy_shot",{"p":origin,"id":e.uid})
	return b

func clear_shots(p:Vector3,r:float):
	for orb in orbs:
		if not orb.friendly and orb.pos.distance_squared_to(p)<=r*r:
			orb.ttl=0
			orb.blast=0.0

func blast(p:Vector3,r:float,dmg:float,friendly:bool,kind:String,source:String=""):
	var mass=run.rank("mass") if friendly else 0
	r*=1.0+0.20*mass
	fx("blast",{"p":p,"r":r,"good":friendly,"kind":kind})
	sound("explode",p,0.91 if r>=3.0 else 0.58,true)
	if friendly:
		if kind in ["bomb","cluster"]:clear_shots(p,r)
		for e in bots.duplicate():
			if not e.ready():
				continue
			var d=maxf(0,e.center().distance_to(p)-e.radius)
			if d<r and arena.clear(p,e.center()):
				hit(e, dmg*(1.0-0.42*d/r),e.center(),false,"blast")
				if mass>0 and e.ready() and not e.boss:
					var v=p-e.center()
					v.y=0
					e.pos=arena.move(e.pos,v.limit_length(1.7*mass),e.radius)
	else:
		for player in pilots():
			if p.distance_to(player.body())<=r+0.2 and arena.clear(p,player.body()):
				player.hurt(roundi(dmg),p,source)

func mark(p:Vector3,r:float,delay:float,dmg:int,source:String,radial:bool=false):
	p.x=clampf(p.x,1-arena.edge,arena.edge-1)
	p.z=clampf(p.z,1-arena.edge,arena.edge-1)
	p.y=arena.floor_at(p)+0.04
	hazards.append({"id":next_id,"kind":"mark","p":p,"r":r,"time":delay,"duration":delay,"damage":dmg,"source":source,"radial":radial})
	next_id+=1

func shockwave(p:Vector3,speed:float,dmg:int,source:String):
	p.y=0.08
	hazards.append({"id":next_id,"kind":"ring","p":p,"r":0.5,"speed":speed,"damage":dmg,"source":source,"hit":false})
	next_id+=1
	sound("stomp",p,1.0,true)

func laser(point:Vector3,axis:Vector3,delay:float,dmg:int,source:String):
	var p=point-axis*point.dot(axis)
	p.y=0.78
	hazards.append({"id":next_id,"kind":"laser","p":p,"axis":axis,"a":p-axis*arena.edge*1.41,"b":p+axis*arena.edge*1.41,"r":0.44,"time":delay,"duration":delay,"damage":dmg,"source":source})
	next_id+=1
	sound("charge",point,0.55,true)

func tick_hazards(dt:float):
	for i in range(hazards.size()-1,-1,-1):
		var h = hazards[i]
		if h.kind in ["crush","horizon"]:
			if Guardians.tick(self,h,dt):hazards.remove_at(i)
		elif h.kind in ["frost","dipole","return"]:
			if Signs.hazard(self,h,dt):hazards.remove_at(i)
		elif h.kind=="tide":
			h.time-=dt
			for player in pilots():
				var toward=Vector3(h.p.x-player.pos.x,0,h.p.z-player.pos.z)
				if toward.length()<h.r and player.dash_left<=0:
					player.pos=arena.move_pilot(player.pos,toward.limit_length(1)*dt*(3.25 if player.grounded else 1.65))
			if h.time<=0:
				blast(h.p+Vector3.UP*0.8,3.38,h.damage,false,"mine",h.source)
				hazards.remove_at(i)
		elif h.kind=="laser":
			h.time-=dt
			for player in pilots():
				var foot=Vector3(player.pos.x,h.a.y,player.pos.z)
				var to_rail=Geometry3D.get_closest_point_to_segment(foot,h.a,h.b)-foot
				if h.has("pull") and h.time>0. and h.time<1.1 and player.dash_left<=0. and player.grounded:
					player.pos=arena.move_pilot(player.pos,to_rail.limit_length(h.pull*dt))
				if h.time<=0 and to_rail.length()<.7 and player.pos.y<1.01:
					player.hurt(h.damage,h.p,h.source)
			if h.time<=0:
				fx("beam",{"a":h.a,"b":h.b})
				sound("shot5",h.p,0.7,true)
				hazards.remove_at(i)
		elif h.kind=="ring":
			h.r+=dt*h.speed
			for player in pilots():
				var d=Vector2(player.pos.x-h.p.x,player.pos.z-h.p.z).length()
				if absf(d-h.r)<0.48 and player.pos.y<0.7:player.wave_hit(h)
			if h.r>arena.edge*2.83:
				hazards.remove_at(i)

		else:
			h.time-=dt
			if h.time<=0:
				blast(h.p+Vector3.UP*0.48,h.r,h.damage,false,"mine",h.source)
				if h.radial:
					for k in 10:
						var b=projectile("ball",h.p+Vector3.UP*0.98,Vector3.FORWARD.rotated(Vector3.UP,k*TAU/10.0)*9.0*HOSTILE_SPEED,false,h.damage,0.22)
						if b:
							b.source=h.source
				hazards.remove_at(i)

func crossed(h:Dictionary) -> bool:
	return h.get("hit" if pilot==0 else "hit_guest",false)

func wave_hit(h:Dictionary):
	if crossed(h):return
	h["hit" if pilot==0 else "hit_guest"]=true
	hurt(h.damage,h.p,h.source)

func tick_orbs(dt:float,real_dt:float):
	if orbs.is_empty():return
	var zone=run.zone()
	for i in range(orbs.size()-1,-1,-1):
		var b:Orb=orbs[i]
		var owner=partner() if b.pilot==1 else self
		owner.tick_orb(b,i,dt,real_dt,zone)

# -1 absorbs the orb, 0 leaves it in flight (possibly reflected), 1 hits.
func intercept_orb(b:Orb) -> int:
	# Any point of the swept shot must be inside both horizontal slabs to
	# touch the pilot or a defensive field. Test both ends, including fast
	# projectiles that cross the whole field in a single step.
	var reach=b.radius+.33+.0001
	if power_left>0. and (run.hero==4 or run.hero==6):reach=maxf(3.0001,reach)
	if minf(b.previous.x,b.pos.x)>pos.x+reach or maxf(b.previous.x,b.pos.x)<pos.x-reach:
		return 0
	if minf(b.previous.z,b.pos.z)>pos.z+reach or maxf(b.previous.z,b.pos.z)<pos.z-reach:
		return 0
	var closest=Geometry3D.get_closest_points_between_segments(pos+Vector3.UP*.35,eye()+Vector3.UP*.04,b.previous,b.pos)
	var distance=closest[0].distance_to(closest[1])
	if distance<3. and Reactions.intercept(self,b,distance):
		return -1
	elif run.hero==6 and power_left>0 and distance<2.8 and arena.clear(body(),b.pos):
		reflect(b,3.)
	elif distance<b.radius+.33:
		if run.hero==2 and power_left>0:reflect(b,3.)
		else:
			hurt(roundi(b.damage),b.previous,b.source)
			return 1
	return 0

func tick_orb(b:Orb,i:int,dt:float,real_dt:float,zone:int):
	var step_dt = real_dt if b.friendly else dt
	if b.ttl<=0:
		orbs.remove_at(i)
		return
	b.age+=step_dt
	b.ttl-=step_dt
	b.previous=b.pos
	if not b.friendly and (b.kind=="split" or b.kind=="satellite" or b.kind=="crescent"):
		if Signs.orb(self,b,step_dt):
			orbs.remove_at(i)
			return
	if b.homing:
		if not b.locked or not b.locked.ready():
			b.locked=target(b.pos,[],36.0)
		if b.locked:
			var seek=b.pos.direction_to(b.locked.center())
			b.vel=b.vel.normalized().lerp(seek,minf(1,step_dt*10)).normalized()*b.vel.length()
	if b.kind=="disc":
		if not b.returning and b.age>0.63:
			b.returning=true
			b.hit_ids.clear()
		if b.returning:
			b.vel=b.pos.direction_to(eye())*32
			if b.pos.distance_squared_to(eye())<0.7:
				orbs.remove_at(i)
				return
	if zone==5 and not b.friendly:Laws.bend(self,b,step_dt)
	b.vel.y-=b.gravity*step_dt
	var distance=b.vel.length()*step_dt
	var heading=b.vel.normalized()
	var wall=arena.trace(b.pos,heading,distance,b.radius*0.68)
	b.pos+=heading*wall
	var blocked=wall<distance-0.00001
	var impact=false
	if not b.friendly and not active_rigs.is_empty() and Laws.Experiments.blocked(self,b):
		orbs.remove_at(i)
		return
	if not cleared and not b.rig_used and arena.new_rigs and (b.volley>0 or (not b.friendly and zone==5 and not active_rigs.is_empty())):
		var rig=Laws.intersect(self,b.previous,b.pos)
		if rig:
			if b.friendly:
				Laws.trigger(self,rig,heading)
				b.rig_used=true
			if zone==5 and active_rigs.has(rig.index):
				Laws.Experiments.transit(self,b,rig)
				return
	if b.friendly:
		if b.countershot:Reactions.counterfire(self,b,i,dt)
		if not cleared and b.volley>0 and not arena.new_rigs:
			var device=Laws.intersect(self,b.previous,b.pos)
			if device:Laws.trigger(self,device)
		for e:Bot in bots:
			# The broad sphere rejects most targets without reading the
			# damage ledger. Keep the original swept hit test for survivors.
			var center=e.center()
			var radius=e.height+b.radius+1.
			if center.distance_squared_to(b.pos)>radius*radius:continue
			if not e.ready() or b.hit_ids.has(e.uid):continue
			var nearest=Geometry3D.get_closest_point_to_segment(center,b.previous,b.pos)
			var reach=Vector3(center.x,clampf(nearest.y,e.pos.y+e.radius*0.67,e.pos.y+e.height-e.radius*0.67),center.z)
			if nearest.distance_squared_to(reach)>pow(e.radius+b.radius,2):
				continue
			if b.volley>0 and not volley_hits.has(b.volley):
				volley_hits[b.volley]=true
				if volley_hits.size()>64:volley_hits.erase(volley_hits.keys().front())
				Reactions.connected(self,b.source)
			if b.anchor:place_anchor(b.volley,b.pos)
			if b.blast<=0:
				var crit=b.volley>0 and rng.randf()<run.rank("clover")*0.14
				hit(e,b.damage*Weapons.impact_multiplier(self,e)*(2.0 if crit else 1.0),nearest,crit,b.payload)
				b.hit_ids[e.uid]=true
				if b.volley>0 and not b.copy:
					Weapons.chain(self,e,b.damage,b.source)
				if b.power>0 and b.kind!="disc":
					b.power-=1
					b.locked=null
					b.homing=false
					continue
			elif b.volley>0:
				var critical=rng.randf()<run.rank("clover")*.14
				if critical:b.damage*=2.0
				b.damage*=Weapons.impact_multiplier(self,e)
				# Only a direct hit from Nova carries a burning plasma core.
				# Contact comes before the blast, so a frozen target can
				# suffer thermal shock and shatter on the same impact.
				if b.source=="rocket":hit(e,b.damage*.325,nearest,critical,"fire")
				Weapons.chain(self,e,b.damage,b.source)
			if b.kind!="disc":
				impact=true
				break
	else:
		var result=0 if downed else intercept_orb(b)
		if wing and result==0 and not b.friendly and not partner().downed:
			result=partner().intercept_orb(b)
		if result<0:
			orbs.remove_at(i)
			return
		impact=result==1
	if b.anchor and (blocked or b.ttl<=0):place_anchor(b.volley,b.pos)
	if blocked and b.kind=="disc" and not b.returning:
		b.returning=true
		b.pos-=heading*0.06
		b.hit_ids.clear()
		return
	if blocked and b.kind=="gum" and b.ricochet>0 and not impact:
		var near_x=absf(b.pos.x)>arena.edge-b.radius-0.18
		var near_z=absf(b.pos.z)>arena.edge-b.radius-0.18
		if near_x or near_z:
			b.ricochet-=1
			b.pos=b.previous
			if near_x:b.vel.x*=-1
			if near_z:b.vel.z*=-1
			b.vel*=0.91
			fx("splatter",{"p":b.pos,"good":false})
			return
	if blocked or impact or b.ttl<=0:
		if b.blast>0 and not (impact and not b.friendly):
			pop_orb(b)
		elif blocked and b.pos.distance_squared_to(pos)<120:
			fx("splatter",{"p":b.pos,"good":b.friendly})
		orbs.remove_at(i)

func pop_orb(b):
	blast(b.pos,b.blast,b.damage,b.friendly,b.kind,b.source)
	if b.kind=="bomb":
		for j in 6:
			var v=Vector3.FORWARD.rotated(Vector3.UP,j*TAU/6.0)*7.5+Vector3.UP*4.7
			var tiny=projectile("cluster",b.pos+Vector3.UP*0.06,v,true,58+run.sector*14,0.15)
			if tiny:
				tiny.blast=3.1
				tiny.gravity=18
				tiny.ttl=0.56+rng.randf()*0.22

func spawn_drop(e):
	if e.boss or e.small:
		return
	var random=RandomNumberGenerator.new()
	random.seed=drop_seed+e.uid*313
	var spare=run.weapons.size()>1
	var chance=(.045 if spare else .085) if e.elite else (.0045 if spare else .016)
	var want_gun=random.randf()<chance
	var gun_drop=not (wing and run.reward=="gun") and not offered_weapon and not run.is_boss() and want_gun and run.kills-kills_start>=3
	var first_aid=not med_given and (random.randf()<(0.14 if e.elite else 0.054)) and run.hp<run.max_hp*0.73
	if not gun_drop and not first_aid:
		return
	var p=Vector3(e.pos.x,0,e.pos.z)
	if not arena.free_point(p,0.61):
		var cell=arena.nearest_cell(p)
		p=Vector3(cell.x,0,cell.y)
	var type="gun" if gun_drop else "heal"
	var item=""
	if gun_drop:
		offered_weapon=true
		if wing:partner().offered_weapon=true
		var guns=run.reward_options("gun",3,91)
		item=guns[random.randi_range(0,guns.size()-1)]
	else:
		med_given=true
	var d={"uid":next_id,"p":p,"kind":type,"id":item,"since":time}
	next_id+=1
	drops.append(d)
	fx("drop",d.duplicate())

func actionable(drop:Dictionary) -> bool:
	if drop.kind!="gun":return run.hp<run.max_hp
	return run.can_carry(drop.id)

func nearby_drop():
	# Prefer available pickups over full-health supplies or duplicate gear.
	# Two nearby items can be selected independently by turning toward one.
	var nearest=null
	var limit=INF
	for drop in drops:
		var dist=pos.distance_squared_to(drop.p)
		if dist>=2.68*2.68:continue
		var display=drop.p+Vector3.UP*.648
		if not arena.clear(eye(),display):continue
		var toward=dir.dot(eye().direction_to(display))
		var useful=actionable(drop)
		if not useful and cleared and (nearby_door()>=0 or at_service()):continue
		var score=dist*.477+(1.-toward)*2.276+(.0 if useful else 20.)+(5. if time-drop.since<.24 else .0)
		if score<limit:
			nearest=drop
			limit=score
	return nearest

func take_drop() -> bool:
	var d=nearby_drop()
	if not d or time-d.since<0.24 or not actionable(d):
		return false
	if d.kind=="gun":
		var old=run.gun()
		var old_ammo=run.ammo()
		var full=run.weapons.size()>=2
		var old_mods=run.weapons[run.slot].get("mods",{}).duplicate()
		if not run.add_gun(d.id):return false
		run.weapons[run.slot].mods=d.get("mods",{}).duplicate()
		if d.has("ammo"):
			run.weapons[run.slot].ammo=mini(run.capacity(),d.ammo)
		if full:
			d.id=old
			d.ammo=old_ammo
			d.mods=old_mods
			d.since=time
			d.uid=next_id
			next_id+=1
		else:
			drops.erase(d)
		reload_left=0
		spin=0
		burst=0
		swap_left=0.216
		fire_cd=swap_left
		trigger_buffer=0.
		reload_buffer=0.
		sound("switch")
		fx("equipped",{"id":run.gun()})
	else:
		if run.hp==run.max_hp:return false
		drops.erase(d)
		var gained=run.heal(16)
		fx("heal",{"amount":gained})
		sound("heal")
	return true
