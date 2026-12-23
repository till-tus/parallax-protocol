extends "res://world/crew/puppet.gd"

# Metres along the ground, ankle lift and foot pitch over one stride.
# Contact (first three keys), toe-off, folded recovery, reach and heel strike.
# Sampling across the wrap keeps velocity continuous between footfalls.
const STRIDE=[
	Vector3(.345,.009,.124), Vector3(.112,0.,0.), Vector3(-.121,.003,-.012),
	Vector3(-.354,.066,-.412), Vector3(-.533,.189,-.79), Vector3(-.55,.314,-1.11),
	Vector3(-.388,.381,-1.19), Vector3(-.166,.344,-.95), Vector3(.058,.271,-.65),
	Vector3(.267,.193,-.37), Vector3(.425,.129,-.054), Vector3(.475,.066,.19)
]

# All of these channels can overlap. A dash doesn't restart the stride or
# clear the jump, and touching down doesn't cancel weapon or aim motion.
var clock:=0.
var cycle:=0.
var yaw_lag:=0.
var turn_rate:=0.
var pitch:=0.
var velocity:=Vector3.ZERO
var travel:=Vector3.ZERO
var speed:=0.
var stride:=Vector3.FORWARD
var inertia:=Vector3.ZERO
var airborne:=0.
var lift:=0.
var lead:=1.
var next_lead:=1.
var jump_age:=1.
var last_rise:=0.
var push:=0.
var kneel:=0.
var landing:=0.
var impact:=0.
var since_land:=1.
var burst:=0.
var burst_dir:=Vector3.FORWARD
var grounded:=true
var focus:=0.
var raise:=0.
var brace:=0.
var crowded:=0.
var recoil:=0.
var shot_age:=1.
var plants:={}
var landing_soon:=0.
var shots:=0
var reload:=0.
var swap:=0.
var gait:=0.
var swing:=0.
var weight:=0.
var dip:=0.
var breath:=0.
var fall:=0.
var carry:=0.
var shoot_hand:=0.
var release_speed:=0.
var stride_weight:=0.
var last_time:=-1.
var sample_pos:=Vector3.ZERO
var pivot_step:=0.
var pose_time:=0.
var lower_yaw:=0.
var lean:=Vector3.ZERO
var balance_point:=Vector3.ZERO
var dash_axis:=Vector3.FORWARD
var follow:=Vector3.ZERO
var tip_drag:=Vector3.ZERO

func sample_stride(phase:float) -> Vector3:
	var t=fposmod(phase,1.)*STRIDE.size()
	var i=floori(t)
	return STRIDE[i].cubic_interpolate(STRIDE[(i+1)%STRIDE.size()],STRIDE[i-1],
		STRIDE[(i+2)%STRIDE.size()],t-i)

