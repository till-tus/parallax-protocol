extends SceneTree

const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const A=preload("res://game/assault.gd")
const E=preload("res://game/encounters.gd")
const M=preload("res://game/manifestations.gd")

var checked=0
var failed=0

func expect(ok:bool,what:String):
	checked+=1
	if not ok:
		failed+=1
		if failed<14:push_error(what)

func scenario(z:int,code:int=387176):
	var run=Run.new()
	run.start(code,0,0,false)
	run.itinerary[0]=z
	run.enter_sector(0)
	var g=Sim.new(run)
	g.started=true
	g.pos=Vector3(0,0,9.5)
	g.arena.blocks.clear()
	g.wave=1
	return g

func launch(g,z:int):
	var e=g.spawn(E.UNIQUE[z],Vector3(0,0,-0.75))
	e.spawn=0
	A.windup(g,e,true)
	expect(e.attack==M.NAMES[z],"attack %s" % e.kind)
	e.wind=0
	A.attack(g,e)
	return e

func _init():
	call_deferred("test")

func test():
	var g=scenario(0)
	launch(g,0)
	expect(g.orbs.size()==1,"split launch")
	for i in 60:g.tick_orbs(1./110,1./110)
	expect(g.orbs.size()==3 and g.orbs[0].kind=="shard","timed split")
	expect(g.orbs.front().vel.x*g.orbs.back().vel.x<0,"divergence")
	for jump in [false,true]:
		g=scenario(1)
		launch(g,1)
		expect(g.hazards.size()==1,"one gate")
		g.pos.y=1.64 if jump else 0.0
		g.tick_hazards(1.3)
		expect(g.hazards.is_empty() and (g.run.hp==g.run.max_hp)==jump,"gate jumped")
	g=scenario(2)
	launch(g,2)
	expect(g.hazards.size()==1,"frost ground area")
	g.tick_hazards(1.1)
	expect(g.hazards[0].used and g.run.hp<g.run.max_hp,"frost strike")
	g.invuln=0.0
	g.tick_hazards(0.1)
	expect(g.chilled>0,"frost slows")
	g.move_player(0.01,Vector2.RIGHT,g.DASH)
	expect(g.chilled==0 and g.dash_left>0,"dash escape")
	g.pos=g.hazards[0].p
	for f in g.arena.fixtures:
		if f.hot:
			g.hazards[0].p=f.p
			g.Laws.trigger(g,f)
			break
	expect(g.hazards.is_empty(),"heat thaws floor")
	g=scenario(3)
	var b=launch(g,3)
	for j in 35:g.tick_orbs(1./110,1./110)
	expect(g.orbs.size()==4 and g.orbs[0].pos.distance_to(b.center())>1.3,"orbit grows")
	for j in 80:g.tick_orbs(1./110,1./110)
	for orb in g.orbs:expect(orb.vel.dot(g.body()-orb.pos)>0,"orbit launch direction")
	g=scenario(4)
	var chime=launch(g,4)
	expect(chime.damage==roundi(C.FOES.chime.dmg*1.14),"opening damage increase")
	var prior=g.run.hp
	var crossings=[]
	for i in 418:
		var last=g.run.hp
		g.tick_hazards(1./110)
		if g.run.hp<last:crossings.append(last-g.run.hp)
		g.invuln=maxf(0,g.invuln-1./110)
	expect(crossings==[chime.damage,roundi(chime.damage*.70)],"outgoing and weaker reflected crossing")
	expect(g.run.hp<prior and g.hazards.is_empty(),"pressure wave expires")
	g=scenario(5)
	var enemy=launch(g,5)
	expect(g.orbs.size()==11 and enemy.spawn>0 and enemy.pos.distance_to(g.pos)>6.49,"displacement")
	var v=g.orbs[0].vel
	g.tick_orbs(0.04,0.04)
	expect(g.orbs[0].vel.dot(v)<v.length_squared()-0.01,"curved nova")
	# Input queueing near ground, during recharge and outside the grace window.
	g=scenario(1)
	g.grounded=false
	g.jump_grace=0
	g.jumps=0
	g.pos.y=0.29
	g.vel.y=-7
	for i in 9:g.move_player(0.01,Vector2.ZERO,Sim.JUMP if i==0 else 0)
	expect(g.vel.y>7 and not g.grounded,"jump registration")
	g.dash_charges=0
	g.dash_recharge=0.057
	for i in 9:g.move_player(0.01,Vector2.RIGHT,Sim.DASH if i==0 else 0)
	expect(g.dashes_used==1 and g.dash_dir.x>0.95,"dash registration")
	g.dash_recharge=0.189
	g.dash_left=0
	for i in 28:g.move_player(0.01,Vector2.RIGHT,Sim.DASH if i==0 else 0)
	expect(g.dashes_used==1,"discard stale dash")
	for z in 6:
		var patterns={}
		var teams={}
		for i in 45:
			g=scenario(z,188904+i)
			var guardian=g.spawn(C.BOSS_IDS[z],Vector3(0,0,-3))
			var attacks=[]
			for step in 13:
				guardian.phase=1+step/5
				A.windup(g,guardian,true)
				attacks.append(guardian.attack)
				if step>0:
					guardian.wind=0
					A.attack(g,guardian)
			patterns[str(attacks)]=true
			expect(attacks.has(M.NAMES[z]),"guardian uses themed attack")
			g.run.sector=1
			g.run.itinerary[1]=z
			g.run.layout=i%8
			g.bots.clear()
			g.wave=1+i%3
			var deck=E.composition(g,8)
			teams[str(deck)]=1
			expect(deck==E.composition(g,8),"stable composition")
			expect(deck.has(E.UNIQUE[z]) or deck.has(C.ZONES[z].foes[0]) or g.wave!=2,"specialist in second wave")
			for s in deck:expect(C.FOES.has(s),"species exists")
		expect(patterns.size()>=3,"guardian family %s variants %s"%[z,patterns.size()])
		expect(teams.size()>29,"varied formations")
	print("THREATS passed=",checked-failed,"/",checked," failed=",failed)
	quit(1 if failed>0 else 0)
