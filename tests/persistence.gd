extends SceneTree
const Profile=preload("res://game/profile.gd")
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
var checks:=0
var failed:=0
func check(condition:bool,what:String):
	checks+=1
	if not condition:
		printerr("FAILED ",what)
		failed+=1

func _init():
	var profile=Profile.new()
	profile.file_name="res://.work/checkpoint_test.sav"
	profile.begin_run()
	var state=Run.new()
	state.start(836832,1,1,false)
	state.equip("micro")
	state.equip("vial")
	state.add_charm("time")
	state.add_charm("plasma")
	state.add_charm("mass")
	state.add_charm("fuse")
	state.add_charm("pepper")
	state.add_charm("ice")
	state.add_charm("star")
	state.add_gun("fire")
	state.fit("fire","latch")
	var g=Sim.new(state)
	g.emit_fx=false
	g.begin()
	for i in 168:
		g.step(1.0/60,Vector2(0.33,0),Vector3.FORWARD,Sim.FIRE if i>122 else 0)
	profile.save_room(g,0.12,-0.05,"play",{})
	var loaded=Profile.new()
	loaded.file_name=profile.file_name
	loaded.read()
	var copy=loaded.restore()
	check(copy!=null,"checkpoint readable")
	if copy==null:
		quit(1)
		return
	copy.emit_fx=false
	check(copy.run.for_save()==g.run.for_save(),"run fields")
	check(copy.bots.size()==g.bots.size() and copy.orbs.size()==g.orbs.size(),"entity counts")
	check(copy.rng.state==g.rng.state,"random generator state")
	check(copy.run.keepsake=="micro" and copy.run.keepsake_rank==1,"visible pendant persists")
	check(copy.pos.is_equal_approx(g.pos),"player position")
	check(copy.run.choices==g.run.choices,"door choices")
	for i in 600:
		var action=Sim.FIRE | (Sim.JUMP if i%74==0 else 0) | (Sim.POWER if i==60 else 0)
		var walk=Vector2(sin(i*0.038),cos(i*0.038))
		g.step(1.0/60,walk,Vector3.FORWARD,action)
		copy.step(1.0/60,walk,Vector3.FORWARD,action)
		if i%50==0:
			check(copy.run.kills==g.run.kills and copy.run.hp==g.run.hp and copy.bots.size()==g.bots.size(),"replay " + str(i))
	if g.failed:
		g.failed=false
		g.run.hp=14
	g.run.tickets=500
	g.run.reward="double"
	g.run.room=2
	g.run.clears=2
	var p=Prizes.new(g.run)
	check(p.finish_room({"tickets":34,"perfect":false})=="reward","double reward")
	var first=p.state.options.duplicate()
	check(p.roll() and p.state.options!=first,"reroll")
	check(p.state.kind=="charm" and state.charms.size()==C.MAX_CHARMS,"full research slots")
	var new_idx=0
	for i in 3:
		if state.needs_swap(p.state.options[i]):new_idx=i
	check(p.choose(new_idx)=="replace","charm replacement")
	profile.save_room(g,0.0,0.0,"replace",p.checkpoint())
	loaded.read()
	var restored=loaded.restore()
	if not restored:
		printerr("FAILED restore offer")
		quit(1)
		return
	var rp=Prizes.new(restored.run)
	rp.restore(loaded.saved.offer)
	check(rp.pending==p.pending and rp.state==p.state,"pending replacement persisted")
	check(rp.replace(2)=="reward" and restored.run.charms.size()==C.MAX_CHARMS,"second reward")
	check(rp.skip()=="doors","normal combat has no shop screen")
	var store=-1
	for d in restored.run.cells:
		if d.kind=="supply":store=d.index
	check(store>0,"generated supply")
	restored.run.enter_cell(store,restored.run.cells[store].links.keys()[0])
	rp=Prizes.new(restored.run)
	check(rp.service()=="shop","shop entry")
	check(rp.choose(1)=="swap_gun","full weapon rack")
	var cost=rp.state.shop[1].price
	var before=restored.run.tickets
	check(rp.cancel()=="shop" and restored.run.tickets==before,"no charge on cancel")
	rp.choose(1)
	rp.replace(0)
	check(restored.run.tickets==before-cost and not rp.can_buy(1),"deducted once")
	rp.choose(2)
	rp.choose(3)
	check(restored.run.max_hp==C.HEROES[1].hp+10,"separate health")
	check(rp.skip()=="doors","door access")
	var shop=Prizes.new(restored.run)
	check(shop.service()=="shop" and not shop.can_buy(1),"re-entered store remembers stock")
	restored.run.clears=5
	restored.run.kills=59
	loaded.credit(restored.run)
	var data=loaded.lab(1).data
	loaded.credit(restored.run)
	check(loaded.lab(1).data==data and data>5,"no duplicate research")
	check(loaded.invest(0,1) and loaded.lab(1).tech.vital==1,"research transaction")
	check(loaded.lab(1).data==data-5,"research cost")
	loaded.finish(restored.run,false,"Test")
	loaded.read()
	check(loaded.saved.is_empty(),"no continue after defeat")
	check(loaded.stats.defeats==1 and loaded.stats.attempts==1,"stats counted once")
	var next=Run.new()
	next.start(321000,1,0,false,0,loaded.lab(1).tech)
	check(next.hp==C.HEROES[1].hp+6 and loaded.lab(0).tech.is_empty(),"next-run health persists")
	var daily=Run.new()
	daily.start(321000,0,0,true,0,loaded.lab(1).tech)
	check(daily.hp==100,"daily baseline")
	print("Persistence ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)
