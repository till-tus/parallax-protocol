extends SceneTree

# Cover has to behave as a sliding surface, including when a charged
# Ferroform or a dashing specialist touches two faces in the same tick.
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const Arena=preload("res://game/arena.gd")
const Profile=preload("res://game/profile.gd")
const Enemy=preload("res://game/bot.gd")
var checks:=0
var bad:=0
var slides:=0
var rooms:=0
var worst:=0.
var context=""

func expect(pass_test,description):
	checks+=1
	if pass_test:return
	bad+=1
	if bad<10:printerr("FAIL ",description," ",context)

func regression():
	# Time and trajectory reproduced from campaign sample 398801.
	context="Ferroform along west gallery"
	var r=Run.new()
	r.start(398801,4,0,false)
	r.enter_sector(3)
	var g=Sim.new(r)
	var a=g.arena
	var v=Vector3(-22.49005,0,7.787027)
	var initial=Vector3(-11.30756,0,14.32367)
	var radius=C.FOES.flux.r*1.18
	expect(a.free_point(initial,radius),"approach")
	var p=a.move(initial,v*.02,radius)
	expect(a.free_point(p,radius-.0001),"crossed gallery into "+str(p))
	expect(p.distance_to(initial)<=v.length()*.02+.0001,"collision added movement")
	expect(absf(p.z-initial.z-.02*v.z)<.0001,"sliding lost tangent")
	# Migrate characters already stranded beyond a wall in a previous save.
	var store=Profile.new()
	store.memory_only=true
	var e=Enemy.new(507,"flux",Vector3(-16.00002,0,17.9794),r,g.rng,true,false)
	e.spawn=0.
	g.bots=[e]
	g.next_id=508
	g.pos=Vector3(-16.4,0,17.39)
	g.started=true
	store.save_room(g,.0,.0,"play",{})
	var restored=store.restore()
	expect(restored!=null,"reload")
	if not restored:return
	var hero=restored.pos
	var bot=restored.bots[0]
	expect(a.free_point(hero,Arena.RADIUS-.0001),"recovered player")
	expect(a.free_point(bot.pos,bot.radius-.0001),"recovered enemy")
	expect(hero.distance_to(bot.pos)>bot.radius+Arena.RADIUS,"separate restored positions")
	expect(bot.uid==e.uid and bot.hp==e.hp and bot.elite,"preserve encounter")

func slide(a,base:Vector3,dx:Vector3,dz:Vector3,r:float):
	if not a.free_point(base,r):return
	var p=base
	for dt in [.022,.017,.024,.016,.006,.003]:
		var move=(dx*21.49+dz*8.15)*dt
		var point=a.move(p,move,r)
		var gain=p.distance_to(point)-move.length()
		worst=maxf(worst,gain)
		slides+=1
		expect(a.free_point(point,r-.0001),"moved into cover "+str(point))
		expect(gain<.00015,"moved too far "+str(p)+" to "+str(point))
		expect((point-p).dot(dx)>-.00015 and (point-p).dot(dz)>-.00015,"backwards")
		p=point

func collisions(a,who):
	rooms+=1
	for i in a.blocks.size():
		var b=a.blocks[i]
		var center=b.get_center()
		center.y=0
		for r in who:
			for inward in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				var side=inward.cross(Vector3.UP)
				var extent=absf(inward.dot(b.size)*.5)
				var base=center-inward*(extent+r+.13)
				if not a.free_point(base,r):continue
				slide(a,base,inward,side,r)
				slide(a,base,inward,-side,r)
				var end=a.move(base,inward*28.,r)
				expect((end-base).dot(inward)<=.1301,"passed cover during long displacement")

func _init():
	regression()
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if not args.is_empty() else 12
	var radii=[.39,.83*.67,.83,.83*1.18,.99*1.18]
	for i in count:
		var r=Run.new()
		r.start(146039+37*i,0,0,false)
		r.enter_sector(i%5)
		var seen={}
		for j in r.cells.size():
			r.enter_cell(j,r.cells[j].links.keys()[0])
			if seen.has(r.layout) and not r.is_boss():continue
			seen[r.layout]=true
			var a=Arena.new()
			a.configure(r)
			context="seed %d room %d"%[r.code,r.at]
			collisions(a,[.39,.95,2.09] if r.is_boss() else radii)
		var arena=Arena.new()
		r.endless=true
		arena.configure(r)
		collisions(arena,radii+[2.09])
	print("CONTACT ",checks-bad,"/",checks," checks, ",rooms," chambers, ",slides," contacts, excess ",worst)
	quit(1 if bad>0 else 0)
