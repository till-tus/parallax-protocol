extends RefCounted

# Small fittings sit on the moving parent that actually carries them. The
# negative Z end of each tool is the muzzle. Most of the visible bevels,
# latches and over-centre stops are on the side or rear, facing the pilot.
const K=preload("res://world/kit.gd")
const V=Vector3.ZERO
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

static func v(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)*.001

static func valve(parent:Node,at:Vector3,w:float,outer,inner,core):
	var n=K.node(parent,at)
	K.barrel(n,V,w,.007,outer,.0017,24)
	K.barrel(n,Z*.003,w*.76,.0035,inner,.001,21)
	K.barrel(n,Z*.0053,w*.39,.0027,core,.0009,18)
	return n

static func axis(n,at,sgn):
	var root=K.node(n,at)
	root.rotation.y=sgn*PI*.5
	return root

static func cleat(n,pos,length:float,width:float,g,light):
	g.trim_plate(n,pos,v(width+2.2,2.4,length+5),g.rubber,.001)
	g.trim_plate(n,pos+Y*.0019,v(width,1.9,length),light,.00087)

static func install(g):
	match g.id:
		"popper":lumen(g)
		"scatter":sunburst(g)
		"spinner":cyclotron(g)
		"bounce":carom(g)
		"rail":meridian(g)
		"syrup":kelvin(g)
		"disc":halo(g)
		"rocket":nova(g)
		"tesla":faraday(g)
		"snub":quasar(g)
		"fire":solstice(g)
		"swarm":perseid(g)

static func lumen(g):
	# A metal saddle under the photon bottle and a split ceramic hood.
	for s in [-1,1]:
		var insert=axis(g.slide,v(73*s,0,-385),s)
		for j in 3:
			g.trim_plate(insert,v(-16+j*16,0,2.3),v(5.5,15,2.4),g.glow if j==2 else g.steel,.0011).rotation.z=.28*s
		for j in [-1,1]:
			g.screw(g.slide,v(69.7*s,-28,-385+j*32),.004)
		var rear=axis(g.slide,v(69.8*s,10,16),s)
		for edge in [-1,1]:
			g.trim_plate(rear,v(3,edge*16,3),v(95,2.55,2.76),g.steel,.0011)
		for j in 5:
			g.trim_plate(rear,v(29-j*14,2,6.45),v(1.34,13.4,1.14),g.ink,.00032).rotation.z=.2*s
		g.trim_plate(rear,v(-4,29,-1.15),v(85,1.6,2.52),g.gold,.0005)
		g.trim_plate(rear,v(-59*s,-2,-.54),v(2.42,56,2.74),g.bolt,.001)
		g.screw(g.slide,v(69.8*s,27,91),.0047)
		# Three vents under the chamber window with tiny brass lips.
		for j in 3:
			g.trim_plate(g.pivot,v(44*s,-65,-242+31*j),v(3,14,14),g.rubber,.0014).rotation.x=.31
			g.trim_plate(g.pivot,v(45.8*s,-65,-235+31*j),v(2.6,14,2.4),g.steel,.001).rotation.x=.31
		g.trim_plate(g.slide,v(30*s,63,-29),v(13,10,70),g.ink,.0036)
		for j in 4:
			g.trim_plate(g.slide,v(30*s,68,-53+15*j),v(11,2.6,4),g.steel if j!=3 else g.gold,.001)
	for z in [-.114,-.303]:
		K.ring(g.pivot,Z*z,.058,.0027,g.ink,true,32)
		K.ring(g.pivot,Z*(z+.004),.058,.00136,g.glow,true,32)
	g.shell(g.slide,v(0,0,-428),.139,.134,.009,g.ink,.193,.018)
	g.shell(g.slide,v(0,0,-432),.1394,.1344,.0037,g.gold,.201,.012)
	cleat(g.slide,v(0,67,-354),27.,29.,g,g.bolt)
	for step in 3:
		g.trim_plate(g.slide,v(0,70,-347-7*step),v(24,2.2,2.6),g.steel,.001)
	for i in 12:
		var shoe=K.node(g.pivot,v(0,0,-105))
		shoe.rotation.z=TAU*(i+.5)/12.
		K.box(shoe,v(0,67,0),v(11,1.85,13),g.bolt,.00087,2)

