extends RefCounted

# Dialogue uses a separate random stream. Radio timing cannot influence
# encounters or rewards. A pending story cue supersedes an incidental bark.
const C=preload("res://game/catalog.gd")
const Sheet=preload("res://game/lines.gd")
const Cue=Sheet.Cue
const Mission=Sheet.Mission
# A single frame can contain several kills, a power activation and damage.
# Resolve them before playback, without queuing a reaction for later.
const PRIORITY={
	Cue.PERFECT:1,Cue.STREAK:2,Cue.STREAK_ALT:2,Cue.BOSS:3,
	Cue.POWER:4,Cue.POWER_ALT:4,Cue.HIT:5,Cue.CRITICAL:6,Cue.REVIVE:7
}
var player:AudioStreamPlayer
var who:=""
var line:=""
var pending={}
var remaining:=0.0
var hold:=0.0
var quiet_gap:=0.0
var play_time:=0.
var last_spoken:=-1000.
var heard_at:={}
var last_completed:=""
var last_phase:=""
var voice_type:=""
var duck:=1.0
var spoken:=0
var dice=RandomNumberGenerator.new()
var state
var silent:=true
# A short history from the isolated dialogue bus. No extra playback,
# duplication of the recording or callback into the audio thread.
const HISTORY=32
const SAMPLE_TIME=1./34.
var history:=PackedFloat32Array()
var cursor:=0
var step_left:=0.
var level:=0.
var channel:=-1

func clear_meter():
	level=0.
	step_left=0.
	cursor=0
	if history.size()!=HISTORY:history.resize(HISTORY)
	history.fill(0.)

func amplitude(age:int=0) -> float:
	if age<0 or age>=HISTORY or history.is_empty():return 0.
	return history[posmod(cursor-1-age,HISTORY)]

func is_speaker(index:int) -> bool:
	return not line.is_empty() and who==C.HEROES[index].short

func meter(dt:float):
	if line.is_empty() or channel<0 or not player or not player.playing or state.config.voice_volume<=0. or state.config.master<=0.:
		if level>0. or cursor>0:clear_meter()
		return
	var peak=maxf(AudioServer.get_bus_peak_volume_left_db(channel,0),AudioServer.get_bus_peak_volume_right_db(channel,0))
	var value=smoothstep(-48.,-9.,peak)
	level=lerpf(level,value,1.-exp(-dt*(49. if value>level else 15.)))
	step_left-=dt
	while step_left<=0.:
		history[cursor]=level
		cursor=(cursor+1)%HISTORY
		step_left+=SAMPLE_TIME

func setup(parent,profile,silence:bool):
	state=profile
	silent=silence
	if silent:return
	player=AudioStreamPlayer.new()
	parent.add_child(player)
	player.bus="Dialogue"
	channel=AudioServer.get_bus_index(player.bus)
	clear_meter()

func stop():
	clear_meter()
	if player:
		player.stop()
		player.stream=null
	pending={}
	remaining=0.0
	hold=0.0
	line=""
	who=""
	voice_type=""

func schedule(actor:String,slot:int,delay:float,kind:String):
	if silent or (state.config.voice_volume<=0 and not state.config.subtitles):return
	var id=actor+str(slot)
	if kind=="banter" and (not pending.is_empty() or quiet_gap>0 or remaining>0 or heard_at.has(slot)):return
	if kind=="combat":
		if remaining>0 or play_time-heard_at.get(slot,-1000.)<105.:return
		if quiet_gap>0 and slot!=Cue.REVIVE and (slot!=Cue.CRITICAL or play_time-last_spoken<4.):return
		if not pending.is_empty():
			if pending.kind!="combat" or PRIORITY[pending.slot]>=PRIORITY[slot]:return
	if kind=="select":
		if last_completed==id and quiet_gap>0:return
		stop()
	if kind in ["ending","preview"]:stop()
	if kind=="mission" and voice_type in ["select","banter","combat"]:stop()
	pending={"actor":actor,"slot":slot,"id":id,"kind":kind}
	hold=delay

func speak():
	var a=pending.actor
	var i=pending.slot
	var path="res://assets/voices/%s_%d.wav"%[a,i]
	var stream=load(path)
	if not stream:
		pending={}
		return
	player.stop()
	player.stream=stream
	clear_meter()
	line=Sheet.LINES[a][i]
	who="Meridian" if a=="control" else C.HEROES[C.CREW_IDS.find(a)].short
	remaining=maxf(1.05,stream.get_length()+0.14)
	last_completed=pending.id
	voice_type=pending.kind
	last_spoken=play_time
	if voice_type in ["banter","combat"]:heard_at[i]=play_time
	match voice_type:
		"combat":quiet_gap=dice.randf_range(13.,21.)
		"banter","mission":quiet_gap=8.
		_:quiet_gap=6.
	player.volume_db=-2.6 if voice_type=="combat" else -1.85
	spoken+=1
	player.play()
	pending={}