# Sample the pilot only when lockstep has new data. Velocity from the
# resolved position stops running feet against a wall or the other player.
func advance_pilot(player,dt:float,motion:float):
	var now:float=player.time
	var span=now-last_time
	var instant=last_time<0. or span>.24 or span<0.
	var yaw=atan2(-player.dir.x,-player.dir.z)
	var elevation=asin(clampf(player.dir.y,-1.,1.))
	if instant:
		rotation.y=yaw
		pitch=elevation
		travel=player.vel
		velocity=Vector3(travel.x,0,travel.z)
		plants.clear()
		shot_age=1.
		grounded=player.grounded
		airborne=float(not grounded)
		kneel=float(player.downed)
		shots=player.gun_ticks
		recoil=0.
		clock=now
		since_land=1.
		jump_age=1.
		last_rise=player.vel.y
		pose_time=0.
		impact=0.
		landing_soon=0.
		landing=0.
		focus=float(player.focussed)
		raise=focus
		swap=0.
		follow=O
		tip_drag=O
		lift=clampf(last_rise*.113,-1.,1.)
		burst=float(player.dash_left>0.)
		burst_dir=basis.transposed()*player.dash_dir
		dash_axis=player.dash_dir
		inertia=O
		turn_rate=0.
		pivot_step=0.
		shoot_hand=0.
		release_speed=0.
		reload=0.
		brace=0.
	elif span>.00001:
		travel=(player.pos-sample_pos)/span
		pose_time=minf(.067,pose_time+span)
	if span>.00001 or instant:
		last_time=now
		sample_pos=player.pos
	position=player.pos
	# Spread each 60 Hz sample across display frames. A paused or stalled
	# connection cannot spend the same stride or recoil time twice.
	var body_dt=clampf(dt,0.,pose_time)
	pose_time-=body_dt
	clock+=body_dt
	# Lower a long barrel when the other pilot is within arm's reach.
	# This affects only the remote mesh and never the weapon trace.
	var proximity=0.
	if player.wing:
		var delta:Vector3=player.partner().eye()-player.eye()
		proximity=(1.-smoothstep(.85,1.42,delta.length()))*smoothstep(.61,.96,delta.normalized().dot(player.dir))
	crowded=lerpf(crowded,proximity,1.-exp(-body_dt*22.))
	var turn=angle_difference(rotation.y,yaw)
	rotation.y+=clampf(turn*(1.-exp(-body_dt*27.)),-17.*body_dt,17.*body_dt)
	yaw_lag=angle_difference(rotation.y,yaw)
	turn_rate=lerpf(turn_rate,clampf(yaw_lag*2.7,-1.,1.),1.-exp(-body_dt*13.))
	pitch=lerp_angle(pitch,elevation,1.-exp(-body_dt*21.))
	var timed=1.-exp(-body_dt*15.)
	var local=basis.transposed()
	var planar=Vector3(travel.x,0,travel.z).limit_length(10.)
	velocity=velocity.lerp(planar,1.-exp(-body_dt*20.))
	var accel=local*(planar-velocity)
	inertia=inertia.lerp((accel*.233).limit_length(1.),timed)
	var move=local*velocity
	move.y=0.
	speed=clampf(move.length()*.125,0.,1.)
	if move.length_squared()>.013:
		stride=move.normalized() if instant else stride.lerp(move.normalized(),1.-exp(-body_dt*42.))
	var length=lerpf(1.33,2.8,smoothstep(.04,1.,speed))
	var steps=minf(3.55,move.length()/length)
	# Match the current stride on takeoff. An air jump trades knees over
	# several frames, even if it happens in the middle of a second dash.
	if not player.grounded and player.vel.y-last_rise>3.7:
		jump_age=0.
		if grounded:
			next_lead=1. if cos(cycle*TAU)>.0 else -1.
			if airborne<.05 and burst<.05:lead=next_lead
		else:next_lead=-next_lead
	last_rise=player.vel.y
	jump_age+=body_dt
	push=smoothstep(.0,.105,jump_age)*(1.-smoothstep(.107,.405,jump_age))
	lead=move_toward(lead,next_lead,body_dt*10.4)
	if player.grounded and not grounded:
		impact=clampf(.42-lift*.58,.35,1.)
		since_land=0.
	grounded=player.grounded
	airborne=move_toward(airborne,float(not grounded),body_dt*(6.85 if not grounded else 9.))
	var anticipate=0.
	if not grounded and player.vel.y<0.:
		var deck=player.arena.floor_at(player.pos,player.arena.RADIUS-.002)
		var seconds=maxf(0.,player.pos.y-deck)/maxf(1.,-player.vel.y)
		anticipate=1.-smoothstep(.0,.21,seconds)
	landing_soon=lerpf(landing_soon,anticipate,1.-exp(-body_dt*27.))
	lift=lerpf(lift,clampf(player.vel.y*.113,-1.,1.),1.-exp(-body_dt*18.))
	since_land+=body_dt
	landing=impact*smoothstep(0.,.073,since_land)*(1.-smoothstep(.073,.271,since_land))
	landing*=1.-smoothstep(.0,.83,lift)
	if player.dash_left>0.:dash_axis=player.dash_dir
	# The hips follow the dash in world space even if the player swings
	# the camera around to fire behind them during the recovery.
	burst_dir=local*dash_axis if burst<.05 else burst_dir.lerp(local*dash_axis,timed)
	burst=move_toward(burst,float(player.dash_left>0.),body_dt*(8.8 if player.dash_left>0. else 5.05))
	kneel=move_toward(kneel,float(player.downed),body_dt*(3.25 if player.downed else 2.26))
	var pivot=smoothstep(.13,.74,absf(turn_rate))*(1.-speed)
	pivot_step=lerpf(pivot_step,pivot,timed)
	cycle=fposmod(cycle+body_dt*(steps+1.6*pivot_step)*(1.-.84*airborne)*(1.-.72*burst),1.)
	focus=lerpf(focus,float(player.focussed),timed)
	if shots!=player.gun_ticks:
		shot_age=0.
		brace=.54
		shots=player.gun_ticks
	else:
		brace=maxf(0.,brace-body_dt)
	shot_age+=body_dt
	var force=clampf(10.*C.GUNS[player.run.gun()].kick,.55,1.3)
	recoil=force*1.88*(1.-exp(-shot_age*54.))*exp(-shot_age*15.)
	raise=lerpf(raise,float(brace>0. or player.focussed),1.-exp(-body_dt*(39. if brace>0. else 9.)))
	swap=lerpf(swap,clampf(player.swap_left*6.,0.,1.),1.-exp(-body_dt*19.))
	# A well-timed reload can finish mid-animation. Seat the magazine and
	# return the hand instead of snapping both straight to their rest pose.
	if player.reload_left>0.:
		reload=clampf(player.reload_progress(),0.,1.)
	elif reload>0.:
		reload=move_toward(reload,1.,body_dt*4.85)
		if reload>=1.:reload=0.
	var running=clampf(smoothstep(.08,.51,speed)+airborne+burst,0.,1.)
	var free_arm=running*(1.-raise)*(1.-smoothstep(.0,.11,reload))
	# When a shot or reload interrupts a swing, slow the support hand
	# before reversing direction. Keep the trigger wrist fixed to the gun.
	var goal_speed=clampf((free_arm-shoot_hand)*22.,-6.92,6.92)
	release_speed=lerpf(release_speed,goal_speed,1.-exp(-body_dt*30.))
	shoot_hand=clampf(shoot_hand+release_speed*body_dt,0.,1.)
	locomotion(motion,1. if instant else 1.-exp(-body_dt*36.),timed)