static func sunburst(g):
	for s in [-1,1]:
		var seat=valve(g.slide,v(47*s,43,110),.021,g.bolt,g.gold,g.rubber)
		K.ring(seat,v(0,0,6),.012,.0013,g.steel,true,18)
		K.ball(seat,v(0,0,5),.0081,g.glow,13)
		for j in 3:
			var k=Y.rotated(Z,TAU*j/3.)
			K.ball(seat,k*.0168+Z*.0035,.0044,g.steel,10)
		for j in 4:
			g.trim_plate(g.slide,v(47*s,96,-59+19*j),v(21,3.8,7.4),g.bolt,.0016)
		for j in [-1,1]:
			g.screw(g.slide,v(110*s,-19,-401+j*81),.00552)
		for at in [-529,-319]:
			K.ring(g.pivot,v(s*54,17,at),.0504,.0023,g.gold,true,32)
		g.trim_plate(g.slide,v(s*99,28,-394),v(10,3.7,175),g.accent,.0016)
	for i in 9:
		g.trim_plate(g.pivot,v(0,71,-352-i*17),v(23,3.6,6),g.bolt,.0016)

static func cyclotron(g):
	for s in [-1,1]:
		g.trim_plate(g.pivot,v(118*s,-36,-192),v(4.62,13,134),g.ink,.0021)
		g.trim_plate(g.pivot,v(121*s,-36,-192),v(2.1,5.5,95),g.glow,.0008)
		for j in [-1,1]:
			g.screw(g.pivot,v(120*s,-36,-192+j*58),.0057)
		g.trim_plate(g.pivot,v(76*s,113,-198),v(12,5,168),g.gold,.002)
	for at in [-.314,-.347]:
		K.ring(g.pivot,Z*at,.1315,.0029,g.steel,true)
	for j in 6:
		var c=K.node(g.rotor)
		c.rotation.z=j*TAU/6.
		for t in [-.619,-.611,-.603]:
			K.ring(c,Z*t+Y*.084,.0333,.00179,g.ink,true,20)

static func carom(g):
	for s in [-1,1]:
		var carriage=axis(g.pivot,v(73*s,-21,-219),s)
		valve(carriage,V,.029,g.rubber,g.gold,g.glow)
		for j in 3:
			g.trim_plate(carriage,v(49+j*14,0,2.2),v(5,31,5),g.accent,.002).rotation.z=.381
		g.trim_plate(g.pivot,v(85*s,8,-462),v(8,24,44),g.ink,.003)
		g.screw(g.pivot,v(90*s,8,-461),.0077)
	for j in 3:
		var bridge=K.node(g.rotor)
		bridge.rotation.y=j*TAU/3.
		K.ball(bridge,v(0,25,84),.025,g.bolt,16)
		K.ball(bridge,v(0,26,90),.021,g.glow,14)

static func meridian(g):
	var scope=K.node(g.pivot,v(0,128,-147))
	for z in [-.062,-.002,.058]:
		K.ring(scope,Z*z,.0553,.00259,g.bolt,true,34)
	for i in 16:
		var key=K.node(scope)
		key.rotation.z=TAU*i/16.
		K.box(key,v(0,58,77),v(7,11,30),g.bolt,.0023,2)
	K.cyl(scope,v(0,57,-4),.037,.018,g.gold,.0033)
	K.cyl(scope,v(0,70,-4),.034,.021,g.ink,.0033,22)
	K.ring(scope,v(0,79,-4),.029,.0022,g.accent)
	for s in [-1,1]:
		var side=axis(scope,v(s*52,0,-5),s)
		valve(side,V,.025,g.bolt,g.steel,g.accent)
		g.trim_plate(g.pivot,v(s*91,-56,46),v(5,6,56),g.ink,.0017)
		g.screw(g.pivot,v(s*92,-42,85))
		for j in 2:
			var rail=v(64*s,0,-367-j*256)
			g.shell(g.slide,rail,.046,.108,.023,g.ink,.173)
			g.shell(g.slide,rail+Z*.01,.0461,.1081,.004,g.gold,.173)

static func kelvin(g):
	for s in [-1,1]:
		var case_axis=axis(g.pivot,v(s*80,-21,6),s)
		valve(case_axis,v(32,0,0),.02,g.bolt,g.gold,g.glow)
		g.trim_plate(case_axis,v(-14,-24,0),v(112,6,5),g.ink,.0024)
		for j in 6:
			g.trim_plate(case_axis,v(-54+j*12,-24,3),v(5,3.6,2.2),g.glow,.00088)
		for j in 3:
			var p=v(s*56,56,28-j*23)
			K.ring(g.pivot,p,.0533,.00211,g.accent,true,28)
		K.ring(g.pivot,v(s*56,56,102),.038,.0019,g.bolt,true,28)
		K.ring(g.pivot,v(s*56,56,103),.0218,.00153,g.steel,true,26)
		for j in 3:
			K.ring(g.pivot,v(s*69,42,-265+j*51),.054,.00154,g.steel,true,24)
		g.screw(g.slide,v(s*93,5,-370),.0083)

