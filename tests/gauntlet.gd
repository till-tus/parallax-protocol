extends RefCounted

# A controlled static firing range for comparing equipment. Drive the real
# simulation, including movement, projectiles, magazines, fields and reactions.
# Two independent magazine starts. No charge-up or kills before the clock.
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const FOES=["vessel","hop","fan","dart","eclipse","buzz","snipe","well"]
const POSITIONS=[Vector2(0,5.75),Vector2(-2,5.0),Vector2(2.6,6),Vector2(1.63,8.0),Vector2(-1.6,9.85),Vector2(-3.2,8.51),Vector2(2.75,10.6),Vector2(.2,12.6)]
const LIMIT=3.2
const TICK=1.0/50.0
const FRAMES=160
const LAST=4
static func range_run(source,sector=LAST):
	var r=Run.new()
	r.start(161774,source.hero,0,false,0,source.research)
	r.sector=sector
	r.itinerary[sector]=5
	r.cell().pressure=1.
	r.cell().depth=0
	r.mutator=""
	r.cell().mutator=""
	r.charms=source.charms.duplicate()
	r.weapons=source.weapons.duplicate(true)
	r.slot=source.slot
	for w in r.weapons:w.ammo=r.capacity(w.id)
	r.keepsake=source.keepsake
	r.keepsake_rank=source.keepsake_rank
	r.secondary=source.secondary
	r.secondary_rank=source.secondary_rank
	return r

static func measure(source,boss:bool,sector=LAST) -> Dictionary:
	var r=range_run(source,sector)
	var g=Sim.new(r)
	g.emit_fx=false
	g.arena.blocks.clear()
	g.arena.pads.clear()
	g.arena.fixtures.clear()
	g.arena.systems.clear()
	g.device_timers.clear()
	g.pos=Vector3(0,0,8.)
	g.invuln=300.
	g.begin()
	g.wave_wait=150.
	g.rng.seed=2919494
	var need=0.
	if boss:
		var b=g.spawn("umbra",g.pos+Vector3.FORWARD*10.4)
		g.boss=b
		b.spawn=0.
		b.aux_cd=40.
		b.cd=40.
		b.speed=0.
		need=b.hp*.34
	else:
		for i in FOES.size():
			var p=POSITIONS[i]
			var e=g.spawn(FOES[i],g.pos+Vector3(p.x,0,-p.y))
			e.spawn=.0
			e.stagger=50.
			need+=e.hp
	var remaining=need
	var t=0.
	var target=null
	var aim=g.dir
	var neutral=0
	for frame in FRAMES:
		var buttons=Sim.FIRE
		if not target or target.dead():
			neutral=0 if frame==0 else 3
			target=g.target(g.eye(),[],64)
		if target==null:break
		if neutral>0:buttons=0;neutral-=1
		var point=target.weak().lerp(target.center(),.198)
		aim=g.eye().direction_to(point)
		if frame in [7,75,143]:buttons|=Sim.JUMP
		if g.reload_left>0 and g.reload_progress()>.579:buttons|=Sim.RELOAD
		var movement=Vector2((.72 if frame%46<23 else -.72),0)
		g.step(TICK,movement,aim,buttons)
		t+=TICK
		if boss:remaining=need-(g.boss.max_hp-g.boss.hp)
		else:
			remaining=.0
			for b in g.bots:remaining+=maxf(.0,b.hp)
		if remaining<.0005:break
	var dealt=minf(need,need-remaining)
	return {"met":remaining<.0005,"hp":need,"time":t,"dealt":dealt,"dps":dealt/t,"ratio":dealt/need,"kills":r.kills,"rounds":r.shots,"triggers":r.breakthroughs.duplicate()}

static func examine(r,sector=LAST) -> Dictionary:
	var crowd=measure(r,false,sector)
	var boss=measure(r,true,sector)
	return {"both":crowd.met and boss.met,"crowd":crowd,"boss":boss}
