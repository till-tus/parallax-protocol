extends Node3D
# Meridian's three support stations use the same floor socket. Their
# attendants and cabinet contents identify the room even with HUD off.
const K=preload("res://world/kit.gd")
const Lab=preload("res://world/experiment.gd")
const Studio=preload("res://world/studio.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const BAYS={
	"supply":["SUPPLY","QUARTERMASTER","d58637","ffd279"],
	"clinic":["INFIRMARY","MEDICAL","187e77","5fffd7"],
	"archive":["ARCHIVE","SECTOR MAP","67539c","c9a0ff"]
}
var deck
var type:String
var info:Array
var ivory
var blue
var black
var gold
var titanium
var shine
var neon
var enamel
var light_color
var dark_gasket
var agent:Node3D
var pupils=[]
var hands=[]
var wings=[]
var record_spin:Node3D
var heart:Node3D
var beacon:Node3D
var proximity:=0.
var retired:=0.
var scanner:Node3D
var luggage:Node3D
var last_sale=0
var receipt=99.
var welcome=99.
var fins=[]
var happy=[]
var slips=[]
var occupied=false
var selected=false
var rim_light

func setup(station):
	deck=station
	type=deck.run.cell().kind
	info=BAYS[type]
	last_sale=deck.run.purchases
	occupied=deck.run.cell().claimed and type!="supply"
	retired=1. if occupied else .0
	ivory=deck.ceramic
	blue=deck.trim
	black=K.mat("0b182c",.265,.42)
	dark_gasket=K.mat("1a2e47",.397,.24)
	gold=deck.brass
	titanium=deck.rail
	shine=deck.light
	neon=K.light(info[3],1.)
	enamel=K.mat(info[2],.273,.379)
	light_color=K.light(info[3],1.53)
	console()
	agent=K.node(self,Y*2.557)
	agent.rotation.y=(2-deck.run.entry)*PI*.5
	match type:
		"supply":vendor()
		"clinic":medic()
		"archive":library()
	K.batch(agent)

func console():
	var n=K.node(deck.plinth)
	K.footprint(n,4.208,4.208,2.104)
	K.cyl(n,Y*.095,2.104,.19,black,.046,52)
	K.cyl(n,Y*.4,2.047,.72,blue,.063,48)
	K.cyl(n,Y*.52,2.067,.431,dark_gasket,.041,48)
	K.ring(n,Y*.191,2.047,.013,gold,false,64)
	K.ring(n,Y*.777,2.049,.021,neon,false,64)
	K.cyl(n,Y*.89,2.129,.134,gold,.037,64)
	K.cyl(n,Y*.99,2.18,.167,ivory,.043,64)
	K.cyl(n,Y*1.082,1.93,.11,blue,.021,64)
	K.cyl(n,Y*1.124,1.55,.105,black,.018,64)
	K.ring(n,Y*1.164,1.571,.036,neon,false,64)
	K.ring(n,Y*1.201,.936,.015,gold,false,64)
	K.cyl(n,Y*1.174,.88,.065,enamel,.014,40)
	K.ring(n,Y*1.22,.686,.043,light_color,false,56)
	for i in 16:
		var frame=K.node(n)
		frame.rotation.y=i*PI/8.
		if i%2==0:
			K.box(frame,Vector3(0,.494,2.031),Vector3(.774,.566,.119),blue,.064)
			if i%4==0:
				deck.rigs.screen(frame,Vector3(0,.501,2.11),.568,.305,(i/4+1)%3)
			else:
				for k in 4:
					K.box(frame,Vector3(0,.354+.086*k,2.096),Vector3(.525,.029,.063),black,.013,1)
			K.box(frame,Vector3(0,1.14,1.773),Vector3(.27,.044,.127),gold,.019)
		else:
			K.box(frame,Vector3(0,.478,2.067),Vector3(.28,.319,.072),enamel,.034)
			for k in 2:
				K.box(frame,Vector3(.066*(2*k-1),.501,2.111),Vector3(.047,.132,.029),gold,.012)
		for s in [-1,1]:
			K.box(frame,Vector3(s*.23,1.18,1.25),Vector3(.108,.025,.291),gold if i%2==0 else blue,.008,1)
	rim_light=Studio.light(n,Y*2.03,info[3],1.14,5.25)
	# Keep particles within the cabinet's footprint. Powering down the
	# projector also gives a visible spent state on a return visit.
	beacon=K.node(self,Y*1.24)
	for i in 14:
		var part=K.node(beacon)
		part.rotation.y=TAU*i/14.
		K.box(part,Vector3(0.,.217+sin(i*7.33)*.117,.814),Vector3(.01,.27+sin(i*2.33)*.164,.012),neon,0)
	K.batch(beacon)

