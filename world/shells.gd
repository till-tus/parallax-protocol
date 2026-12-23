extends RefCounted

# Equipment carried by manifestations. Hot metal, moving counterweights,
# loudspeakers and capacitors all keep their attachment to the animated bones.
const K=preload("res://world/kit.gd")
const E=preload("res://world/experiment.gd")
const O=Vector3.ZERO
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT

static func screw(parent,point,r,seat,pin):
	K.barrel(parent,point,r,r*.44,seat,r*.091,16)
	K.barrel(parent,point+Z*r*.227,r*.604,r*.142,pin,r*.039,6)

static func boots(o):
	for pair in o.feet:
		var n=pair[0]
		var side=pair[1]
		if o.kind=="hop":
			# Pin-jointed leg with a pair of replaceable sprung toes.
			var pad=K.node(n,Vector3(0,-.191,.226))
			K.box(pad,-Y*.138,Vector3(.548,.138,.872),o.metal,.067)
			K.box(pad,-Y*.061,Vector3(.551,.051,.886),o.gold,.022)
			K.box(pad,Z*.272,Vector3(.449,.229,.235),o.cold,.089)
			for s in [-1,1]:
				K.box(pad,Vector3(s*.14,-.024,.332),Vector3(.253,.212,.251),o.accent,.068)
				K.box(pad,Vector3(s*.14,-.026,.452),Vector3(.133,.046,.039),o.rim,.019,2)
			var hinge=K.node(n,X*.242*side)
			hinge.rotation.y=side*PI*.5
			screw(hinge,O,.158,o.gold,o.dark)
			K.ball(hinge,Z*.066,.097,o.glow,10)
		else:
			K.box(n,Vector3(0,-.394,.124),Vector3(.59,.133,.802),o.dark,.062,2)
			K.box(n,Vector3(0,-.341,.143),Vector3(.582,.074,.836),o.gold,.032,2)
			K.box(n,Vector3(0,-.233,.457),Vector3(.331,.151,.239),o.metal,.059)
			if o.kind in ["atlas","bull","guard"]:
				for s in [-1,1]:
					K.box(n,Vector3(s*.144,-.241,.48),Vector3(.26,.199,.23),o.bone,.063)
					K.box(n,Vector3(s*.143,-.247,.594),Vector3(.128,.042,.022),o.accent,.008)
			else:
				K.box(n,Vector3(0,-.219,.579),Vector3(.227,.049,.025),o.glow,.011,2)
			var hub=K.node(n,Vector3(side*.258,-.169,.01))
			hub.rotation.y=side*PI/2.
			screw(hub,O,.111,o.metal,o.gold)
		K.batch(n)

static func shell(o):
	if not o.feet.is_empty():boots(o)
	match o.kind:
		"guard","bull","atlas":ramplate(o)
		"lob":boiler(o)
		"drum":snare(o)
		"chime","echo","choir":acoustic(o)
		"well","gyro":attractor(o)
		"snipe","vessel":concentrator(o)
		"fan","iris":fringe(o)
		"wisp":flare(o)
		"gauss","flux":droplets(o)
	if o.kind in ["sol","gauss","umbra","iris","choir"]:
		# The guardian's central bearing also reads at a grazing angle.
		var spindle=K.node(o.body,Vector3(0,.01,-.32 if o.kind=="umbra" else .435))
		if o.kind!="umbra":
			K.barrel(spindle,O,.725,.477,o.metal,.092,36)
			K.ring(spindle,Z*.02,.719,.042,o.gold,true,40)
			K.ring(spindle,-Z*.05,.723,.015,o.glow,true,44)
		for j in 12:
			var latch=K.node(spindle)
			latch.rotation.z=TAU*(j+.5)/12
			var r=.878 if o.kind=="umbra" else .771
			K.box(latch,Y*r,Vector3(.134,.107,.194),o.gold,.041,2)
			K.box(latch,Y*(r+.048),Vector3(.067,.029,.116),o.rim,.009,1)
		K.batch(spindle)

