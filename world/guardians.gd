extends RefCounted

# The moving instrument in each guardian is part of its silhouette. It
# anticipates the windup, recoils on release, then settles between attacks.
const K=preload("res://world/kit.gd")
const E=preload("res://world/experiment.gd")
const C=preload("res://game/catalog.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var parts=[]
var rotors=[]
var cores=[]
var shell
var serif
var dial
var receiver
var clock=0.
var kind
var letter
var material
var bronze
var winding
var laser
var rim
var ink
var cadmium

func build(owner):
	kind=owner.kind
	material=owner.metal
	bronze=owner.gold
	winding=K.mat("be6538",.255,.593)
	rim=owner.glow
	cadmium=owner.scarlet
	laser=K.light("ffeabb",1.94)
	ink=owner.dark
	match kind:
		"iris":aperture(owner)
		"gauss":induction(owner)
		"sol":bipolar(owner)
		"atlas":hydraulics(owner)
		"choir":orchestra(owner)
		"umbra":accretion(owner)

static func moving(parent:Node3D,where:Vector3=O):
	var n=K.node(parent,where)
	n.set_meta("dynamic",true)
	return n

static func hex_hub(n,point,r,mat,gold):
	K.barrel(n,point,r,r*.44,mat,r*.061,12)
	K.ring(n,point+Z*r*.224,r*.819,r*.058,gold,true,16)
	K.barrel(n,point+Z*r*.256,r*.422,r*.145,gold,r*.041,6)

func aperture(o):
	var pose=Vector3(0,.084,.581)
	dial=moving(o.head,pose)
	K.barrel(dial,Z*.102,.697,.113,material,.027,48)
	K.ring(dial,Z*.167,.633,.041,bronze,true,56)
	for j in 28:
		var tick=K.node(dial)
		tick.rotation.z=j*TAU/28.
		K.box(tick,Vector3(0,.586,.174),Vector3(.013,.083 if j%7==0 else .046,.019),laser if not j%7 else o.bone,.004,1)
	K.batch(dial)
	var shutter_shape=K.rounded(PackedVector2Array([Vector2(-.062,.083),Vector2(.146,.045),Vector2(.228,-.21),Vector2(.153,-.277),Vector2(-.023,-.082)]),.137)
	for j in 9:
		var driver=K.node(o.head,pose)
		driver.rotation.z=j*TAU/9.
		var shutter=moving(driver,Y*.523+Z*.193)
		K.stamp(shutter,O,shutter_shape,.043,bronze,.051)
		K.stamp(shutter,Z*.022,shutter_shape,.034,o.bone,.051).scale=Vector3(.89,.894,1)
		hex_hub(shutter,Z*.049,.052,material,bronze)
		parts.append(shutter)
	for s in [-1,1]:
		var antenna=K.node(o.body,Vector3(.39*s,.62,.34))
		antenna.rotation.z=-s*.293
		K.rod(antenna,O,Y*.441,.047,bronze)
		E.gem(antenna,Y*.482,.079,.273,o.glass,o.rim,4)

func induction(o):
	# A split yoke: the negative and positive field poles clamp down
	# around a crescent of ferrofluid as charge builds.
	var n=K.node(o.head,Vector3(0,.08,.936))
	K.ball(n,O,Vector3(1.618,1.078,.71),ink,40)
	K.ball(n,-Y*.051+Z*.106,Vector3(1.244,.881,.69),K.mat("0b1626",.127,.762),30)
	var outline=K.rounded(PackedVector2Array([Vector2(-.716,.076),Vector2(-.523,.174),Vector2(-.229,.158),Vector2(0,.062),Vector2(.199,.158),Vector2(.524,.174),Vector2(.716,.076),Vector2(.31,-.128),Vector2(0,-.165),Vector2(-.31,-.128)]),.246)
	K.stamp(n,Z*.395,outline,.127,bronze,.134)
	var slit=moving(n,Z*.46)
	K.stamp(slit,O,outline,.043,cadmium,.1).scale=Vector3(.934,.816,1)
	K.ball(slit,Z*.023,Vector3(.445,.21,.139),laser)
	o.pupils.append([slit,0])
	for side in [-1,1]:
		var saddle=moving(n,X*side*.546)
		var yoke=K.rounded(PackedVector2Array([Vector2(.203,-.051),Vector2(.316,.553),Vector2(.193,.773),Vector2(-.091,.75),Vector2(-.156,.116),Vector2(-.021,-.131)]),.24)
		var base=K.node(saddle)
		base.rotation.z=.188
		K.stamp(base,Z*.241,yoke,.358,o.bone,.183)
		K.stamp(base,Z*.398,yoke,.093,material,.141).scale=Vector3(.79,.889,1)
		hex_hub(base,Z*.451+Y*.143,.113,winding,bronze)
		var col=K.light("ff5d53" if side==1 else "60dbff",1.84)
		K.box(base,Vector3(.031,.647,.213),Vector3(.402,.208,.453),col,.064)
		K.box(base,Vector3(.024,.532,.213),Vector3(.399,.046,.446),bronze,.013)
		for j in 4:
			K.box(base,Vector3(.038,.29+.053*j,.456),Vector3(.192,.027,.046),winding,.012)
		saddle.scale.x=side
		parts.append(saddle)
		K.batch(base)
		for j in 3:
			var prong=K.node(n,Vector3(side*(.151+j*.107),-.267+j*.011,.336))
			prong.rotation.z=-side*.31
			var spike=K.cyl(prong,-Y*.083,.018,.349,material,0.,10,.058)
			K.cyl(prong,O,.058,.04,bronze,.011,14)
			if j==2:o.phase_parts.append([spike,2])
	var torus=moving(o.body,-Z*.421)
	K.ring(torus,O,1.342,.037,winding,true,58)
	for i in 12:
		var coil=K.node(torus)
		coil.rotation.z=i*TAU/12
		K.box(coil,Y*1.343,Vector3(.211,.13,.142),material,.029)
		K.box(coil,Y*1.348+Z*.081,Vector3(.10,.091,.022),rim if i%2 else cadmium,.006)
	K.batch(torus)
	rotors.append(torus)

func bipolar(o):
	# Opposing cores on a single rotating bearing. The crystalline and
	# incandescent lobes retain their individual pupils as they orbit.
	receiver=K.node(o.head,Z*.649)
	K.barrel(receiver,O,.721,.338,material,.095,52)
	K.ring(receiver,Z*.168,.604,.055,bronze,true,46)
	hex_hub(receiver,Z*.193,.183,material,bronze)
	dial=moving(receiver,Z*.131)
	for s in [-1,1]:
		var ion=K.light("b6f8ff" if s<0 else "ffab41",1.757)
		var coat=K.mat("1c79a5" if s<0 else "b13726",.236,.384)
		var pod=moving(dial,X*.525*s)
		K.ball(pod,O,.993,coat,28)
		K.barrel(pod,Z*.303,.447,.253,material,.053,34)
		K.ring(pod,Z*.411,.428,.035,bronze,true,42)
		K.ring(pod,Z*.456,.362,.024,ion,true,32)
		K.ball(pod,Z*.422,Vector3(.652,.652,.242),ink,32)
		var pupil=moving(pod,Z*.559)
		K.ball(pupil,O,Vector3(.461,.148,.087),cadmium,24)
		K.ball(pupil,Z*.044,Vector3(.26,.061,.041),laser,20)
		o.pupils.append([pupil,s])
		for i in 10:
			var vent=K.node(pod)
			vent.rotation.z=i*TAU/10
			K.box(vent,Y*.414+Z*.455,Vector3(.085,.062,.047),ion if i%2==0 else bronze,.016)
		var cape=moving(pod)
		for j in 5:
			var blade=K.node(cape)
			blade.rotation.z=-s*PI/2+(j-2)*.475
			if s<0:
				K.rod(blade,Y*.401,Y*.764,.034,ion,8)
				for k in [-1,1]:
					K.rod(blade,Y*.568,Y*.712+X*k*.095,.022,ion,6)
				E.gem(blade,Y*.747,.071,.223,o.glass,ion,4)
			else:
				var arc=[Y*.399,Y*.519+Z*.084,Y*.673-X*.091,Y*.714-X*.179]
				K.curve(blade,arc,.04,ion,7)
				K.ball(blade,arc[3],.108,ion)
		K.batch(cape)
		cores.append([pod,s,cape])
	for j in 16:
		var tick=K.node(receiver)
		tick.rotation.z=j*TAU/16.
		K.box(tick,Y*.5+Z*.171,Vector3(.027,.109,.029),laser if not j%4 else bronze,.008)
	for j in 2:
		var node=K.node(receiver,Vector3(0,(j*2-1)*.723,.118))
		hex_hub(node,O,.158,ink,bronze)
		K.ball(node,Z*.067,.14,cadmium)
		o.phase_parts.append([node,j+2])

func hydraulics(o):
	var mask=o.mask(o.head,Vector3(0,.162,.823),.926,1)
	var brow=K.rounded(PackedVector2Array([Vector2(-.81,.312),Vector2(-.411,.597),Vector2(.411,.597),Vector2(.81,.312),Vector2(.627,.228),Vector2(0,.149),Vector2(-.627,.228)]),.137)
	K.stamp(mask,Z*.269,brow,.105,o.bone,.137)
	K.stamp(mask,Z*.318,brow,.054,material,.045).scale=Vector3(.878,.928,1)
	hex_hub(mask,Y*.364+Z*.357,.135,material,bronze)
	for j in 5:
		K.box(mask,Vector3((j-2)*.098,-.277,.241),Vector3(.063,.131,.055),o.cold if j%2 else ink,.019)
	for s in [-1,1]:
		var side=K.node(mask,X*.665*s-Y*.212+Z*.114)
		side.rotation.z=s*.362
		K.box(side,O,Vector3(.228,.52,.33),o.bone,.083)
		K.box(side,Z*.168,Vector3(.127,.401,.053),material,.029)
		K.box(side,Z*.193,Vector3(.041,.177,.015),rim,.007)
		var piston=moving(o.body,Vector3(s*.492,-.436,.518))
		K.cyl(piston,O,.099,.439,bronze,.019,20)
		K.cyl(piston,-Y*.074,.124,.301,ink,.028,20)
		K.ring(piston,Y*.031,.123,.018,rim)
		parts.append(piston)
	for fist in o.fists:
		var arm=fist[0]
		var side=fist[1]
		var pivot=K.node(arm,Vector3(.395*side,.426,.084))
		pivot.rotation.y=side*PI/2
		hex_hub(pivot,O,.241,ink,bronze)
		var plate=K.node(arm,Vector3(.012,.361,.438))
		K.box(plate,O,Vector3(.547,.257,.069),material,.041)
		for j in 4:
			K.box(plate,Vector3((j-1.5)*.117,0,.039),Vector3(.069,.177,.021),bronze,.017).rotation.z=side*-.352
		for j in 3:
			var grip=K.node(arm,Vector3((j-1)*.22,-.326,.512))
			K.box(grip,O,Vector3(.179,.233,.061),material,.029)
			K.box(grip,Z*.035,Vector3(.119,.046,.026),rim,.013)
		K.box(arm,Vector3(-side*.287,-.165,.408),Vector3(.232,.276,.245),o.bone,.071)
		hex_hub(arm,Vector3(.261*side,-.043,.467),.079,ink,bronze)

func orchestra(o):
	# A flared gramophone bell surrounds an animated waveform.
	receiver=K.node(o.head,Z*.704)
	var profile=[Vector2(.193,-.437),Vector2(.309,-.246),Vector2(.593,.099),Vector2(.771,.172),Vector2(.832,.197),Vector2(.832,.272),Vector2(.705,.21),Vector2(.383,.026),Vector2(.022,-.122)]
	K.inst(receiver,K.lathe(profile,52),O,bronze).rotation.x=PI/2.
	K.ring(receiver,Z*.232,.791,.043,o.bone,true,56)
	K.ring(receiver,Z*.198,.677,.022,rim,true,56)
	K.barrel(receiver,Z*.087,.627,.178,material,.044,44)
	K.barrel(receiver,Z*.183,.547,.067,ink,.021,46)
	K.ring(receiver,Z*.215,.511,.014,bronze,true,44)
	for s in [-1,1]:
		var iris=moving(receiver,Vector3(.208*s,.152,.247))
		K.ball(iris,O,Vector3(.263,.099,.057),cadmium,24)
		K.ball(iris,Z*.026,Vector3(.113,.049,.027),laser,14)
		o.pupils.append([iris,s])
		var fork=K.node(receiver,X*.713*s+Y*.363)
		fork.rotation.z=-s*.19
		K.box(fork,Y*.109,Vector3(.168,.351,.158),ink,.067)
		for k in [-1,1]:
			K.box(fork,X*.07*k+Y*.379,Vector3(.062,.472,.107),bronze,.023)
			K.box(fork,X*.07*k+Y*.593,Vector3(.072,.086,.117),rim,.019)
		if s==1:o.phase_parts.append([fork,2])
	for i in 13:
		var key=moving(receiver,Vector3((i-6)*.055,-.121,.243))
		K.box(key,O,Vector3(.039,.21,.044),rim if i%2 else laser,.017)
		parts.append(key)
	for i in 21:
		var tick=K.node(receiver)
		tick.rotation.z=i*TAU/21
		K.box(tick,Y*.734+Z*.214,Vector3(.024,.068,.035),material,.007)
	for j in 2:
		var ridge=moving(o.body,Vector3(0,.041,-.38-j*.16))
		for s in [-1,1]:
			for i in 4:
				var p=K.node(ridge,Vector3((.465+.215*i)*s,.357,0))
				K.cyl(p,O,.094,1.12-.129*i,bronze,.011,14)
				K.cyl(p,Y*(.539-i*.065),.142,.139,ink,.024,16)
				K.ring(p,Y*(.581-i*.065),.133,.018,rim)
		K.batch(ridge)
		rotors.append(ridge)

func accretion(o):
	var cage=moving(o.body,Z*.194)
	for j in 12:
		var child=K.node(cage)
		child.rotation.z=j*TAU/12
		K.box(child,Y*1.065,Vector3(.238,.151,.208),material,.041)
		hex_hub(child,Y*1.074+Z*.089,.068,ink,bronze)
		if j%3==0:
			var crest=K.node(child,Y*1.161)
			E.gem(crest,Y*.193,.097,.593,bronze,rim,5)
			o.phase_parts.append([crest,2])
	rotors.append(cage)
	for i in 3:
		var moon=moving(o.body,-Z*.46)
		var target=K.node(moon,X*(1.55+i*.136))
		K.ball(target,O,.307-i*.047,ink,24)
		K.ring(target,O,.207-i*.028,.014,bronze,true,28)
		K.ring(target,O,.128-i*.019,.017,rim,true,28)
		parts.append(moon)

func advance(t:float,e,wind:float,hit:float,motion:float,dt:float):
	var intensity=wind*wind
	clock+=dt*(.68+.32*motion)*(1.+e.phase*.26+intensity*1.187)
	match kind:
		"iris":
			dial.rotation.z=-clock*.44
			for i in parts.size():
				parts[i].rotation.z=.34+.952*intensity+.108*sin(t*3.)-.38*hit
		"gauss":
			for i in 2:
				var s=i*2-1
				parts[i].rotation.z=s*(-.294+.099*sin(t*3)+.53*intensity-.16*hit)
				parts[i].position.y=.061+sin(t*3.2+i*.74)*.06+.133*wind
			rotors[0].rotation.z=-clock*.446
		"sol":
			dial.rotation.z=rotors[0].rotation.z
			for p in cores:
				p[0].position.x=p[1]*(.513+.049*sin(t*4.1)+.166*intensity-.114*hit)
				p[0].rotation.z=-dial.rotation.z*.441
				p[2].rotation.z=.441*dial.rotation.z+.142*sin(t*4.31)
				p[2].scale=Vector3.ONE*(.988+.293*wind)
		"atlas":
			for p in parts:p.scale.y=1.+wind*.374-.243*hit
		"choir":
			for i in parts.size():
				var a=float(i)/12.*PI
				parts[i].scale.y=.29+(.49+intensity*1.151+.34*hit)*absf(sin(clock*8.74+i*.78))*sin(a)
			for j in 2:rotors[j].rotation.z=(j*2-1)*(.453+.09*sin(clock*1.86)+.437*wind)
		"umbra":
			rotors[0].rotation.z=-clock*.296
			for j in parts.size():
				parts[j].rotation=Vector3(.437+.12*j,.34*sin(clock*1.03+j*1.76),clock*(1.+j*.18)+j*2.08)
