extends SceneTree
# Expected effects by rank. Measure changes in an isolated fight with real
# fire, damage, movement, rolls and reload events. No cosmetic RNG.
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const W=preload("res://game/weapons.gd")
const React=preload("res://game/reactions.gd")
var passed=0
var failed=0
var group=""
var entries=0
var samples=0
var rolled=0

func check(ok,msg):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",group," ",msg)

func close(measure:float,expected:float,label:String,limit=.0001):
	check(absf(measure-expected)<limit,label+" "+str(measure)+" expected "+str(expected))

func lab(id,rank):
	group=str(id," / ",rank)
	var r=Run.new()
	r.start(513920,0,0,false)
	r.access(C.KEEPSAKES.keys())
	for i in rank:
		if id in C.KEEPSAKES:check(r.equip(id),"attach")
		else:check(r._install_finding(id),"add finding")
	var g=Sim.new(r)
	g.emit_fx=false
	g.arena.blocks.clear()
	g.arena.pads.clear()
	g.arena.fixtures.clear()
	g.started=true
	g.pos=Vector3(0,0,9)
	g.dir=Vector3.FORWARD
	g.wave_wait=60.
	return g

func foe(g,x=.0,z=2.,hp=500.):
	var e=g.spawn("dart",Vector3(x,0,z))
	e.spawn=0.
	e.hp=hp
	e.max_hp=hp
	e.cd=90.
	e.speed=0.
	return e

func incoming(g,d=1.):
	return g.projectile("ball",g.body()+Vector3.FORWARD*d,Vector3.BACK*16.,false,20.,.19)

