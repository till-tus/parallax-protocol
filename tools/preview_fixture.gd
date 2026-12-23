extends SceneTree
# Loaded as an external script with --main-pack pointing at a frozen preview.
# Only project-local generated test data is read or written.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Profile=preload("res://game/profile.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
var base=""

func _init():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or not args[0].ends_with("/.work") or args[1] not in ["station","lab","field","wave2","balance11"]:
		quit(1)
		return
	base=args[0]+"/from_"+args[1]
	print("crew ",C.HEROES.size()," gear ",C.CHARMS.size()," cosmetics ",C.PAINTS.size()," profile ",Profile.VERSION)
	var p=Profile.new()
	p.file_name=base+"_records.sav"
	for i in 4:
		var old=Run.new()
		p.begin_run()
		old.start(654321+i,i,1,false)
		old.elapsed=602.7+i
		old.damage=87554
		old.tickets=433
		old.clears=44
		old.kills=602
		old.score=489901+i
		old.sector=4
		old.bosses=["iris","gauss","sol","atlas","umbra"]
		p.finish(old,true,"Singularity contained")
	p.config.music=.435
	p.config.fov=83.
	p.config.hero=2
	p.config.paint=6
	p.stats.tech={"vital":2,"power":3,"ability":2}
	p.stats.data=37
	p.begin_run()
	var r=Run.new()
	r.start(562827,2,1,false,6,p.stats.tech)
	r.add_gun("swarm")
	r.add_charm("twin")
	r.add_charm("ice")
	r.tickets=441
	var g=Sim.new(r)
	g.emit_fx=false
	g.begin()
	for i in 141:g.step(.015,Vector2(.6,0),Vector3.FORWARD,Sim.FIRE if i>110 else 0)
	print("live ",g.bots.size()," bots ",g.orbs.size()," shots, ",r.hp," health")
	var choices=Prizes.new(r)
	record(p,g,"play",choices,"live")
	g.clear_room()
	var result=choices.finish_room({"tickets":8,"perfect":true})
	record(p,g,result,choices,"reward")
	if result=="reward":choices.skip()
	record(p,g,"play",choices,"doors")
	for key in ["star","can","fuse","ufo","wing"]:
		r.add_charm(key)
	r.clears=4
	for c in r.cells:
		if c.kind!="supply":continue
		r.enter_cell(c.index,c.links.keys()[0])
		g=Sim.new(r)
		g.pos=Vector3.ZERO
		choices=Prizes.new(r)
		result=choices.service()
		choices.choose(3)
		record(p,g,result,choices,"shop")
		result=choices.choose(1)
		record(p,g,result,choices,"swap")
		choices.cancel()
		break
	r.enter_cell(3,2)
	g=Sim.new(r)
	g.emit_fx=false
	g.begin()
	g.clear_room()
	r.reward="double"
	choices=Prizes.new(r)
	result=choices.finish_room({"tickets":11,"perfect":true})
	for idx in choices.state.options.size():
		if r.rank(choices.state.options[idx])==0:
			result=choices.choose(idx)
			break
	record(p,g,result,choices,"replace")
	r.enter_sector(2)
	for c in r.cells:
		if c.kind!="boss":continue
		r.enter_cell(c.index,c.links.keys()[0])
		g=Sim.new(r)
		g.emit_fx=false
		g.begin()
		for i in 303:g.step(.014,Vector2(.6,0),Vector3.FORWARD,0)
		record(p,g,"play",Prizes.new(r),"boss")
		break
	print("records ",p.stats.records[0].keys())
	quit()

func record(p,g,phase,menu,id):
	p.file_name=base+"_"+id+".sav"
	p.save_room(g,.371,-.081,phase,menu.checkpoint())
	print(id," ",phase," ",p.stats.data," data, ",g.run.room,". ",g.run.charms.size()," findings")
