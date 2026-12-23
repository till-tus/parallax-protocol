extends SceneTree
# Exercise real offer, replacement and re-entry paths with changing wallets,
# full inventories, free samples and restored mid-purchase checkpoints.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Prizes=preload("res://game/prizes.gd")
const Profile=preload("res://game/profile.gd")
var checks:=0
var bad:=0
var cases:=0
var seed_number=0
var stage=0
var r
var p
var profile

func ok(test,why):
	checks+=1
	if test:return
	bad+=1
	if bad<12:printerr("FAIL ",seed_number," floor ",stage," ",why)

func resume():
	var expected=r.for_save()
	var selection=p.checkpoint()
	var g=Sim.new(r)
	profile.save_room(g,.27,-.32,p.state.screen,selection)
	var readback=profile.restore()
	ok(readback!=null,"reload")
	if not readback:return
	r=readback.run
	p=Prizes.new(r)
	p.restore(profile.saved.offer)
	ok(expected==r.for_save(),"run round trip")
	ok(p.checkpoint()==selection,"pending offer round trip")

func buy(index:int):
	var item=p.state.shop[index]
	var money=r.tickets
	var hp=r.hp
	var capacity=r.max_hp
	var before=r.purchases
	var old=r.rank(item.id)
	var guns=r.weapons.duplicate(true)
	var replace_gun=index==1 and guns.size()==2
	var swap=index==0 and r.needs_swap(item.id)
	ok(p.can_buy(index),"stock available "+str(index))
	if replace_gun or swap:
		var screen="swap_gun" if replace_gun else "replace"
		ok(p.choose(index)==screen,"open "+screen)
		ok(r.tickets==money and p.pending==item.id and r.purchases==before,"no early payment")
		ok(p.replace(-1)==screen and p.replace(903)==screen,"invalid selection")
		ok(p.cancel()=="shop" and p.pending.is_empty() and r.tickets==money,"free cancellation")
		p.choose(index)
		resume()
		ok(not p.refresh_stock() and not p.roll(),"no refresh inside swap")
		ok(p.replace(1)=="shop" and p.pending=="","replacement accepted")
	else:ok(p.choose(index)=="shop","direct purchase")
	ok(r.purchases==before+1 and r.tickets==money-item.price,"exact charge")
	match item.kind:
		"charm":ok(r.rank(item.id)==mini(C.max_rank(item.id),old+(2 if stage>=2 else 1)) and r.charms.size()<=7,"finding equipped")
		"gun":ok(r.gun()==item.id and r.weapons[0].id==guns[0].id,"weapon changed")
		"heal":ok(r.hp==mini(capacity,hp+32) and r.max_hp==capacity,"medkit restores")
		"heart":ok(r.max_hp==capacity+10 and r.hp==mini(capacity+10,hp+22),"biogel separate")
	var after=r.for_save()
	ok(not p.can_buy(index) and p.choose(index)=="shop" and r.for_save()==after,"sold once")

func shop(c):
	cases+=1
	r.equip("vial")
	r.equip("micro")
	r.enter_cell(c.index,c.links.keys()[0])
	p=Prizes.new(r)
	ok(p.service()=="shop" and p.state.shop.size()==4,"shop")
	ok(not p.can_buy(2),"full health lock")
	for id in ["wing","fuse","coolant","star","ice","mass","pulse"]:r.add_charm(id)
	for id in C.ARSENALS[r.hero]:
		if id!=p.state.shop[1].id and r.can_carry(id):
			r.add_gun(id)
			break
	r.hp=15
	r.tickets=0
	for i in range(-1,5):
		ok(not p.can_buy(i) and p.choose(i)=="shop" and r.tickets==0,"cannot overdraw")
	ok(not p.refresh_stock(),"cannot overdraft for stock")
	r.tickets=2000
	buy(0)
	buy(1)
	buy(2)
	buy(3)
	resume()
	var was=p.state.shop.duplicate(true)
	var balance=r.tickets
	ok(p.refresh_stock(),"new pair")
	ok(r.tickets==balance-(39+stage*9),"refresh charged once")
	ok(p.state.shop[0].id!=was[0].id and p.state.shop[1].id!=was[1].id,"fresh items")
	ok(p.state.bought==[2,3],"medical supplies stay sold")
	buy(1)
	buy(0)
	var bought=p.state.shop.duplicate(true)
	var money=r.tickets
	var purchases=r.purchases
	ok(not p.refresh_stock() and p.skip()=="doors","one refresh only")
	var address=r.at
	var next=r.choices[0].target
	r.cells[next].cleared=true
	ok(r.advance(0) and r.transit(address),"physical exit then map travel")
	p=Prizes.new(r)
	ok(p.service()=="shop" and p.state.shop==bought,"same stock on re-entry")
	ok(p.state.refreshed and not p.refresh_stock(),"refresh lock survives")
	for i in 4:ok(not p.can_buy(i) and p.choose(i)=="shop","sale survives")
	ok(r.tickets==money and r.purchases==purchases,"no duplicate credits")