func tick(dt:float,phase:String):
	if silent:return
	if phase!=last_phase:
		if phase in ["home","settings","guide","controls","research","crew","records","legal","discoveries"]:
			if voice_type!="select" and pending.get("kind")!="select":stop()
		if phase!="crew" and (voice_type=="select" or pending.get("kind")=="select"):stop()
		if phase=="play" and voice_type=="preview":stop()
		if phase=="pause" and voice_type=="combat":stop()
		last_phase=phase
	if phase=="play":play_time+=dt
	if phase in ["crew","play","win","lost","settings"]:quiet_gap=maxf(0,quiet_gap-dt)
	remaining=maxf(0,remaining-dt)
	if remaining<=0:line=""
	if not pending.is_empty():
		var kind=pending.kind
		var valid=(phase=="play" and kind in ["banter","mission","combat"]) or (phase=="crew" and kind=="select") or (phase in ["lost","win"] and kind=="ending") or (phase=="settings" and kind=="preview")
		if valid and remaining<=0:
			hold-=dt
			if hold<=0:speak()
		elif kind in ["banter","combat"] and phase!="play":pending={}
	meter(dt)
	# Don't pull the score out from under a half-second attack or impact.
	var depth=.8 if voice_type=="combat" else .42
	var speaking=remaining>0 and state.config.voice_volume>0.0
	duck=lerpf(duck,depth if speaking else 1.0,1.0-exp(-dt*(19.0 if speaking else 4.7)))

func select_hero(index:int):
	if state.hero_available(index):
		schedule(C.CREW_IDS[index],Cue.SELECT,0.34,"select")
	else:stop()

func charm(run):
	schedule(C.CREW_IDS[run.hero],Cue.CHARM,.35,"banter")

func start(run):
	stop()
	heard_at.clear()
	play_time=0.
	last_spoken=-1000.
	dice.seed=run.code*41+run.hero+run.kills*83
	quiet_gap=0.

func enter(run):
	if pending.get("kind")=="combat":pending={}
	if run.cell().cleared or silent:return
	var first=state.stats.attempts<=1
	if run.endless:
		if run.endless_wave==0:schedule("control",Mission.CONTINUUM,0.33,"mission")
		return
	if run.sector==0 and run.at==0:
		if first:schedule("control",Mission.LAUNCH,0.29,"mission")
		elif dice.randf()<0.27:schedule("control",Mission.CHECK_IN,0.58,"mission")
	elif run.clears==1 and first:
		schedule("control",Mission.OBJECTIVE,0.52,"mission")
	elif run.at==0:
		var first_visit=state.stats.best_sector<=run.sector
		if run.sector==4:schedule("control",Mission.SINGULARITY,0.48,"mission")
		elif run.sector==1 and (first_visit or dice.randf()<0.3):schedule("control",Mission.FIRST_CIRCUIT,0.51,"mission")
		elif run.sector==3 and (first_visit or dice.randf()<0.4):schedule("control",Mission.RESPONDING,0.3,"mission")
		else:schedule(C.CREW_IDS[run.hero],Cue.SIGNAL,0.43,"banter")

func variant(a:int,b:int) -> int:
	var first=heard_at.get(a,-1000.)
	var second=heard_at.get(b,-1000.)
	if first==second:return a if dice.randf()<.5 else b
	return a if first<second else b

func event(ev,g):
	if silent:return
	if ev.tag in ["dead","clear"]:
		if pending.get("kind")=="combat":pending={}
		if ev.tag=="dead" and voice_type=="combat":stop()
		return
	if g.cleared or g.failed or g.downed or remaining>0:return
	if quiet_gap>0 and ev.tag not in ["revive","hurt"]:return
	var id=C.CREW_IDS[g.run.hero]
	match ev.tag:
		"revive":schedule(id,Cue.REVIVE,.14,"combat")
		"hurt":
			if pending.get("kind")=="combat" and pending.slot in [Cue.STREAK,Cue.STREAK_ALT,Cue.PERFECT]:pending={}
			# The reserve emits hurt and revive back to back with HP already restored.
			if g.revive_flash>0:return
			var critical=g.run.max_hp*.25
			if g.run.hp<=critical and g.run.hp+ev.amount>critical:
				schedule(id,Cue.CRITICAL,.04,"combat")
			elif ev.amount>=g.run.max_hp*.13 and dice.randf()<.45:
				schedule(id,Cue.HIT,0.,"combat")
		"pop":
			if g.combo>=5 and dice.randf()<.18:schedule(id,variant(Cue.STREAK,Cue.STREAK_ALT),.12,"combat")
		"power":
			if not g.bots.is_empty() and dice.randf()<.65:
				schedule(id,variant(Cue.POWER,Cue.POWER_ALT),0.,"combat")
		"boss":schedule(id,Cue.BOSS,.24,"combat")
		"perfect":
			if not g.bots.is_empty() and dice.randf()<.24:schedule(id,Cue.PERFECT,.065,"combat")

func end(run,won:bool,retired:bool):
	stop()
	if won:schedule("control",Mission.VICTORY,1.05,"ending")
	elif not retired and (state.stats.defeats<=1 or dice.randf()<.14):schedule("control",Mission.LOST,0.93,"ending")

func preview():
	if state.config.voice_volume>0:
		schedule("control",Mission.CHECK_IN,0.12,"preview")
