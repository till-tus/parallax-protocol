extends SceneTree
# Drop interrupted writes and invalid data into an isolated fixture directory.
const P=preload("res://game/profile.gd")
const R=preload("res://game/run.gd")
const G=preload("res://game/combat.gd")
var n=0
var bad=0
var folder=""

func expect(ok,msg):
	n+=1
	if not ok:
		bad+=1
		printerr("FAIL ",msg)

func bytes(path):
	var f=FileAccess.open(path,FileAccess.READ)
	var array=f.get_buffer(f.get_length())
	f.close()
	return array

func read_var(path):
	var f=FileAccess.open(path,FileAccess.READ)
	var data=f.get_var(false)
	f.close()
	return data

func put(path,value):
	var f=FileAccess.open(path,FileAccess.WRITE)
	if value is PackedByteArray:f.store_buffer(value)
	else:f.store_var(value,false)
	f.close()

func profile(key):
	var p=P.new()
	p.file_name=folder+key+".sav"
	return p

func _init():
	folder="res://.work/recovery_%s/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(folder)
	var p=profile("gold")
	p.begin_run()
	var r=R.new()
	r.start(533728,1,1,false)
	r.kills=105
	r.clears=8
	r.perfects=22
	r.equip("moth")
	r.equip("vial")
	r.charms={"twin":1,"shoe":2,"cavity":1}
	var g=G.new(r)
	g.emit_fx=false
	for i in 200:
		g.step(.016,Vector2(.6,.11),Vector3.FORWARD,G.FIRE if i>164 else 0)
	p.save_room(g,.41,.62,"play",{})
	var raw=bytes(p.file_name)
	var data=read_var(p.file_name)
	var legacy=data.duplicate(true)
	legacy.settings.erase("fps_limit")
	legacy.settings.erase("limit_background")
	legacy.settings.erase("world_scale")
	legacy.settings.vsync=false
	var resumed=profile("before_limiter")
	put(resumed.file_name,legacy)
	resumed.read()
	expect(resumed.config.fps_limit==0 and resumed.config.limit_background and not resumed.config.vsync and resumed.config.world_scale==0,"prior settings get display defaults")
	expect(resumed.saved==p.saved and resumed.restore()!=null and resumed.stats==p.stats,"prior suspended combat survives")
	for cap in [-1,1,29,30,60,162,240,360,361,100000]:
		legacy.settings.fps_limit=cap
		put(resumed.file_name,legacy)
		resumed.read()
		expect(resumed.config.fps_limit==(cap if cap>=30 and cap<=360 else 0) and resumed.saved==p.saved,"safe cap "+str(cap))
	var q=profile("new")
	q.read(p.file_name)
	expect(not q.notice.is_empty() and q.saved.state.code==r.code,"first import")
	expect(q.stats==p.stats and q.config==p.config,"all fields")
	expect(FileAccess.file_exists(q.file_name) and bytes(p.file_name)==raw,"new copy leaves preview alone")
	q.config.fov=65.
	q.write()
	var again=profile("new")
	again.read(p.file_name)
	expect(again.notice.is_empty() and again.config.fov==65.,"future launches ignore older previews")
	for i in 14:
		var old=profile("fallback_"+str(i))
		var path=old.file_name
		put(path+".backup",raw)
		var broken=data.duplicate(true)
		match i:
			0:broken={}
			1:broken=raw.slice(0,77)
			2:broken=raw.slice(0,raw.size()-4)
			3:broken.run.bots[0].kind="obsolete"
			4:broken.run.state.weapons[0].id="unknown"
			5:broken.run.phase="shop"
			6:broken.run.state.cells[0].links[1]=1001
			7:broken.stats.wins="invalid"
			8:broken.run.state.at=-1
			9:broken.run.state.keepsake="unknown"
			10:broken.stats=1
			11:broken.settings.quality="high"
			12:broken.run.state.hp=0
			13:broken.run.combat.pos=Vector3(NAN,0,1)
		put(path,broken)
		old.read()
		expect(not old.notice.is_empty(),"fallback "+str(i))
		expect(old.restore()!=null and old.saved.state.code==r.code,"restored "+str(i))
		expect(old.stats==p.stats,"bank "+str(i))
		expect(bytes(path+".backup")==raw,"good backup retained "+str(i))
		var copy=profile("fallback_"+str(i))
		copy.read()
		expect(copy.saved==old.saved and copy.notice.is_empty(),"promoted clean file "+str(i))
	var pending=profile("pending")
	put(pending.file_name+".new",raw)
	pending.read()
	expect(not pending.saved.is_empty() and FileAccess.file_exists(pending.file_name),"promote complete staging data")
	var damaged=profile("missing")
	data.run.bots[0].kind="illegal"
	put(damaged.file_name,data)
	damaged.read()
	expect(damaged.saved.is_empty() and damaged.stats==p.stats and not damaged.notice.is_empty(),"salvage valid permanent data")
	var current=p.lab(r.hero).data
	var kills=p.stats.kills
	p.finish(r,false,"Run retired")
	for i in 5:
		p.finish(r,false,"Run retired")
		p.credit(r)
		p.save_room(g,.0,.0,"play",{})
	expect(p.lab(r.hero).data==current and p.stats.kills==kills and p.stats.records.size()==1,"settling is idempotent")
	expect(p.saved.is_empty() and p.stats.defeats==1,"retired run cannot return")
	print("Recovery ",n-bad,"/",n," tests. Fixture ",folder)
	quit(1 if bad>0 else 0)
