extends SceneTree
# Drive the actual shop UI and serialized checkpoints with a full loadout.
const Game=preload("res://game/main.gd")
const C=Game.C
var m
var q
var checks=0
var bad=0
var reloads=0

func _init():call_deferred("test")

func check(condition,note):
	checks+=1
	if not condition:
		print("FAIL ",note," [",m.phase,"]")
		bad+=1

func frame():
	q.update(.31)
	await RenderingServer.frame_post_draw

func point(id):
	for reg in q.regions:
		if reg.id==id and not reg.disabled:
			return q.get_global_transform_with_canvas()*(reg.bounds.get_center()*q.unit+q.origin)
	check(false,"missing control "+id)
	return Vector2.ZERO

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=code
	m._input(e)

func joy(code):
	var e=InputEventJoypadButton.new()
	e.pressed=true
	e.button_index=code
	m._input(e)

func hover(id):
	var e=InputEventMouseMotion.new()
	e.position=point(id)
	e.relative=Vector2(12,-5)
	m._input(e)
	check(q.hovered==id and not q.on_keys,"hover "+id)

func mouse_button(id,pressed,mask=0):
	var e=InputEventMouseButton.new()
	e.pressed=pressed
	e.position=point(id)
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=mask
	m._input(e)

func click(id):
	hover(id)
	mouse_button(id,true)
	mouse_button(id,false)

func check_offer_inputs(id):
	var screen=m.phase
	var proposal=m.offers.checkpoint().duplicate(true)
	var before=bag()
	q.age=.24
	hover(id)
	mouse_button(id,false)
	joy(JOY_BUTTON_A)
	joy(JOY_BUTTON_B)
	key(KEY_ENTER)
	mouse_button(id,true)
	q.update(.02)
	mouse_button(id,false)
	mouse_button(id,true,MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT)
	mouse_button(id,false)
	for code in [KEY_SPACE,KEY_R,KEY_1,KEY_2,KEY_W,KEY_D]:key(code)
	check(m.phase==screen and proposal==m.offers.checkpoint() and bag()==before,"no accidental action in "+screen)
	check(q.focus==id and not q.on_keys,"combat keys preserve mouse focus in "+screen)

func bag():
	var r=m.run
	return [r.tickets,r.purchases,r.hp,r.max_hp,r.slot,r.weapons,r.charms,r.charms.keys(),r.keepsake,r.keepsake_rank,r.secondary,r.secondary_rank,r.obtained,m.offers.state.bought].duplicate(true)

func checkpoint():
	var state=bag()
	var screen=m.phase
	var proposal=m.offers.checkpoint()
	m.home()
	await frame()
	m.profile.saved.clear()
	m.profile.read()
	check(m.profile.save_error=="" and m.profile.notice=="","healthy profile")
	check(m.profile.saved.get("phase")==screen,"trade saved")
	check(m.profile.saved.get("offer")==proposal,"offer saved")
	# Refresh the title after reading back from disk.
	await frame()
	click("continue")
	await frame()
	check(m.phase==screen and m.offers.checkpoint()==proposal,"resumed proposal")
	check(bag()==state,"restored credits and item order")
	reloads+=1

func research_ledgers():
	var a=m.profile.lab(0)
	var b=m.profile.lab(1)
	a.data=11
	b.data=17
	click("research")
	await frame()
	check(m.phase=="research" and m.lab_hero==0,"defaults to active specialist")
	click("lab_1")
	await frame()
	check(m.lab_hero==1 and m.selected_hero==0,"lab independent of deployment")
	click("invest_0")
	await frame()
	check(b.tech=={"vital":1} and b.data==12 and a.tech.is_empty() and a.data==11,"only chosen specialist invests")
	click("lab_0")
	await frame()
	click("invest_1")
	await frame()
	check(a.tech=={"power":1} and a.data==5 and b.tech=={"vital":1},"independent tree")
	click("back")
	await frame()
	check(m.phase=="home" and not q.enabled("lab_7"),"return to launch")

func rotating_kit():
	# Continue in the already visited service chamber. Returning through the
	# home screen must restore the exact offer and both fitted weapons.
	click("back")
	await frame()
	var r=m.run
	check(m.phase=="play" and r.pair()=="echoes","both sockets full")
	r.fit("fire","drive")
	var p=Game.Prizes.new(r)
	m.offers=p
	p.state.kind="keepsake"
	p.state.left=1
	p.state.options=["glass","jar","vial"]
	p.state.screen="reward"
	m.handle_offer("reward")
	await frame()
	check_offer_inputs("pick_1")
	var old=bag()
	click("pick_1")
	await frame()
	check(m.phase=="swap_charm" and bag()==old,"review without applying")
	check_offer_inputs("replace_1")
	await checkpoint()
	key(KEY_ESCAPE)
	await frame()
	check(m.phase=="reward" and bag()==old,"free cancellation")
	key(KEY_RIGHT)
	check(q.focus=="pick_1","arrow selects second offer")
	key(KEY_ENTER)
	await frame()
	check(m.phase=="swap_charm" and q.enabled("replace_1"),"second slot is selectable")
	await checkpoint()
	r=m.run
	var retained=r.rank("clover")
	var before=r.weapons.duplicate(true)
	click("replace_1")
	await frame()
	check(r.pendants()==["moth","jar"] and r.charm_rank("moth")==1,"replace second slot")
	check(r.rank("mint")==0 and r.rank("echoes")==0 and r.rank("clover")==retained and r.weapons==before,"no stale effects or weapon changes")
	check(q.known("pair_echoes") and q.known("pair_link") and q.known("echoes") and not q.known("link"),"career retains discoveries")
	check(m.profile.lab(0).tech=={"power":1} and m.profile.lab(1).tech=={"vital":1},"both labs restored")
	p=Game.Prizes.new(r)
	m.offers=p
	p.state.kind="gun"
	p.state.left=1
	m.handle_offer(p.next_screen())
	await frame()
	check(p.state.options.size()==3 and p.option(0).kind=="gun" and p.option(1).kind=="mod" and p.option(2).kind=="mod","one new weapon and two upgrades")
	var choice=p.option(2)
	var ix=r.weapon_index(choice.weapon)
	var untouched=r.weapons[1-ix].duplicate(true)
	var level=r.fitting(choice.id,choice.weapon)
	await checkpoint()
	r=m.run
	click("pick_2")
	await frame()
	check(r.fitting(choice.id,choice.weapon)==level+1 and r.weapons[1-ix]==untouched,"only target upgraded")
	check(q.known("mod_"+choice.id),"new fitting discovered")
	m.go("play")
	m.vm.version=-1
	m.g.invuln=300.
	for j in 35:m.step_game(1./60.,Vector2.ZERO,0)
	await frame()
	check(m.vm.chains.size()==2 and m.vm.chains[0].charm_id=="moth" and m.vm.chains[1].charm_id=="jar","first person charms updated")
	if "--snapshot" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.work/paired_swivels.png"))

