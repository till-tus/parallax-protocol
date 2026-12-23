extends SceneTree
# Usage: -- 1000 0 trial general 4
# Start is an integer offset into a permutation of the six-digit seed range.
const C=preload("res://game/catalog.gd")
const Route=preload("res://tests/build_route.gd")
const Gauntlet=preload("res://tests/gauntlet.gd")

func _init():
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if args.size()>0 else 10
	var start=int(args[1]) if args.size()>1 else 0
	var tag=args[2] if args.size()>2 else "builds"
	var style=args[3] if args.size()>3 else "general"
	var stage=int(args[4]) if args.size()>4 else 4
	var n=0
	var bosses=0
	var packs=0
	var bad=0
	var elapsed=Time.get_ticks_msec()
	var f=FileAccess.open("res://.work/"+tag+".jsonl",FileAccess.WRITE)
	for i in range(start,start+count):
		var seed_number=100000+posmod(81929*i+317361,900000)
		var hero=posmod(i*5+int(i/8),8)
		if "starters" in args:hero=hero%4
		var route=Route.new()
		route.style=style
		if "max" in args:
			for spec in C.RESEARCH:route.research[spec.id]=spec.cost.size()
		if "fresh" in args:route.research={}
		var r=route.draft(seed_number,hero,stage,"starters" not in args)
		var trial=Gauntlet.examine(r,stage)
		if trial.both:n+=1
		bosses+=int(trial.boss.met)
		packs+=int(trial.crowd.met)
		if trial.boss.dealt<=0 or trial.crowd.dealt<=0 or r.sector!=stage or r.charms.size()>7:
			bad+=1
			if bad<=5:printerr("FAIL seed ",seed_number," gun ",r.gun()," result ",trial)
		var record={"seed":seed_number,"hero":hero,"weapon":r.gun(),"research":r.charms,"id":r.keepsake,"rank":r.keepsake_rank,"second":r.secondary,"second_rank":r.secondary_rank,"pair":r.pair(),"mods":r.weapons[r.slot].mods,"credits":r.tickets,"chambers":r.clears,"offers":route.offer_count,"rerolls":r.rerolls,"prototypes":route.prototype_offers,"swaps":route.swaps,"shops":route.via_shop,"archives":route.free_choices,"test":trial}
		f.store_line(JSON.stringify(record))
		if i==start:print("Control HP ",trial.crowd.hp," and ",trial.boss.hp,". ",Gauntlet.LIMIT," seconds per scenario.")
		if (i-start)%500==499:
			f.flush()
			print("After ",i-start+1,": ",n," builds qualifying, ",(Time.get_ticks_msec()-elapsed)*.001," s")
	f.close()
	print("Routes ",count," failures ",bad," pack ",packs," guardian ",bosses," both ",n," (",snappedf(100.*n/count,.001),"%) style ",style," sector ",stage+1," measured ",(Time.get_ticks_msec()-elapsed)*.001,"s")
	quit(1 if bad>0 else 0)