func finding(id,n):
	var g=lab(id,n)
	var a=foe(g)
	var r=g.run
	check(r.rank(id)==n,"stored rank")
	if n==C.max_rank(id):check(not r._install_finding(id),"refuse over-rank")
	entries+=1
	match id:
		"liner":
			check(r.max_hp==C.HEROES[0].hp+4*n and r.hp==r.max_hp,"liner health")
			r.remove_finding(id)
			check(r.max_hp==C.HEROES[0].hp and r.hp==r.max_hp,"liner removed")
		"steady":close(W.multiplier(g),1.+.05*n,"general output")
		"aurora":
			React.chill(a)
			g.hit(a,2.,a.center(),false,"arc")
			check(a.burn>0 and r.reactions==1,"electric inversion")
		"quench":
			r.equip("vial")
			r.equip("glass")
			React.ignite(a,18.)
			React.on_reload(g,true)
			check(a.slow>0 and r.reactions==1,"quench inversion")
		"release":
			r.equip("micro")
			React.collapse(g,{"p":a.center(),"charge":9})
			check(g.orbs.size()==6,"six captured rounds")
		"lens","cavity","leak","plasma":
			var targets=[]
			for i in 4:targets.append(foe(g,i+1.))
			var hits={"lens":3,"cavity":2,"leak":1,"plasma":4}[id]
			var strength={"lens":27.*n,"cavity":58.,"leak":60.+15.*(n-1),"plasma":36.}[id]
			if id=="plasma":React.ignite(a,25.)
			g.hit(a,100. if id=="cavity" else 600.,a.center(),true)
			for i in 4:close(500.-targets[i].hp,strength if i<hits else 0.,"transfer "+str(i))
		"coil":
			React.tick(g,.1,15.92)
			g.hit(a,1.,a.center())
			close(a.hp,499.,"charge incomplete")
			React.tick(g,.1,.09)
			g.hit(a,1.,a.center())
			close(498.-a.hp,48.*n,"charged arc")
		"link":
			a.charged=3.
			var b=foe(g,2.)
			b.charged=3.
			var out=foe(g,13.)
			out.charged=3.
			g.hit(a,80.,a.center())
			close(500.-b.hp,44.,"shared damage")
			close(out.hp,500.,"link reach")
		"coolant":
			var b=foe(g,0.,4.)
			React.on_reload(g,false)
			close(500.-b.hp,21.*n,"cold vent")
			close(a.hp,500.,"normal radius")
			React.on_reload(g,true)
			close(500.-a.hp,21.*n,"perfect radius")
		"mass":
			var edge=4.*(1.+.2*n)+a.radius
			var b=foe(g,edge-.05)
			var c=foe(g,edge+.05)
			g.blast(a.center(),4.,1.,true,"bomb")
			check(b.hp<500. and c.hp==500.,"blast reach")
			close(edge-.05-b.pos.x,1.7*n,"suction",.01)
		"anchor":
			r.weapons[0].ammo=2
			W.fire(g,C.GUNS.popper)
			check(g.fields.size()==0,"penultimate round")
			W.fire(g,C.GUNS.popper)
			check(g.fields.size()==1,"magazine ending")
		"pulse":
			a.pos.z=8.
			React.on_landing(g,16.99)
			close(500.-a.hp,90.*n,"landing",.4)
		"resonator":
			var b=foe(g)
			for i in 3:g.hit(a,10.,a.center())
			close(b.hp,500.,"charge buildup")
			g.hit(a,10.,a.center())
			close(500.-b.hp,.42*40,"resonant blast")
		"echoes":
			for i in 6:W.fire(g,C.GUNS.popper)
			check(g.orbs.size()==3,"parallel copies")
			close(g.orbs[0].damage,.65*C.GUNS.popper.dmg,"copy strength")
		"mint":
			W.update(g,.01,Sim.FIRE)
			close(1./(g.fire_cd+.01),6.25*(1.+.19*n),"shot frequency")
		"can":
			for weapon in C.GUNS:
				check(r.capacity(weapon)==ceili(C.GUNS[weapon].cap*(1.+.4*n)),"magazine "+weapon)
		"star":close(W.multiplier(g),1.+.18*n,"weapon output")
		"ice":
			g.hit(a,1.,a.center())
			close(a.slow,2.,"chill time")
			g.hit(a,100.,a.center())
			close(499.-a.hp,100.+8.*n,"chill damage")
		"fuse":
			var b=foe(g)
			g.hit(a,501.,a.center())
			close(500.-b.hp,42.*n,"explosion")
		"bolt","ball":
			var targets=[]
			if id=="bolt":
				W.chain(g,a,100.,"popper")
				close(500.-a.hp,14.*n,"grounded arc")
			for i in 4:targets.append(foe(g,i+1.))
			W.chain(g,a,100.,"popper")
			for i in 4:close(500.-targets[i].hp,(45. if id=="bolt" else 60.) if i<n else 0.,"jump count")
		"clover","magnet":
			var aim=g.eye().direction_to(a.center())
			var proc=0
			for i in 5000:
				if id=="clover":
					a.hp=500.
					W.hitscan(g,"popper",aim,100.,0,0)
					if a.hp<325.:proc+=1
				else:
					r.weapons[0].ammo=0
					React.connected(g,"popper")
					proc+=r.ammo()
			rolled+=5000
			close(proc/5000.,(.14 if id=="clover" else .20)*n,"seeded probability",.026)
		"twin":
			for i in 3:W.fire(g,C.GUNS.popper)
			check(g.total_volleys==3+n,"volley count")
		"pepper":
			g.hit(a,1.,a.center())
			close(a.burn,3.,"duration")
			close(a.burn_dps,18.*n,"burn rate")
		"crown":
			for i in 6:
				a=foe(g)
				g.hit(a,501.,a.center())
				close(W.multiplier(g),1.+.07*n*min(5,i+1),"kill chain")
			close(g.combo_left,6.,"chain duration")
		"glove":
			a.pos.z=9.
			var b=incoming(g,4.3)
			g.move_player(.01,Vector2.ZERO,Sim.DASH)
			close(500.-a.hp,55.*n,"dash burst")
			check(b.ttl<=0,"bullet clear")
		"shoe":
			for i in 30:g.move_player(.01,Vector2.RIGHT,0)
			close(g.vel.x,C.HEROES[0].speed*(1.+.04*n),"run speed")
			close(g.dash_time(),1.72/(1.+.04*n),"dash recovery")
		"ufo":
			g.step(.01,Vector2.ZERO,Vector3.FORWARD,0)
			close(g.orbs[0].damage,25.*n,"satellite charge")
			close(g.bot_cd,1.4,"satellite recharge")
		"time":close(g.cooldown(),C.HEROES[0].cooldown/(1.+.07*n),"ability cycle")
		"donut":
			g.reload_left=.4
			g.reload_length=1.
			W.update(g,.01,Sim.RELOAD)
			close(g.ammo_free,1.5*n,"free fire")
			close(g.perfect_buff,2.2,"damage window")
			close(W.multiplier(g),1.+.15*(1+n),"perfect reload")
		"wing":
			g.move_player(.01,Vector2.ZERO,Sim.JUMP)
			check(g.jumps==n,"extra jumps")
			close(W.multiplier(g),1.+.24*n,"airborne bonus")
		"missile":
			for i in 9:W.fire(g,C.GUNS.popper)
			check(g.orbs.size()==1,"Pulsar cadence")
			close(g.orbs[0].damage,(30.+.8*C.GUNS.popper.dmg)*n,"missile payload")
		"tooth","egg":
			close(W.impact_multiplier(g,a),1.,"outside threshold")
			a.pos.z=4.
			a.hp=a.max_hp*.34
			close(W.impact_multiplier(g,a),1.+(.42 if id=="tooth" else .50)*n,"inside threshold")
		"ghost":
			close(W.multiplier(g),1.+.1*n,"phase damage")
			var row=[]
			for i in 4:row.append(foe(g,0.,1.-i))
			W.hitscan(g,"popper",Vector3.FORWARD,100.,0,0)
			for i in 4:check((row[i].hp<500.)==(i<n),"phase reach "+str(i))
		"bell":
			W.reload_gun(g)
			close(g.reload_length,C.GUNS.popper.time/(1.+.3*n),"reload duration")
			r._install_gun("bounce")
			W.update(g,.01,Sim.SWAP)
			close(g.swap_left,.263/(1.+.30*n),"weapon change")
		"shield":
			React.on_reload(g,true)
			g.hurt(20,Vector3.ZERO,"dart")
			close(g.invuln,.65+.4*(n-1),"shield recovery")
		_:check(false,"missing test")

