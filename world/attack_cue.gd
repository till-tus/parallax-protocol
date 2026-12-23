extends RefCounted

# A visible charge runs from the outer supports to the actor. Different
# families telegraph along, across or around the direction of attack.
# No centre flare over the weak spot. The mark at the feet is legible
# from behind and remains present at minimum motion and reduced flashes.
const K=preload("res://world/kit.gd")
const Bot=preload("res://game/bot.gd")
const Foot=preload("res://world/forecast.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
enum Style { PULSE, VOLLEY, RAM, RING, BEAM, LIFT }
const DEFAULTS={
	"hop":"pounce","bull":"ram","flux":"ferro","gauss":"ram","well":"tide","drum":"wave",
	"atlas":"jump","snipe":"beam","vessel":"beam","iris":"fan","choir":"echo","sol":"ember",
	"umbra":"spiral","eclipse":"penumbra","gyro":"orbit","fan":"fan","guard":"guard",
	"echo":"echo","chime":"reprise","lob":"mortar","rime":"quench","dipole":"poles",
	"buzz":"buzz","wisp":"ember","dart":"dart","facet":"prism"
}
var vanes:Array[MultiMesh]=[]
var fittings:Array[Transform3D]=[]
var last_heat:=-1.
var last_spent:=-1.
var glass=[]
var root
var base
var marker
var fire
var pin
var gesture:=Style.PULSE
var was_charging:=false
var last_burst=0
var loaded:=0.
var rested:=0.
var release:=0.
var beat:=0.
var forms:=0
var family:=""
var radius:=1.
var turning:=0.

static func style(attack:String):
	match attack:
		"jump","pounce","ram":return Style.RAM
		"lens","quench","cascade","mortar","poles","tide":return Style.LIFT
		"beam":return Style.BEAM
		"reprise","wave","orbit","penumbra","carousel","wheel","spiral","frost":return Style.RING
		"fan","ember","guard","echo","ferro":return Style.VOLLEY
	return Style.PULSE

func fit(o):
	var kind=o.kind
	radius={"buzz":1.68,"eclipse":1.39,"chime":1.29,"vessel":1.45,"bull":1.34,"rime":1.33,"fan":1.29,
		"dipole":1.33,"gyro":1.31,"drum":1.38,"echo":1.23,"atlas":1.576,"gauss":1.48,"choir":1.539,
		"iris":1.57,"sol":1.57,"umbra":1.74}.get(kind,1.14)
	base=ShaderMaterial.new()
	base.shader=Foot
	base.set_shader_parameter("tint",Color(o.color))
	root=K.node(o.pivot)
	root.visible=false
	fire=K.light("ff442a",1.388).duplicate()
	pin=K.light("fff2ac",1.72).duplicate()
	# All six vanes share four fittings. Preserve each one's size, colour
	# and position while submitting only four draws at full charge.
	var beam=Node3D.new()
	beam.rotation.z=-PI*.5
	K.cyl(beam,Y*.194,.077,.39,fire,0,6,.007)
	K.cyl(beam,Y*.146,.049,.364,pin,0,5,.004)
	K.ball(beam,O,Vector3(.126,.207,.109),fire,10)
	K.ball(beam,Y*.018+Z*.038,Vector3(.075,.118,.074),pin,9)
	for piece in beam.get_children():
		vanes.append(K.instances(root,piece.mesh,piece.material_override,6,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
		fittings.append(beam.transform*piece.transform)
	beam.free()
	o.strike=root
	o.alert_ring=K.ring(o,Y*.046,1.,.04,base,false,68)
	K.unshadowed(o.alert_ring)
	marker=K.node(o.pivot)
	# The outer ferrule keeps the warning visible against a white skylight.
	var key=K.node(marker,Y*.112)
	K.cyl(key,O,.058,.335,fire,.015,8,.098)
	K.cyl(key,Y*.044+Z*.056,.032,.223,pin,.007,7,.046)
	K.ball(marker,-Y*.198,.154,fire,14)
	K.ball(marker,-Y*.198+Z*.051,.072,pin,10)
	K.unshadowed(marker)
	marker.visible=false
	marker.position.y=1.583 if o.elite_mark else (1.493 if kind in ["lob","fan","rime","chime","eclipse"] else 1.315)
	o.warning=marker

func update(dt:float,e:Bot,wind:float,hit:float,arrive:float,floor_height:float,motion:float,flashes:bool,o):
	var waiting=e.wind>0.
	var following=e.burst>0 and e.burst_time>.0
	var lunging=e.charge>.0 or e.jumping>.0
	var live=e.spawn<=0 and e.phase_lock<=0.
	var name=e.attack if not e.attack.is_empty() else DEFAULTS.get(e.kind,"dart")
	if family!=name:
		family=name
		gesture=style(name)
		forms=[2,4,4,6,2,4][gesture]
		for mesh in vanes:mesh.visible_instance_count=forms
		base.set_shader_parameter("mode",gesture)
	var just_fired=live and not waiting and ((was_charging and (e.recover>0. or following or lunging)) or (last_burst>e.burst))
	was_charging=waiting
	last_burst=e.burst
	if e.spawn>0 or e.phase_lock>0:beat=0.
	if just_fired:beat=1.
	else:beat=maxf(0.,beat-dt*3.976)
	var echoes=1.-smoothstep(.0,.239,e.burst_time) if following else 0.
	loaded=(wind if waiting else (.32+.51*echoes if following else 0.)) if live else 0.
	release=maxf(hit,beat*beat) if live else 0.
	var resting=e.recover>0. and not waiting and not following and not lunging and live
	rested=lerpf(rested,smoothstep(.0,.161,e.recover) if resting else 0.,1.-exp(-dt*(17. if resting else 23.)))
	if not resting and rested<.00001:rested=0.
	var ready=smoothstep(.011,.916,loaded)
	var heat=(ready+.13*release) if flashes else .361*ready
	var spent=rested*(1.-ready)
	if last_heat!=heat or last_spent!=spent:
		o.glow.emission_energy_multiplier=1.27+.54*heat-.46*spent
		o.scarlet.emission_energy_multiplier=2.1+.684*heat-.783*spent
		for screen in glass:
			screen.set_shader_parameter("anticipation",heat)
			screen.set_shader_parameter("spent",spent)
		pin.emission_energy_multiplier=1.28+.51*heat
		fire.emission_energy_multiplier=1.09+.298*heat
		last_heat=heat
		last_spent=spent
	marker.visible=waiting and live and wind>.663 and not e.boss
	if marker.visible:
		var size=.854+.269*smoothstep(.64,.927,wind)
		marker.scale=Vector3.ONE*size
	var circle=o.alert_ring
	circle.visible=e.spawn>0 or (waiting and wind>.15) or e.phase_lock>0 or lunging or following
	if circle.visible:
		var size=e.radius*(1.304+.6*(1.-arrive)+.17*motion*(1.-ready))
		circle.scale=Vector3(size,1.,size)
		circle.position.y=-floor_height+.057
		base.set_shader_parameter("charge",loaded if not lunging else 1.)
		base.set_shader_parameter("arrival",e.spawn>0 or e.phase_lock>0)
	var gather=smoothstep(.156,.648,loaded)
	var fade=release*motion if flashes else 0.
	root.visible=(gather>.009 or fade>.12) and live and not lunging
	if not root.visible:return
	# All vanes stay outside the head. Converge to a pair of flares for a
	# beam, lift for an overhead attack or close into a ring for a wave.
	var recoil=(1.-fade)*fade*2.39
	var compress=motion*(1.-ready)*.297
	var height=.11
	var separation=radius+compress+.427*recoil
	var strength=maxf(gather,fade)
	turning+=dt*motion*(.32+.37*ready)
	for j in forms:
		var side=1. if j%2==0 else -1.
		var band=j/2
		var theta=.0
		var length=.974
		var z=.336
		match gesture:
			Style.RAM:
				theta=.112+band*.176
				length=1.16-band*.266
				height=.006
				z=.59
			Style.BEAM:
				length=1.61
				z=.724
			Style.LIFT:
				theta=.611+.483*band
				length=.811+.37*band
				height=.087
			Style.VOLLEY:
				theta=.274+(.293+compress*.8)*band
				length=1.-.216*band
			Style.RING:
				theta=j*TAU/6.+.121+turning
				side=1.
				z=.391
				length=.863
			_:theta=.218
		theta=theta if side>0. else PI-theta
		var radial=X.rotated(Z,theta)
		var size=Vector3(maxf(.012,(.654+.471*strength)*length*(1.-recoil*.57)),.834,.811)*maxf(.029,strength)
		var vane=Transform3D(Basis(Z,theta)*Basis.from_scale(size),radial*separation+Y*height+Z*z)
		for i in vanes.size():vanes[i].set_instance_transform(j,vane*fittings[i])
