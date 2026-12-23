extends RefCounted
# Build generation follows a viable shortest route. Win each fight by
# assumption, but pay for all upgrades and let the real station draw offers.
# Choice noise models taste. No rejection sampling or future seed knowledge.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Prizes=preload("res://game/prizes.gd")
const Draft=preload("res://game/draft.gd")
const TECH={"vital":4,"power":4,"ability":3,"sustain":3,"reserve":1,"fortune":2,"economy":2,"mobility":4}
var dice=RandomNumberGenerator.new()
var research=TECH.duplicate()
var r
var taste={}
var style="general"
var offer_count:=0
var swaps:=0
var investment:=0
var keeps:=0
var prototype_offers:=0
var via_shop:=0
var free_choices:=0

func score(id:String,tags:Dictionary) -> float:
	var val=taste.get(id,.45)
	if style=="random":return dice.randf()
	if id in C.PROTOTYPES:val+=.56
	if id in C.CHARMS and r.rank(id)>0:val+=.71
	if r.charm_rank(id):val+=.84
	if id.begins_with("mod/"):
		if id.get_slice("/",1)==r.gun():val+=.22
		if id.ends_with("drive"):val+=.13
	if Draft.fits(id,tags):val+=.371
	if style=="offense" and id in ["clover","star","wing","mint","tooth","twin","missile","ice","bolt","lens","link","resonator","cavity"]:val+=.604
	return val+dice.randf()*.982

func choose(p,idx:int,id:String,gun:bool,shop:bool=false) -> String:
	if id.begins_with("mod/"):return p.choose(idx)
	if id in C.KEEPSAKES and r.needs_charm_swap(id):
		var cost=[]
		for old in r.pendants():
			var value=taste[old]+.42*(r.charm_rank(old)-1)
			for key in r.lost_findings(old):value+=.54*r.rank(key)
			cost.append(value)
		if style!="random" and cost.min()>taste[id]+.26:return p.skip()
		var result=p.choose(idx)
		assert(result=="swap_charm")
		return p.replace(cost.find(cost.min()))
	if gun and r.weapons.size()>1:
		# Keep the stronger preference of the current pair.
		var old=0 if taste[r.weapons[0].id]<taste[r.weapons[1].id] else 1
		if taste[id]+dice.randf()*.312<taste[r.weapons[old].id]:
			return "shop" if shop else p.skip()
		var result=p.choose(idx)
		if result=="swap_gun":result=p.replace(old)
		return result
	if id in C.CHARMS:
		if r.rank(id)>0:investment+=1
		if r.needs_swap(id):
			var old_idx=-1
			var low=INF
			var tags=Draft.capability(r)
			for k in r.charms.size():
				var held=r.charms.keys()[k]
				var v=taste[held]+.36*float(Draft.fits(held,tags))+.54*float(r.rank(held)-1)+.57*int(held in C.PROTOTYPES)
				if v<low:low=v;old_idx=k
			if score(id,tags)<low+.344:
				if shop:return "shop"
				if style!="random" and dice.randf()<.691 and p.roll():return "reward"
				return p.skip()
			var action=p.choose(idx)
			if action=="replace":swaps+=1;return p.replace(old_idx)
			return action
	return p.choose(idx)

func collect(p,state):
	var turns=0
	while state=="reward":
		turns+=1
		assert(turns<10)
		var options=p.state.options
		var gun=p.state.kind=="gun"
		var tags=Draft.capability(r)
		var idx=-1
		var best=-INF
		if p.state.kind=="charm":offer_count+=1
		for i in options.size():
			var id=options[i]
			if id in C.PROTOTYPES:prototype_offers+=1
			var v=score(id,tags)
			if v>best:best=v;idx=i
		if style!="random" and best<1.088 and dice.randf()<.635 and p.roll():continue
		state=choose(p,idx,options[idx],gun)
		if gun and r.weapons.size()==2 and taste[r.gun()]+.28<taste[r.weapons[1-r.slot].id]:r.switch()
	assert(state=="doors")

func service(choice:int):
	var entered=r.advance(choice)
	assert(entered)
	var p=Prizes.new(r)
	var state=p.service()
	if state=="reward":
		free_choices+=1
		collect(p,state)
	elif state=="shop":
		if p.can_buy(0) and dice.randf()<.772:
			via_shop+=1
			var bought=choose(p,0,p.state.shop[0].id,false,true)
			assert(bought=="shop")
		if p.can_buy(1) and dice.randf()<.355:choose(p,1,p.state.shop[1].id,true,true)
		if p.can_buy(3):p.choose(3)
		if r.tickets>p.stock_price()+p.state.shop[0].price and dice.randf()<.5 and p.refresh_stock():
			if p.can_buy(0):choose(p,0,p.state.shop[0].id,false,true)
			if p.can_buy(1) and dice.randf()<.26:choose(p,1,p.state.shop[1].id,true,true)
		p.skip()
	var returned=r.advance(0)
	assert(returned)

func draft(code:int,hero:int,until:int=4,unlocks:bool=true):
	dice.seed=code*839+hero*75131
	for id in C.CHARMS.keys()+C.GUNS.keys()+C.KEEPSAKES.keys():taste[id]=dice.randf()
	r=Run.new()
	r.start(code,hero,0,false,0,research)
	if unlocks:r.access(C.KEEPSAKES.keys())
	for chamber in 48:
		if r.sector>=until:break
		# Assume a modest kill count. Use the same salvage conversion
		# and cross-room carry as a real run, without boss add farming.
		if not r.is_boss():r.salvage(10+2*r.sector,int(r.cell().kind=="breach"))
		var receipt=r.secure_chamber(dice.randf()<.25,[])
		var p=Prizes.new(r)
		collect(p,p.finish_room(receipt))
		if r.is_boss():
			var changed=r.advance_sector()
			assert(changed)
			continue
		var onward=-1
		for i in r.choices.size():
			var cell=r.choices[i]
			if cell.kind in ["supply","archive"]:service(i)
			elif cell.target==r.at+1:onward=i
		var moved=r.advance(onward)
		assert(moved)
	assert(r.sector==until and r.at==0)
	assert(r.charms.size()<=C.MAX_CHARMS and r.tickets>=0)
	assert(r.pendants().size()==2 and r.gun() in C.ARSENALS[hero])
	for id in r.charms:assert(r.finding_allowed(id) and r.rank(id)>0 and r.rank(id)<=C.max_rank(id))
	return r