static func halo(g):
	for s in [-1,1]:
		var blade=K.node(g.slide,v(s*140,6,-350))
		blade.rotation.y=.13*s
		var wall=axis(blade,v(44*s,-2,0),s)
		g.trim_plate(wall,V,v(358,28,5),g.ink,.0021)
		g.trim_plate(wall,Z*.003,v(322,9.3,4),g.glow,.0019)
		for j in [-1,1]:
			g.trim_plate(wall,v(j*151,0,6),v(12,27,4),g.gold,.0012)
			g.screw(blade,v(s*45,2,j*168),.006)
		for j in 3:
			g.trim_plate(blade,v(0,43,122-j*72),v(39,7,9),g.bolt,.0023).rotation.y=-.32*s
	cleat(g.pivot,v(0,57,-206),95,45,g,g.accent)

static func nova(g):
	for i in 12:
		var yoke=K.node(g.pivot)
		yoke.rotation.z=TAU*(i+.485)/12.
		K.barrel(yoke,v(0,97,116),.00486,.007,g.bolt,.0014,12)
		K.box(yoke,v(0,97,120),v(1.6,6,1.3),g.steel,.0005,1)
	for s in [-1,1]:
		g.screw(g.slide,v(140*s,0,-389),.013)
		for j in 3:
			g.trim_plate(g.slide,v(26*s,135,-387-28*j),v(42,7,12),g.bolt,.0023)
		g.trim_plate(g.slide,v(64*s,134,-407),v(12,7,74),g.gold,.0019)
	K.ring(g.slide,v(0,0,-593),.142,.0027,g.bolt,true,42)
	K.ring(g.slide,v(0,0,-602),.142,.0027,g.bolt,true,42)

static func faraday(g):
	for s in [-1,1]:
		var arm=K.node(g.slide,v(s*78,0,-367))
		arm.rotation.y=-.09*s
		cleat(arm,v(0,46,-7),202,22,g,g.ink)
		for j in 4:
			g.trim_plate(arm,v(0,50,59-j*33),v(19,5,6),g.gold,.0019).rotation.y=.22*s
		for j in [-1,1]:g.screw(arm,v(34*s,0,126*j),.0059)
		var clip=K.node(g.pivot,v(s*71,49,-7))
		clip.rotation.z=-s*.188
		K.ring(clip,v(0,0,97),.037,.0026,g.gold,true,25)
		K.ring(clip,v(0,0,-71),.034,.0038,g.ink,true,24)
		g.trim_plate(clip,v(0,-29,-1),v(17,12,164),g.ink,.004)

static func quasar(g):
	for s in [-1,1]:
		g.screw(g.slide,v(s*64,15,-458),.008)
		g.trim_plate(g.slide,v(63*s,-29,-369),v(4.6,7,181),g.gold,.00179)
		var shoulder=axis(g.slide,v(s*83,15,7),s)
		K.ring(shoulder,Z*.001,.022,.00122,g.ink,true,24)
	for j in 5:
		g.trim_plate(g.slide,v(0,95,-191-j*44),v(44,4,8),g.gold if j==0 else g.bolt,.0016)
	for i in 6:
		var p=K.node(g.rotor)
		p.rotation.z=(i+.5)*TAU/6.
		K.box(p,v(0,86,-178),v(9,8,121),g.steel,.0035,2)
		K.box(p,v(0,91,-178),v(6,3,111),g.gold,.0014,2)

static func solstice(g):
	for s in [-1,1]:
		for j in [-1,1]:
			g.screw(g.pivot,v(104*s,-24,5+73*j),.00546)
		g.trim_plate(g.pivot,v(s*85,-33,-222),v(5.4,8,194),g.ink,.0022)
		for j in range(5):g.trim_plate(g.pivot,v(88*s,-33,-162-j*31),v(2.6,5.1,13),g.gold,.001)
		cleat(g.pivot,v(55*s,106,-238),140,8,g,g.gold)
	for z in [-348,-499]:
		K.ring(g.slide,v(0,0,z),.075,.0047,g.gold,true,29)

static func perseid(g):
	for s in [-1,1]:
		var deck=K.node(g.slide,v(81*s,18,-385))
		var panel=axis(deck,v(77*s,0,0),s)
		for side in [-1,1]:
			g.trim_plate(panel,v(0,side*33,.4),v(189,5.2,6),g.ink,.0022)
			for j in 3:
				g.trim_plate(panel,v((j-1)*21,side*55,.8),v(11,28,7),g.gold if j==1 else g.accent,.0024).rotation.z=s*.39
		for j in 3:
			g.screw(deck,v(78*s,46,-91+j*91),.0062)
		for i in 4:
			var marker=v(27*(i%2*2-1),34*((i/2)*2-1),172)
			K.ring(deck,marker,.019,.0027,g.bolt,true,17)
