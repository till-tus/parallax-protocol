extends SceneTree

const G=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const Checkpoint=preload("res://game/checkpoint.gd")
const Cast=preload("res://game/guardians.gd")
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func fight(zone:int,phase:int=3,sector:int=3):
	var r=Run.new()
	r.start(378210,0,0,false)
	r.itinerary[sector]=zone
	r.enter_sector(sector)
	for c in r.cells:
		if c.kind=="boss":
			r.enter_cell(c.index,c.links.keys()[0])
			break
	var g=G.new(r)
	g.begin()
	g.wave_wait=0.
	g.next_wave()
	g.pos=Vector3.ZERO
	var b=g.boss
	b.spawn=0.
	b.phase=phase
	b.hp=b.max_hp*[1.,.55,.29][phase-1]
	b.cd=50.
	b.speed=0.
	b.aux_cd=.005
	g.step(.01,Vector2.ZERO,Vector3.FORWARD,0)
	check(b.signature_count==1 and b.signature_left>0. and not g.hazards.is_empty(),"signature "+b.kind)
	check(g.hurt_total==0,"no damage at cast")
	return g

func replay(zone:int,phase:int):
	var g=fight(zone,phase)
	var p=Profile.new()
	p.memory_only=true
	g.invuln=50.
	for i in 67:g.step(.01,Vector2.RIGHT,g.dir,0)
	p.save_room(g,0.,0.,"play",{})
	p.saved=bytes_to_var(var_to_bytes(p.saved))
	check(Checkpoint.valid_slot(p.saved),"mid-cast checkpoint")
	var other=p.restore()
	for i in 480:
		var move=Vector2.from_angle(i*.012)
		var action=G.DASH if i==118 else 0
		for sim in [g,other]:sim.step(.01,move,Vector3.FORWARD,action)
		if g.pos!=other.pos or g.hazards!=other.hazards or g.orbs.size()!=other.orbs.size():
			check(false,"replay drift "+g.boss.kind)
			return
	check(g.boss.signature_count==other.boss.signature_count and g.boss.hp==other.boss.hp,"matching encounter")
	g.boss.phase=3
	g.hit(g.boss,1.e7,g.boss.center())
	check(g.boss_defeated and g.hazards.is_empty(),"cancel on death")

func migration():
	var g=fight(3,2)
	var p=Profile.new()
	p.memory_only=true
	g.hazards.clear()
	p.save_room(g,0.,0.,"play",{})
	var old=p.saved.bots[0]
	old.erase("signature_count")
	old.erase("signature_left")
	old.max_hp=4000.
	old.hp=2200.
	old.aux_cd=5.
	var copy=p.restore()
	check(copy.boss.max_hp==g.boss.max_hp and is_equal_approx(copy.boss.hp/copy.boss.max_hp,.55),"legacy health ratio")
	check(copy.boss.phase==2 and copy.boss.signature_count==0,"legacy phase")
	for i in 180:copy.step(.01,Vector2.ZERO,copy.dir,0)
	check(copy.boss.signature_count==1,"old encounter receives new attack")

func crossing(safe:bool,dash:bool):
	var g=fight(5)
	var h=g.hazards.front()
	h.time=0.
	h.r=6.
	var dir=Vector3.BACK.rotated(Vector3.UP,h.angle+(0. if safe else PI*.5))
	g.pos=dir*6.+Vector3.UP*4.
	if dash:g.invuln=.22
	g.tick_hazards(.01)
	check((g.hurt_total==0)==(safe or dash),"gap and dash work, height alone does not")
	var damage=g.hurt_total
	g.invuln=0.
	g.tick_hazards(.01)
	check(g.hurt_total==damage,"single crossing")

func _init():
	for zone in 6:
		for phase in range(1,4):replay(zone,phase)
		var early=fight(zone,1,0)
		var late=fight(zone,1,4)
		check(early.boss.aux_cd>late.boss.aux_cd,"faster later casts")
	var eye=fight(0)
	check(eye.hazards.size()==6 and eye.hazards[0].time<eye.hazards[1].time,"staggered sweep")
	var magnet=fight(1)
	for i in 60:magnet.tick_hazards(.01)
	check(magnet.pos.length()>1.,"rail pulls grounded player")
	var previous=magnet.pos
	magnet.grounded=false
	magnet.tick_hazards(.2)
	check(magnet.pos==previous,"jump breaks attraction")
	var binary=fight(2)
	check(binary.hazards.any(func(h):return h.kind=="frost") and binary.hazards.any(func(h):return h.kind=="mark" and h.radial),"both temperatures")
	var atlas=fight(3)
	atlas.pos=Vector3(8,0,0)
	for i in 143:atlas.tick_hazards(.01)
	check(atlas.hurt_total==0 and atlas.hazards[0].remaining==2 and atlas.hazards[0].p.x==8.,"new lock after escape")
	var choir=fight(4)
	for i in 205:choir.tick_hazards(.01)
	check(choir.hazards[0].speed<0 and choir.orbs.size()==5,"echo releases aimed chord")
	crossing(false,false)
	crossing(true,false)
	crossing(false,true)
	migration()
	print("Guardian attacks ",checks-failures,"/",checks)
	quit(1 if failures else 0)