func badge(n:Node3D,p:Vector3,w:float):
	var a=K.node(n,p)
	match type:
		"supply":
			K.barrel(a,O,w*.379,.048,gold,.02,36)
			K.barrel(a,Z*.034,w*.299,.032,enamel,.012,32)
			K.box(a,Z*.057,Vector3(w*.233,w*.233,.031),shine,.009).rotation.z=PI*.25
		"clinic":
			for j in 2:
				K.box(a,Z*.01*j,Vector3(w*.235,w*.741,.071),neon,.028).rotation.z=PI*.5*j
		_:
			for side in [-1,1]:
				K.box(a,X*w*.193*side,Vector3(w*.32,w*.47,.041),neon,.022).rotation.z=side*.19
			K.box(a,-Y*w*.27,Vector3(w*.11,.042,.044),gold,.019)

# The racks are shallow by design. They fit inside the rounded
# collision footprint even at a sprint past the corner of the cabinet.
func cabinet(box:AABB):
	var center=box.get_center()
	var root=K.node(deck.plinth,Vector3(center.x,0.,center.z))
	var h=box.size.y
	var r=box.size.x*.5
	K.footprint(root,2*r-.06,2*r-.06,.376)
	K.box(root,Y*h*.5,Vector3(2*r-.06,h,2*r-.06),blue,.376,5)
	for yy in [.628,h-.78]:
		K.box(root,Y*yy,Vector3(r*2+.05,.206,r*2+.05),gold,.096)
	K.box(root,Y*3.754,Vector3(r*2,5.94,2*r),ivory,.467,6)
	for i in 4:
		var n=K.node(root)
		n.rotation.y=i*PI*.5
		n.position=n.basis.z*(r-.022)
		var home=n.basis.z.dot(-center)>0.
		for side in [-1,1]:
			for j in 3:
				K.box(n,Vector3(side*1.108,.239+.104*j,.011),Vector3(1.619,.049,.043),black,.01)
		if not home:
			K.box(n,Vector3(0,3.737,.024),Vector3(.385,4.728,.085),blue,.039)
			K.box(n,Vector3(0,3.77,.066),Vector3(.078,4.273,.028),neon,.013)
			continue
		K.box(n,Vector3(0,3.638,.018),Vector3(3.724,4.003,.153),blue,.081)
		K.box(n,Vector3(0,3.387,.093),Vector3(3.47,3.266,.093),black,.04)
		K.box(n,Vector3(0,5.273,.096),Vector3(3.509,.525,.117),enamel,.049)
		badge(n,Vector3(-1.415,5.27,.18),.511)
		K.label(n,Vector3(0.,5.247,.169),info[1],.383,"fffaf4","11182e",0)
		K.box(n,Vector3(0,1.214,.036),Vector3(1.47,.112,.123),gold,.039)
		for k in 3:
			var row=K.node(n,Vector3(0,2.283+1.079*k,.162))
			K.box(row,Vector3(0,-.52,.047),Vector3(3.489,.098,.159),titanium,.037)
			K.box(row,Vector3(0,-.51,.126),Vector3(2.77,.031,.028),light_color,.009)
			match type:
				"supply":
					for j in 2:
						var x=(j*2-1)*.84
						K.box(row,Vector3(x,-.084,0),Vector3(1.469,.77,.191),enamel if (k+j)%3==0 else ivory,.083)
						K.box(row,Vector3(x,.049,.103),Vector3(1.389,.039,.037),dark_gasket,0)
						K.box(row,Vector3(x,.339,0),Vector3(.467,.181,.1),titanium,.042)
						for s in [-1,1]:
							K.box(row,Vector3(x+s*.513,.051,.129),Vector3(.126,.229,.061),gold,.025)
						K.box(row,Vector3(x-.228,-.184,.109),Vector3(.36,.091,.028),blue,0)
						K.box(row,Vector3(x+.384,-.192,.115),Vector3(.137,.137,.032),gold,.012,1).rotation.z=.785
						K.box(row,Vector3(x,.371,.038),Vector3(.322,.068,.071),black,.025,1)
				"clinic":
					for j in 6:
						var x=.538*(j-2.5)
						K.cyl(row,X*x,.203,.79,enamel if k!=1 else blue,.019,20)
						K.cyl(row,X*x-Y*.061,.21,.376,ivory,.018,20)
						for s in [-1,1]:
							K.cyl(row,Vector3(x,s*.374,0),.228,.116,gold,.017,20)
						K.box(row,Vector3(x,-.042,.216),Vector3(.069,.234,.04),enamel,.016)
						K.box(row,Vector3(x,-.042,.217),Vector3(.191,.069,.04),enamel,.016)
				_:
					for j in 13:
						var x=(j-6)*.246
						var style=posmod(j*23+k*4,7)
						var tint=[enamel,ivory,blue,gold,titanium,enamel,enamel][style]
						K.box(row,Vector3(x,-.032,.036),Vector3(.211,.861,.207),tint,.032)
						K.box(row,Vector3(x,-.264,.144),Vector3(.143,.056,.031),gold,.007)
						K.box(row,Vector3(x,.132,.143),Vector3(.091,.236,.026),black,.011)
						K.box(row,Vector3(x,.199,.158),Vector3(.036,.054,.013),neon,0)

