extends RefCounted

const C=preload("res://game/catalog.gd")
const REROLL=22
const SELL=6
const AID=49
const DEALS=["charm","gun","heal","heart"]
var state:Dictionary={}
var run
var gun_taken:=false
var accepting_from:=""
var pending:=""

func _init(current):
	run=current
	state={"left":0,"kind":"","options":[],"shop":[],"bought":[],"step":0,"spins":0,"heal":0,"bonus":0,"perfect":false,"screen":"play","ticket_delta":0,"refreshed":false}

func finish_room(event:Dictionary) -> String:
	state.bonus=event.tickets
	state.perfect=event.perfect
	run.cell().claimed=true
	if run.endless:
		# One charm on entry. The existing mid-cycle break now has a
		# finding and a choice at the bench. No extra intermission.
		state.step=run.endless_wave*7
		state.resupply=run.is_boss()
		state.workshop=run.endless_wave>1 and not run.is_boss()
		state.kind="keepsake" if run.is_boss() or run.endless_wave==1 else "charm"
		state.left=1 if run.endless_wave==1 else 2
		if run.is_boss():
			var hp=run.hp
			state.core=run.endless_wave<=25
			if state.core:run.heart()
			else:run.heal(22)
			state.heal=run.hp-hp
		return next_screen()
	if run.finished():
		state.screen="win"
		return "win"
	if run.is_boss() or run.reward=="heart":
		var old=run.hp
		run.heart()
		state.heal=run.hp-old
	state.kind="gun" if run.reward=="gun" else "charm"
	state.left=0 if run.reward in ["heart","standard","credits","gold"] else (2 if run.reward=="double" else 1)
	if run.is_boss() or run.clears==1:
		state.kind="keepsake"
		state.left=1
	return next_screen()

func service() -> String:
	if not run.is_safe():return "doors"
	var cell=run.cell()
	if run.is_shop():
		if not cell.shop.is_empty():restore(cell.shop)
		state.screen="shop"
		return next_screen()
	if cell.claimed:return "doors"
	if cell.kind=="archive":
		for room in run.cells:room.seen=true
		cell.claimed=true
		return "doors"
	if cell.kind=="clinic":
		if run.hp==run.max_hp:return "doors"
		state.heal=run.heal(48)
		cell.claimed=true
	return "doors"

func option(index:int) -> Dictionary:
	if index not in range(state.options.size()):return {}
	var token=state.options[index]
	if state.kind=="gun" and token.begins_with("mod/"):
		var parts=token.split("/")
		if parts.size()!=3:return {}
		return {"kind":"mod","id":parts[2],"weapon":parts[1]}
	return {"kind":state.kind,"id":token}

func draw(avoid:Array=[]) -> Array:
	if state.kind=="gun":return run.Draft.arsenal(run,state.step,avoid)
	return run.reward_options(state.kind,3,state.step,avoid)

func stock_choice(kind:String,seed_offset:int,avoid:Array=[]) -> String:
	var deck=run.reward_options(kind,1,seed_offset,avoid)
	if deck.is_empty() and kind=="charm":
		# A player without a pendant can eventually max every neutral item.
		# Medical stock remains finite and never grants a duplicate rank.
		return ""
	return deck[0] if not deck.is_empty() else ""

func stock_item(i:int,seed_offset:int,avoid:Array=[]) -> Dictionary:
	var kind=DEALS[i]
	var id=stock_choice(kind,seed_offset,avoid)
	if id.is_empty():return {"kind":"heal","id":"heart","price":AID}
	return {"kind":kind,"id":id,"price":76+run.sector*8 if i==0 else 67+run.sector*6}

func validate_stock():
	if state.shop.is_empty():return
	# Shops remember purchases across revisits. Never sell a finding
	# for a discarded charm or a weapon outside the current arsenal.
	if not 0 in state.bought and state.shop[0].kind=="charm" and not run.finding_allowed(state.shop[0].id):
		state.shop[0]=stock_item(0,65)
	if not 1 in state.bought and state.shop[1].id not in C.ARSENALS[run.hero]:
		state.shop[1]=stock_item(1,67)

func next_screen() -> String:
	pending=""
	accepting_from=""
	if state.left>0:
		if run.endless and state.left==1:
			if run.is_boss():state.kind="charm"
			elif state.get("workshop",false):state.kind="gun"
		state.step+=1
		state.spins=0
		state.options=draw()
		if state.options.is_empty():
			state.left-=1
			run.award_credits(SELL)
			return next_screen()
		if state.kind=="charm":run.last_offers=state.options.duplicate()
		state.screen="reward"
	elif run.is_shop() or state.get("resupply",false):
		state.screen="shop"
		if state.shop.is_empty():
			state.shop=[
				stock_item(0,65),
				stock_item(1,67),
				{"kind":"heal","id":"heart","price":AID},
				{"kind":"heart","id":"heart","price":126+run.sector*8}
			]
			remember_stock()
	else:
		state.screen="doors"
	return state.screen

func reroll_cost() -> int:
	if run.free_rolls>0:return 0
	return REROLL+state.spins*12+run.sector*5

func rolls_left() -> bool:
	if state.screen!="reward" or state.spins>=2:return false
	if state.kind=="keepsake":
		for id in C.KEEPSAKES:
			if id not in state.options and run.charm_rank(id)<C.MAX_RANK and (not run.charm_rank(id) or run.secondary!=""):return true
		return false
	if state.kind=="charm":
		for id in C.CHARMS:
			if run.finding_allowed(id) and run.rank(id)<C.max_rank(id) and id not in state.options and id not in C.PAIRS:return true
		return false
	return true

