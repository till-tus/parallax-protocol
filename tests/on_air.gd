extends SceneTree
# Drive the crew selector with a live mixer. Observe avatar attribution,
# the actual Dialogue bus envelope and the switch to Meridian at launch.
const C=preload("res://game/catalog.gd")
const Game=preload("res://game/main.gd")
var m
var r
var t
var passed=0
var bad=0
var captures=0
var tag="radio"
func _init():call_deferred("test")

func check(v:bool,msg:String):
	if v:passed+=1
	else:
		bad+=1
		if bad<12:printerr("FAIL ",msg)

func save(id:String):
	for j in 3:await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	check(pic.save_png(ProjectSettings.globalize_path("res://.work/%s_%s.png"%[tag,id]))==OK,"wrote "+id)
	captures+=1

func play_for(seconds:float):
	var deadline=Time.get_ticks_msec()+roundi(seconds*1000)
	var peak=0.
	var derivative=0.
	while Time.get_ticks_msec()<deadline:
		await process_frame
		peak=maxf(peak,r.level)
		derivative=maxf(derivative,absf(r.level-r.amplitude(4)))
	return Vector2(peak,derivative)

func test():
	var args=OS.get_cmdline_user_args()
	if "--tag" in args:tag=args[args.find("--tag")+1]
	m=Game.new()
	m.testing=true
	root.add_child(m)
	m.set_process_input(false)
	if m.audio.quiet:
		printerr("FAIL run with --audio-test")
		quit(1)
		return
	r=m.audio.radio
	var profile=m.profile
	profile.stats.stations=70
	profile.stats.champions[3]=6
	profile.stats.max_guardians=4
	profile.stats.victories=1
	profile.config.subtitles=true
	profile.config.voice_volume=.94
	profile.config.mute_unfocused=false
	m.use_settings()
	for i in 12:await RenderingServer.frame_post_draw
	m.act("new")
	check(m.phase=="crew","selector")
	for i in 8:
		if i>0:m.act("hero_"+str(i))
		check(r.line.is_empty() and r.level==0. and r.amplitude(9)==0.,"previous line retired "+str(i))
		var outcome=await play_for(1.13)
		print("Actor ",i," peak and change ",outcome)
		check(outcome.x>.16 and outcome.y>.056,"live level "+str(i))
		check(r.is_speaker(i) and not r.is_speaker((i+1)%8),"only the active portrait "+str(i))
		await save("crew"+str(i))
		if i==2:
			m.menu.on_keys=true
			m.menu.focus="hero_5"
			await save("preview")
			check(r.is_speaker(2) and m.selected_hero==2,"hover left original speaker alone")
			m.menu.focus="deploy"
		if i==5:
			profile.config.motion=0.
			profile.config.flashes=false
			await save("static")
			profile.config.motion=1.
			profile.config.flashes=true
	profile.config.voice_volume=0.
	m.audio.apply_settings()
	m.act("hero_5")
	var dry=await play_for(.76)
	check(dry.x==0. and r.is_speaker(5),"muted captions without metering")
	await save("muted")
	profile.config.voice_volume=.9
	profile.config.subtitles=false
	m.audio.apply_settings()
	m.act("hero_2")
	m.act("hero_3")
	m.act("hero_6")
	var last=await play_for(1.01)
	check(last.x>.15 and r.is_speaker(6) and r.spoken==10,"rapid selection")
	await save("uncaptioned")
	profile.config.subtitles=true
	m.mode="seed"
	m.seed_text="398465"
	profile.stats.attempts=0
	m.act("deploy")
	check(r.level==0. and r.line.is_empty(),"fresh circuit")
	var control=await play_for(.94)
	check(r.who=="Meridian" and not r.is_speaker(6) and control.x>.15,"handover")
	for i in 29:m.step_game(1./60.,Vector2.ZERO,0)
	await save("mission")
	r.stop()
	check(r.history.size()==r.HISTORY and r.level==0. and r.amplitude(4)==0.,"disconnected")
	r.quiet_gap=0.
	r.schedule("vega",3,0.,"banter")
	var banter=await play_for(.51)
	check(banter.x>.13 and r.is_speaker(6),"banter")
	m.hud.tick(.012)
	await save("combat")
	print("On air ",passed,"/",passed+bad," across ",captures," images")
	m.audio.shutdown()
	await m.drain_audio()
	quit(1 if bad else 0)