func vendor():
	var h=agent
	var rim=K.mat("ffbc61",.215,.712)
	var face=ShaderMaterial.new()
	face.shader=preload("res://world/visor.gdshader")
	face.set_shader_parameter("edge_color",Color("72a4d7"))
	face.set_shader_parameter("round_face",true)
	var body=K.node(h)
	K.cyl(body,Y*-.712,.674,.412,blue,.11,40,.78)
	K.ring(body,Y*-.807,.653,.062,rim,false,44)
	K.cyl(body,Y*-.939,.446,.113,black,.023,36)
	K.ring(body,Y*-.977,.406,.043,neon,false,32)
	K.ball(body,O,Vector3(2.343,1.862,1.929),ivory,40)
	# Match the visor and bezel at one shared elliptical lip. Intersecting
	# complete ellipsoids produced a sawtooth band around the chin.
	var lip=.911
	var depth=.417+.743*sqrt(1.-lip*lip)
	var span=asin(lip)
	var bezel=[Vector2(.867,.09),Vector2(.969,.196),Vector2(1.05,.425),Vector2(1.042,.503),Vector2(1.024,.572),Vector2(1.001,.633),Vector2(.98,.675),Vector2(.933,depth-.001),Vector2(lip,depth)]
	var lens=[]
	for i in 23:
		var theta=span*(1.-i/22.)
		lens.append(Vector2(sin(theta),.417+.743*cos(theta)))
	for mesh in [K.inst(body,K.lathe(bezel,72),Y*.041,gold),K.inst(body,K.lathe(lens,72),Y*.041,face)]:
		mesh.rotation.x=PI*.5
		mesh.scale=Vector3(1.093,1.,.7345)
	K.cyl(body,Y*.841,.603,.142,rim,.044,44)
	K.cyl(body,Y*.983,.5,.198,blue,.04,36,.548)
	K.cyl(body,Y*1.094,.517,.065,enamel,.029,40)
	K.rod(body,Vector3(.746,.48,-.177),Vector3(.968,1.283,-.243),.038,gold)
	K.ball(body,Vector3(.968,1.283,-.243),.173,light_color)
	# A little enamel cap, fins which tilt towards incoming visitors,
	# and a curved phosphor smile set into the glossy visor.
	K.box(body,Vector3(0,.832,.435),Vector3(.889,.104,.561),blue,.041).rotation.x=.12
	K.box(body,Vector3(0,.804,.718),Vector3(.787,.03,.044),gold,.014)
	badge(body,Vector3(0,.976,.52),.368)
	for s in [-1,1]:
		var cheek=K.node(body,Vector3(s*.617,-.153,.989))
		cheek.rotation.y=s*.44
		for i in 3:
			K.box(cheek,X*(i-1)*.063,Vector3(.033,.073,.028),K.light("ff9856",.91),.015).rotation.z=-.251
		var fin=K.node(body,X*1.045*s)
		fin.rotation.z=s*.063
		fin.rotation.y=s*PI*.5
		fin.set_meta("dynamic",true)
		fins.append([fin,s])
		K.barrel(fin,O,.451,.285,dark_gasket,.058)
		K.barrel(fin,Z*.127,.382,.18,rim,.05)
		K.barrel(fin,Z*.205,.252,.089,enamel,.036)
		K.ring(fin,Z*.245,.157,.028,neon,true)
		var eye=K.node(body,Vector3(s*.369,.137,1.109))
		eye.rotation.y=s*.266
		eye.set_meta("dynamic",true)
		K.box(eye,O,Vector3(.152,.364,.088),K.light("ffe097",1.872),.065,5)
		pupils.append(eye)
		var grin=K.node(body,eye.position+Z*.032)
		grin.rotation.y=s*.266
		grin.set_meta("dynamic",true)
		var curve=[]
		for j in 9:
			var u=(j-4)*.25
			curve.append(Vector3(u*.125,.086*(1.-u*u),-.013*u*u))
		K.curve(grin,curve,.036,K.light("fff58b",1.82),10,true)
		grin.visible=false
		happy.append(grin)
		var vane=K.node(fin,Z*.252)
		for j in 3:
			K.box(vane,Vector3((j-1)*.063,0.,0.),Vector3(.026,.216 if j==1 else .141,.038),dark_gasket,.012)
		var hand=K.node(h,Vector3(1.33*s,-.443,.585))
		hand.set_meta("dynamic",true)
		K.ball(hand,O,Vector3(.485,.462,.488),blue,28)
		K.barrel(hand,-Z*.17,.246,.21,enamel,.053)
		K.ring(hand,-Z*.274,.167,.037,gold,true,24)
		K.ball(hand,-Z*.284,.26,neon)
		for j in 3:
			var finger=K.node(hand,Vector3((j-1)*.124,.016,.167))
			finger.rotation.z=-(j-1)*.239
			K.box(finger,O,Vector3(.138,.409-.04*absf(j-1),.19),ivory,.062)
			K.box(finger,Vector3(0,.023,.097),Vector3(.1,.035,.01),gold,.004)
			K.box(finger,Vector3(0,-.076,.089),Vector3(.106,.021,.022),dark_gasket,.009,2)
		K.ball(hand,Vector3(-s*.193,-.061,.193),Vector3(.199,.148,.255),ivory)
		hands.append([hand,hand.position,s])
	var arc=[]
	for i in 12:
		var x=float(i)/11.-.5
		arc.append(Vector3(x*.352,-.209+x*x*.298,1.137-x*x*.013))
	K.curve(body,arc,.024,neon,12,true)
	for j in 3:
		K.rod(body,Vector3(-.138+j*.137,.937,-.542),Vector3(-.138+j*.137,1.017,-.542),.029,dark_gasket,8)
	for s in [-1,1]:
		var stitch=K.node(body,Vector3(s*.414,.717,.422))
		stitch.rotation.y=s*.431
		K.barrel(stitch,O,.047,.067,dark_gasket,.009,10)
		K.barrel(stitch,Z*.039,.029,.019,gold,.004,6)
	luggage=K.node(h,Vector3(-1.306,-.109,.611))
	luggage.set_meta("dynamic",true)
	K.barrel(luggage,O,.248,.082,rim,.021,12)
	K.barrel(luggage,Z*.038,.192,.032,enamel,.011,12)
	for s in [-1,1]:
		K.box(luggage,Z*s*.057,Vector3(.185,.185,.021),shine,.009).rotation.z=PI*.25

