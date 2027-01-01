extends Node

const C=preload("res://game/catalog.gd")
const K=preload("res://world/kit.gd")
const B=preload("res://world/blaster.gd")
const Pendulum=preload("res://world/pendulum.gd")
const Studio=preload("res://world/studio.gd")
const ReflectedLight=preload("res://world/reflected_light.gd")
const Muzzle=preload("res://world/muzzle.gd")
const Gloves=preload("res://world/gloves.gd")
const Z=Vector3.ZERO
const CHAIN_GOLD="e9b05d"

var vp:SubViewport
var surface:TextureRect
var camera:Camera3D
var frame_size:Vector2i
var view_offset:Vector2i
var full_view:SubViewport
var combat_view:SubViewport
var studio:WorldEnvironment
var pivot:Node3D
var model:B
var chains=[]
class Instrument:
	var gun:B
	var flash:Muzzle
	var pendants:Array=[]
var rack:Dictionary={}
var appearance:Array=[]
var hero:int
var hands:Node3D
var fill=ReflectedLight.new()
var lamp:OmniLight3D
var flash:Muzzle
var kick:=0.0
var kick_v:=0.0
var lift:=0.0
var lift_v:=0.0
var tilt:=0.0
var kick_spin:=0.0
var trigger_clock:=0.0
var bob:=0.0
var step_size:=0.0
var sway:=Vector2.ZERO
var last_sway:=Vector2.ZERO
var roll:=0.0
var clock:=0.0
var version:=-1
var switching:=0.0
var holster:=0.
var exchanging:=false
var swap_length:=.31
var reload_clock:=0.0
var big:=false
var impulse:=0.0
var reload_soft:=0.0
var reload_drop:=0.0
var model_home:=Vector3.ZERO
var paused:=false
var quality:=2
var weapon_scale:=1.0
var inspect:=0.0
var focus:=0.0
var flashes:=true
var showing:=false
var inspecting:=false
var character_flair:=0.0
var measure:=0.0
var gauntlet:=false

func make_view(label:String) -> SubViewport:
	var view=SubViewport.new()
	view.name=label
	view.transparent_bg=true
	# Keep the muzzle and sights sharp while skipping subdivisions smaller
	# than a quarter of a pixel on the far side of the weapon.
	view.mesh_lod_threshold=.25
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if full_view:view.world_3d=full_view.find_world_3d()
	else:view.own_world_3d=true
	add_child(view)
	var lens=Camera3D.new()
	lens.set_perspective(57.,.014,3.)
	view.add_child(lens)
	return view

func create(root:Control,q:int=2):
	full_view=make_view("Instrument")
	combat_view=make_view("Sights")
	studio=Studio.setup(full_view,0,true,q)
	vp=full_view
	camera=vp.get_camera_3d()
	surface=TextureRect.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	surface.texture=vp.get_texture()
	root.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_quality(q)
	get_viewport().size_changed.connect(resize)
	pivot=K.node(full_view)
	lamp=Studio.light(full_view,Vector3(0,0,-0.75),"fff3d4",0,1.04)
	lamp.omni_attenuation=0.89
	lamp.light_specular=0.29
	fill.create(full_view)
	active(true)

func set_quality(q:int):
	quality=q
	studio.environment.ssao_enabled=q>=1
	full_view.get_node("KeyLight").shadow_enabled=q>=1
	for view in [full_view,combat_view]:
		view.msaa_3d=Viewport.MSAA_4X if q>=2 else (Viewport.MSAA_2X if q==1 else Viewport.MSAA_DISABLED)
	resize()

func resize():
	var window_size=get_window().size
	if window_size.x<10 or window_size.y<10:
		return
	var actual_height=mini(roundi(window_size.y*1.35) if quality==2 else window_size.y,1440 if quality==2 else 1080)
	if quality==0:
		actual_height=mini(actual_height,800)
	frame_size=Vector2i(roundi(actual_height*float(window_size.x)/window_size.y),actual_height)
	full_view.size=frame_size
	# Only render the lower right during ordinary play. Shift the near plane
	# by whole pixels, keeping the same pixel density and muzzle projection.
	# Both cameras share the same scene. Only the displayed one renders.
	var margin=maxi(0,roundi(frame_size.x*.5-actual_height*.55))
	# Keep the half-resolution AO grid aligned with the full-size view.
	var trim=Vector2i(margin,roundi(actual_height*.285))/8*8
	combat_view.size=frame_size-trim
	var lens=combat_view.get_camera_3d()
	var pixel=2.*lens.near*tan(deg_to_rad(57.)*.5)/frame_size.y
	lens.set_frustum(combat_view.size.y*pixel,Vector2(trim.x,-trim.y)*.5*pixel,lens.near,lens.far)
	place_view()
	if surface.visible and vp.render_target_update_mode!=SubViewport.UPDATE_ALWAYS:
		live(false)