func locomotion(motion:float=1.,settle:float=1.,lag:float=1.):
	var air=smoothstep(0.,1.,airborne)
	var dash=smoothstep(0.,1.,burst)
	fall=smoothstep(0.,1.,kneel)
	var active=(1.-fall)*(1.-dash)
	var run=smoothstep(.19,.89,speed)
	stride_weight=lerpf(stride_weight,smoothstep(0.,.55,speed),settle)
	gait=stride_weight*(1.-air)*active
	var phase=cycle*TAU
	swing=cos(phase-.11)*gait
	weight=cos(phase-.77)*gait
	dip=(.5+.5*cos(phase*2.-1.48))*gait
	breath=sin(clock*2.22+hero*.64)*motion
	var incline=stride*speed*(.164+.145*run)+inertia*.184
	incline.z=minf(.118,incline.z)-.091*push
	lean=lean.lerp(incline.lerp(burst_dir*.61,dash)*(1.-fall),settle)
	var still=(1.-smoothstep(.0,.45,speed))*(1.-air)*active
	var rest_shift=sin(clock*.89+.81*hero)*still*motion
	var lateral=stride.x*speed
	lower_yaw=lerpf(lower_yaw,-.964*lateral-.413*turn_rate,settle)
	var hip_yaw=lower_yaw+.23*swing+.093*rest_shift
	var spine_roll=-lean.x+.096*weight
	var crouch=(.034+.058*dip)*gait+.156*dash+.136*landing*(1.-.52*dash)
	crouch+=.041*air-.013*speed-.019*landing_soon+.027*push
	crouch=.029+lerpf(crouch,.49,fall)
	var shift_x=.038*weight-.048*inertia.x-.025*turn_rate+.026*rest_shift
	var center=Vector3(shift_x,-crouch+.005*breath,.043+.065*landing+.131*fall+.032*inertia.z)
	balance_point=balance_point.lerp(center,settle)
	shift("Pelvis",balance_point)
	turn("Pelvis",Vector3(lean.z*.36,hip_yaw,-.084*weight-.026*lean.x))
	turn("Spine",Vector3(lean.z*.39+.15*pitch-.34*fall-.22*landing,-.69*hip_yaw-.167*swing,.51*spine_roll))
	turn("Chest",Vector3(lean.z*.25+.29*pitch+.021*breath-.39*fall+.077*recoil*motion,
		.167-.31*hip_yaw-.103*swing+.235*turn_rate+.11*sin(PI*reload),.53*spine_roll+.096*swing+.027*rest_shift))
	turn("Neck",Vector3(.19*pitch-.35*lean.z+.075*landing,-.13+.16*swing,.13*lean.x))
	turn("Head",Vector3(.29*pitch-.46*lean.z-.35*fall+.086*landing-.011*breath,
		-.081+.123*swing+.177*turn_rate,.23*fall+.32*lean.x-.06*weight))
	for side in ["R","L"]:
		var s=1. if side=="R" else -1.
		turn("Clavicle"+side,Vector3(.052*weight,.11*swing-.074*s*raise,
			s*(.02*breath+.071*raise-.075*landing+.045*push)+.069*swing))
		footstep(side,s,run,air,dash,hip_yaw)
	expression(clock,Vector2(.59*turn_rate,.45*pitch),speed*.72+.31*dash)
	# Loose parts follow the stride and vertical acceleration a beat later.
	var drag=Vector3(.089*sin(phase*2.-2.2)*gait+.23*lift-.17*landing,
		.31*turn_rate+.14*weight-.24*inertia.x,.091*swing-.101*lateral)*motion
	follow=follow.lerp(drag,lag)
	tip_drag=tip_drag.lerp(follow,lag)
	turn("Hair",Vector3(-.06*sin(clock*1.87)-.211*speed,.081*cos(clock*1.41),.047*sin(clock*1.65))+follow)
	turn("HairTip",Vector3(-.093*speed+.066*sin(phase*2.-3.1)*gait,.12*swing,0.)+tip_drag*.82)
	turn("Antenna",Z*(.068*sin(clock*2.3)+follow.y*.71)+X*follow.x)
	if hero==7:
		var wag=clock*1.37
		var sway=clock*1.9
		turn("Tail",Vector3(.12*sin(sway)-.35*speed-.28*dash-.61*fall,.42*sin(wag)-.24*lateral,0)+follow)
		turn("TailMid",Vector3(.16*sin(sway-.76),.34*sin(wag-.58),0)+tip_drag)
		turn("TailTip",Vector3(.24*sin(sway-1.2),.36*sin(wag-1.3),0)+tip_drag*.83)