func medic():
	var h=agent
	var white=K.mat("e9f6ec",.288,.081,.29)
	K.barrel(h,O,1.032,.379,ivory,.112,64)
	K.ring(h,Z*.143,.976,.071,gold,true,64)
	K.barrel(h,Z*.193,.922,.074,black,.027,60)
	K.barrel(h,Z*.231,.869,.043,enamel,.021,56)
	K.ring(h,Z*.263,.835,.016,light_color,true,60)
	heart=K.node(h,Z*.27)
	heart.set_meta("dynamic",true)
	for i in 2:
		K.box(heart,Z*(.003*i),Vector3(.36,1.259,.149),white,.066).rotation.z=i*PI*.5
	for i in 44:
		var arm=K.node(h, Z*.229)
		arm.rotation.z=TAU*i/44.
		K.box(arm,Y*.756,Vector3(.023,.104 if i%11==0 else .051,.057),shine if i%11==0 else neon,.006)
	for s in [-1,1]:
		var arm=K.node(h,X*1.23*s)
		arm.set_meta("dynamic",true)
		arm.rotation.z=s*-.083
		K.box(arm,O,Vector3(.33,1.262,.497),ivory,.135,5)
		K.box(arm,Z*.22,Vector3(.259,1.072,.106),blue,.046)
		K.box(arm,Z*.286,Vector3(.066,.716,.03),neon,.014)
		for j in [-1,1]:
			K.cyl(arm,Y*j*.588,.209,.143,gold,.031)
			K.cyl(arm,Y*j*.674,.149,.063,black,.023)
			K.cyl(arm,Y*j*.71,.112,.053,neon,.014)
		wings.append([arm,s])
	scanner=K.node(h,Vector3(0,-.988,.516))
	scanner.set_meta("dynamic",true)
	K.box(scanner,O,Vector3(1.698,.403,.143),ivory,.064)
	K.box(scanner,Z*.07,Vector3(1.594,.342,.081),black,.036)
	for side in [-1,1]:
		var post=K.node(h,X*side*.931)
		K.barrel(post,O,.167,.314,blue,.039,18)
		K.barrel(post,Z*.152,.128,.071,gold,.021,16)
		K.barrel(post,Z*.194,.086,.061,light_color,.009,12)
		for k in range(3):
			K.barrel(scanner,Vector3(.819*side,.091*(k-1),.072),.026,.028,gold,.008,10)
	var points=[]
	for a in [Vector2(-.728,0),Vector2(-.459,0),Vector2(-.384,.056),Vector2(-.3,0),Vector2(-.163,0),Vector2(-.122,-.056),Vector2(-.053,.137),Vector2(.016,-.11),Vector2(.092,0),Vector2(.278,.0),Vector2(.374,.061),Vector2(.451,.0),Vector2(.733,.0)]:
		points.append(Vector3(a.x,a.y,.128))
	K.curve(scanner,points,.016,light_color,8)