func place_view():
	view_offset=frame_size-vp.size
	surface.anchor_left=float(view_offset.x)/frame_size.x
	surface.anchor_top=float(view_offset.y)/frame_size.y

func select_view(view:SubViewport):
	if view==vp:return
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp=view
	camera=vp.get_camera_3d()
	surface.texture=vp.get_texture()
	place_view()
	active(surface.visible)

func active(on:bool):
	surface.visible=on
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func live(on:bool):
	# The weapon pose freezes behind a menu. Render that last pose once,
	# then let the overlay reuse its texture until play or a resize.
	if surface.visible:
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_ONCE
		if not on and not RenderingServer.frame_post_draw.is_connected(freeze_view):
			RenderingServer.frame_post_draw.connect(freeze_view,CONNECT_ONE_SHOT)

func freeze_view():
	# UPDATE_ONCE stops rendering internally but can leave the node's mode
	# unchanged. Reset it so a later size change can request a fresh shot.
	if vp.render_target_update_mode==SubViewport.UPDATE_ONCE:
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED

func clear_rack():
	for item:Instrument in rack.values():item.gun.free()
	rack.clear()
	appearance.clear()
	model=null
	flash=null
	chains=[]
	version=-1

func equip(run):
	# Models are expensive to assemble. Prepare both slots when the loadout
	# changes, then switch visibility while the outgoing weapon is stowed.
	var next=[run.get_instance_id(),run.hero,run.paint,run.pendants(),run.keepsake_rank,run.secondary_rank,run.gilded.duplicate()]
	if version<0 or next!=appearance:
		clear_rack()
		appearance=next
	for id in rack.keys():
		if run.weapon_index(id)<0:
			rack[id].gun.free()
			rack.erase(id)
	for slot in run.weapons:
		if not rack.has(slot.id):
			var item=Instrument.new()
			item.gun=B.new()
			pivot.add_child(item.gun)
			item.gun.build(slot.id,run.paint,true,run.charms)
			build_chain(run,item)
			item.flash=Muzzle.new()
			item.gun.muzzle.add_child(item.flash)
			item.flash.mount(item.gun)
			rack[slot.id]=item
		rack[slot.id].gun.visible=slot.id==run.gun()
	var selected:Instrument=rack[run.gun()]
	model=selected.gun
	flash=selected.flash
	chains=selected.pendants
	flash.age=flash.lifetime
	model.coolant=0.
	for link in chains:
		link.initialized=false
		link.pin_speed=Z
		link.remaining=0.
		link.speeds.fill(Z)
	if hands and hero!=run.hero:
		hands.free()
		hands=null
	version=run.loadout_version
	hero=run.hero
	trigger_clock=0.
	big=model.big
	model_home=Vector3(0.348,-0.182,-0.817)
	if run.gun() not in ["popper","snub"]:model_home+=Vector3(.013,-.012,-.02)
	if big:
		model_home+=Vector3(0.003,-0.026,-0.093)
	if run.gun() in ["rail","syrup"]:
		model_home+=Vector3(0.018,-0.027,-0.04)
	if not hands:
		hands=Gloves.new()
		pivot.add_child(hands)
		hands.make(model,hero)
	else:hands.hold(model)
	switching=1.0
	reload_clock=0.
	kick=0
	kick_v=0
	reload_soft=0
	reload_drop=0