func footstep(side:String,s:float,run:float,air:float,dash:float,hip_yaw:float):
	var key=sample_stride(cycle+(.5 if s<0. else 0.))
	var rotation_y=lower_yaw
	var trail=Basis(Y,rotation_y)*Vector3(s*(.154-.04*speed),0,.068*s*(1.-speed))
	# Blend each complete ground pose once. Fading the stride keys as
	# well would pull both feet toward neutral during every transition.
	var foot=trail+Y*.099+stride*(key.x*stride_weight*lerpf(.491,1.,run))
	var forward=clampf(-stride.z,0.,1.)
	var angle=key.z*stride_weight*lerpf(.51,1.,run)*lerpf(.42,1.,forward)
	var back=clampf(stride.z,0.,1.)
	angle=lerpf(angle,clampf(key.x*-.43-.031,-.23,.131)*stride_weight,back)
	var up=maxf(0.,-s*cos(cycle*TAU-.77))
	foot.y+=key.y*stride_weight*lerpf(.31,1.,run)*lerpf(.65,1.,forward)+.091*pivot_step*up
	# Toe contact during push-off, with a much flatter plant for strafes.
	foot.y=maxf(foot.y,.098*cos(angle)+maxf(-.187*sin(angle),.073*sin(angle)))
	# During stance the ankle stays in world space. Ease the constraint
	# away for toe-off and limit it when a rapid reversal changes direction.
	var phase=fposmod(cycle+(.5 if s<0. else 0.),1.)
	if phase<.29 and gait>.36 and dash<.01 and air<.22:
		if not plants.has(side):plants[side]=transform*foot
		var lock=transform.affine_inverse()*plants[side]-foot
		lock.y=0.
		var plant=smoothstep(.0,.063,phase)*(1.-smoothstep(.188,.29,phase))
		foot+=lock.limit_length(.135)*plant*smoothstep(.36,1.,gait)
	else:plants.erase(side)
	var rising=clampf(.5+lift*.5,0.,1.)
	var front=smoothstep(-1.,1.,lead*s)
	var tuck=Vector3(s*.163,.137+.112*rising+.144*front,
		lerpf(.391,-.313,front)*(.57+.43*rising))
	# Gather the knees on the way up, open at the apex, reach for the
	# ground on descent. A second impulse can interrupt any of the three.
	tuck.y+=push*(.064+.069*front)
	tuck.x+=.094*stride.x*speed*(front-.5)+.043*s*(1.-rising)
	tuck.z+=.082*lift+.085*stride.z*speed+.074*push
	var extend=trail+Y*.099+stride*((front-.5)*.371*speed)
	tuck=tuck.lerp(extend,landing_soon)
	foot=foot.lerp(tuck,air)
	angle=lerpf(angle,(-.29-.62*(1.-front)*rising)*(1.-landing_soon),air)
	var drive=lerpf(front,.5+.5*s*burst_dir.x,smoothstep(.28,.92,absf(burst_dir.x)))
	var dash_leg=Vector3(s*.192,.174+.124*drive,.085*s*burst_dir.x)+burst_dir*lerpf(-.448,.187,drive)
	foot=foot.lerp(dash_leg,dash)
	angle=lerpf(angle,-.85+.52*drive,dash)
	foot=foot.lerp(Vector3(s*.164,.11,.48 if s>0 else -.244),fall)
	angle=lerpf(angle,-1.36 if s>0 else 0.,fall)
	# Leave each boot its own lane relative to the hips, including the
	# contact frame of a lateral landing or a quick reversal.
	var outward=Basis(Y,rotation_y)*X*s
	foot+=outward*maxf(0.,.091-outward.dot(foot))
	var toe_out=rotation_y-.167*s+.056*s*up
	var pole=Basis(Y,hip_yaw*.91)*Vector3(s*.344,0,-1.)
	leg(side,foot,Basis(Y,toe_out)*Basis(X,angle),pole)
	turn("Toe"+side,X*maxf(0.,-angle-.54))

