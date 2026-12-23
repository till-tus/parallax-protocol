extends SceneTree

# Drive the same event path as a local pilot, without the renderer. The mixer
# suite separately checks the actual sample data and bus levels for every clip.
const Audio=preload("res://game/audio.gd")
const Profile=preload("res://game/profile.gd")
const Run=preload("res://game/run.gd")
const Sim=preload("res://game/combat.gd")
const Cue=preload("res://game/lines.gd").Cue
var audio=Audio.new()
var radio=audio.radio
var profile=Profile.new()
var checks:=0
var failed:=0

func _init():call_deferred("test")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func fight(hero:int):
	var run=Run.new()
	run.start(381967,hero,1,false,0,{"reserve":1})
	var g=Sim.new(run)
	g.begin()
	g.next_wave()
	g.events.clear()
	radio.start(run)
	return g

func consume(g):
	var before=g.rng.state
	for ev in g.events:radio.event(ev,g)
	check(before==g.rng.state,"dialogue leaves the simulation RNG alone")
	g.events.clear()

func try_event(g,tag:String):
	# Incidental lines have a chance to sit out an otherwise valid event.
	for i in 64:
		radio.event({"tag":tag},g)
		if not radio.pending.is_empty():break

func powers(hero:int):
	var g=fight(hero)
	var actor=radio.C.CREW_IDS[hero]
	var lines=radio.Sheet.LINES[actor]
	check(lines.size()==Cue.size() and lines[Cue.SELECT]==radio.C.HEROES[hero].quote,"crew sheet "+actor)
	g.use_power()
	consume(g)
	if radio.pending.is_empty():try_event(g,"power")
	var first=radio.pending.get("slot",-1)
	check(first in [Cue.POWER,Cue.POWER_ALT],"power "+actor)
	audio.tick(.016,"play",false)
	check(radio.line==lines[first] and radio.is_speaker(hero),"same-frame attribution "+actor)
	audio.tick(.1,"play",false)
	check(radio.duck>=.79 and audio.equipment_gain<.8,"keep score over sustained fire")
	var before=radio.spoken
	radio.event({"tag":"revive"},g)
	check(radio.pending.is_empty() and radio.spoken==before,"no overlap")
	radio.tick(3.,"play")
	try_event(g,"power")
	check(radio.pending.is_empty(),"quiet gap")
	radio.tick(20.,"play")
	try_event(g,"power")
	check(not radio.pending.is_empty() and radio.pending.slot!=first,"alternate "+actor)
	radio.tick(.02,"play")
	radio.tick(23.,"play")
	try_event(g,"power")
	check(radio.pending.is_empty(),"no immediate recycling")
	radio.tick(65.,"play")
	try_event(g,"power")
	check(radio.pending.get("slot")==first,"oldest call returns in a long fight")

func test():
	Engine.max_fps=30
	profile.memory_only=true
	root.add_child(audio)
	audio.setup(profile,false)
	for hero in 8:powers(hero)
	var g=fight(1)
	g.combo=5
	try_event(g,"pop")
	check(radio.pending.get("slot") in [Cue.STREAK,Cue.STREAK_ALT],"streak queued")
	g.hurt(1,g.pos,"buzz")
	consume(g)
	check(radio.pending.is_empty(),"a hit spoils a boast")
	g.invuln=0.
	g.hurt(70,g.pos,"buzz")
	consume(g)
	radio.tick(.06,"play")
	check(radio.line==radio.Sheet.LINES.ivo[Cue.CRITICAL],"critical on threshold crossing")
	radio.tick(2.,"play")
	g.invuln=0.
	g.hurt(999,g.pos,"buzz")
	consume(g)
	radio.tick(.16,"play")
	check(radio.line==radio.Sheet.LINES.ivo[Cue.REVIVE],"revive takes priority over damage and quiet gap")
	g.invuln=0.
	g.hurt(999,g.pos,"buzz")
	consume(g)
	check(radio.line.is_empty() and radio.pending.is_empty(),"death silences pilot")

	g=fight(3)
	try_event(g,"perfect")
	check(radio.pending.get("slot")==Cue.PERFECT,"perfect reload")
	radio.event({"tag":"boss"},g)
	check(radio.pending.get("slot")==Cue.BOSS,"guardian beats routine reload")
	radio.tick(.1,"pause")
	radio.tick(.4,"play")
	check(radio.line.is_empty(),"no stale reaction after pause")
	radio.event({"tag":"boss"},g)
	radio.event({"tag":"clear"},g)
	check(radio.pending.is_empty(),"no stale reaction after clear")
	radio.enter(g.run)
	radio.event({"tag":"boss"},g)
	radio.tick(.4,"play")
	check(radio.who=="Meridian","mission owns the channel")
	radio.start(g.run)
	g.downed=true
	radio.event({"tag":"boss"},g)
	check(radio.pending.is_empty(),"downed partner stays silent")
	g.downed=false
	profile.config.voice_volume=0.
	audio.apply_settings()
	radio.event({"tag":"boss"},g)
	audio.tick(1.,"play",false)
	check(radio.line==radio.Sheet.LINES.pax[Cue.BOSS] and audio.equipment_gain==1. and radio.duck>.99,"caption-only playback leaves mix intact")
	audio.shutdown()
	# All these play/stop pairs fit into a single game frame. Let the mixer
	# retire their streams on its own wall clock before freeing the buses.
	var deadline=Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<deadline:await process_frame
	audio.free()
	print("Dialogue ",checks-failed,"/",checks)
	quit(1 if failed else 0)
