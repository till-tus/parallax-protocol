extends SceneTree
# Drive a pair of full game scenes over real loopback sockets. No user saves.
const Main=preload("res://game/main.gd")
var games=[]
var failed:=0
var count:=0
var capture:=false

func _init():call_deferred("test")

func check(ok,note):
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL ",note)

func frame():
	for m in games:m._process(1./60.)
	await process_frame

func deployed():
	for m in games:
		if not m.g or m.loading.visible:return false
	return true

# Loading can finish on different render frames. Before forcing a room
# clear or a wipe, apply pending input up to the exact same simulation
# tick on both machines. No fabricated snapshots belong on the wire.
func align_fixture():
	var target=maxi(games[0].lan.team.frames,games[1].lan.team.frames)
	for m in games:
		for i in 30:
			if m.lan.team.frames==target:break
			m.lan.poll()
			var pair=m.lan.take()
			if pair.is_empty():await process_frame
			else:m.lan.apply_pair(m,pair)
		check(m.lan.team.frames==target,"synchronized fixture tick")

func photo(id:String):
	if not capture:return
	for m in games:m.menu.update(1.)
	for i in 4:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.work/lan-"+id+".png")

func test():
	capture="--capture" in OS.get_cmdline_user_args()
	for i in 2:
		var m=Main.new()
		m.testing=true
		m.scripted_inputs=true
		root.add_child(m)
		m.set_process(false)
		m.loading=Main.Loading.new()
		m.overlay.add_child(m.loading)
		m.loading.hide()
		m.profile.config.quality=0
		if i==1:m.profile.config.motion=0.
		m.use_settings()
		games.append(m)
		if i==0:await photo("home")
		m.act("lan")
		m.act("hero_"+str(i))
		m.act("tier_"+str(i))
		m.act("deploy")
		check(m.phase=="lan","lobby")
		if i==0:
			await photo("lobby")
			m.act("host")
			await photo("host")
		else:
			for c in "127.0.0.1":
				var e=InputEventKey.new()
				e.pressed=true
				e.unicode=c.unicode_at(0)
				e.physical_keycode=e.unicode
				m._input(e)
			check(m.lan.address=="127.0.0.1","IP entry")
			m.act("join")
	var a=games[0]
	var b=games[1]
	var saw_loading=false
	for i in 460:
		await frame()
		if a.loading.visible or b.loading.visible:saw_loading=true
		if deployed():break
	check(saw_loading and deployed(),"both LAN worlds ready before reveal")
	check(a.g and b.g,"connected "+a.lan.error+" / "+b.lan.error)
	if deployed():
		check(a.run.code==b.run.code and b.run.difficulty==0 and a.g.partner().run.hero==1,"host seed and difficulty")
		check(a.world.teammate!=null and b.world.teammate!=null,"teammate models")
		var remote_dash=false
		var stray_effect=false
		for i in 155:
			if i==42:b.play_action("dash")
			if i==98:a.play_action("dash")
			for m in games:
				m.buttons|=Main.Sim.FIRE
				if i==25:m.play_action("power")
			await frame()
			var peer=a.world.teammate
			if peer.trail.visible and peer.mesh.material_overlay and a.g.partner().dash_left>0.:remote_dash=true
			if b.world.teammate.trail.visible or b.world.teammate.mesh.material_overlay:stray_effect=true
			if a.g.dash_left>0. and (peer.trail.visible or peer.mesh.material_overlay):stray_effect=true
		check(remote_dash,"observer sees the other pilot's dash")
		check(a.g.dashes_used>0 and not stray_effect,"no self trail or blur, no effects at zero motion")
		check(a.run.shots>0 and b.run.shots>0 and a.lan.team.frames>120,"live inputs")
		if capture:
			a.hide()
			a.overlay.hide()
			b.camera.current=true
			var view=b.g.eye().direction_to(b.g.partner().body())
			b.yaw=atan2(-view.x,-view.z)
			b.pitch=asin(view.y)
			b.present_frame(.016)
			await photo("game")
		a.pause_game()
		for i in 12:await frame()
		var t=b.g.time
		for i in 15:await frame()
		check(t==b.g.time and a.phase=="pause","shared pause")
		a.back()
		for i in 15:await frame()
		check(b.g.time>t,"resume")
		await align_fixture()
		for m in games:
			var lead=m.lan.team.players[0]
			lead.bots.clear()
			lead.wave=lead.wave_count
			lead.wave_wait=0.
		for i in 80:await frame()
		check(a.phase=="reward" and b.phase=="reward","both see choices")
		a.act("pick_0")
		for i in 6:await frame()
		check(a.phase=="play" and b.phase=="reward","separate decisions")
		b.act("pick_1")
		for i in 9:await frame()
		check(a.run.keepsake==b.g.partner().run.keepsake and b.run.keepsake==a.g.partner().run.keepsake and b.phase=="play","mirrored builds")
		for m in games:
			var lead=m.lan.team.players[0]
			lead.pos=lead.arena.gates[0]
		a.interact()
		for i in 14:await frame()
		check(a.run.at!=0 and a.run.at==b.run.at,"shared travel")
		b.pause_game()
		b.act("retire")
		b.act("confirm")
		for i in 15:await frame()
		check(a.phase=="lost" and b.phase=="lost" and not a.lan.team and not b.lan.team,"disconnect to results")
		for m in games:
			check(m.profile.stats.attempts==0 and m.profile.saved.is_empty(),"no solo changes")
			m.act("retry")
			check(m.phase=="crew" and m.lan.selected,"new lobby")
		# Uneven rendering cadence at the final hit must still deliver a
		# team defeat on both PCs, even if one socket retires first.
		for m in games:m.act("deploy")
		a.act("host")
		b.act("join")
		for i in 460:
			await frame()
			if deployed():break
		if deployed():
			await align_fixture()
			for m in games:
				for player in m.lan.team.players:player.hurt(999,Vector3.ZERO,"buzz")
			for i in 38:
				a._process(.03)
				if i%2==0:b._process(.0167)
				await process_frame
			check(a.result_reason=="Both pilots down" and b.result_reason==a.result_reason,"same wipe result on both peers")
		else:check(false,"reconnect")
	for m in games:
		m.audio.shutdown()
		await m.drain_audio()
		m.free()
	print("LAN session ",count-failed,"/",count)
	quit(int(failed>0))