func roll() -> bool:
	if not rolls_left() or run.tickets<reroll_cost():return false
	run.tickets-=reroll_cost()
	if run.free_rolls>0:run.free_rolls-=1
	run.rerolls+=1
	state.spins+=1
	state.options=draw(state.options)
	if state.kind=="charm":run.last_offers=state.options.duplicate()
	return true

func skip() -> String:
	if state.screen=="reward":
		run.award_credits(SELL)
		state.left-=1
		return next_screen()
	if state.screen=="shop":
		state.screen="doors"
	return state.screen

func can_buy(index:int) -> bool:
	if state.screen!="shop" or index in state.bought or index>=state.shop.size() or index<0:
		return false
	var item=state.shop[index]
	if item.kind=="gun" and not run.can_carry(item.id):return false
	if item.kind=="heal" and run.hp==run.max_hp:return false
	if item.kind=="charm" and (not run.finding_allowed(item.id) or run.rank(item.id)>=C.max_rank(item.id)):return false
	return run.tickets>=item.price

func choose(index:int) -> String:
	if state.screen=="shop":
		if not can_buy(index):return "shop"
		var item=state.shop[index]
		if item.kind=="charm" and run.needs_swap(item.id):
			accepting_from="shop"
			pending=item.id
			state.screen="replace"
			return "replace"
		if item.kind=="gun" and run.weapons.size()>1:
			accepting_from="shop"
			pending=item.id
			state.screen="swap_gun"
			return "swap_gun"
		purchase(index)
		return "shop"
	if state.screen=="reward":
		if index<0 or index>=state.options.size():return "reward"
		var record=option(index)
		if record.is_empty():return "reward"
		var id=record.id
		if record.kind=="keepsake":
			if id not in C.KEEPSAKES:return "reward"
			if run.needs_charm_swap(id):
				accepting_from="reward"
				pending=id
				state.screen="swap_charm"
				return state.screen
			if not run.equip(id):return "reward"
		elif record.kind=="mod":
			if not run.fit(record.weapon,id):return "reward"
		elif record.kind=="gun":
			if gun_taken or not run.can_carry(id):return "reward"
			if run.weapons.size()>1:
				accepting_from="reward"
				pending=id
				state.screen="swap_gun"
				return "swap_gun"
			run.add_gun(id)
		else:
			if not run.finding_allowed(id):return "reward"
			if run.needs_swap(id):
				accepting_from="reward"
				pending=id
				state.screen="replace"
				return "replace"
			if not run.add_charm(id,"",true):return "reward"
		state.left-=1
		return next_screen()
	return state.screen

func purchase(index:int,remove:String=""):
	var item=state.shop[index]
	match item.kind:
		"heal":run.heal(32)
		"heart":run.heart()
		"gun":run.add_gun(item.id)
		"charm":
			if not run.add_charm(item.id,remove,true):return
	state.bought.append(index)
	run.tickets-=item.price
	run.purchases+=1
	remember_stock()

func stock_price() -> int:
	return 39+run.sector*9

func refresh_stock() -> bool:
	if state.screen!="shop" or state.get("refreshed",false) or run.tickets<stock_price():return false
	# A fresh pair of instruments. Medical supplies are finite for the visit.
	for i in 2:
		var record=state.shop[i]
		state.shop[i]=stock_item(i,79+i,[record.id])
		state.bought.erase(i)
	run.tickets-=stock_price()
	state.refreshed=true
	remember_stock()
	return true

func remember_stock():
	run.cell().shop={"state":state.duplicate(true),"pending":"","from":""}
	run.cell().shop.state.screen="shop"

func replace(index:int) -> String:
	if state.screen=="swap_charm":
		if not run.equip(pending,index):return state.screen
	elif state.screen=="swap_gun":
		if gun_taken or index not in range(run.weapons.size()) or not run.can_carry(pending):return state.screen
		run.slot=index
		if accepting_from=="shop":
			purchase(1)
			return cancel()
		run.add_gun(pending)
	elif state.screen=="replace":
		if index not in range(run.charms.size()):return state.screen
		var remove=run.charms.keys()[index]
		if accepting_from=="shop":
			purchase(0,remove)
			return cancel()
		if not run.add_charm(pending,remove,true):return state.screen
	else:return state.screen
	state.left-=1
	return next_screen()

func cancel() -> String:
	if state.screen in ["replace","swap_gun","swap_charm"]:
		state.screen=accepting_from
	pending=""
	accepting_from=""
	return state.screen

func checkpoint() -> Dictionary:
	return {"state":state.duplicate(true),"pending":pending,"from":accepting_from}

func restore(data:Dictionary):
	if data.is_empty():return
	state=data.state.duplicate(true)
	pending=data.pending
	accepting_from=data.from
	if state.screen in ["shop","replace","swap_gun"]:validate_stock()
	# Previously suspended, unpaid choices may predate character pools
	# or the two sockets. Keep purchases and reroll counts, redraw only
	# incompatible offers and return to the correct decision point.
	if run.loadout_rules==1:
		if state.screen=="replace" and not run.finding_allowed(pending):cancel()
		if state.screen=="swap_gun" and not run.can_carry(pending):cancel()
		if state.screen=="reward":
			for id in state.options:
				var stale=(state.kind=="charm" and not run.finding_allowed(id)) or (state.kind=="keepsake" and id not in C.KEEPSAKES)
				if stale or (state.kind=="gun" and not state.options.any(func(x):return x.begins_with("mod/"))):
					state.options=draw()
					break
