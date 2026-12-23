extends Node

const Dialogue=preload("res://game/dialogue.gd")
var radio=Dialogue.new()
const LEVELS=["voice_volume","music","sound","master","menu_volume","weapon_volume","threat_volume","ambience","stereo"]
var in_background:=false
const CUES=[
	"alert","angry","bossintro","bounce","charge","charm","clear","click","crit","dash",
	"door","eject","explode","freeze","heal","hit","hover","hurt","jump","land","lost",
	"pop","power","ready","reload","shield","shot0","shot1","shot2","shot3","shot4",
	"shot5","shot6","shot7","shot8","stomp","switch","ticket","win"
]
const MUSIC=["parallax","diffraction","flux","delta","orbit_waltz","horizon","umbra","continuum"]
const SECTOR_MUSIC=["diffraction","flux","delta","orbit_waltz","orbit_waltz","horizon"]
const GAINS={"alert":-5.0,"hover":-9.0,"hit":-6.2,"crit":-6.6,"shot7":-4.9,"shot4":-4.0,
	"shot8":-4.5,"shot2":-4.2,"pop":-2.7,"ticket":-7.5,"eject":-2.2,"clear":-3.1,"charge":-2.7,
	"shield":-3.2,"hover_cancel":-6.0,"dash":-2.4,"bossintro":-1.6,"lost":-1.0}
const SPACING={"enemy":0.052,"hit":0.062,"crit":0.106,"pop":0.042,"hover":0.052,"shield":0.128,
	"charge":0.231,"explode":0.105,"ticket":0.084,"shot8":0.051,"click":0.047}
var samples={}
var music={}
var voices=[]
var space=[]
var local_index:=0
var room_index:=0
var tracks=[]
var active_track:=0
var track_id:=""
var duck:=1.0
var volume:=1.0
var state
var last_played={}
var time:=0.0
var quiet:=false
var wake:=0.0
var underwater:=0.0
var master:=0.0
var last_hit:=0.0
var last_fire:=0.0
var prev_duck:=1.0
var equipment_gain:=1.0

func setup(profile,silent:bool=false):
	state=profile
	quiet=silent
	if not quiet:create_mixer()
	radio.setup(self,state,quiet)
	if quiet:return
	air=AudioStreamPlayer.new()
	air.stream=load("res://assets/music/airlock.ogg")
	air.stream.loop=true
	air.bus=GROUPS.ambience
	air.volume_db=-58.0
	add_child(air)
	air.play()
	for id in CUES:
		samples[id]=load("res://assets/sfx/"+id+".wav")
	for id in MUSIC:
		var t=load("res://assets/music/"+id+".ogg")
		t.loop=true
		music[id]=t
	for i in 2:
		var node=AudioStreamPlayer.new()
		node.bus=GROUPS.music
		node.volume_db=-70.0
		add_child(node)
		tracks.append(node)
	for i in 22:
		var near=AudioStreamPlayer.new()
		add_child(near)
		voices.append(near)
		var spatial=AudioStreamPlayer3D.new()
		spatial.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		spatial.unit_size=8.0
		spatial.max_distance=50.0
		spatial.max_db=0
		spatial.panning_strength=0.76
		spatial.attenuation_filter_cutoff_hz=13500.0
		add_child(spatial)
		space.append(spatial)
	var lim=AudioEffectHardLimiter.new()
	lim.ceiling_db=-0.65
	lim.pre_gain_db=0
	AudioServer.add_bus_effect(0,lim)
	apply_settings()

const GROUPS={"sound":"Effects","music":"Score","voice_volume":"Dialogue","threat_volume":"Hostiles",
	"weapon_volume":"Equipment","ambience":"Station","menu_volume":"Interface"}
const UI=["click","hover","switch_menu","win","lost","charm","clear","ready","ticket"]
const WEAPON=["reload","eject","switch","hit","crit","power","freeze"]
const THREAT=["charge","alert","angry","stomp","bossintro"]
var air
var width
var compressor
var background_level:=0.0
var bus_indices={}
var was_initialized:=false
var master_fx:=0

func create_mixer():
	for key in GROUPS:
		var i=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(i,GROUPS[key])
		AudioServer.set_bus_send(i,"Master" if key in ["music","sound","voice_volume"] else GROUPS.sound)
		bus_indices[key]=i
	master_fx=AudioServer.get_bus_effect_count(0)
	width=AudioEffectStereoEnhance.new()
	width.surround=0
	width.time_pullout_ms=0.0
	AudioServer.add_bus_effect(0,width)
	compressor=AudioEffectCompressor.new()
	compressor.attack_us=1650
	compressor.release_ms=154
	AudioServer.add_bus_effect(0,compressor)
	was_initialized=true

func bus_for(id:String,spatial:bool):
	if id in UI:return GROUPS.menu_volume
	if id in THREAT or (spatial and id not in ["door","charm","bounce","explode","heal"]):return GROUPS.threat_volume
	if id in WEAPON or id.begins_with("shot"):return GROUPS.weapon_volume
	return GROUPS.sound