func carry_weapon(gun,kick:float):
	var tilt=sin(PI*reload)
	var dash=smoothstep(0.,1.,burst)
	var air=smoothstep(0.,1.,airborne)
	var loose=(1.-raise)*(1.-tilt)
	var sidearm=not gun.HOLDS.has(gun.id)
	var carry_amount=clampf(1.43*speed+.56*air,0.,1.)*loose
	var carry_side=carry_amount if sidearm else 0.
	var roll=.076*weight+.113*inertia.x+.12*turn_rate-.59*tilt+.244*dash
	var sweep=(.47*carry_amount-.44*carry_side)+.21*dash-.105*swing+.31*turn_rate
	# Bring the barrel clear of a raised knee. Fade carry offsets near
	# vertical aim to avoid pointing the muzzle back through the pilot.
	var offset=.129*kick+.315*tilt-.51*swap-.176*loose-.569*crowded
	offset+=.118*swing*loose-.123*landing-.164*dash-.22*carry_side
	offset+=air*(.243*carry_side+.057*push)
	var angle=pitch*(.951-.43*tilt)+offset*cos(pitch)
	angle=lerpf(clampf(angle,-1.47,1.47),-.63,fall)
	var aim=Basis(Y,sweep)*Basis(X,angle)*Basis(Z,roll)
	var chest=pose_of("Chest").origin
	var stock=chest+Vector3(.128-.046*focus,.125+.086*focus,-.056)
	stock+=Vector3(.039*weight+.112*carry_side-.027*turn_rate,-.04*loose-.052*carry_amount+.06*air*loose,
		.064*loose*swing+.044*dash+.049*crowded-.082*absf(sin(angle)))
	stock+=Vector3(.018*inertia.x,-.036*dip+.022*lift+.008*breath,.034*inertia.z)
	var target=stock+aim*Vector3(0,0,-.256+.075*kick+.056*tilt)
	target=target.lerp(Vector3(.105,.57,-.56),fall)
	carry=shoot_hand if sidearm else 0.
	hold_gun(gun,target,aim,reload,kick)

