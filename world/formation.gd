extends RefCounted

# Prepare individual models between waves. Composition has its own seeded
# deck. These placeholders never touch the combat RNG, targets or saves.
const Entity=preload("res://world/entity.gd")
const Bot=preload("res://game/bot.gd")
const C=preload("res://game/catalog.gd")
const Encounters=preload("res://game/encounters.gd")
const Continuum=preload("res://game/continuum.gd")
var reserve={}
var pending=[]
var next:=-1
var local=RandomNumberGenerator.new()

func plan(g,number:int):
	next=number
	pending.clear()
	var r=g.run
	var mode=Continuum.modifier(r,number) if r.endless else r.mutator
	var lineup=[]
	if (number==Continuum.LENGTH if r.endless else r.is_boss()):
		lineup.append(C.ZONES[r.zone()].boss)
		var friends=C.ZONES[r.zone()].foes.duplicate()
		if r.sector==0:friends=friends.slice(0,4)
		for i in posmod(r.stage_seed(763),3):friends.push_back(friends.pop_front())
		for phase in [2,3]:
			if phase==3:friends.push_back(friends.pop_front())
			lineup.append_array(friends.slice(0,phase+int(r.difficulty>0)))
	else:
		lineup=Encounters.composition(g,g.formation_size(number),number,mode)
	if mode=="split":
		for i in (3+r.sector)*2:lineup.append("hop")
	for kind in reserve:
		var pool=reserve[kind]
		while pool.size()>lineup.count(kind):pool.pop_back().queue_free()
		for i in pool.size():lineup.erase(kind)
	pending=lineup

func prepare(root,g):
	if g.wave_wait>0. and g.wave<g.wave_count and next!=g.wave+1:
		plan(g,g.wave+1)
	if pending.is_empty():return
	var kind=pending.pop_front()
	if not reserve.has(kind):reserve[kind]=[]
	local.seed=991
	var n=Entity.new()
	n.visible=false
	n.make(Bot.new(-1,kind,Vector3.ZERO,g.run,local,false,false))
	root.add_child(n)
	reserve[kind].append(n)

func take(root,e):
	if reserve.has(e.kind) and not reserve[e.kind].is_empty():
		var staged=reserve[e.kind].pop_back()
		staged.activate(e)
		return staged
	# Immediate restores and short countdowns can skip preparation.
	pending.erase(e.kind)
	var n=Entity.new()
	n.make(e)
	root.add_child(n)
	return n