static func ramplate(o):
	var large=o.kind=="atlas"
	for s in [-1,1]:
		var shoulder=K.node(o.body,Vector3(.773*s,.176,-.068))
		shoulder.rotation.y=s*.461
		var disc=K.node(shoulder,Vector3(.218*s,.029,.437))
		disc.rotation.y=s*.375
		K.barrel(disc,O,.253,.086,o.dark,.026,20)
		K.ring(disc,Z*.053,.193,.026,o.gold,true,20)
		screw(disc,Z*.046,.138,o.accent,o.bone)
		if o.kind=="bull":
			var horn=o.fins[0 if s<0 else 1][0]
			for i in 2:
				var p=Vector3(.339*s,.086,.091)
				var d=Vector3(.164*s,.247,.319)
				var strap=K.cyl(horn,p+d*(.014+i*.18),.168-i*.011,.061,o.metal if i==0 else o.gold,.018,16)
				strap.quaternion=Quaternion(Y,d.normalized())
			var hood=K.node(o.head,Vector3(s*.28,.492,.944))
			hood.rotation.z=s*.283
			K.box(hood,O,Vector3(.634,.124,.188),o.accent,.051,3)
			K.box(hood,Z*.091,Vector3(.516,.041,.046),o.gold,.016,2)
		elif o.kind=="guard":
			var crest=K.node(o.body,Vector3(s*.18,.69,.49))
			crest.rotation.z=-s*.39
			K.box(crest,O,Vector3(.407,.122,.382),o.bone,.041)
			K.box(crest,Z*.177,Vector3(.301,.061,.071),o.glow,.021)
		elif large:
			var plate=K.node(o.body,Vector3(s*.28,-.415,.671))
			plate.rotation.z=s*.28
			K.box(plate,O,Vector3(.541,.127,.218),o.bone,.044)
			K.box(plate,Z*.104,Vector3(.436,.049,.032),o.gold,.012)

static func boiler(o):
	var furnace=o.charge_fx[0][0]
	# The barrel reads as a hollow pressure vessel even directly overhead.
	K.cyl(furnace,Y*.404,.428,.195,o.metal,.033,26)
	K.cyl(furnace,Y*.497,.308,.027,o.dark,.008,26)
	K.cyl(furnace,Y*.512,.215,.014,o.glow,.004,20)
	K.ring(furnace,Y*.506,.34,.047,o.gold,false,26)
	for i in 10:
		var outer=K.node(furnace)
		outer.rotation.y=TAU*i/10.
		K.box(outer,Vector3(0,.14,.407),Vector3(.129,.343,.084),o.accent,.036,2)
		K.box(outer,Vector3(0,.134,.45),Vector3(.052,.185,.021),o.dark,.009,1)
	K.batch(furnace)
	for s in [-1,1]:
		var pipe=K.node(o.body,Vector3(s*.562,-.131,.413))
		K.curve(pipe,[Y*-.215,Y*.166,Y*.34-Z*.236,Y*.431-Z*.45,Y*.546-Z*.55-X*.064*s],.079,o.metal,9)
		for j in 3:K.ring(pipe,Y*(.058*j+.006),.094,.019,o.gold,false,14)
		K.cyl(pipe,-Y*.111,.114,.162,o.bone,.033,16)
	K.box(o.body,Vector3(0,-.36,.837),Vector3(.742,.22,.07),o.dark,.033)
	for j in 5:K.box(o.body,Vector3(.128*(j-2),-.361,.874),Vector3(.063,.133,.051),o.glow,.022,2).rotation.z=-.194

static func snare(o):
	for fist in o.fists:
		var hand=fist[0]
		var s=fist[1]
		var front=K.node(hand,Z*.316)
		K.barrel(front,O,.185,.104,o.metal,.031,20)
		K.ring(front,Z*.067,.14,.021,o.gold,true,20)
		K.ball(front,Z*.046,Vector3(.207,.207,.142),o.dark)
		K.ring(front,Z*.107,.064,.012,o.glow,true,18)
		K.box(hand,-Y*.333,Vector3(.59,.145,.669),o.metal,.049)
		for j in 3:
			K.box(hand,Vector3(.149*(j-1),-.207,.337),Vector3(.082,.083,.045),o.gold,.013,1).rotation.z=s*.36
	for j in 12:
		var line=K.node(o.body)
		line.rotation.y=TAU*(j+.5)/12.
		K.rod(line,Vector3(-.133,-.46,.794),Vector3(.133,.591,.87),.028,o.gold,8)
		for s in [-1,1]:
			K.box(line,Vector3(.112*s,.072+s*.517,.918),Vector3(.112,.226,.103),o.metal,.026,2)
			K.box(line,Vector3(.112*s,.072+s*.517,.973),Vector3(.046,.124,.019),o.rim,.009,2)
	K.cyl(o.body,Y*.77,.814,.049,o.bone,.022,30)

