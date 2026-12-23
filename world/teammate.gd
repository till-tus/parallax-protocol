extends "res://world/crew/movement.gd"

# Presentation follows the remote simulation. No poses, timing or mesh
# dimensions are used for gameplay, network packets or collision queries.
const K=preload("res://world/kit.gd")
const Blaster=preload("res://world/blaster.gd")
var trail=preload("res://world/crew/dash_trail.gd").new()
var weapon
var rack={}
var version:=-1
var shade:MeshInstance3D
var footprints:={}

func build(player):
	fit(player.run.hero)
	add_child(trail)
	shade=K.shadow(self,O,.93,.72,.24)
	for side in ["R","L"]:footprints[side]=K.shadow(self,O,.27,.424,.52)
	shots=player.gun_ticks
	update_pose(player)

func equip(run):
	for id in rack.keys():
		var index=run.weapon_index(id)
		if index<0 or rack[id].charms!=run.weapons[index].mods:
			rack[id].free()
			rack.erase(id)
	for slot in run.weapons:
		if not rack.has(slot.id):
			var model=Blaster.new()
			add_child(model)
			model.build(slot.id,run.paint,false,slot.mods.duplicate())
			rack[slot.id]=model
		rack[slot.id].visible=slot.id==run.gun()
	weapon=rack[run.gun()]
	version=run.loadout_version

func update_pose(player,dt:float=0.,motion:float=1.,flashes:bool=true):
	if version!=player.run.loadout_version:equip(player.run)
	var span=player.time-last_time
	advance_pilot(player,dt,motion)
	trail.sample(self,player,span,motion,flashes)
	var kick=recoil*motion
	var tilt=sin(reload*PI)
	var pull=smoothstep(.15,.43,reload)*(1.-smoothstep(.59,.83,reload))
	weapon.mag.position=weapon.rest_mag+Vector3(-.055,-.285,.031)*pull
	weapon.mag.rotation.z=-.22*pull
	carry_weapon(weapon,kick)
	ground_contact(player.arena)
	weapon.slide.position.z=kick*.043+.03*tilt
	weapon.elapsed+=dt*motion
	weapon.animate_mechanism(player,dt,kick,tilt,player.run.ammo()/float(player.run.capacity()),motion)
	match weapon.id:
		"spinner":weapon.rotor.rotation.z+=dt*player.spin*29.*motion
		"bounce","disc":weapon.rotor.rotation.y+=dt*(3.52+kick*13.4)*motion
		"snub":weapon.rotor.rotation.z=lerp_angle(weapon.rotor.rotation.z,shots*PI/3,1.-exp(-dt*18))
		"tesla":weapon.rotor.rotation.z+=dt*(1.9+kick*13.)*motion

# Grounding at the actual boots matters most with a bright floor or the
# low preset where shadow maps are disabled. Keep cover and gaps clear.
func ground_contact(arena):
	var height=maxf(0.,position.y-arena.floor_at(position))
	shade.position.y=.012-height
	shade.visible=height<4. and not arena.over_gap(position)
	shade.transparency=smoothstep(.04,4.,height)*.88
	for side in footprints:
		var foot=pose_of("Foot"+side)
		var spot:MeshInstance3D=footprints[side]
		var point=foot*Vector3(0,-.091,-.05)
		var world=transform*point
		var floor_y=arena.floor_at(world)
		var gap=world.y-floor_y
		spot.visible=gap>-.095 and gap<.42 and not arena.over_gap(world)
		if spot.visible:
			spot.position=Vector3(point.x,floor_y-position.y+.016,point.z)
			spot.rotation.y=foot.basis.get_euler().y
			spot.transparency=smoothstep(.01,.42,gap)
