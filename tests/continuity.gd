extends SceneTree
# Confirm that a saved fight and the same uninterrupted fight produce the
# same outcome. Round trip the data bytes to include on-disk precision.
const C=preload("res://game/catalog.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const Checkpoint=preload("res://game/checkpoint.gd")
var passed=0
var failed=0
var context=""
var cases=0
var ticks=0
var largest=0
var encounters={}
var peaks={}
var hazards=0
var rounds=0
var logged={}
var tick=1./60.

func verify(ok:bool,msg:String):
	if ok:
		passed+=1
		return true
	failed+=1
	if not logged.has(msg):
		if logged.size()<22:printerr("FAIL ",context," ",msg)
		logged[msg]=0
	logged[msg]+=1
	return false

func compare(a,b,prefix="",depth=0):
	if a==b:return true
	if depth<6 and a is Dictionary and b is Dictionary:
		for key in a.keys():
			if not b.has(key):return verify(false,prefix+" missing "+str(key))
			if not compare(a[key],b[key],prefix+"."+str(key),depth+1):return false
	elif depth<6 and a is Array and b is Array:
		if a.size()!=b.size():return verify(false,prefix+" count")
		for i in a.size():
			if not compare(a[i],b[i],prefix+"[]",depth+1):return false
	if failed<10:print("  Original ",str(a).left(80)," copy ",str(b).left(80))
	return verify(false,prefix+" mismatch")

func profile():
	var p=Profile.new()
	p.memory_only=true
	return p

func deploy(hero:int,zone:int,mode:int):
	var seed_code=183651+47*hero+zone*451+mode*247
	var r=Run.new()
	var arena=mode>1
	var boss=mode%2==1
	r.start(seed_code,hero,(hero+zone)%3,false,hero,{"power":2,"ability":2,"vital":4},"continuum" if arena else "seed")
	if arena:
		r.endless_wave=33+int(boss)
		r.clears=r.endless_wave
		r.endless_phases=[0,1,2,3,4,5]
		r.endless_phases[0]=zone
		r.endless_phases[zone]=0
		Sim.Continuum.open_arena(r)
	else:
		r.itinerary[2]=zone
		r.enter_sector(2)
		if boss:
			for room in r.cells:
				if room.kind=="boss":
					r.enter_cell(room.index,room.links.keys()[0])
					break
	r.access(C.KEEPSAKES.keys())
	var id=C.KEEPSAKES.keys()[(hero*3+zone+mode*5)%C.KEEPSAKES.size()]
	for i in 1+mode%3:r.equip(id)
	r.equip(C.STARTING_KEEPSAKES[(C.STARTING_KEEPSAKES.find(id)+1+hero%4)%5])
	var gun=C.ARSENALS[hero][1+zone%3]
	r.add_gun(gun)
	r.fit(gun,"drive")
	r.fit(gun,"tuner")
	var eligible=[r.pair()]
	for key in C.CHARMS:
		if r.finding_allowed(key) and key not in eligible:eligible.append(key)
	for i in 7:
		var key=eligible[posmod(i+hero+11*zone+mode*3,eligible.size())]
		for j in 1+i%3:r.add_charm(key)
	var g=Sim.new(r)
	g.emit_fx=false
	if arena:g.wave=r.endless_wave%5
	g.begin()
	return g

func input_frame(g,n):
	var actions=Sim.FIRE
	if n in [121,281]:actions|=Sim.DASH
	if n in [91,223]:actions|=Sim.JUMP
	if n==147:actions|=Sim.POWER
	if n in [111,249]:actions|=Sim.SWAP
	if n==206 or (g.reload_left>0 and g.reload_progress()>.54):actions|=Sim.RELOAD
	var e=g.target(g.eye(),[],99.)
	var look=g.dir if not e else g.eye().direction_to(e.weak())
	var move=Vector2(.58 if n%118<59 else -.58,.34*sin(n*.03))
	return [tick,move,look,actions]

func replay(hero,zone,mode,frames):
	cases+=1
	context="pilot %d sector %d kind %d"%[hero,zone,mode]
	var g=deploy(hero,zone,mode)
	var p=profile()
	var start=167+(zone*7+hero+mode)%29
	for n in start:
		var action=input_frame(g,n)
		g.step(action[0],action[1],action[2],action[3])
	verify(g.started and not g.failed and not g.cleared,"valid active fight")
	verify(g.run.zone()==zone and g.run.is_boss()==bool(mode%2),"fixture")
	p.save_room(g,.0,.0,"play",{})
	var saved=var_to_bytes(p.saved)
	largest=maxi(largest,saved.size())
	var reader=profile()
	reader.saved=bytes_to_var(saved)
	rounds+=g.orbs.size()
	hazards+=g.hazards.size()
	for e in g.bots:encounters[e.kind]=true
	for b in g.orbs:peaks[b.kind]=true
	if not verify(Checkpoint.valid_slot(reader.saved),"valid slot"):return
	var copy=reader.restore()
	if not verify(copy!=null,"restored"):return
	copy.emit_fx=false
	verify(g.arena.blocks==copy.arena.blocks and g.arena.gates==copy.arena.gates,"matching cover")
	verify(g.run.choices==copy.run.choices,"matching travel")
	verify(g.rng.state==copy.rng.state,"matching RNG")
	for i in frames:
		var actions=input_frame(g,i+start)
		g.step(actions[0],actions[1],actions[2],actions[3])
		copy.step(actions[0],actions[1],actions[2],actions[3])
		ticks+=1
		if not verify(copy.pos==g.pos and copy.run.hp==g.run.hp and copy.run.kills==g.run.kills and copy.rng.state==g.rng.state and copy.run.ammo()==g.run.ammo() and copy.orbs.size()==g.orbs.size() and copy.bots.size()==g.bots.size(),"replay input "+str(i)):return
		if g.failed or g.cleared:break
	if g.failed:
		verify(copy.failed and copy.death_cause==g.death_cause,"same loss")
	else:
		p.save_room(g,0.,0.,"play",{})
		reader.save_room(copy,0.,0.,"play",{})
		if p.saved!=reader.saved:compare(p.saved,reader.saved)
		else:verify(true,"snapshot match")

func _init():
	var brief="short" in OS.get_cmdline_user_args()
	for hero in 8:
		for zone in ([hero%6] if brief else range(6)):
			for mode in 4:replay(hero,zone,mode,131 if brief else 254)
	print("Cases ",cases," enemies ",encounters.size()," round kinds ",peaks.size()," live projectiles ",rounds," hazards ",hazards," max bytes ",largest," twin steps ",ticks)
	print("CONTINUITY ",passed,"/",passed+failed," checks, ",str(logged).left(700))
	quit(1 if failed>0 else 0)