func build_chain(run,item:Instrument):
	var gun=item.gun
	var link_root=K.node(gun)
	# Two independent flush swivels. The stagger leaves both silhouettes
	# readable without a bracket, even on the smallest receiver.
	var gems=run.pendants()
	var paired=gems.size()>1
	var depth=Pendulum.SOCKETS[gun.id]
	for i in gems.size():
		var id=gems[i]
		var metal=B.finish(CHAIN_GOLD if id in run.gilded else "b4cfdf",0.205,0.715)
		var point=Vector3(-depth,-.022,-.051)
		if paired:
			point+=Vector3(0,.014,-.079) if i==0 else Vector3(0,-.013,.051)
		K.rod(link_root,point+Vector3.RIGHT*.006,point+Vector3.RIGHT*.057,.0076,metal,20)
		K.rod(link_root,point+Vector3.RIGHT*.009,point+Vector3.RIGHT*.019,.0121,gun.bolt,20)
		K.rod(link_root,point-Vector3.RIGHT*.001,point+Vector3.RIGHT*.008,.0094,metal,20)
		K.ball(link_root,point-Vector3.RIGHT*.0018,.0116,gun.accent,14)
		K.ring(link_root,point-Vector3.UP*0.003,0.0083,0.0026,metal,true,18)
		var pin=K.node(link_root,point-Vector3.UP*0.007)
		var chain=Pendulum.new()
		chain.mount(pin,metal,id,run.charm_rank(id),gun.big,depth,paired)
		item.pendants.append(chain)

func on_event(event:Dictionary):
	match event.tag:
		"switch","equipped":
			exchanging=true
			holster=0.
		"charm":
			for link in chains:
				if link.charm_id==event.get("id",""):link.remaining=.42
			impulse+=.64
		"fire":
			trigger_clock=.127
			kick_v+=event.kick*14.8
			kick_spin=randf_range(-0.051,0.048)
			impulse+=event.kick*8
			if flash:flash.ignite()
		"jump":
			lift_v-=0.48
		"pad":
			lift_v-=0.98
		"land":
			lift_v-=1.1*event.force
			impulse+=event.force
		"dash":
			kick_v-=0.78
			lift_v-=0.53
			impulse-=1.3
		"hurt":
			kick_v+=0.71
			impulse+=1.03
		"loaded":
			lift_v+=0.66
			kick_v+=0.47

