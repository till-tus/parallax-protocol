extends SceneTree

const Game=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const Run=preload("res://game/run.gd")
const C=preload("res://game/catalog.gd")
const M=preload("res://game/manifestations.gd")

func _init():call_deferred("test")

func test():
	var args=OS.get_cmdline_user_args()
	var guardians="--boss" in args
	var m=Game.new()
	m.testing=true
	root.add_child(m)
	m.profile.config.quality=2
	m.profile.config.subtitles=false
	m.use_settings()
	for i in 12:await RenderingServer.frame_post_draw
	m.mode="seed"
	m.seed_text="374810"
	m.deploy()
	for z in 6:
		var r=Run.new()
		r.start(378210+z,z%8,0,false)
		r.itinerary[1]=z
		r.enter_sector(1)
		if guardians:
			for c in r.cells:
				if c.kind=="boss":
					r.enter_cell(c.index,2)
					break
		r.access(C.KEEPSAKES.keys())
		r.equip(C.KEEPSAKES.keys()[z%C.KEEPSAKES.size()])
		m.run=r
		m.vm.version=-1
		m.enter_room()
		var g=m.g
		g.started=true
		g.wave=1
		g.wave_count=1
		g.wave_wait=0.0
		g.invuln=600.0
		g.pos=Vector3(0,0,13.43)
		m.yaw=0
		m.pitch=-0.074
		var b=g.spawn(C.BOSS_IDS[z] if guardians else g.Encounters.UNIQUE[z],Vector3(0,0,5.9 if guardians else 8.19))
		if guardians:g.boss=b
		b.spawn=0.11
		b.cd=30
		var attacks=0
		var frame=0
		var fps=48
		var shotat=96 if z not in [0,3] else (80 if z==0 else 91)
		for i in 180:
			if i==36:
				g.Assault.windup(g,b,true)
				b.attack=M.NAMES[z]
				b.wind=0.8
				b.windup=0.8
				b.aim=g.body()
				attacks+=1
			m.step_game(1.0/fps,Vector2.ZERO,Sim.FIRE if i>=148 else 0)
			await RenderingServer.frame_post_draw
			if i in [31,shotat,128,165]:
				var image=root.get_texture().get_image()
				var prefix="boss" if guardians else "foe"
				if "--tag" in args:prefix=args[args.find("--tag")+1]
				image.save_png(ProjectSettings.globalize_path("res://.work/%s%d_%d.png"%[prefix,z,frame]))
				frame+=1
		print("chamber ",z," ",b.kind," attack cycles ",attacks)
	m.audio.shutdown()
	await m.drain_audio()
	quit()
