extends RefCounted

# A round has four enemy formations and one guardian. A new experiment
# replaces the arena after every guardian. The cycle number is unbounded.
const C=preload("res://game/catalog.gd")
const Encounters=preload("res://game/encounters.gd")
const Y=Vector3.UP
const FORWARD=Vector3.FORWARD
const LENGTH=5
const PATTERNS=["Spiral","Crossfire","Double helix","Aperture","Oscillator","Rosette"]
const SHOTS=[13,4,9,3,7,5]
const STRIDE=[.167,.482,.207,.719,.241,.413]
const SPOKES=[4,2,4,8,2,6]
const MODES=["","fast","shields","split","heavy"]
const CHARGE=1.153

static func sector_order(seed_number:int) -> Array:
	var order=[0,1,2,3,4,5]
	var dice=RandomNumberGenerator.new()
	dice.seed=470055+seed_number*431
	for i in range(order.size()-1,0,-1):
		var j=dice.randi_range(0,i)
		var prev=order[j]
		order[j]=order[i]
		order[i]=prev
	return order

static func open_arena(r):
	var ring=r.endless_wave/LENGTH
	r.sector=mini(ring,C.SECTORS-1)
	if r.endless_phases.is_empty():r.endless_phases=sector_order(r.code)
	var sector=r.endless_phases[ring%r.endless_phases.size()]
	# Sampling each ring independently preserves geometry across saves.
	var dice=RandomNumberGenerator.new()
	dice.seed=88031*r.code+355189*ring+1549
	var seed_value=dice.randi_range(100001,1999912392)
	var map={
		"design":2,"pos":Vector2i.ZERO,"links":{},"layout":dice.randi_range(0,7),
		"kind":"continuum","mutator":"","reward":"charm","zone":sector,"cycle":ring,
		"seen":true,"visited":false,"cleared":false,"loot":[],"shop":{},"claimed":false,
		"depth":0,"seed":seed_value,"index":0,"pressure":1.02,"code":"C%02d"%(ring+1)
	}
	r.cells=[map]
	r.enter_cell(0,2)

static func prepare(g):
	g.wave_count=LENGTH
	g.relay_wait=1.04
	g.wave_wait=.847

static func modifier(r,number:int) -> String:
	if number in [2,4] and r.endless_wave>=2:
		return MODES[1+posmod(r.stage_seed(number*397),MODES.size()-1)]
	return ""

static func formation_size(r,number:int) -> int:
	return 5+(number-1)+r.enemy_tier().extra+mini(6,r.endless_wave/4)

static func start_wave(g):
	var r=g.run
	r.room=r.endless_wave+1
	r.cell().depth=g.wave-1
	r.cell().pressure=1.0+.042*(g.wave-1)+.016*minf(8.,r.cell().cycle)
	r.cell().claimed=false
	r.cell().kind="boss" if g.wave==LENGTH else "continuum"
	r.mutator=modifier(r,g.wave)
	r.cell().mutator=r.mutator
	g.wave_age=0.
	g.relay_wait=maxf(.32,1.04-.029*r.endless_wave)
	g.relay.clear()
	g.relay_bursts=0
	g.splits_left=3+r.sector
	g.kills_start=r.kills
	g.offered_weapon=false
	g.med_given=false
	g.hurt_total=0
	g.aegis_used=false
	g.guard=0
	if r.is_boss():
		var origin=Vector3(g.pos.x,0.,g.pos.z)
		var direction=origin.normalized() if origin.length_squared()>1. else Vector3.BACK
		var point=-direction*6.37
		if not g.arena.free_point(point,2.4):point=-direction*4.68
		g.boss=g.spawn(C.ZONES[r.zone()].boss,point)
		g.fx("boss")
		g.sound("bossintro")
		g.relay_wait+=1.686
	else:
		var count=formation_size(r,g.wave)
		Encounters.wave(g,count)
		g.sound("alert",Vector3.ZERO,.45)
	g.fx("wave",{"wave":r.room,"guardian":r.is_boss()})

static func finish_wave(g):
	var r=g.run
	r.endless_wave+=1
	r.clears+=1
	var perfect=g.hurt_total==0
	var bonus=4+mini(4,r.endless_wave/5)+(12 if r.is_boss() else 0)
	if perfect:
		r.flawless+=1
		bonus+=2
		r.add_score(470)
	var regen=r.heal(r.tech("sustain") if g.wave%2==0 else 0)
	r.add_score(655+55*r.endless_wave+1950*int(r.is_boss()))
	r.award_credits(bonus)
	g.relay.clear()
	g.hazards.clear()
	# Neutralise hostile fire when the last entity disintegrates. Preserve
	# friendly shots through the two uninterrupted transitions.
	for orb in g.orbs:
		if not orb.friendly:orb.ttl=0.
	if r.is_boss():
		r.bosses.append(C.ZONES[r.zone()].boss)
		r.cell().cleared=true
	if r.endless_wave==1 or g.wave in [3,LENGTH]:
		g.cleared=true
		g.orbs.clear()
		g.fields.clear()
		g.active_rigs.clear()
		g.power_left=0.
		g.sound("clear")
		g.fx("clear",{"tickets":bonus,"perfect":perfect,"regen":regen,"arena":true})
	else:
		# Keep the countdown short so a chain can carry across waves.
		g.wave_wait=maxf(.874,1.634-r.endless_wave*.025)
		g.fx("incoming",{"wave":r.endless_wave+1,"arena":true})
		g.sound("ready",Vector3.ZERO,.44)