func render(dt:float,g,look_delta:Vector2,motion:float=1.0):
	if paused:
		return
	var outgoing=false
	if version!=g.run.loadout_version:
		# Keep the old weapon visible on the way down. Exchange models only
		# under the frame and be back on target when the simulation can fire.
		if exchanging and version>=0 and g.swap_left>0 and model and model.id!=g.run.gun():
			if holster<=0.:swap_length=g.swap_left+dt
			holster+=dt
			outgoing=holster<swap_length*.353 and g.swap_left>0.04 and motion>.01
		if not outgoing:
			var first=version<0
			equip(g.run)
			exchanging=false
			holster=0.
			swap_length=.328 if first else (maxf(.045,g.swap_left) if g.swap_left>0. else .161)
			switching=1.+dt/swap_length
	clock+=dt
	var plane=Vector3(g.vel.x,0,g.vel.z)
	var speed=minf(1,plane.length()/7.86)
	var right=g.dir.cross(Vector3.UP).normalized()
	var strafe=right.dot(plane)/8.0
	var walk=1.0 if g.grounded and g.dash_left<=0 else 0.21
	step_size=lerpf(step_size,speed*walk,1-exp(-dt*12.0))
	bob+=dt*9.68*(0.62+0.38*speed)
	last_sway=sway
	sway=sway.lerp((look_delta*0.027/maxf(dt,0.001)).limit_length(0.137),1.0-exp(-dt*16))
	sway=sway.lerp(Vector2.ZERO,1.0-exp(-dt*2))
	roll=lerpf(roll,clampf(-strafe*0.068,-0.158,0.158),1.0-exp(-dt*8.0))
	switching=maxf(0,switching-dt/swap_length)
	if g.reload_left>0:
		reload_clock=clampf(g.reload_progress(),0,1)
	elif reload_clock>0.:
		reload_clock=minf(1.,reload_clock+dt*5.45)
		if reload_clock>=1.:reload_clock=0.
	var reload_ratio=reload_clock
	var tilt_target=smoothstep(0,.224,reload_ratio)*(1.0-smoothstep(.683,.989,reload_ratio))
	reload_soft=lerpf(reload_soft,tilt_target,1-exp(-dt*(44 if g.reload_left<=0. else 29)))
	reload_drop=smoothstep(.216,.468,reload_ratio)*(1.0-smoothstep(.526,.741,reload_ratio))
	var substeps=maxi(1,ceili(dt*120.0))
	for j in substeps:
		var d=dt/substeps
		kick_v+=(-kick*525-kick_v*31)*d
		kick+=kick_v*d
		lift_v+=(-lift*293-lift_v*22)*d
		lift+=lift_v*d
	kick=clampf(kick,-0.047,0.079)
	var bob_x=(sin(bob)*0.014*step_size+0.0025*sin(clock*1.82))*motion
	var bob_y=(sin(bob*2-0.9)*0.0084*step_size+0.0039*sin(clock*2.7))*motion
	var stow=pow(switching,2.04)
	if outgoing:stow=smoothstep(.0,.349,holster/swap_length)
	stow*=.14+.86*motion
	var airborne=clampf(g.vel.y*0.0022,-0.029,0.027)*motion
	var rush=g.dash_left/0.185
	var y_rattle=sin(reload_ratio*PI*4)*0.012*motion
	var aspect=float(frame_size.x)/frame_size.y
	var dist=clampf(aspect/(16.0/9.0),0.72,1.26)
	var can_inspect=inspecting and g.dash_left<=0.0 and g.reload_left<=0.0 and fire_delay_safe(g)
	inspect=lerpf(inspect,1.0 if can_inspect else 0.0,1.0-exp(-dt*(6.8 if can_inspect else 18.0)))
	showing=can_inspect and inspect>.312
	focus=lerpf(focus,1.0 if g.focussed and not can_inspect and g.reload_left<=0 else 0.0,1.0-exp(-dt*12.7))
	var origin=model_home
	origin.x*=dist
	origin.x-=focus*origin.x*0.72
	origin.y-=focus*(.020 if model.id in ["rail","tesla","rocket","swarm","bounce","spinner"] else -.003)
	origin.z+=focus*.036
	# Protect the rear readout on the longest two-handed instruments
	# during focus. The reticle needs space above the coil as well.
	origin.z+=(weapon_scale-1.0)*(.425 if weapon_scale>1.0 else .56)
	pivot.position=origin+Vector3(bob_x-0.23*sway.x*motion-0.082*reload_soft+0.13*stow,
		bob_y+lift*motion-airborne+0.2*sway.y*motion-0.031*reload_soft-0.068*rush-0.527*stow+y_rattle,
		kick*0.82*motion-0.061*reload_soft-0.036*rush)
	pivot.rotation=Vector3(0.046+kick*1.48*motion+airborne+sway.y*0.47*motion+0.27*reload_soft-0.58*stow,
		((0.158 if model.id=="popper" else .237)*dist)*(1.0-focus*0.7)+sway.x*motion+0.37*reload_soft-0.51*stow,
		-0.067+roll*motion+kick_spin*kick*11*motion-0.89*reload_soft-0.45*rush+0.29*stow)
	if inspect>0.001 and not outgoing:
		var stance=Vector3(0.146*dist,-0.046+0.009*motion*sin(clock*1.67),-0.622 if big else -0.544)
		pivot.position=pivot.position.lerp(stance,inspect)
		pivot.rotation=pivot.rotation.lerp(Vector3(0.126,1.014+sin(clock*1.6)*0.14*motion,0.16*sin(clock*1.86)*motion),inspect)
	trigger_clock=maxf(0.,trigger_clock-dt)
	if not outgoing:model.motion(dt,g,trigger_clock,reload_ratio,reload_drop,motion,flashes,focus)
	var pull=smoothstep(.0,.108,trigger_clock)
	model.trigger.position.z=.0072*pull
	hands.pose(dt,reload_soft,reload_drop,pull,reload_ratio,pivot,motion,clampf(g.power_left*3.0,0.,1.),flashes)
	for link in chains:
		link.remaining=maxf(0,link.remaining-dt)
		link.advance(dt,pivot.transform,sway-last_sway,impulse,motion,flashes,link.remaining,reload_soft)
	impulse=0
	fill.update(dt,g,flashes)
	var intensity=flash.advance(dt,flashes,motion,focus)
	# A tilted rifle and the support hand can reach the opposite edge
	# during a reload or inspection. Never reallocate render targets mid-pose.
	# Warm the full target under the opening shutters, before the first reload.
	select_view(full_view if switching>.9 or inspect>.001 or reload_soft>.001 or reload_ratio>0. else combat_view)
	lamp.position=model.muzzle.global_position+Vector3(-0.08,0.06,0.045)
	lamp.light_color=Color(model.light_color)
	lamp.light_energy=intensity*.224*motion

func muzzle_uv() -> Vector2:
	if model==null:
		return Vector2(0.61,0.605)
	return screen_uv(model.muzzle.global_position)

func screen_uv(point:Vector3) -> Vector2:
	return (Vector2(view_offset)+camera.unproject_position(point))/Vector2(frame_size)

func fire_delay_safe(g) -> bool:
	return g.fire_cd<=0.01 and g.swap_left<=0.0 and g.burst==0