static func acoustic(o):
	match o.kind:
		"chime":
			for i in 14:
				var ridge=K.node(o.body)
				ridge.rotation.y=i*TAU/14
				K.rod(ridge,Vector3(0,-.358,.853),Vector3(0,-.226,.716),.022,o.gold,7)
				K.ball(ridge,Y*-.33+Z*.839,.069,o.bone,10)
			K.ring(o.body,Y*.507,.569,.024,o.glow,false,30)
		"echo":
			for hand in o.fists:
				var arm=hand[0]
				K.cyl(arm,-Y*.608,.213,.269,o.gold,.047,16)
				for s in [-1,1]:
					K.cyl(arm,Y*.756*s,.164,.102,o.metal,.026,16)
					K.cyl(arm,Y*.817*s,.126,.046,o.rim,.018,16)
				K.box(arm,Z*.196,Vector3(.124,1.,.04),o.dark,.019,1)
				for j in 4:
					K.box(arm,Y*((j-1.5)*.216)+Z*.212,Vector3(.059,.129,.027),o.glow if j<3 else o.gold,.011,1)
		"choir":
			var rose=K.node(o.head,Z*.704)
			for i in 7:
				var mark=K.node(rose)
				mark.rotation.z=TAU*i/7.
				K.box(mark,Y*.741+Z*.234,Vector3(.163,.093,.052),o.metal,.021)
				K.box(mark,Y*.742+Z*.263,Vector3(.109,.033,.016),o.rim,.006)
			K.batch(rose)

static func attractor(o):
	var celestial=o.kind=="well"
	var base=K.node(o.body,Y*(-.138 if celestial else -.13))
	if celestial:base.rotation.z=.194
	for j in 2:
		var rim=.72-j*.083 if celestial else .687-j*.123
		var h=-.13-j*.16
		K.ring(base,Y*h,rim,.033 if j==0 else .015,o.gold if j==0 else o.glow,false,28)
	for i in 8:
		var mark=K.node(base)
		mark.rotation.y=i*PI/4
		var mount=K.node(mark,Vector3(0,-.203,.674 if celestial else .646))
		mount.rotation.x=.446
		K.box(mount,O,Vector3(.109,.162,.083),o.metal,.021,2)
		K.box(mount,Z*.041,Vector3(.046,.075,.016),o.glow,.007,1)
	if not celestial:
		K.ring(o.body,Y*.483,.528,.068,o.gold,false,28)
		K.cyl(o.body,Y*.711,.233,.126,o.accent,.037,20)
		K.ball(o.body,Y*.837,.17,o.glow,14)

static func concentrator(o):
	if o.kind=="snipe":
		for s in [-1,1]:
			var muzzle=K.node(o.body,Vector3(s*.558,-.084,1.184))
			K.barrel(muzzle,O,.16,.29,o.metal,.024,16)
			for j in 3:K.ring(muzzle,Z*(j-1)*.119,.155,.019,o.gold if j!=1 else o.glow,true,16)
			K.barrel(muzzle,Z*.143,.114,.049,o.dark,.009,14)
			K.box(muzzle,Y*.142,Vector3(.061,.07,.159),o.bone,.017)
	else:
		var keel=K.node(o.body,Vector3(0,-.391,.338))
		K.rod(keel,Y*.135,-Y*.483-Z*.263,.062,o.gold,8)
		E.gem(keel,-Y*.299-Z*.084,.121,.46,o.glass,o.glow,5)
		for s in [-1,1]:
			var thorn=E.gem(o.body,Vector3(s*.396,.786,-.126),.152,.993,o.dark,o.glow,4)
			thorn.rotation.z=-s*.394

static func fringe(o):
	if o.kind=="fan":
		for petal in o.fins:
			var n=petal[0]
			K.cyl(n,Y*.722,.153,.136,o.gold,.038,12,.206)
			K.cyl(n,Y*.648,.107,.201,o.dark,.021,12)
			K.ball(n,Y*.841+Z*.224,.142,o.glow,10)
	else:
		for arm in o.wings:
			var rail=arm[0]
			var s=arm[1]
			var a=Vector3(.079*s,.19,.16)
			var b=Vector3(.525*s,.452,.053)
			K.rod(rail,a,b,.044,o.gold,9,true)
			K.ball(rail,b,Vector3(.131,.128,.133),o.bone,14)
			K.rod(rail,b,Vector3(1.34*s,.561,-.216),.024,o.glow,8)

static func flare(o):
	K.ring(o.body,Y*-.393-Z*.057,.615,.029,o.rim,false,24)
	for j in 8:
		var piece=K.node(o.body)
		piece.rotation.y=(j+.5)*PI/4.
		var fin=E.gem(piece,Vector3(0,-.466,.433),.132,.528,o.accent,o.glow,4)
		fin.rotation.x=-.381

static func droplets(o):
	# A dark central mass with bright oil slicks on its outer spikes.
	var oil=E.fluid("477adf",.071)
	for i in 7:
		var plume=K.node(o.body)
		plume.rotation.y=i*TAU/7.
		var length=.242+.067*(i%3)
		var spike=K.cyl(plume,Vector3(0,.875,.357),.118,length,o.metal,.016,10,.029)
		spike.rotation.x=.236
		K.ball(plume,Vector3(0,.928+length*.584,.411),.131 if i%2 else .081,oil,14)
		K.ring(plume,Vector3(0,.823,.341),.098,.017,o.glow,false,12).rotation.x=.236