func hold_gun(gun,position_local:Vector3,aim:Basis,progress:float,trigger:float):
	var scale_factor=.62
	gun.transform=Transform3D(aim.scaled(Vector3.ONE*scale_factor),position_local)
	var fore=gun.hold(gun.id) if gun.HOLDS.has(gun.id) else Vector3(0,-.077,-.213)
	var support=gun.transform*(fore+Vector3(-.12,-.058,0))
	var release=smoothstep(.0,.21,progress)*(1.-smoothstep(.8,1.,progress))
	var cell=gun.transform*(gun.mag.position+Vector3(-.124,-.18,.027))
	var goal=support.lerp(cell,release)
	goal.y-=sin(release*PI)*.072
	# When the pistol comes off the shoulder, let the other arm balance
	# the stride. Blend in target space before solving both arm segments.
	var counter=lead*airborne*(.48+.21*push)
	var free=Vector3(-.264+.066*swing,1.142+.125*swing-.069*landing,-.218-.251*swing)
	free+=Vector3(-.124*airborne-.044*push,.123*counter+.058*push,-.244*counter)
	free=free.lerp(Vector3(-.39,1.005,.183),smoothstep(.0,1.,burst))
	var balance=smoothstep(.03,.94,carry)*(1.-fall)
	var support_basis=aim*Basis(Z,1.37-.24*release)
	var loose_basis=Basis(X,1.27+.54*swing+.31*counter)*Basis(Y,-.46)

	# Slide the stock into the shoulder as the muzzle rises. Without
	# this constraint a tall foregrip can drift well past the fingertips.
	var grip=gun.transform*Transform3D(Basis(X,gun.GRIP_RAKE),gun.GRIP_ORIGIN)
	var wrist=grip*Vector3(.067,0,.112)
	var crowd=wrist.z-pose_of("UpperArmR").origin.z+.154
	var space=Vector3.FORWARD*(crowd+sqrt(crowd*crowd+.0001))*.5
	var reach_limit=rest.ForearmL.length()+rest.HandL.length()-.018
	var extension=goal+space-pose_of("UpperArmL").origin
	var excess=extension.length()-reach_limit
	var adjust=-extension.normalized()*(excess+sqrt(excess*excess+.0001))*.5
	adjust*=(1.-balance)*(1.-fall)
	adjust+=space
	gun.position+=adjust
	wrist+=adjust
	arm("R",wrist,elbow("R",wrist,.62),aim*Basis(X,PI*.5+gun.GRIP_RAKE))
	fingers("R",1.,.51+trigger*.14,0,.83)
	goal=(goal+adjust).lerp(free,balance)
	var knee=pose_of("ShinL").origin
	goal=goal.lerp(knee+Vector3(-.085,.102,-.019),fall)
	var halfway=Basis(X,.41)*Basis(Z,.78)
	var hand=support_basis.slerp(halfway,balance).slerp(halfway.slerp(loose_basis,balance),balance)
	hand=hand.slerp(Basis(Y,-.46)*Basis(Z,1.53)*Basis(X,.53),fall)
	arm("L",goal,elbow("L",goal,-.63-.23*balance),hand)
	var curl=.91-.29*sin(release*PI)-.29*balance
	fingers("L",lerpf(curl,.063,fall),lerpf(curl-.13,.018,fall),.06*fall,.54)

# Swing the elbow guide with the reach vector. A fixed world-space pole
# can flip sides as a pilot pulls a weapon in or aims at their feet.
func elbow(side:String,wrist:Vector3,outward:float) -> Vector3:
	var axis=pose_of("UpperArm"+side).origin.direction_to(wrist)
	return Quaternion(Vector3.FORWARD,axis)*Vector3(outward,-1.,0.)
