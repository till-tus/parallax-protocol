extends Node
# Bundled with the game so a stock release template can run the replay
# without loading external scripts. Combat advances at a fixed timestep.
const Main=preload("res://game/main.gd")
const Sim=preload("res://game/combat.gd")
const C=preload("res://game/catalog.gd")
const K=preload("res://world/kit.gd")
const Run=preload("res://game/run.gd")
const Coop=preload("res://game/coop.gd")
class SurfaceCheck extends Logger:
	var failed:=false
	func _log_error(function:String,_file:String,_line:int,_code:String,_rationale:String,_editor_notify:bool,_error_type:int,_script_backtraces:Array[ScriptBacktrace]) -> void:
		if function=="swap_chain_resize":failed=true

# Optional, separate diagnostic runs. Queries are asynchronous, so aggregate
# over a fight instead of attributing the result to a single simulation tick.
class ViewTimes:
	var room:RID
	var lines=[]
	func _init(window,vm):
		room=window.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(room,true)
		RenderingServer.viewport_set_measure_render_time(vm.vp.get_viewport_rid(),true)
		if "combat_view" in vm:RenderingServer.viewport_set_measure_render_time(vm.combat_view.get_viewport_rid(),true)
	func sample(vm):
		var gun=vm.vp.get_viewport_rid()
		lines.append([Time.get_unix_time_from_system(),RenderingServer.viewport_get_measured_render_time_gpu(room),
			RenderingServer.viewport_get_measured_render_time_gpu(gun),RenderingServer.viewport_get_measured_render_time_cpu(room)+RenderingServer.viewport_get_measured_render_time_cpu(gun)])
	func write(path:String):
		var f=FileAccess.open(path,FileAccess.WRITE)
		if not f:
			printerr("FAIL could not write render times")
			return
		f.store_line("unix_seconds,room_gpu_ms,weapon_gpu_ms,render_cpu_ms")
		for row in lines:f.store_line("%.6f,%.4f,%.4f,%.4f"%row)
		f.close()

var m
var dur:=420
var test_zones=[0,1,2,3,4,5]
var saved=""

# Drive both seats through the same simulation and effects as a paired LAN
# frame. Feed known inputs directly so network jitter cannot alter the route.
func deploy_pair(zone:int,late:bool):
	var tier=2 if late else 0
	var lead=[0,2,1,3,6,5][zone] if late else 0
	var team=Coop.new([{"code":384735,"hero":lead,"tier":tier,"paint":0,"tech":{}},
		{"code":384735,"hero":1 if lead!=1 else 0,"tier":tier,"paint":1,"tech":{}}])
	if late or zone>0:
		var runs=[]
		var sector=C.SECTORS-1 if late else 1
		for pilot in team.players:
			var r=pilot.run
			r.itinerary[sector]=zone
			r.enter_sector(sector)
			r.layout=[0,5,1,0,2,4][zone]
			if late:
				# Use specialist loadouts and the largest campaign formations.
				r.equip("jar")
				r.equip("vial")
				for key in ["bolt","mint","wing","star","can","shoe","shield"]:r.add_charm(key)
				r.add_gun(C.ARSENALS[r.hero][1+zone%3])
			else:
				for key in ["bolt","mint","wing","star","can"]:r._install_finding(key)
			runs.append(r)
		if not late:runs[0]._install_gun(["popper","tesla","scatter","disc","snub","spinner"][zone])
		team.enter(runs)
	m.lan.team=team
	m.run=team.players[0].run
	m.vm.version=-1
	m.enter_room()
	team.players[1].invuln=600.

func step_pair(i:int,move:Vector2,buttons:int):
	var other=Vector2(.44*cos(i*.023),-.7*sin(i*.018)) if i>=75 else Vector2.ZERO
	var pair=[]
	for seat in 2:
		var view=Vector3(m.pitch,m.yaw,0) if seat==0 else Vector3(-.03,.86*cos(i*.021),0)
		pair.append({"move":move.limit_length() if seat==0 else other,"look":Basis.from_euler(view)*Vector3.FORWARD,
			"buttons":buttons if seat==0 else (Sim.FIRE if i>=100 else 0),"focus":false,
			"paused":false,"action":0,"arg":0,"room":m.lan.team.room})
	m.lan.team.digest(m.lan.team.frames)
	m.lan.apply_pair(m,pair)
	m.present_frame(1./60.)

