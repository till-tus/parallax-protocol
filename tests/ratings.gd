extends SceneTree

# The figures printed in the loadout are for a stationary, grounded
# specialist. Exercise the firing clock, reload and damage path directly.
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Logbook=preload("res://game/profile.gd")
const W=preload("res://game/weapons.gd")
const Info=preload("res://ui/field_notes.gd")
var passed=0
var failed=0
var scenario=""
var sets=0
var wallet=0

func check(ok,msg):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",scenario," ",msg)

func text_ok(s):
	return s.length()>1 and s.length()<123 and s==s.strip_edges() and not "%%" in s and not "%d" in s and not "%s" in s

func armory(gun,rank,lab):
	var r=Run.new()
	r.start(513920,0,0,false,0,{"power":lab})
	r._install_gun(gun)
	for key in ["star","mint","can","bell","ghost"]:
		for n in rank:r._install_finding(key)
	var g=Sim.new(r)
	g.emit_fx=false
	g.grounded=true
	g.fire_cd=0.
	var info=Info.profile(gun,r)
	var base=C.GUNS[gun]
	scenario=gun+" "+str(rank)+" "+str(lab)+" "+str(info)
	sets+=1
	if rank+lab==0:check(info==Info.profile(gun),"reference bench")
	var value=float(info.damage.get_slice(" ",0))
	check(absf(value-base.dmg*W.multiplier(g))<=.0501,"power")
	check(("×" in info.damage)==base.has("pellets"),"split indicator")
	if base.has("pellets"):check(info.damage.ends_with(str(base.pellets)),"pellet count")
	check(int(info.capacity)==r.capacity() and r.ammo()==r.capacity(),"capacity")
	var dt=.00001
	var period=0.
	var cost=3 if gun=="fire" else 1
	for burst in cost:
		g.fire_cd=0.
		W.update(g,dt,Sim.FIRE)
		period+=g.fire_cd+dt
	check(r.ammo()==r.capacity()-cost,"ammunition spent")
	var speed=float(info.rate.get_slice("/",0).get_slice(" ",0).get_slice("–",0))
	check(absf(speed-1./period)<.051,"trigger rate")
	if gun=="spinner":
		g.fire_cd=0.
		g.spin=1.
		W.update(g,dt,Sim.FIRE)
		check(absf(float(info.rate.get_slice("–",1).get_slice("/",0))-1./(g.fire_cd+dt))<.051,"full spin rate")
	W.reload_gun(g)
	check(absf(float(info.reload.get_slice(" ",0))-g.reload_length)<=.0051,"reload")
	check(g.reload_left>0. and g.reload_length==g.reload_left,"loading")

func science():
	var p=Logbook.new()
	p.memory_only=true
	var n=0
	for i in C.RESEARCH.size():
		var track=C.RESEARCH[i]
		var id=track.id
		for j in track.cost.size():
			var rank=j+1
			var prev=Info.permanent(id,j)
			var next=Info.permanent(id,rank)
			scenario=id+" "+str(rank)+" "+next
			check(prev!=next and text_ok(prev) and text_ok(next),"stats change")
			p.lab().data=track.cost[j]-1
			check(p.cost(i)==track.cost[j] and not p.invest(i),"cannot overspend")
			var r=Run.new()
			r.start(513920,0,0,false,0,p.lab().tech)
			p.lab().data+=1
			wallet+=p.cost(i)
			n+=1
			check(p.invest(i) and p.lab().data==0 and p.research_level()==n,"affordable")
			check(r.tech(id)==j,"current snapshot retained")
			r=Run.new()
			r.start(513920,0,0,false,0,p.lab().tech)
			var g=Sim.new(r)
			check(r.tech(id)==rank,"next run")
			match id:
				"vital":check(r.max_hp-C.HEROES[0].hp==6*rank and next=="+%d HP"%(6*rank),"max health")
				"power":check(absf(W.multiplier(g)-1.-.05*rank)<.00001 and next.begins_with("+%d%%"%(rank*5)),"damage")
				"mobility":check(absf(1.72/g.dash_time()-1.-.06*rank)<.00001 and next.begins_with("+%d%%"%(rank*6)),"dash clock")
				"sustain":
					r.hp-=8
					check(r.secure_chamber(false,[]).regen==rank and next.begins_with(str(rank)),"regen")
				"ability":check(absf(C.HEROES[0].cooldown/g.cooldown()-1.-.05*rank)<.00001 and next.begins_with("+%d%%"%(rank*5)),"ability clock")
				"fortune":check(r.free_rolls==rank and next.begins_with(str(rank)),"free rerolls")
				"reserve":
					g.invuln=0.
					g.hurt(999,Vector3.ZERO,"dart")
					check(r.revived and not g.failed and r.hp==20+15*j and next.ends_with(str(r.hp)+" HP"),"reserve")
					g.invuln=0.
					g.hurt(999,Vector3.ZERO,"dart")
					check(g.failed,"cannot revive twice")
				"economy":check(r.tickets==8*rank and next.begins_with("+"+str(r.tickets)),"credits")
		p.lab().data=300
		check(p.cost(i)<0 and not p.invest(i) and p.lab().data==300,"max rank")
	check(n==37 and wallet==510,"lab totals")

func _init():
	science()
	for key in C.CHARMS:
		var old=""
		for n in range(1,1+C.max_rank(key)):
			var s=Info.finding(key,n)
			scenario=key+" "+str(n)
			check(text_ok(s) and old!=s,"description "+s)
			check(text_ok(Info.summary(key,n)) and Info.summary(key,n).length()<27,"metric")
			old=s
	for key in C.KEEPSAKES:
		var old=""
		for n in range(1,4):
			var s=Info.pendant(key,n)
			scenario=key+" "+str(n)
			check(text_ok(s) and old!=s,"charm "+s)
			old=s
	for gun in C.GUNS:
		for rank in 4:
			for lab in 7:armory(gun,rank,lab)
	print("RATINGS ",passed,"/",passed+failed," checks, ",sets," weapon profiles, ",wallet," data spent")
	quit(1 if failed>0 else 0)