func test():
	m=Game.new()
	m.testing=true
	m.scripted_inputs=true
	root.add_child(m)
	# Only the explicit m._input() calls below drive this offscreen pilot.
	m.set_process_input(false)
	m.set_process(false)
	q=m.menu
	m.profile.file_name="res://.work/transactions.sav"
	m.profile.memory_only=false
	await frame()
	await research_ledgers()
	m.mode="seed"
	m.seed_text="529887"
	m.deploy()
	var r=m.run
	check(r.tech("vital")==0 and r.tech("power")==1,"only active lab applies")
	r.add_gun("rail")
	r.equip("moth")
	r.equip("glass")
	for id in ["clover","twin","ball","lens","mint","shield","donut"]:
		for rank in C.max_rank(id):r.add_charm(id)
	r.tickets=900
	r.hp=60
	r.weapons[0].ammo=2
	for cell in r.cells:
		if cell.kind=="supply":
			r.enter_cell(cell.index,cell.links.keys()[0])
			break
	check(r.is_shop(),"found a station")
	m.enter_room()
	m.handle_offer(m.offers.service())
	m.offers.state.shop[0].id="echoes"
	m.offers.state.shop[1].id="fire"
	m.offers.remember_stock()
	m.save_now()
	await frame()
	var prices=m.offers.state.shop.duplicate(true)
	check_offer_inputs("pick_0")
	var snapshot=bag()
	for i in 2:
		var id="pick_"+str(i)
		var stage=["replace","swap_gun"][i]
		hover(id)
		await frame()
		check(bag()==snapshot,"preview free")
		click(id)
		await frame()
		check(m.phase==stage and m.offers.pending==prices[i].id and m.offers.accepting_from=="shop","awaiting trade")
		check_offer_inputs("replace_1")
		hover("replace_1")
		await frame()
		check(bag()==snapshot,"hover does not purchase")
		if i==0:joy(JOY_BUTTON_B)
		else:key(KEY_ESCAPE)
		await frame()
		check(m.phase=="shop" and bag()==snapshot,"cancel trade")
		hover(id)
		key(KEY_ENTER)
		await frame()
		check(m.phase==stage and bag()==snapshot,"keyboard offer")
		await checkpoint()
		click("back")
		await frame()
		check(m.phase=="shop" and bag()==snapshot,"cancel restored trade")
	for i in 2:
		var old=bag()
		click("pick_"+str(i))
		await frame()
		await checkpoint()
		if i==0:
			joy(JOY_BUTTON_DPAD_DOWN)
			check(q.focus=="replace_1","controller slot selection")
			joy(JOY_BUTTON_A)
		else:
			click("replace_0")
		await frame()
		check(m.phase=="shop" and m.run.purchases==i+1 and m.run.tickets==old[0]-prices[i].price,"pay once")
		if i==0:check(m.run.rank("echoes")==1 and m.run.rank("twin")==0 and m.run.charms.size()==7,"one ranked finding traded")
		else:check(m.run.gun()=="fire" and m.run.weapons[1].id=="rail","reserve replaced")
		await checkpoint()
		var bought=bag()
		click("pick_"+str(i))
		key(KEY_1+i)
		await frame()
		check(bag()==bought and m.phase=="shop","cannot purchase sold item")
	var cost=m.run.tickets
	var hp=m.run.hp
	click("pick_2")
	await frame()
	check(m.run.hp==hp+32 and m.run.tickets==cost-prices[2].price,"medkit separate")
	cost=m.run.tickets
	hp=m.run.max_hp
	click("pick_3")
	await frame()
	check(m.run.max_hp==hp+10 and m.run.tickets==cost-prices[3].price,"biogel separate")
	var fee=m.offers.stock_price()
	cost=m.run.tickets
	click("restock")
	await frame()
	check(m.run.tickets==cost-fee and m.offers.state.refreshed,"charged gear refresh")
	check(not q.enabled("restock"),"only one refresh per shop")
	m.run.tickets=0
	await frame()
	check(m.offers.state.bought==[2,3] and cost>fee,"medical goods stay sold")
	snapshot=bag()
	for i in 4:
		click("pick_"+str(i))
		await frame()
		check(m.phase=="shop" and bag()==snapshot,"unavailable item inspected without purchase")
	await checkpoint()
	await rotating_kit()
	m.audio.shutdown()
	await m.drain_audio()
	print("TRANSACTIONS ",checks-bad,"/",checks," with ",reloads," disk reloads")
	quit(1 if bad>0 else 0)
