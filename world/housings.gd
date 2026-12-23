extends RefCounted

# Handles, keyed latches and caps are mounted to the actual generated extents.
# Kept shallow so a stowage case can still be used as a landing surface.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO

static func cap(n,r,dark,gold,active):
	K.barrel(n,Z*.007,r,.034,dark,.012,28)
	K.barrel(n,Z*.021,r*.787,.029,gold,.009,26)
	K.barrel(n,Z*.036,r*.713,.023,dark,.009,24)
	K.barrel(n,Z*.051,r*.427,.026,gold,.008,6)
	K.box(n,Z*.067,Vector3(.51*r,.151*r,.019),active,.008,1).rotation.z=.668

static func chest(deck,n,w,d,h):
	var high=h>2.
	var plate=K.node(n,Y*(h-.003))
	var a=minf(w,d)
	var c=K.mat("f3e7d8",.374,.233)
	K.box(plate,O,Vector3(w-.441,.019,d-.441),deck.steel,.009,2)
	K.box(plate,Y*.008,Vector3(w-.506,.021,d-.506),c,.008,2)
	var deep=deck.trim
	for k in [-1,1]:
		var pull=K.node(plate,Z*k*(d*.5-.42))
		K.box(pull,Y*.012,Vector3(w*.321,.039,.127),deep,.019,2)
		K.box(pull,Y*.029,Vector3(w*.211,.028,.058),deck.brass,.012,2)
		for j in [-1,1]:
			var q=K.node(plate,X*(w*.5-.356)*j+Z*(d*.5-.367)*k)
			K.cyl(q,Y*.014,.067,.03,deep,.007,12)
			K.cyl(q,Y*.029,.035,.017,deck.brass,.004,6)
	for i in 4:
		var side=K.node(n)
		side.rotation.y=i*PI/2
		var width=w if i%2==0 else d
		var depth=d if i%2==0 else w
		var z=depth*.5
		var y=h*.5+.104
		var p=K.node(side,Vector3(0,y,z+.004))
		var r=minf(h*.123,.259)
		var lip=.257 if high else .191
		var span=width*.5-lip
		var low=(h-.287)*.5-lip
		cap(p,r,deep,deck.brass,deck.active)
		for s in [-1,1]:
			K.box(p,X*(r+span)*.5*s,Vector3(span-r,.017,.007),deep,0.)
			K.box(p,Y*(r+low)*.5*s,Vector3(.014,maxf(.055,low-r),.006),deep,0.)
			var latch=K.node(p,X*s*(width*.5-.332))
			if width>2.32:
				K.box(latch,O,Vector3(.153,.285,.051),deep,.025,2)
				K.box(latch,Z*.028,Vector3(.091,.204,.039),deck.brass,.014)
				K.box(latch,Z*.048,Vector3(.049,.059,.012),deck.vent,.005,1)
			if high:
				K.box(p,Vector3(s*(width*.5-.346),-.431,0.),Vector3(.124,.226,.041),deck.rail,.019,1)
				K.box(p,Vector3(s*(width*.5-.346),-.43,.026),Vector3(.072,.139,.029),deep,.009,1)
		if high:
			K.box(p,Y*(-h*.295),Vector3(.982,.14,.083),deep,.033,2)
			K.box(p,Y*(-h*.295)+Z*.042,Vector3(.676,.038,.029),deck.active,.012,1)
			for k in 4:
				K.box(p,Vector3((k-1.5)*.117,h*.253,0.),Vector3(.063,.107,.041),deck.back,.011,1).rotation.z=.428
		elif width>=2.788:
			for k in 3:K.box(p,Vector3(span-.481-k*.081,.162,.003),Vector3(.049,.067,.018),deck.back,.005,1).rotation.z=.273
		K.unshadowed(side)
	var lip=K.node(n,Y*.17)
	K.box(lip,O,Vector3(w+.02,.034,d+.02),deck.rail,.016,2)
	if high:
		var frame=K.node(plate,Y*.024)
		frame.rotation.x=-PI*.5
		deck.hull.seal(frame,a*.189)

static func column(deck,n,w,d,h):
	for i in 4:
		var side=K.node(n)
		side.rotation.y=PI*.5*i
		var depth=(d if i%2==0 else w)*.5
		var width=(w if i%2==0 else d)*.5
		var face=K.node(side,Z*(depth+.009))
		var end=K.node(face,Y*(h*.829))
		cap(end,.139,deck.trim,deck.brass,deck.active)
		for s in [-1,1]:
			var x=s*(width-.379)
			K.box(face,Vector3(x,h*.513,0),Vector3(.031,h*.591,.019),deck.back,.007,1)
			K.box(face,Vector3(x,h*.316,.006),Vector3(.089,.458,.033),deck.brass,.015,2)
			K.box(face,Vector3(x,h*.313,.027),Vector3(.04,.299,.019),deck.vent,.008,1)
			for j in 2:
				K.box(face,Vector3(s*.337,h*(.252+.527*j),.008),Vector3(.191,.024,.022),deck.trim,.006,1)
		K.box(face,Y*(h*.932)-Z*.026,Vector3(width*1.318,.181,.076),deck.vent,.031,2)
		K.box(face,Y*(h*.932)+Z*.012,Vector3(width*.622,.052,.019),deck.light,.008,1)
		K.unshadowed(side)
	var top=K.node(n,Y*(h+.034))
	K.cyl(top,O,w*.351,.062,deck.vent,.022,30)
	K.ring(top,Y*.041,w*.316,.021,deck.brass,false,30)
	K.ring(top,Y*.048,w*.235,.016,deck.active,false,30)

static func pad(deck,n):
	var rim=K.node(n)
	for k in 16:
		var bracket=K.node(rim)
		bracket.rotation.y=k*TAU/16.
		var anchor=k%4==0
		K.box(bracket,Vector3(0,.086,1.505),Vector3(.36,.078,.164),deck.brass if anchor else deck.steel,.029,2)
		K.cyl(bracket,Y*.126+Z*1.505,.046,.017,deck.vent,0,6)
	K.unshadowed(rim)

static func bench(rigs,desk,w,d,h):
	var shell=K.node(desk)
	for s in [-1,1]:
		var panel=K.node(shell,Vector3(s*(w*.5-.041),h*.52,0))
		panel.rotation.y=PI*.5*s
		for j in [-1,1]:
			var latch=K.node(panel,X*d*.242*j)
			K.box(latch,Z*.056,Vector3(.071,.317,.055),rigs.black,.021,2)
			K.box(latch,Z*.091,Vector3(.057,.244,.034),rigs.gold,.012,2)
		if h>1.92:
			var gauge=K.node(panel,Y*-.331+Z*.057)
			K.box(gauge,O,Vector3(d*.406,.148,.029),rigs.blue,.012,2)
			for k in 3:K.box(gauge,Vector3(d*.103*(k-1),0,.017),Vector3(d*.068,.058,.021),rigs.neon if k==1 else rigs.titanium,.007,1)
			var rail=K.node(shell,Z*(d*.5-.069)*s)
			K.box(rail,Y*(h-.482),Vector3(w-.273,.161,.11),rigs.black,.042,2)
			for i in 7:
				K.box(rail,Vector3((i-3)*(w-.651)/7.,h-.482,.045*s),Vector3((w-.761)/9.,.053,.053),rigs.gold if i in [0,6] else rigs.titanium,.013,1)
	K.unshadowed(shell)