func library():
	var h=agent
	record_spin=K.node(h,Y*.278)
	record_spin.set_meta("dynamic",true)
	Lab.gem(record_spin,O,.576,1.461,Lab.glass_mat("b49cff"),neon,6)
	for i in 2:
		var arm=K.node(record_spin)
		arm.rotation.z=1.16*(1-i*2)
		K.ring(arm,O,.877,.021,gold,false,44)
		K.ball(arm,Z*.867,.141,shine)
	K.box(h,Vector3(0,-.642,.317),Vector3(.248,.231,1.257),blue,.11)
	for j in [-1,1]:
		K.barrel(h,Vector3(0,-.641,.317+.593*j),.132,.117,gold,.033)
		K.barrel(h,Vector3(0,-.641,.317+.649*j),.086,.041,neon,.018)
	for s in [-1,1]:
		# Two hinges keep the illuminated folio open around the binding.
		var leaf=K.node(h,Vector3(0,-.649,.317))
		leaf.set_meta("dynamic",true)
		leaf.rotation.x=.355
		K.box(leaf,X*.644*s,Vector3(1.336,.125,1.259),enamel,.055)
		K.box(leaf,Vector3(s*1.224,.01,0),Vector3(.046,.124,1.243),gold,.019)
		for k in [-1,1]:
			K.box(leaf,Vector3(1.261*s,.001,.561*k),Vector3(.143,.15,.142),gold,.028,2)
			K.box(leaf,Vector3(1.268*s,.066,.562*k),Vector3(.079,.041,.067),enamel,.014,2)
		for k in 3:
			K.box(leaf,Vector3(1.136*s,.1,.326-.287*k),Vector3(.204,.018,.115),gold if k else blue,.008,1)
		K.box(leaf,Vector3(s*.64,.098,0),Vector3(1.156,.128,1.132),ivory,.062)
		K.box(leaf,Vector3(s*.64,.166,0),Vector3(1.134,.028,1.093),K.light("fff6e3",.39),.013)
		for k in 6:
			K.box(leaf,Vector3(.593*s,.19,.096*k-.092),Vector3(.93 if k<5 else .628,.014,.032),enamel,0)
		K.box(leaf,Vector3(.65*s,.189,-.333),Vector3(.405,.016,.132),gold,.006)
		wings.append([leaf,s])
	for i in 4:
		var arm=K.node(record_spin)
		arm.rotation.y=TAU*i/4
		var page=K.node(arm,Vector3(1.397,.088*sin(i*3.86),.0))
		page.set_meta("dynamic",true)
		slips.append([page,page.position,i])
		page.rotation.z=.208
		K.box(page,O,Vector3(.065,.628,.507),blue,.031)
		for s in [-1,1]:
			K.box(page,Vector3(.032*s,0,0),Vector3(.041,.559,.434),enamel,.019)
			for j in 5:
				K.box(page,Vector3(.055*s,.132-j*.073,0),Vector3(.012,.024,.277),shine if j==0 else neon,0)
		K.box(page,Y*.277,Vector3(.119,.074,.542),gold,.03)
	K.batch(record_spin)

