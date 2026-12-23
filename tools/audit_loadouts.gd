extends SceneTree
# Run as an external script with --main-pack pointing at a release executable.
# Read the sampled builds and the two portable campaign datasets. Resolve the
# catalog from the executable so a stale package cannot certify fresh samples.
const C=preload("res://game/catalog.gd")
const Run=preload("res://game/run.gd")
var failures:=0
var count:=0
var carried:=0
var prototypes:=0
var neutral:=0
var acquired={}
var pairs={}
var crew={}
var guns={}
var mods={}
var held={}

func require(condition,reason):
	if condition:return
	failures+=1
	if failures<=10:printerr("FAIL ",reason)

func validate(seed_id,hero,weapon,first,level,second,other_level,pair,items):
	count+=1
	if hero not in range(C.HEROES.size()):
		require(false,"unknown specialist on seed "+str(seed_id))
		return
	var prefix=str(seed_id)+" / "+C.HEROES[hero].name+" / "
	crew[hero]=true
	guns[weapon]=true
	require(weapon in C.ARSENALS[hero],prefix+"ineligible weapon "+str(weapon))
	var r=Run.new()
	if first!="":
		for n in level:require(r.equip(first),prefix+"primary charm")
	if second!="":
		for n in other_level:require(r.equip(second),prefix+"secondary charm")
	require(r.keepsake==first and r.keepsake_rank==level,prefix+"primary rank")
	require(r.secondary==second and r.secondary_rank==other_level,prefix+"secondary rank")
	require(pair==r.pair(),prefix+"inconsistent pair "+pair)
	if pair!="":pairs[pair]=true
	require(items.size()<=C.MAX_CHARMS,prefix+"overfull loadout")
	for id in items:
		carried+=1
		acquired[id]=true
		require(r.finding_allowed(id),prefix+"ineligible finding "+id)
		require(int(items[id])==items[id] and int(items[id]) in range(1,C.max_rank(id)+1),prefix+"invalid rank "+id)
		if id in C.NEUTRAL:neutral+=1
		if id in C.PAIRS:
			require(id==pair and items[id]==1,prefix+"wrong prototype")
			prototypes+=1

func drafts(folder:String,stem:String):
	var seeds={}
	for i in 8:
		var file=FileAccess.open(folder.path_join(stem+str(i)+".jsonl"),FileAccess.READ)
		if not file:
			require(false,"missing sample batch "+str(i))
			continue
		while file.get_position()<file.get_length():
			var line=file.get_line()
			if line.is_empty():continue
			var row=JSON.parse_string(line)
			if not row is Dictionary:
				require(false,"invalid sample line")
				continue
			require(not seeds.has(row.seed),"duplicate build seed")
			seeds[row.seed]=true
			require(row.pair!="" and row.credits>=0,"missing pair or negative balance")
			for key in row.mods:
				mods[key]=true
				require(key in C.FITTINGS and int(row.mods[key])==row.mods[key] and int(row.mods[key]) in [1,2,3],"invalid fitting "+key)
			validate(int(row.seed),int(row.hero),row.weapon,row.id,int(row.rank),row.second,int(row.second_rank),row.pair,row.research)
			if row.pair in row.research:held[row.pair]=true
		file.close()
	require(seeds.size()==24000,"expected 24,000 unique builds")
	require(crew.size()==8 and guns.size()==12 and mods.size()==4,"coverage of crew, arms and fittings")
	require(pairs.size()==10 and held.size()==10 and acquired.size()==39,"coverage of pairs and attainable findings")
	print("LATE BUILDS ",count," / ",carried," findings including ",neutral," general and ",prototypes," prototypes. All ",held.size()," prototypes held at least once.")

func name_id(value):
	return "" if value=="-" else value

func campaigns(file_name:String,expected:int):
	var file=FileAccess.open(file_name,FileAccess.READ)
	if not file:
		require(false,"missing summary "+file_name)
		return
	var start=count
	var columns=file.get_csv_line()
	var heroes={}
	for i in C.HEROES.size():heroes[C.HEROES[i].name]=i
	while file.get_position()<file.get_length():
		var row=file.get_csv_line()
		if row.size()==1:continue
		if row.size()!=columns.size():
			require(false,"bad column count")
			continue
		var data={}
		for j in row.size():data[columns[j]]=row[j]
		var items={}
		for entry in data.findings.split(" ",false):
			items[entry.get_slice("=",0)]=int(entry.get_slice("=",1))
		require(int(data.mods) in range(13),"impossible fitting count")
		validate(data.seed,heroes.get(data.hero,-1),data.gun,name_id(data.pendant),int(data.tier),name_id(data.other),int(data.stier),name_id(data.pair),items)
	file.close()
	require(count-start==expected,file_name+" attempts")
	print("CAMPAIGNS ",file_name.get_file()," / ",count-start," attempts")

func _init():
	var args=OS.get_cmdline_user_args()
	if args.size() not in [2,3]:
		printerr("Supply raw sample folder, batch prefix and folder containing Careers.csv and Rotation.csv.")
		quit(1)
		return
	drafts(args[0],args[1])
	if args.size()==3:
		campaigns(args[2].path_join("Careers.csv"),1920)
		campaigns(args[2].path_join("Rotation.csv"),384)
	print("KIT AUDIT ",count," loadouts, ",carried," findings, ",pairs.size()," pairs, ",mods.size()," fitting types, ",failures," failures")
	quit(1 if failures else 0)