func set_level(index:int,volume_level:float,mute:bool=false):
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.00005,volume_level)))
	AudioServer.set_bus_mute(index,mute or volume_level<=0.0001)

func apply_settings():
	if quiet or not was_initialized:return
	var cfg=state.config
	set_level(0,cfg.master,in_background and cfg.mute_unfocused)
	for key in bus_indices:set_level(bus_indices[key],cfg[key])
	equipment_gain=1.
	width.pan_pullout=cfg.stereo
	var profile=clampi(cfg.dynamic_range,0,2)
	compressor.threshold=[-2.0,-17.0,-26.0][profile]
	compressor.ratio=[1.0,2.1,5.4][profile]
	compressor.gain=[0.0,1.5,4.0][profile]
	compressor.mix=[0.,0.74,1.][profile]

func preview(key:String):
	if quiet:return
	match key:
		"voice_volume":radio.preview()
		"master","menu_volume","sound","stereo":cue("charm",0.73)
		"weapon_volume":cue("shot0",0.9)
		"threat_volume":cue("alert",0.97)
		"ambience":
			background_level=1.0
			air.volume_db=-5.0

func track(id:String):
	if quiet or id==track_id or not music.has(id):return
	track_id=id
	active_track=1-active_track
	var node=tracks[active_track]
	node.stream=music[id]
	node.volume_db=-56
	node.play()
	wake=0

func tick(dt:float,phase:String,slow:bool):
	if quiet:return
	time+=dt
	radio.tick(dt,phase)
	# Keep the initial impact and the enemy warning bus intact. Ease back
	# sustained fire only while the pilot or station can actually be heard.
	var speaking=phase=="play" and radio.player.playing and state.config.voice_volume>0.
	var target=1.-.4*state.config.voice_volume if speaking else 1.
	if target!=equipment_gain:
		equipment_gain=move_toward(equipment_gain,target,dt*(6. if speaking else 2.4))
		set_level(bus_indices.weapon_volume,state.config.weapon_volume*equipment_gain)
	background_level=lerpf(background_level,0.41 if phase=="play" else 0.145,1.0-exp(-dt*2.7))
	air.volume_db=linear_to_db(maxf(0.0001,background_level))
	duck=0.38 if phase in ["pause","settings","inventory","guide","confirm","controls","map"] else (0.63 if phase in ["shop","reward","win","lost","replace","swap_gun","swap_charm","doors"] else 1.0)
	underwater=lerpf(underwater,1.0 if slow else 0.0,1.0-exp(-dt*5.7))
	wake=minf(1,wake+dt*1.7)
	prev_duck=lerpf(prev_duck,duck,1.0-exp(-dt*8))
	for i in 2:
		var node=tracks[i]
		var vol=0.0
		if i==active_track:
			vol=radio.duck*prev_duck*smoothstep(0,1,wake)*0.45
		else:
			vol=radio.duck*prev_duck*(1.0-wake)*0.45
			if wake==1.0 and node.playing:node.stop()
		node.pitch_scale=1.0-underwater*0.105
		node.volume_db=linear_to_db(maxf(0.0001,vol))

func event(ev:Dictionary):
	if quiet:return
	match ev.tag:
		"sound":cue(ev.key,ev.volume,ev.p,ev.spatial)
		"hit":
			if ev.dmg>0:cue("crit" if ev.critical else "hit",0.7)
		"pop":cue("ticket",0.4)
		"block":cue("shield",0.36)
		"dead":cue("lost",0.9)
		"drop":cue("charm",0.56,ev.p,true)

func cue(id:String,strength:float=1.0,pos:Vector3=Vector3.ZERO,spatial:bool=false):
	if quiet or not samples.has(id) or state.config.sound<=0 or strength<=0:return
	if last_played.has(id) and time-last_played[id]<SPACING.get(id,0.023):return
	last_played[id]=time
	var node
	if spatial:
		node=space[room_index]
		room_index=(room_index+1)%space.size()
		node.position=pos
	else:
		node=voices[local_index]
		local_index=(local_index+1)%voices.size()
	node.stop()
	node.bus=bus_for(id,spatial)
	node.stream=samples[id]
	var base_db=-10.3+GAINS.get(id,0.0)
	node.volume_db=base_db+linear_to_db(maxf(0.001,strength))
	var stable=id in ["clear","lost","win","power","bossintro","ready"]
	node.pitch_scale=1.0 if stable else randf_range(0.937,1.064)*(1.0-(0.26 if spatial else 0.03)*underwater)
	node.play()

func shutdown():
	radio.stop()
	quiet=true
	if air:
		air.stop()
		air.stream=null
	for n in tracks+voices+space:
		n.stop()
		n.stream=null
	samples.clear()
	music.clear()

func _exit_tree():
	shutdown()
	if was_initialized:
		for i in 3:AudioServer.remove_bus_effect(0,master_fx)
		var indices=bus_indices.values()
		indices.reverse()
		for i in indices:AudioServer.remove_bus(i)
		was_initialized=false