func pendant(id,n):
	var g=lab(id,n)
	samples+=1
	var a=foe(g)
	check(g.run.keepsake_rank==n,"attached rank")
	match id:
		"glass":
			React.on_reload(g,true)
			close(g.slow_clock,2.4+.5*(n-1),"clock")
		"micro":
			React.on_dash(g)
			close(g.charm_cd,4.4-.7*(n-1),"recharge")
			close(g.fields[0].r,7.8+n-1.,"well reach")
		"vial":
			close(g.coating_left,4.+(n-1)*2.,"initial coating")
			React.on_reload(g,false)
			close(g.coating_left,4.+(n-1)*2.,"next coating")
		"moth":
			for i in 7:React.connected(g,"popper")
			check(g.orbs.size()==1+n,"blade count")
		"jar":
			React.tick(g,.01,24.-5.*(n-1)-.02)
			close(a.hp,500.,"charging")
			React.tick(g,.01,.03)
			close(a.hp,451.,"discharge")
		_:check(false,"missing charm test")

func _init():
	for id in C.CHARMS:
		for n in C.max_rank(id):finding(id,n+1)
	for id in C.KEEPSAKES:
		for n in 3:pendant(id,n+1)
	print("RANKS ",passed,"/",passed+failed," checks, ",entries," finding ranks, ",samples," charm ranks, ",rolled," chance samples")
	quit(1 if failed>0 else 0)