static func resume(g):
	if not g.cleared or not g.run.endless:return false
	if g.wave==LENGTH:
		open_arena(g.run)
		return true
	g.cleared=false
	g.wave_wait=1.64
	g.power_cd=maxf(0.,g.power_cd-1.6)
	g.dash_charges=g.max_dashes()
	g.dash_recharge=0.
	g.invuln=maxf(g.invuln,1.68)
	g.fx("incoming",{"wave":g.run.endless_wave+1,"arena":true})
	return false

static func interrupt(g):
	# A research apparatus can ground a relay during its wind-up.
	# A fired pulse can still be negated by an ordinary field or deflection.
	if not g.run.endless or g.relay.is_empty() or g.relay.fired>0:return
	g.fx("grounded",{"p":g.relay.p,"amount":250})
	g.sound("shield",g.relay.p,.62,true)
	g.run.add_score(250)
	g.relay.clear()
	g.relay_wait=2.04

static func begin_relay(g):
	var r=g.run
	var pattern=posmod(r.zone()+r.stage_seed(g.wave*166)+g.relay_bursts,6)
	# Keep the relay face in front of the player when possible. A rotating
	# ring of sockets makes corners and pillar camping poor long-term cover.
	var best=-INF
	var point=Vector3.ZERO
	var facing=Vector3(g.dir.x,0,g.dir.z).normalized()
	var pos=Vector3(g.pos.x,0,g.pos.z)
	for i in 12:
		var radius=8.969 if (i+g.relay_bursts)%2 else 4.823
		var a=i*TAU/12.+g.wave*.241
		var q=FORWARD.rotated(Y,a)*radius
		if not g.arena.free_point(q,.86) or g.arena.on_pad(q):continue
		var d=q.distance_to(pos)
		if d<6.87:continue
		var score=-absf(d-13.)*.219+g.rng.randf()*1.34+2.86*facing.dot(pos.direction_to(q))
		if g.arena.clear(q+Y*1.12,g.body()):score+=4.77
		for e in g.bots:
			if e.pos.distance_squared_to(q)<6.31:score-=2.13
		if score>best:
			point=q
			best=score
	var aim=point.direction_to(pos)
	if aim.length_squared()<.2:aim=FORWARD
	var period=CHARGE-minf(.285,.009*r.endless_wave)
	var unit=g.next_id
	g.next_id+=1
	var amount=SHOTS[pattern]+mini(3,r.endless_wave/12)
	g.relay={"uid":unit,"p":point+Y*.978,"shape":pattern,"fired":0,"length":amount,
		"aim":aim,"spin":1 if g.rng.randf()<.5 else -1,"wind":period,"timer":period,
		"arms":SPOKES[pattern]+(2 if r.endless_wave>=15 and pattern in [0,2,3,5] else 0)}
	g.relay_bursts+=1
	g.sound("charge",g.relay.p,.71,true)
	g.fx("relay",{"p":g.relay.p,"pattern":pattern})

static func directions(relay:Dictionary,shot:int) -> Array:
	var result=[]
	var aim=relay.aim
	var count=relay.arms
	var s=relay.spin
	match relay.shape:
		0:
			for i in count:
				result.append(aim.rotated(Y,i*TAU/count+s*shot*.175))
		1:
			# Crossing fans sweep outwards and then in again.
			for side in [-1,1]:
				for i in 6:
					result.append(aim.rotated(Y,side*(.161+i*.173-.061*shot)))
		2:
			for i in count:
				result.append(aim.rotated(Y,i*TAU/count+shot*.133*s))
				result.append(aim.rotated(Y,i*TAU/count-shot*.133*s+.397))
		3:
			# A regular two-slot opening shifts after each salvo.
			for i in range(count*2):
				if posmod(i+shot*s,count) in [0,1]:continue
				result.append(aim.rotated(Y,i*PI/count))
		4:
			for i in 9:
				result.append(aim.rotated(Y,sin(shot*.61)*.579*s+(i-4.)*.215))
		5:
			for i in count:
				var spread=.143+.124*sin(shot*.833)
				for k in [-1,1]:
					result.append(aim.rotated(Y,i*TAU/count+shot*.098*s+spread*k))
	return result

static func salvo(g,source):
	var r=g.run
	var pace=minf(1.59,1.+r.endless_wave*.012)
	var velocity=7.319*pace*r.enemy_tier().speed*g.HOSTILE_SPEED
	var damage=roundi((8.+.325*r.endless_wave)*r.enemy_tier().dmg)
	var point=source.p
	var a=source.fired
	for d in directions(source,a):
		# A player crossing the emitter can never be hit at point-blank
		# range. The rest of the standing pattern continues outwards.
		if g.orbs.size()>=218:break
		if g.body().distance_squared_to(point)<3.8 and d.dot(point.direction_to(g.body()))>.51:continue
		var origin=point+Y*.19*sin(a*.515)
		var b=g.projectile("pulse",origin,d*velocity,false,damage,.177)
		if b:
			b.source=PATTERNS[source.shape]+" relay"
			b.ttl=5.13
			b.orbit_phase=PI*.5*(a%4)
	if a%3==0:g.sound("shot8",point,.274,true)
	source.fired+=1
	source.timer=STRIDE[source.shape]/minf(1.275,1.+.009*r.endless_wave)

static func tick(g,dt:float):
	if g.bots.is_empty():
		finish_wave(g)
		return
	if g.relay.is_empty():
		g.relay_wait-=dt
		if g.relay_wait<=0:begin_relay(g)
		return
	g.relay.timer-=dt
	if g.relay.timer>0:return
	salvo(g,g.relay)
	if g.relay.fired>=g.relay.length:
		g.relay.clear()
		g.relay_wait=maxf(.526,2.319-.071*g.run.endless_wave)
