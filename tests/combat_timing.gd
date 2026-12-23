extends SceneTree

const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const Hud=preload("res://ui/hud.gd")
var failures:=0

func check(ok:bool,what:String):
	if not ok:
		failures+=1
		push_error(what)

func fight(hero:int=0):
	var r=Run.new()
	r.start(384735,hero,0,false)
	var g=Sim.new(r)
	g.begin()
	g.wave_wait=60.
	return g

func dashes():
	for upgraded in [false,true]:
		for fraction in [.25,.5,.95]:
			var g=fight()
			if upgraded:
				g.run.research.mobility=2
				g.run.charms.shoe=3
			var fast=1.72/(1.24 if upgraded else 1.)
			g.move_player(.01,Vector2.ZERO,Sim.DASH)
			check(g.dash_charges==1 and is_equal_approx(g.dash_recharge,fast*1.5),"slower reserve")
			g.move_player(fast*1.5*fraction,Vector2.ZERO,0)
			g.move_player(0.,Vector2.ZERO,Sim.DASH)
			check(g.dash_charges==0 and is_equal_approx(g.dash_progress(),fraction),"keep progress")
			check(is_equal_approx(g.dash_recharge,fast*(1.-fraction)),"switch to fast seconds")
			g.move_player(g.dash_recharge+.001,Vector2.ZERO,0)
			check(g.dash_charges==1 and is_equal_approx(g.dash_recharge,fast*1.5-.001),"reserve starts after first")
			g.move_player(g.dash_recharge,Vector2.ZERO,0)
			check(g.dash_charges==2 and g.dash_recharge==0.,"fully charged")
	for hero in range(1,8):
		var g=fight(hero)
		g.move_player(.01,Vector2.ZERO,Sim.DASH)
		check(g.dash_charges==0 and is_equal_approx(g.dash_recharge,1.72),"single dash unchanged")

func projectiles():
	var g=fight()
	var e=g.spawn("dart",Vector3.ZERO)
	var b=g.shoot_enemy(e,e.center(),Vector3.BACK,10.,"split")
	check(is_equal_approx(b.vel.length(),11.),"hostile speed")
	b.count=3
	Sim.Signs.orb(g,b,.01)
	check(is_equal_approx(g.orbs.back().vel.length(),11.*1.16),"split inherits speed once")
	b.kind="satellite"
	b.delay=.1
	b.age=.11
	b.aim=g.body()
	Sim.Signs.orb(g,b,.01)
	check(is_equal_approx(b.vel.length(),12.65*1.1),"satellite launch")
	g.mark(Vector3.ZERO,3.,1.5,10,"test",true)
	g.tick_hazards(.5)
	check(g.hazards[0].time==1. and g.hazards[0].r==3.,"unchanged AoE")
	g.tick_hazards(1.)
	check(is_equal_approx(g.orbs.back().vel.length(),9.9),"radial speed")

func legacy():
	var p=Profile.new()
	p.memory_only=true
	var g=fight()
	g.dash_charges=1
	g.dash_recharge=.86
	for friendly in [false,true]:
		g.projectile("ball",g.eye(),Vector3.RIGHT*10.,friendly,10.,.2)
	p.save_room(g,0.,0.,"play",{})
	p.saved.erase("combat_rules")
	for i in 3:
		g=p.restore()
		check(is_equal_approx(g.dash_progress(),.5),"legacy reserve percentage")
		check(g.orbs[0].vel.x==11. and g.orbs[1].vel.x==10.,"only migrate hostile shots once")
		if i==1:p.save_room(g,0.,0.,"play",{})
	g.move_player(.01,Vector2.ZERO,Sim.DASH)
	p.save_room(g,0.,0.,"play",{})
	p.saved.erase("combat_rules")
	check(p.restore().dash_recharge==g.dash_recharge,"legacy empty dash timer")

func powers():
	var p=Profile.new()
	p.memory_only=true
	var hud=Hud.new()
	hud.main={"profile":p}
	root.add_child(hud)
	for hero in 8:
		var g=fight(hero)
		hud.attach(g,null)
		check(not hud.ability_edge.visible,"no initial rim")
		g.use_power()
		p.save_room(g,0.,0.,"play",{})
		g=p.restore()
		hud.attach(g,null,true)
		check(hud.ability_edge.visible and hud.edge_material.get_shader_parameter("pilot")==hero,"active after resume")
		g.run.hp=1
		hud.hurt_t=.4
		if hero==1:
			g.pop_orb(g.orbs.pop_front())
		elif hero==3:
			g.power_left=0.
		hud.tick(.01)
		check(hud.ability_edge.visible,"active during damage, cluster or extended well")
		for i in 480:g.step(1./60.,Vector2.ZERO,g.dir,0)
		hud.tick(.01)
		check(not hud.ability_edge.visible and g.power_cd>0,"ends before cooldown")
	hud.free()

func _init():call_deferred("test")

func test():
	dashes()
	projectiles()
	legacy()
	powers()
	print("COMBAT TIMING failures ",failures)
	quit(1 if failures else 0)