func services(c):
	r.enter_cell(c.index,c.links.keys()[0])
	p=Prizes.new(r)
	if c.kind=="clinic":
		ok(p.service()=="doors" and not c.claimed,"clinic saved when at max HP")
		r.hp=1
		ok(p.service()=="doors" and r.hp==49 and c.claimed,"clinic heal")
		p=Prizes.new(r)
		ok(p.service()=="doors" and r.hp==49,"clinic not repeatable")
	elif c.kind=="archive":
		ok(p.service()=="doors" and c.claimed and r.cells.all(func(room):return room.seen),"sector scan")
		var n=r.tickets
		ok(p.state.options.is_empty(),"no archive draft")
		p=Prizes.new(r)
		ok(p.service()=="doors" and r.tickets==n,"no salvage on revisit")

func samples():
	r=Run.new()
	r.start(seed_number,1,0,false,0,{"fortune":1})
	r.enter_sector(stage)
	r.clears=5
	r.equip("jar")
	r.reward="double"
	p=Prizes.new(r)
	var evt=r.secure_chamber(false,[])
	ok(p.finish_room(evt)=="reward" and p.state.left==2,"two findings")
	var before=p.state.options.duplicate()
	var credits=r.tickets
	ok(p.roll() and p.state.options!=before and r.tickets==credits and r.free_rolls==0,"free roll first")
	var cost=p.reroll_cost()
	r.tickets=cost-1
	ok(not p.roll() and r.tickets==cost-1,"reject unaffordable")
	r.tickets=cost
	ok(p.roll() and r.tickets==0 and not p.rolls_left() and not p.roll(),"paid second draw")
	var pick=p.state.options[0]
	ok(p.choose(0)=="reward" and r.rank(pick)==mini(C.max_rank(pick),2 if stage>=2 else 1) and p.state.left==1 and p.state.spins==0,"second draft")
	ok(p.skip()=="doors" and r.tickets==Prizes.SELL,"only salvage second")
	ok(p.skip()=="doors" and r.tickets==Prizes.SELL,"skip idempotent")
	r=Run.new()
	r.start(seed_number,2,0,true,0,{"vital":4,"power":6,"fortune":2})
	ok(r.research=={} and r.gilded.is_empty(),"daily baseline")
	for i in 3:r.equip("micro")
	p=Prizes.new(r)
	p.state.kind="keepsake"
	p.state.left=1
	r.tickets=1000
	p.next_screen()
	ok("micro" not in p.state.options and p.state.options.size()==3,"max rank hidden")
	var first=p.state.options.duplicate()
	ok(p.rolls_left() and p.roll() and p.state.options.any(func(id):return id not in first),"reroll offers a new charm")
	ok(p.choose(0)=="doors" and r.keepsake_rank==3 and r.secondary_rank==1,"fill open slot before replacing")

func _init():
	profile=Profile.new()
	profile.memory_only=true
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if not args.is_empty() else 22
	for i in count:
		seed_number=104071+71*i
		for sector in C.SECTORS:
			stage=sector
			samples()
			for kind in ["supply","archive","clinic"]:
				r=Run.new()
				r.start(seed_number,(sector+i)%8,0,false)
				r.enter_sector(sector)
				profile.begin_run()
				for c in r.cells:
					if c.kind!=kind:continue
					if kind=="supply":shop(c)
					else:services(c)
					break
	print("ECONOMY ",checks-bad,"/",checks," across ",cases," shops and ",count*5," double drafts")
	quit(1 if bad>0 else 0)