func combat_state() -> int:
	# Check the workload after timing it, independently of the graphics
	# preset. A missed wave or a diverged simulation invalidates a comparison.
	var state=[m.g.wave,m.g.cleared,m.g.bots.size(),m.g.orbs.size()]
	for g in (m.lan.team.players if m.lan.team else [m.g]):
		state.append_array([g.pos,g.vel,g.run.hp,g.run.damage,g.run.ammo(),g.rng.state])
	for enemy in m.g.bots:
		state.append_array([enemy.uid,enemy.kind,enemy.hp,enemy.pos,enemy.facing])
	for shot in m.g.orbs:
		state.append_array([shot.uid,shot.kind,shot.pos,shot.vel,shot.friendly])
	return hash(state)

# The portable Windows replay can run without the development toolchain.
# Pool frame times before computing rates, just like tools/frametimes.py.
func rate_line(label:String,values:Array) -> String:
	var sorted=values.duplicate()
	sorted.sort()
	var line="%-21s"%label
	for fraction in [1.,.05,.01]:
		var count=ceili(sorted.size()*fraction)
		var total=0.
		for i in count:total+=sorted[-1-i]
		line+="%10.2f"%(1000.*count/total)
	return line+"%9d"%values.size()

func begin(args:PackedStringArray):
	var tree=get_tree()
	var root=tree.root
	# All launchers default to one native 1440p Cinematic replay.
	if args.is_empty() or args[0].begins_with("--"):
		args=PackedStringArray(["2","420","all","--loop","--native1440","--duo"])+args
	if args[0] not in ["0","1","2"] or (args.size()>2 and args[2].is_valid_int() and int(args[2]) not in range(7)):
		printerr("FAIL unknown benchmark preset or scene")
		tree.quit(2)
		return
	for flag in ["--timings","--view-times","--report","--fsr","--cap"]:
		if flag not in args:continue
		var i=args.find(flag)+1
		if i>=args.size() or not valid_option(flag,args[i]):
			printerr("FAIL invalid value for ",flag)
			tree.quit(2)
			return
	var paired="--duo" in args
	var native="--native1440" in args or "--native1080" in args
	if native:
		# The Windows startup size can be limited to the work area minus
		# window borders. Insist on the full render target for both drivers.
		var surface=SurfaceCheck.new()
		OS.add_logger(surface)
		root.borderless=true
		await tree.process_frame
		var target=Vector2i(2560,1440) if "--native1440" in args else Vector2i(1920,1080)
		root.size=target
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		OS.remove_logger(surface)
		if surface.failed:
			printerr("FAIL presentation unavailable, excluding this run")
			tree.quit(3)
			return
		var backing=root.get_texture().get_image().get_size()
		print("Render target ",root.size," buffer ",backing," driver ",RenderingServer.get_current_rendering_driver_name())
		if root.size!=target or backing!=root.size:
			printerr("FAIL incorrect framebuffer dimensions")
			tree.quit(2)
			return
	var mode=int(args[0]) if args.size()>0 else 2
	m=Main.new()
	m.testing=true
	# Match a launch with the preset already saved, including the gun viewport.
	m.profile.config.quality=mode
	var fsr=0
	if "--fsr" in args:
		fsr=int(args[args.find("--fsr")+1])
		if fsr not in [85,70]:
			printerr("FAIL use --fsr 85 or --fsr 70")
			tree.quit(2)
			return
		m.profile.config.world_scale=1 if fsr==85 else 2
	root.add_child(m)
	if args.size()>1:dur=int(args[1])
	if args.size()>2 and args[2].is_valid_int():test_zones=[int(args[2])]
	if OS.has_feature("editor") and args.size()>3 and not args[3].begins_with("--"):saved=args[3].get_file()
	if "--loop" in args and 6 not in test_zones:test_zones.append(6)
	seed(99946)
	dur=clampi(dur,20,900)
	m.use_settings()
	if "--cap" in args:
		m.profile.config.fps_limit=int(args[args.find("--cap")+1])
		m.apply_frame_limit()
	if fsr and (root.scaling_3d_mode!=Viewport.SCALING_3D_MODE_FSR or not is_equal_approx(root.scaling_3d_scale,fsr*.01)):
		printerr("FAIL requested FSR setting unavailable")
		tree.quit(2)
		return
	if native:
		if fsr:print("Upscaling FSR ",fsr)
		print("Cinematic ",mode==2," world scale ",root.scaling_3d_scale," TAA ",root.use_taa," sync ",DisplayServer.window_get_vsync_mode()," cap ",Engine.max_fps)
		print("Preset ",mode," paired ",paired," viewmodel ",m.vm.vp.size," msaa ",m.vm.vp.msaa_3d)
	var raw:FileAccess
	if "--timings" in args:
		raw=FileAccess.open(args[args.find("--timings")+1],FileAccess.WRITE)
		if not raw:
			printerr("FAIL cannot create timing file")
			tree.quit(2)
			return
		raw.store_line("scene,frame,frame_ms,step_ms")
	if "--taa" in args:
		root.use_taa=true
		root.msaa_3d=Viewport.MSAA_DISABLED
		root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	if "--super" in args:root.scaling_3d_scale=1.27
	if "--4x" in args:root.msaa_3d=Viewport.MSAA_4X
	if "--notext" in args:m.profile.config.damage_text=false
	var report="--report" in args
	var views=ViewTimes.new(root,m.vm) if "--view-times" in args else null
	var campaign=[]
	var results=PackedStringArray()
	for i in 12:await RenderingServer.frame_post_draw
	m.mode="seed"
	m.seed_text="384735"
	if paired:m.set_process(false) # No live socket to poll.
	else:m.deploy()
	for zone in test_zones:
		if paired and zone!=6:
			deploy_pair(zone,"--late" in args)
		elif zone==6:
			# A late high-density fourth formation. Fixed setup, ordinary attacks.
			m.lan.team=null
			var r=Run.new()
			m.run=r
			r.start(285628+131*5,0,1,false,3,{"vital":4,"power":3},"continuum")
			r.endless_wave=33
			r.clears=33
			r.endless_phases[0]=5
			Sim.Continuum.open_arena(r)
			r.equip("micro")
			# Preserve the original cross-specialist workload across balance revisions.
			r._install_gun("swarm")
			for key in ["bolt","mint","wing","star","can","resonator","shield"]:r._install_finding(key)
			m.vm.version=-1
			m.enter_room()
			m.g.wave=3
		elif zone>0:
			m.run=Run.new()
			m.run.start(384735,0,0,false)
			m.run.itinerary[1]=zone
			m.run.enter_sector(1)
			m.run._install_gun(["popper","tesla","scatter","disc","snub","spinner"][zone])
			m.run.layout=[0,5,1,0,2,4][zone]
			for key in ["bolt","mint","wing","star","can"]:
				m.run._install_finding(key)
			m.vm.version=-1
			m.enter_room()
		if "--nossr" in args:m.world.stage.env.environment.ssr_enabled=false
		if "--noao" in args:m.world.stage.env.environment.ssao_enabled=false
		m.g.invuln=600.0
		var initialize=Time.get_ticks_usec()
		var frames=[]
		var cpu=[]
		var post=[]
		var max_objects=0
		var max_tris=0
		var max_draws=0
		var max_mem=0
		var monsters=0
		var projectiles=0
		var before=Time.get_ticks_usec()
		for i in dur+110:
			var start=Time.get_ticks_usec()
			m.yaw=0.16*sin(i*0.026) if i<115 else 1.27*sin((i-115)*0.023)
			m.pitch=0.023*cos(i*0.019)
			var moving=Vector2(0,0) if i<115 else Vector2(0.52*sin(i*0.027),cos(i*0.022))
			var btn=Sim.FIRE if i>=115 else 0
			if i==146:btn|=Sim.JUMP
			if i%221==187:btn|=Sim.DASH
			if paired:m.audio.tick(1./60.,m.phase,m.g.time_scale<.7)
			if paired and zone!=6:step_pair(i,moving,btn)
			else:m.step_game(1.0/60,moving,btn)
			var middle=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			var finish=Time.get_ticks_usec()
			if i>109:
				frames.append((finish-before)/1000.0)
				cpu.append((middle-start)/1000.0)
				if views:views.sample(m.vm)
			else:
				post.append((finish-before)/1000.0)
			max_draws=maxi(max_draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			max_tris=maxi(max_tris,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			max_objects=maxi(max_objects,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			max_mem=maxi(max_mem,int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576))
			monsters=maxi(monsters,m.g.bots.size())
			projectiles=maxi(projectiles,m.g.orbs.size())
			if saved!="" and i in [108,163,dur+93]:
				var image=root.get_texture().get_image()
				image.save_png(ProjectSettings.globalize_path("res://.work/"+saved+str(zone)+"_"+str(i)+".png"))
			before=finish
		if raw:
			var label="CON" if zone==6 else C.ZONES[zone].short
			for idx in post.size():
				raw.store_line("%s,%d,%.3f,"%[label,idx-post.size(),post[idx]])
			for idx in frames.size():
				raw.store_line("%s,%d,%.3f,%.3f"%[label,idx,frames[idx],cpu[idx]])
			raw.flush()
		var avg=frames.reduce(func(a,b):return a+b)/float(frames.size())
		if report:
			if zone!=6:campaign.append_array(frames)
			results.append(rate_line("Wave 34 (solo)" if zone==6 else C.ZONES[zone].name,frames))
		frames.sort()
		cpu.sort()
		var peak=post.max()
		print("Zone %s q%d %s fps %.1f median %.2fms p95 %.2f p99 %.2f max %.2f start peak %.2f build %dms sim_p95 %.2f draw %d tris %d nodes %d meshes %d MB %d bots %d projectiles %d state %d"%
			["CON" if zone==6 else C.ZONES[zone].short,mode,str(root.size),1000.0/avg,frames[dur/2],frames[int(dur*0.95)],frames[int(dur*0.99)],frames.back(),peak,m.world_ms,cpu[int(dur*0.95)],max_draws,max_tris,max_objects,K.meshes.size(),max_mem,monsters,projectiles,combat_state()])
	if raw:raw.close()
	if views:views.write(args[args.find("--view-times")+1])
	var exit_code=0
	if report:
		if not campaign.is_empty():results.insert(0,rate_line("Campaign (co-op)" if paired else "Campaign (solo)",campaign))
		var file=FileAccess.open(args[args.find("--report")+1],FileAccess.WRITE)
		if file:
			var scale_label=" FSR %d%%"%fsr if fsr else ""
			file.store_line("Parallax Protocol   /   "+["Economy","Balanced","Cinematic"][mode]+scale_label)
			file.store_line(RenderingServer.get_video_adapter_name()+"   /   "+RenderingServer.get_current_rendering_driver_name().to_upper()+"   /   "+str(root.size))
			file.store_line("V-Sync %s   /   FPS cap %s   /   110 warm-up frames per room"%["off" if DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_DISABLED else "on","off" if Engine.max_fps==0 else str(Engine.max_fps)])
			file.store_line("")
			file.store_line("%-21s%10s%10s%10s%9s"%["Scene","Avg FPS","5% low","1% low","Frames"])
			file.store_line("\n".join(results))
			file.store_line("")
			file.store_line("Lows use the average time of the slowest 5% or 1% of frames.")
			if paired:file.store_line("Both pilots run locally. The replay excludes network delay.")
			file.close()
		else:
			printerr("FAIL cannot write the benchmark report")
			exit_code=2
	m.lan.team=null
	m.audio.shutdown()
	await m.drain_audio()
	tree.quit(exit_code)

func valid_option(flag:String,value:String) -> bool:
	match flag:
		"--fsr":return value in ["70","85"]
		"--cap":return value.is_valid_int() and int(value)>=30 and int(value)<=360
		"--report":return value.get_extension() in ["txt","tmp"]
		_:return value.get_extension()=="csv"
