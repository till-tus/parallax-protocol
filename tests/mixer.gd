extends SceneTree

# The real mixer runs on Godot's Dummy audio driver. All signals come from
# recorded game assets. The analyzer never opens a microphone or writes audio.
const Audio=preload("res://game/audio.gd")
const Profile=preload("res://game/profile.gd")
const Lines=preload("res://game/lines.gd")
var passed:=0
var failed:=0
var a
var cfg:Dictionary
var capture=AudioEffectCapture.new()
var rate:=44100
var stats:Dictionary={}
var base_count:=0

func _init():call_deferred("run_test")
func check(ok:bool,what:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",what)

func delay(seconds:float):
	var deadline=Time.get_ticks_msec()+ceili(seconds*1000)
	while Time.get_ticks_msec()<deadline:await process_frame

func measure(seconds:=.24):
	var limit=Time.get_ticks_msec()+2700
	var n=roundi(rate*seconds)
	while capture.get_frames_available()<n and Time.get_ticks_msec()<limit:await process_frame
	if capture.get_frames_available()<n:
		printerr("FAIL mixer only supplied ",capture.get_frames_available()," of ",n," frames")
		quit(1)
		await process_frame
		return Vector3.ZERO
	var frames=capture.get_buffer(n)
	var result=Vector3.ZERO
	for frame in frames:
		result.x+=frame.x*frame.x
		result.y+=frame.y*frame.y
		result.z=maxf(result.z,maxf(absf(frame.x),absf(frame.y)))
	result.x=sqrt(result.x/n)
	result.y=sqrt(result.y/n)
	return result

func assess(key:String,id:String,result:Vector3):
	check(result.is_finite() and result.z>.0002 and result.z<=1.,key+" "+id+" peak "+str(result.z))
	if not stats.has(key):stats[key]=[0,1.,0.]
	stats[key][0]+=1
	stats[key][1]=minf(stats[key][1],result.z)
	stats[key][2]=maxf(stats[key][2],result.z)

func flush():
	for node in a.voices+a.space:node.stop()
	a.radio.stop()
	# AudioServer mixes in its own time. Drain the stop interpolation,
	# 3D reverb and limiter lookahead in samples, independent of CPU load.
	capture.clear_buffer()
	await measure(.177)
	capture.clear_buffer()

func measure_cue(id:String,position:Vector3=Vector3.ZERO):
	await flush()
	a.time+=1.
	a.cue(id,1.,position,position!=Vector3.ZERO)
	return await measure(.26)

func test_cues():
	for id in ([] if "--isolate" in OS.get_cmdline_user_args() else a.CUES):
		var result=await measure_cue(id)
		assess("effects",id,result)
		check(a.voices[posmod(a.local_index-1,a.voices.size())].bus==a.bus_for(id,false),"routed "+id)
	var left=await measure_cue("shot6",Vector3(-6,0,-1))
	var right=await measure_cue("shot6",Vector3(6,0,-1))
	print("Directional L/R ",left," ",right)
	check(left.x>left.y*1.1 and right.y>right.x*1.1,"incoming attacks have correct stereo direction")
	cfg.stereo=0.
	a.apply_settings()
	var mono=await measure_cue("shot6",Vector3(-6,0,-1))
	check(mono.z>.0001 and absf(mono.x-mono.y)<maxf(.00001,.001*mono.x),"mono output "+str(mono))
	cfg.stereo=1.
	a.apply_settings()
	for pair in [["weapon_volume","shot0"],["threat_volume","alert"],["menu_volume","click"],["sound","jump"]]:
		cfg[pair[0]]=0.
		a.apply_settings()
		await flush()
		var dry=await measure(.136)
		var result=await measure_cue(pair[1])
		print("Muted ",pair[0]," dry ",dry," playback ",result," meter ",AudioServer.get_bus_peak_volume_left_db(a.bus_indices[pair[0]],0),"dB")
		check(result.z<.00001,"muted "+pair[0]+" "+str(result.z))
		cfg[pair[0]]=1.
		a.apply_settings()
	cfg.menu_volume=1.
	a.apply_settings()
	var full=await measure_cue("ready")
	cfg.menu_volume=.25
	a.apply_settings()
	var quarter=await measure_cue("ready")
	check(full.z>.01 and absf(quarter.z/full.z-.25)<.02,"slider amplitude follows linear gain")
	cfg.menu_volume=1.
	for i in 3:
		cfg.dynamic_range=i
		a.apply_settings()
		await flush()
		a.time+=1.
		for id in a.CUES:a.cue(id,2.)
		var mix=await measure(.31)
		print("Range ",i," simultaneous effects ",mix)
		check(mix.z>.1 and mix.z<1.,"limiter mode "+str(i))
	cfg.dynamic_range=0
	a.apply_settings()

func test_voices():
	a.tick(.04,"play",false)
	for actor in Lines.LINES:
		for i in Lines.LINES[actor].size():
			await flush()
			a.radio.schedule(actor,i,.0,"mission")
			a.tick(.25,"play",false)
			var result=await measure(.39)
			assess("voices",actor+str(i),result)
			check(a.radio.line==Lines.LINES[actor][i] and a.radio.duck<.5 and a.radio.player.bus=="Dialogue","captions and ducking "+actor+str(i))
	await flush()
	cfg.voice_volume=0.
	a.apply_settings()
	a.radio.schedule("control",1,.0,"mission")
	a.tick(1.,"play",false)
	var muted=await measure(.33)
	print("Silent voice ",muted," caption ",a.radio.line," duck ",a.radio.duck)
	check(muted.z<.00001 and a.radio.line!="" and a.radio.duck>.9,"subtitles survive silent dialogue")
	cfg.voice_volume=1.
	a.apply_settings()
	await flush()

func test_score():
	cfg.music=1.
	a.apply_settings()
	for id in a.MUSIC:
		var previous=a.active_track
		a.track(id)
		a.tick(.3,"home",false)
		check(a.tracks[a.active_track].playing and a.active_track!=previous and a.music[id].loop,"active looping "+id)
		if previous!=0 or id!=a.MUSIC.front():check(a.tracks[previous].playing,"both tracks during fade")
		a.tick(.4,"home",false)
		check(not a.tracks[previous].playing,"old player stopped "+id)
		var clip=a.tracks[a.active_track]
		clip.seek(clip.stream.get_length()*.41)
		await delay(.07)
		capture.clear_buffer()
		assess("music",id,await measure(.33))
		clip.seek(clip.stream.get_length()-.09)
		capture.clear_buffer()
		await measure(.28)
		check(clip.playing and clip.get_playback_position()<1.5,"loop point reached "+id)
		var was=clip.volume_db
		a.tick(.69,"pause",true)
		check(clip.volume_db<was-7. and clip.pitch_scale<.93,"pause duck and slow motion")
		a.tick(1.,"play",false)
		check(absf(clip.volume_db-was)<.2 and clip.pitch_scale>.997,"pitch / gain return")
	cfg.music=0.
	cfg.ambience=1.
	a.apply_settings()
	a.preview("ambience")
	await delay(.09)
	capture.clear_buffer()
	assess("ambience","airlock",await measure(.41))
	check(a.air.playing and a.air.stream.loop,"ambience loops")
	cfg.sound=0.
	a.apply_settings()
	await delay(.09)
	capture.clear_buffer()
	var silence=await measure(.22)
	check(silence.z<.00001,"effects master quiets station")
	cfg.master=0.
	a.apply_settings()
	check(AudioServer.is_bus_mute(0),"master hard mute")
	cfg.master=1.
	a.in_background=true
	a.apply_settings()
	check(AudioServer.is_bus_mute(0),"background mute")
	cfg.mute_unfocused=false
	a.apply_settings()
	check(not AudioServer.is_bus_mute(0),"optional background audio")

func run_test():
	Engine.max_fps=100
	var viewer=Camera3D.new()
	root.add_child(viewer)
	viewer.current=true
	base_count=AudioServer.bus_count
	var original_effects=AudioServer.get_bus_effect_count(0)
	var profile=Profile.new()
	profile.memory_only=true
	cfg=profile.config
	cfg.master=1.
	cfg.music=0.
	cfg.ambience=0.
	a=Audio.new()
	root.add_child(a)
	a.setup(profile,false)
	capture.buffer_length=1.35
	rate=roundi(AudioServer.get_mix_rate())
	AudioServer.add_bus_effect(0,capture)
	await delay(.2)
	print("Mixer rate ",rate," bus count ",AudioServer.bus_count)
	await test_cues()
	if "--isolate" not in OS.get_cmdline_user_args():
		await test_voices()
		await test_score()
	print("Channel count / lowest peak / highest peak ",stats)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	a.shutdown()
	await delay(.12)
	a.free()
	check(AudioServer.bus_count==base_count and AudioServer.get_bus_effect_count(0)==original_effects,"bus teardown")
	print("Mixer checks ",passed," passed, ",failed," failed.")
	quit(0 if not failed else 1)
