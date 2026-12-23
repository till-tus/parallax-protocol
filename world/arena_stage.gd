extends Node3D
# Live arena readouts and the relay. The very same emission directions
# used to fire each volley are previewed on the floor during wind-up.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const Loop=preload("res://game/continuum.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var deck
var g
var ivory
var deep
var black
var gold
var titanium
var active
var neon
var warm
var danger
var white
var ink
var boards=[]
var orbit=[]
var project
var collar
var lens
var scope
var beam
var guides=[]
var meters=[]
var indicator=-1
var volley=false
var stage_number:=-1
var emitter_id:=-1
var pulse_number:=-1
var arrive:=0.
var last_salvo:=-1.

func setup(station):
	deck=station
	g=deck.g
	ink=deck.ink
	ivory=deck.ceramic
	deep=deck.trim
	gold=deck.brass
	black=K.mat("111c33",.272,.461)
	titanium=deck.rail
	active=deck.active
	neon=K.light(ink,1.76)
	white=K.light("ffefdc",1.17)
	warm=K.light("ffbd51",1.44)
	danger=K.light("ff354d",1.74)
	for k in 9:meters.append(neon.duplicate())
	var structure=K.node(self)
	floor_dial(structure)
	canopy()
	for bearing in 4:
		var arm=K.node(structure)
		arm.rotation.y=bearing*PI*.5
		board(K.node(arm,Vector3(0,4.658,-24.978)))
	K.batch(structure,2,true)
	make_relay()

func board(n:Node3D):
	K.box(n,O,Vector3(8.39,3.664,.194),deep,.107)
	K.box(n,Z*.041,Vector3(8.225,3.538,.159),gold,.084)
	K.box(n,Z*.079,Vector3(8.124,3.437,.172),black,.083)
	K.box(n,Vector3(-1.023,0,.172),Vector3(.028,2.658,.014),titanium,0)
	var number=K.label(n,Vector3(-2.499,-.184,.181),"01",1.916,"fff3d4","fff3d4",0)
	K.label(n,Vector3(-2.46,.872,.181),"W A V E",.372,ink,ink,0)
	K.label(n,Vector3(1.499,.446,.173),"CONTINUUM",.83,"fff3e4","fffef2",0)
	K.label(n,Vector3(1.469,-.252,.173),C.ZONES[g.run.zone()].name.to_upper(),.364,ink,ink,0)
	var bars=[]
	for i in 5:
		var p=Vector3(.823*(i-2)+1.477,-.818,.181)
		K.box(n,p,Vector3(.706,.205,.05),deep,.022)
		var bar=K.box(n,p+Z*.038,Vector3(.649,.158,.031),active,.011)
		bar.set_meta("dynamic",true)
		bars.append(bar)
	for s in [-1,1]:
		var arm=K.node(n,X*4.23*s)
		K.box(arm,O,Vector3(.471,4.145,.442),ivory,.123)
		K.box(arm,Z*.224,Vector3(.247,3.73,.091),deep,.041)
		for j in 9:
			K.box(arm,Vector3(0,(j-4)*.394,.283),Vector3(.122,.272,.037),meters[j],.015)
		for j in [-1,1]:K.box(arm,Y*j*1.859,Vector3(.548,.165,.413),gold,.047)
	boards.append([number,bars])

func floor_dial(n:Node3D):
	var floor=K.node(n,Y*.014)
	for r in [9.947,10.36,20.44]:
		K.ring(floor,O,r,.039,deep,false,152)
	K.ring(floor,O,10.216,.024,active,false,152)
	K.ring(floor,O,20.355,.033,gold,false,152)
	for i in 96:
		var p=K.node(floor)
		p.rotation.y=TAU*i/96.
		K.box(p,Vector3(0,.01,10.085),Vector3(.042 if i%4 else .099,.013,.162),gold if i%4==0 else deep,0)
		if i%6==0:
			for j in [-1,1]:
				K.box(p,Vector3(j*.225,.013,10.835),Vector3(.513,.021,.163),ivory,0).rotation.y=j*.631
			K.box(p,Vector3(0,.01,20.623),Vector3(.984,.019,.138),active,0)
		if i%24==0:
			for s in [-1,1]:
				K.box(p,Vector3(.584*s,.011,16.),Vector3(.038,.019,8.625),gold,0)
				for k in range(4):
					K.box(p,Vector3(s*1.14,.017,12.827+k*.336),Vector3(.538,.019,.112),deep,0).rotation.y=s*.352

func canopy():
	# A live orbital counter hangs high above the open fighting floor.
	for i in 2:
		var n=K.node(self,Y*(12.317+i*.937))
		var r=11.437+i*4.163
		K.ring(n,O,r,.29,deep,false,148)
		K.ring(n,Y*-.177,r+.177,.088,gold,false,148)
		K.ring(n,Y*-.265,r-.1,.04,active,false,148)
		for j in 18:
			var p=K.node(n)
			p.rotation.y=j*TAU/18
			var mount=K.node(p,Z*r)
			K.box(mount,O,Vector3(1.877,.846,1.427),ivory,.184)
			K.box(mount,-Y*.369,Vector3(1.562,.316,1.278),deep,.102)
			K.box(mount,-Y*.518,Vector3(1.178,.11,.558),meters[j%9 if i==0 else 8-j%9],.053)
			K.box(mount,Vector3(0.,-.317,-.646),Vector3(1.31,.164,.091),meters[j%9 if i==0 else 8-j%9],.024)
			for s in [-1,1]:
				K.box(mount,Vector3(s*.758,-.061,0),Vector3(.118,.81,1.484),gold,.044)
		K.batch(n,2,true)
		orbit.append(n)