func animate(t:float,dt:float,motion:float=1.,flashes:bool=true):
	var bought=last_sale!=deck.run.purchases
	var used=deck.run.cell().claimed and type!="supply"
	if bought or (used and not occupied):
		last_sale=deck.run.purchases
		receipt=.0
	occupied=used
	receipt+=dt
	welcome+=dt
	var action=sin(PI*smoothstep(.03,.923,receipt))*motion
	var confirm=(1.-smoothstep(.2,1.079,receipt))
	rim_light.light_energy=1.14+.93*confirm if flashes else 1.14
	var p=deck.g.pos
	var distance=Vector2(p.x,p.z).length()
	var close=1.-smoothstep(3.51,6.826,distance)
	proximity=lerpf(proximity,close,1.-exp(-dt*5.38))
	if close>.74 and not selected:
		selected=true
		welcome=.0
	elif close<.12:selected=false
	retired=lerpf(retired,1. if used else 0.,1.-exp(-dt*3.94))
	var direction=atan2(p.x,p.z)
	agent.rotation.y=lerp_angle(agent.rotation.y,direction,1.-exp(-dt*5.47))
	agent.rotation.x=clampf(atan2((1.01-p.y),distance),-.68,.57)*.77+.216*sin(receipt*10.51)*action
	agent.position.y=2.587+sin(t*1.77)*.089-proximity*.221-retired*.23+.136*action
	agent.scale=Vector3.ONE*(1.-proximity*.153-retired*.30)
	beacon.rotation.y=t*.562
	beacon.scale.y=(1.+.23*sin(t*2.35))*(1.-retired*.982)
	match type:
		"supply":
			agent.rotation.z=sin(t*1.404)*.036-proximity*.051-action*.116
			var blink=1.-smoothstep(.0,.104,absf(fmod(t+1.062,3.722)-1.81))
			for grin in happy:grin.visible=confirm>.256
			for fin in fins:
				fin[0].rotation.z=fin[1]*(.063+.196*action+.09*proximity)
			for eye in pupils:
				eye.visible=confirm<=.256
				eye.scale.y=1.-.878*blink
				eye.rotation.z=-eye.position.x*(.085+proximity*.243)
			for item in hands:
				var hand=item[0]
				var side=item[2]
				var greeting=sin(PI*smoothstep(.02,1.624,welcome))*proximity*motion if side==1 else .0
				greeting=clampf(greeting+action*(.34 if side==1 else .183),.0,1.)
				hand.position.y=item[1].y+.09*sin(t*2.38+item[2])+.917*greeting
				hand.position.x=item[1].x+.106*side+.072*greeting
				hand.rotation.z=-side*.238+sin(t*11.35)*greeting*.596
			luggage.position.y=hands[0][0].position.y+.54+.061*sin(t*2.61)+action*1.113
			luggage.position.x=hands[0][0].position.x-action*.143
			luggage.rotation.y=t*1.803+TAU*smoothstep(.03,.923,receipt)*motion
			luggage.rotation.x=sin(PI*smoothstep(.033,.954,receipt))*.874*motion
		"clinic":
			var tri=fmod(t,1.106)
			var pulse=exp(-116.*pow(tri-.223,2.))+exp(-131.*pow(tri-.437,2.))*.491
			heart.scale=Vector3.ONE*(1.+pulse*.091+.528*action)*(1.-retired*.69)
			for item in wings:
				item[0].position.y=.127*sin(t*1.99+item[1])
				item[0].rotation.z=item[1]*(.149+proximity*.13+.321*action)
			scanner.position.y=-1.074+.075*sin(t*1.939)+.372*action
			scanner.visible=retired<.75
		"archive":
			record_spin.rotation.y=t*.72+PI*retired*motion
			for page in slips:
				page[0].rotation.z=.208+.127*sin(t*2.4+page[2])
				page[0].position=page[1]+Y*(.109*sin(t*1.84+page[2]*2.399)+.167*action)
			record_spin.position.y=.36+.079*sin(t*2.381)
			record_spin.scale=Vector3.ONE*(1.-retired*.97)
			for item in wings:item[0].rotation.z=(.326+.04*sin(t*1.585)+.784*retired)*item[1]