func make_relay():
	project=K.node(self)
	project.visible=false
	collar=K.node(project)
	K.ring(collar,Y*.034,1.246,.041,danger,false,48)
	K.ring(collar,Y*.033,.966,.018,warm,false,44)
	for k in 16:
		var arrow=K.node(collar)
		arrow.rotation.y=TAU*k/16.
		K.box(arrow,Vector3(0,.041,1.105),Vector3(.081,.022,.129),white if k%4==0 else danger,.01)
	# Straight projected bars imply a passable hologram. No invisible
	# collision body gets left in the centre of a moving pattern.
	lens=K.node(project,Y*.978)
	K.ball(lens,O,.51,danger,24)
	K.ring(lens,O,.337,.062,black,false,32)
	K.ring(lens,Y*.082,.328,.016,warm,false,28)
	for i in 5:
		var pivot=K.node(lens)
		pivot.rotation.y=i*TAU/5
		var fin=K.node(pivot,Z*.485)
		K.box(fin,O,Vector3(.176,.506,.139),black,.052)
		K.box(fin,Z*.061,Vector3(.086,.346,.052),danger,.019)
		K.box(fin,Z*.082+Y*.213,Vector3(.131,.081,.066),gold,.017)
		for j in [-1,1]:K.ball(fin,Y*.267*j,.113,white,10)
	for side in [-1,1]:
		K.ring(lens,Y*.326*side,.224,.029,danger,false,23)
		K.cyl(lens,Y*.278*side,.141,.201,black,.017,16)
	K.cyl(project,Y*.471,.049,.89,danger,0,10)
	K.cyl(project,Y*.653,.121,1.17,K.mat(Color("ff36563b"),.231,.149,.92),0,12)
	scope=K.node(project)
	K.ring(scope,Y*.055,1.158,.032,white,false,52)
	beam=K.node(project)
	for i in 18:
		var arm=K.node(beam)
		var dir=K.box(arm,O,Vector3.ONE,danger,0)
		var end=K.ball(arm,O,.115,white,12)
		guides.append([arm,dir,end])
	K.unshadowed(project)
	K.batch(collar)
	K.batch(lens)

func telegraph(r):
	var directions=Loop.directions(r,r.fired)
	for i in guides.size():
		var pair=guides[i]
		var parent=pair[0]
		parent.visible=i<directions.size()
		if not parent.visible:continue
		var a=directions[i]
		var length=minf(g.arena.trace(r.p,a,3.88,.083),3.88)
		length=maxf(.283,length)
		parent.rotation.y=atan2(a.x,a.z)
		pair[1].position=Vector3(0,.057,length*.5)
		pair[1].scale=Vector3(.049,.024,length)
		pair[2].position=Vector3(0,.066,length)

# The two towers flanking each wall board follow the nearest relay cycle.
# Fill upward through the warning, then count down the remaining salvos.
# All four walls and both races share these nine replaceable lamps.
func read_relay():
	var fill=0
	var firing=false
	if not g.relay.is_empty():
		var r=g.relay
		firing=r.fired>0
		var amount=1.-r.fired/float(r.length) if firing else 1.-r.timer/r.wind
		fill=clampi(ceili(amount*9.),1,9)
	if indicator==fill and volley==firing:return
	indicator=fill
	volley=firing
	for i in 9:
		var color=K.color("ff7965" if firing else "ffe188") if i<fill else K.color(ink).lerp(Color("16253f"),.45 if fill else .16)
		meters[i].albedo_color=color
		meters[i].emission=color
		meters[i].emission_energy_multiplier=1.38 if i<fill else (.45 if fill>0 else .61)

func animate(t:float,dt:float,motion:float):
	read_relay()
	if stage_number!=g.run.room:
		stage_number=g.run.room
		for board_entry in boards:
			board_entry[0].text="%02d"%stage_number
			for i in 5:
				var active_index=posmod(stage_number-1,5)
				var bar=board_entry[1][i]
				bar.visible=i<=active_index
				if bar.visible:bar.material_override=warm if i==active_index else neon
	for i in orbit.size():
		orbit[i].rotation.y+=([.05,-.077][i])*dt*motion
	if g.relay.is_empty():
		project.visible=false
		emitter_id=-1
		return
	var r=g.relay
	if emitter_id!=r.uid:
		emitter_id=r.uid
		pulse_number=-1
		arrive=0.
		project.position=Vector3(r.p.x,0,r.p.z)
		project.visible=true
	if r.fired!=pulse_number:
		pulse_number=r.fired
		telegraph(r)
		last_salvo=t
	arrive=minf(1.,arrive+dt*6.92)
	var charge=clampf(1.-r.timer/r.wind,.0,1.) if r.fired==0 else 1.
	var wind=smoothstep(.04,1.,charge)
	var bounce=1.+maxf(.0,1.-(t-last_salvo)*6.)*.137*motion if r.fired>0 else 1.
	collar.rotation.y=-t*.691*motion
	lens.rotation.y=t*1.932*motion+wind*.654
	lens.scale=Vector3.ONE*maxf(.002,arrive*(.61+.39*charge)*bounce)
	scope.scale=Vector3.ONE*(1.71-wind*.732)
	scope.visible=r.fired==0
	beam.visible=r.fired==0 or r.fired<r.length
