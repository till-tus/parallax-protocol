extends Node3D

# Modular research fixtures. A cabinet occupies exactly one simulation box.
# Its casing, controls, readouts and moving internals share a local frame.
const K=preload("res://world/kit.gd")
const E=preload("res://world/experiment.gd")
const C=preload("res://game/catalog.gd")
const Housings=preload("res://world/housings.gd")
const Ampoule=preload("res://world/capillary.gdshader")
const Scope=preload("res://world/oscilloscope.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
var deck
var ivory
var blue
var black
var gold
var titanium
var rubber
var bronze
var shine
var neon
var warm
var cool
var sector
var accent
var ink
var material=[]
var screen_quad=QuadMesh.new()
var capillaries=[]
var propellers=[]
var frozen=[]
var overlay=[]
var rng=RandomNumberGenerator.new()

func setup(station):
	deck=station
	ivory=station.ceramic
	blue=station.trim
	black=K.mat("111c33",.292,.477)
	gold=station.brass
	titanium=station.rail
	rubber=K.mat("152443",.47,.177)
	bronze=K.mat("b76539",.217,.675)
	shine=station.light
	neon=station.active
	sector=station.zone
	ink=station.ink
	accent=K.mat(["286d91","3854a1","ba4b27","7158a1","268269","b66a39"][sector],.187,.526)
	warm=K.light("ffb655",1.35)
	cool=K.light("70ffe7",1.35)
	rng.seed=deck.run.stage_seed(2281)
	screen_quad.size=Vector2.ONE
	for i in 3:
		var sh=ShaderMaterial.new()
		sh.shader=Scope
		sh.set_shader_parameter("mode",float(i))
		sh.set_shader_parameter("ink",Color("66fdff" if sector==2 else ink))
		sh.set_shader_parameter("contrast",Color("ffb248"))
		material.append(sh)

func instrument(box:AABB,style:String,idx:int):
	var n=K.node(self,Vector3(box.get_center().x,0,box.get_center().z))
	var w=box.size.x
	var d=box.size.z
	var h=box.size.y
	if w<d:
		n.rotation.y=PI*0.5
		w=box.size.z
		d=box.size.x
	if style=="gallery":
		gallery(n,box.size,idx)
		return
	K.footprint(n,w,d,.245 if style=="tower" else .123)
	if style=="tower":tower(n,w,d,h,idx)
	elif style=="bank":bank(n,w,d,h,idx)
	elif style=="gimbal":gimbal(n,w,d,h,idx)
	else:bench(n,w,d,h,idx)

func screen(parent:Node3D,p:Vector3,w:float,h:float,mode:int):
	var head=K.node(parent,p)
	K.box(head,O,Vector3(w+.073,h+.072,.071),black,.036,2)
	var quad=K.inst(head,screen_quad,Z*.0364,material[mode%3])
	quad.scale=Vector3(w,h,1)
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return head

func knob(n:Node3D,p:Vector3,r:float,gauge:bool):
	K.barrel(n,p,r,.042,black,.009,14)
	K.barrel(n,p+Z*.038,r*.75,.043,gold if gauge else titanium,.009,16)
	K.box(n,p+Z*.067+Y*r*.27,Vector3(.013,r*.55,.014),shine,0)

func gimbal(n:Node3D,w:float,d:float,h:float,idx:int):
	# A double-axis calibration bearing recessed in the cabinet. A clear
	# landing surface stays at the same height as the physical cover.
	var rad=minf(minf(h*.364,w*.378),d*.484)
	var dark=K.mat("0e1c31",.219,.529)
	var rim=K.mat("e5c181",.218,.714)
	for j in [-1,1]:
		var y=.14 if j<0 else h-.14
		K.box(n,Y*y,Vector3(w,.283,d),ivory if j>0 else blue,.102)
		K.box(n,Y*(y-j*.124),Vector3(w-.073,.067,d-.064),gold,.03,2)
		K.box(n,X*j*(w*.5-.164)+Y*(h*.5),Vector3(.326,h-.316,d-.109),blue,.093)
		K.box(n,X*j*(w*.5-.129)+Y*(h*.5),Vector3(.278,h-.521,d-.102),ivory,.093)
		var decal=K.node(n,X*j*(w*.5+.011)+Y*(h*.5))
		decal.rotation.y=PI*.5*j
		screen(decal,O,d*.463,minf(.426,h*.242),idx)
		for s in [-1,1]:
			var rail=K.node(n,Vector3(j*(w*.5-.209),h*.5,s*(d*.5-.089)))
			K.cyl(rail,O,.124,h-.314,dark,.032,20)
			K.cyl(rail,O,.131,h*.497,accent,.052,20)
			K.box(rail,Z*.101*s,Vector3(.063,h*.327,.074),neon,.027)
			for k in [-1,1]:K.cyl(rail,Y*h*.269*k,.139,.081,rim,.018,18)
	K.box(n,Vector3(0,h-.006,0),Vector3(w*.737,.027,d*.678),blue,.012)
	var center=K.node(n,Y*(h*.5))
	for j in [-1,1]:
		K.rod(center,X*rad*j*.79,X*(w*.5-.231)*j,.123,dark,22)
		K.rod(center,X*rad*j*.931,X*(rad+.146)*j,.184,bronze,22)
		hub(center,X*rad*j+.102*Z,.103,.057)
	# Symmetric counterweights and latitude marks on a tilted cradle.
	var drive=K.node(center)
	drive.set_meta("dynamic",true)
	K.ring(drive,O,rad,.062,rim,true,48)
	K.ring(drive,O,rad*.912,.029,black,true,44)
	for k in 24:
		var tick=K.node(drive)
		tick.rotation.z=k*TAU/24
		K.box(tick,Y*rad+Z*.069,Vector3(.029,.086 if k%4==0 else .046,.019),cool if k%4==0 else black,.008)
	for j in [-1,1]:
		K.cyl(drive,Y*rad*.881*j,.123,.241,blue,.037,20)
		K.cyl(drive,Y*rad*j,.143,.071,titanium,.02,20)
	var shell=K.node(drive)
	shell.set_meta("dynamic",true)
	K.ring(shell,O,rad*.759,.048,titanium,true,42)
	K.ring(shell,O,rad*.673,.021,neon,true,42)
	K.ball(shell,O,Vector3(.993,.987,.922)*rad,black,28)
	for j in [-1,1]:
		var mount=K.node(shell)
		mount.rotation.y=PI if j<0 else 0
		K.barrel(mount,Z*rad*.352,rad*.441,rad*.376,blue,.056,32)
		K.ring(mount,Z*rad*.531,rad*.391,.031,rim,true,38)
		K.ball(mount,Z*rad*.531,Vector3(.628,.628,.319)*rad,accent,28)
		K.ring(mount,Z*rad*.631,rad*.193,.014,neon,true,34)
		K.ball(mount,Z*rad*.695,Vector3(.126,.126,.032)*rad,shine,16)
		for j2 in 12:
			var blade=K.node(mount)
			blade.rotation.z=TAU*(j2+.5)/12.
			K.box(blade,Vector3(0,rad*.349,rad*.543),Vector3(.016*rad,.061*rad,.028*rad),gold if j2%3 else neon,0.)
		if j<0:continue
		for k in [-1,1]:
			var trunnion=K.node(mount,Vector3(.624*rad*k,0,0))
			trunnion.rotation.z=PI*.5
			K.cyl(trunnion,O,.078,.297*rad,blue,.018,12)
			K.cyl(trunnion,O,.095,.123*rad,gold,.013,12)
	K.batch(drive)
	K.batch(shell)
	overlay.append([drive,shell,idx*.786])

func hub(n:Node3D,p:Vector3,r:float,h:float):
	K.barrel(n,p,r,h,blue,.012,16)
	K.barrel(n,p+Z*h*.5,r*.657,h*.873,gold,.013,6)
	K.box(n,p+Z*h*.968,Vector3(r*.653,.019,.012),black,.003,2)

func bench(n:Node3D,w:float,d:float,h:float,idx:int):
	Housings.bench(self,n,w,d,h)
	var r=clampf(h*.132,.099,.206)
	var leg_h=h*.692
	K.box(n,Y*h*.45,Vector3(w-.14,h*.9,d-.14),blue,.113,2)
	K.box(n,Y*.157,Vector3(w-.061,.31,d-.048),rubber,.072,2)
	K.box(n,Y*.316,Vector3(w-.043,.06,d-.021),gold,.024,2)
	K.box(n,Y*(leg_h*.5+.198),Vector3(w-.024,leg_h-.172,d-.032),ivory,r,3)
	K.box(n,Y*(h-.131),Vector3(w,.25,d),ivory,.097,3)
	K.box(n,Y*(h-.277),Vector3(w-.043,.064,d-.055),gold,.025,2)
	K.box(n,Y*(h-.019),Vector3(w-.37,.033,d-.334),titanium,.016,2)
	for j in [-1,1]:
		var f=K.node(n)
		f.rotation.y=PI if j<0 else 0
		var desk=K.node(f,Vector3(0,h*.53+.072,d*.5-.028))
		var available=maxf(.27,h-.726)
		var pw=w-.391
		var sw=clampf(w*.41,.59,1.43)
		var sh=minf(available*.8,.627)
		K.box(desk,O,Vector3(pw,sh+.147,.084),blue,.053,2)
		screen(desk,Vector3(-pw*.5+sw*.5+.094,.0,.059),sw,sh,idx)
		for k in 3:
			var x=pw*.5-.137-k*.162
			for i in 2:
				K.box(desk,Vector3(x,sh*(.327-i*.304),.061),Vector3(.122,sh*.189,.063),[cool,warm,accent,shine,black][(idx+i*3+k)%5],.018,2)
			K.box(desk,Vector3(x,-sh*.281,.065),Vector3(.097,.024,.021),black,.008,1)
		if pw>2.42:
			for k in 2:knob(desk,Vector3(pw*.5-.761-k*.296,-.034,.058),.107,k==0)
		for s in [-1,1]:
			for row in [-1,1]:hub(desk,Vector3(s*(pw*.5-.041),row*(sh*.5+.026),.043),.021,.009)
		if h>1.92:
			for k in [-1,1]:
				K.box(f,Vector3(w*.281*k,.541,d*.5),Vector3(w*.285,.127,.05),blue,.039,2)
				K.box(f,Vector3(w*.281*k,.541,d*.5+.026),Vector3(w*.163,.039,.037),neon,.013,1)
		var end=K.node(n,Vector3(j*(w*.5-.035),h*.52,0))
		end.rotation.y=PI*.5*j
		K.box(end,O,Vector3(d*.62,h*.454,.081),ivory,.055,2)
		for k in 4:
			K.box(end,Y*(k-1.5)*.084+Z*.048,Vector3(d*.37,.044,.023),blue,.013,1)
	# Surface calibration well. It is flush so the player can land on it.
	var puck=K.node(n,Y*(h-.018))
	var rad=minf(w,d)*.33
	K.cyl(puck,O,rad,.041,blue,.018,32)
	K.ring(puck,Y*.023,rad*.86,.019,neon,false,32)
	K.cyl(puck,Y*.022,rad*.67,.016,black,0,28)
	for i in 8:
		var rot=K.node(puck)
		rot.rotation.y=TAU*i/8
		K.box(rot,Vector3(0,.034,rad*.519),Vector3(.043,.008,.123),gold if i%2 else cool,0)

func bank(n:Node3D,w:float,d:float,h:float,idx:int):
	var count=clampi(int(w/.77),2,5)
	var gap=(w-.436)/float(count)
	var height=h-.354
	var center=h*.5+.018
	var neck=minf(.345,gap*.41)
	var liquids=[]
	for i in count:
		var color=ink
		if sector==2:color="ff773a" if deck.climate.field(n.position)>0. else "61e1ff"
		elif sector==0:color=["ff845c","ffc448","54dec8","5d90ff","c397ff"][i]
		var glass=ShaderMaterial.new()
		glass.shader=Ampoule
		glass.set_shader_parameter("liquid",Color(color))
		glass.set_shader_parameter("height",height*.534)
		glass.set_shader_parameter("radius",neck*.933)
		glass.set_shader_parameter("mark",fmod(i*.262+idx*.157,.957))
		liquids.append(glass)
		capillaries.append(glass)
	K.box(n,Y*center,Vector3(w-.14,height,d-.58),blue,.093,3)
	K.box(n,Y*.142,Vector3(w,.284,d),blue,.089,2)
	K.box(n,Y*.297,Vector3(w-.048,.074,d-.041),gold,.029,2)
	K.box(n,Y*(h-.133),Vector3(w,.266,d),ivory,.093,3)
	K.box(n,Y*(h-.278),Vector3(w-.052,.066,d-.052),blue,.023,2)
	for j in [-1,1]:
		var side=K.node(n,Y*center)
		side.rotation.y=PI if j<0 else 0
		for i in count:
			var x=gap*(i-(count-1)*.5)
			var tube=K.node(side,Vector3(x,0,d*.5-neck-.094))
			K.cyl(tube,O,neck*.91,height*.772,titanium,.023,18)
			K.cyl(tube,O,neck*.933,height*.534,liquids[i],.023,26)
			if sector==1:
				for k in 7:K.ring(tube,Y*(k-3)*height*.083,neck*.96,.023,bronze,false,16)
			elif sector==4:
				for k in 4:K.ring(tube,Y*(k-1.5)*height*.09,neck*.963,.036,gold,false,14)
			elif sector==0:
				for xmark in [-1,1]:
					var gauge=K.node(tube)
					gauge.rotation.y=.571*xmark
					K.box(gauge,Z*neck*.934,Vector3(.034,height*.552,.039),titanium,.016,2)
			else:
				for k in [-1,1]:
					K.cyl(tube,Y*height*.166*k,neck*.961,.049,blue,.013,14)
			for k in [-1,1]:
				K.cyl(tube,Y*height*.351*k,neck,height*.128,accent,.025,16)
				K.ring(tube,Y*height*.294*k,neck*.965,.027,gold,false,16)
				K.box(tube,Z*neck+Y*height*.336*k,Vector3(.121,.052,.041),black,.013,1)
		K.unshadowed(side)
		for s in [-1,1]:
			K.box(side,Vector3((w*.5-.133)*s,0,d*.5-.151),Vector3(.26,height,.292),ivory,.071,3)
			K.box(side,Vector3((w*.5-.133)*s,.0,d*.5),Vector3(.057,height*.424,.018),blue,.009,1)
			for k in [-1,1]:hub(side,Vector3((w*.5-.133)*s,k*height*.336,d*.5),.056,.022)
		var panel=K.node(n,Vector3((w*.5-.096)*j,center,0))
		panel.rotation.y=PI*.5*j
		K.box(panel,O,Vector3(d-.36,height,.202),ivory,.074,2)
		var radius=minf(d*.21,height*.273)
		K.barrel(panel,Z*.098,radius,.045,blue,.017,22)
		K.ring(panel,Z*.133,radius*.807,.038,gold,true,24)
		K.barrel(panel,Z*.128,radius*.514,.047,accent,.023,20)
		K.rod(panel,Z*.157,Vector3(-radius*.35,radius*.27,.157),.023,shine,8)
		if h>1.91:
			for k in 3:K.box(panel,Vector3(0,-height*.337+k*.07,.106),Vector3(.541,.042,.026),blue,.01,1)
	K.box(n,Y*(h-.018),Vector3(w-.28,.051,d-.27),blue,.021,2)
	K.box(n,Y*(h+.003),Vector3(w-.36,.019,d-.337),titanium,.008,1)
	for k in [-1,1]:
		K.box(n,Vector3(0,h-.004,k*d*.23),Vector3(w*.511,.027,.077),gold,.012,1)

func tower(n:Node3D,w:float,d:float,h:float,idx:int):
	var r=d*.455
	K.box(n,Y*h*.098,Vector3(w,h*.196,d),blue,.245,4)
	K.box(n,Y*h*.193,Vector3(w-.04,.114,d-.04),gold,.034,2)
	K.box(n,Y*h*.895,Vector3(w,h*.21,d),ivory,.192,3)
	var spindle=K.node(n,Y*(h-.003))
	K.cyl(spindle,O,r*.805,.041,blue,.019,30)
	K.ring(spindle,Y*.017,r*.686,.021,gold,false,32)
	K.ring(spindle,Y*.027,r*.419,.036,neon,false,32)
	for k in 6:
		var arm=K.node(spindle)
		arm.rotation.y=k*PI/3
		K.box(arm,Y*.029+Z*r*.537,Vector3(.058,.024,r*.149),titanium,.01,1)
	for side in [-1,1]:
		var cheek=K.node(n,Vector3(w*.5*side,h*.892,0))
		cheek.rotation.y=side*PI*.5
		Housings.cap(cheek,h*.039,blue,gold,neon)
		for s in [-1,1]:
			K.box(cheek,X*s*.268*d,Vector3(.111,.293,.074),blue,.03,2)
			K.box(cheek,X*s*.268*d+Z*.039,Vector3(.048,.211,.041),gold,.019,2)
	K.box(n,Y*h*.788,Vector3(w-.087,.099,d-.087),blue,.047,2)
	K.cyl(n,Y*h*.5,r*.848,h*.637,black,.107,24)
	K.cyl(n,Y*h*.5,r*.879,h*.52,accent,.052,36)
	for j in 8:
		K.ring(n,Y*h*(.344+.0441*j),r*.881,.017,gold if j%3==0 else black,false,44)
	for s in [-1,1]:
		var f=K.node(n)
		f.rotation.y=PI if s<0 else 0
		for j in [-1,1]:
			K.box(f,Vector3(j*(w*.5-.216),h*.5,d*.5-.255),Vector3(.442,h*.671,.423),ivory,.112,3)
			K.box(f,Vector3(j*(w*.5-.216),h*.5,d*.5-.042),Vector3(.086,h*.479,.049),blue,.023,2)
			K.box(f,Vector3(j*(w*.5-.216),h*.5,d*.5-.014),Vector3(.037,h*.42,.023),neon,.009,1)
		screen(f,Vector3(0,h*.105,d*.5-.004),minf(d*.427,1.249),h*.078,idx+1)
		for j in 3:
			K.box(f,Vector3(0,h*.864+.122*j,d*.5),Vector3(w*.531,.061,.027),blue,.024,2)
	# The core is visible through four vertical slots, inside the collider.
	for i in 12:
		var outer=K.node(n,Y*h*.5)
		outer.rotation.y=TAU*i/12.0
		K.box(outer,Z*r*.898,Vector3(.091,h*.447,.051),black,.018,2)
		K.box(outer,Z*r*.911,Vector3(.055,h*.38,.053),neon,.017,2)
		for s in [-1,1]:
			K.box(outer,Vector3(0,s*h*.165,r*.931),Vector3(.129,.099,.063),gold,.021,2)
	for t in [.249,.308,.693,.752]:
		K.cyl(n,Y*h*t,r,.193,titanium,.037,28)
		K.ring(n,Y*h*t,r,.037,gold,false,32)
	var rotor=K.node(n,Y*h*.5)
	rotor.set_meta("dynamic",true)
	for i in 3:
		var hoop=K.node(rotor)
		hoop.rotation.z=(i-1)*.233
		K.ring(hoop,Y*(i-1)*.34,r*.976,.072,gold if i==1 else neon,false,32)
		K.ball(hoop,Z*r*.976+Y*(i-1)*.34,.19,shine,14)
	K.batch(rotor)
	propellers.append([rotor,.51 if idx%2 else -.54])

func gallery(n:Node3D,size:Vector3,idx:int):
	# A sealed control booth. Its two outward faces are against the hull.
	n.rotation.y=0
	var w=size.x
	var d=size.z
	var h=size.y
	var sx=-signf(n.position.x)
	var sz=-signf(n.position.z)
	var margin=minf(w,d)*.13
	var top=h-1.11
	var bottom=h*.39
	K.footprint(n,w+.036,d+.036,.128)
	K.box(n,Y*bottom*.5,Vector3(w,bottom,d),ivory,.237,4)
	K.box(n,Y*.279,Vector3(w+.036,.56,d+.036),blue,.128,3)
	K.box(n,Y*.582,Vector3(w,.101,d),gold,.04,2)
	K.box(n,Y*(bottom-.062),Vector3(w+.05,.34,d+.05),blue,.137,3)
	K.box(n,Y*(bottom+.104),Vector3(w,.116,d),titanium,.052,2)
	K.box(n,Y*(top+.509),Vector3(w,1.206,d),ivory,.277,4)
	K.box(n,Y*(top+.115),Vector3(w-.01,.192,d-.01),blue,.046,2)
	K.box(n,Y*(h-.098),Vector3(w-.17,.17,d-.17),gold,.079,2)
	var level=(bottom+top)*.5
	var span=top-bottom
	for i in [-1,1]:
		for j in [-1,1]:
			K.cyl(n,Vector3(i*(w*.5-.182),level,j*(d*.5-.182)),.187,span+.16,blue,.038,16)
			for k in [-1,1]:
				K.cyl(n,Vector3(i*(w*.5-.182),level+span*.351*k,j*(d*.5-.182)),.199,.099,gold,.021,16)
	for side in 2:
		var glass=K.node(n,Y*level)
		glass.rotation.y=(PI*.5*sx if side else (0.0 if sz>0 else PI))
		var width=d if side else w
		var depth=w if side else d
		var panel=K.node(glass,Z*(depth*.5-.167))
		K.box(panel,O,Vector3(width-.437,span,.038),K.mat(Color("5a99c52e"),.092,.21),.017,1)
		for v in [.22,.25]:
			K.box(panel,Vector3(0,-v*span,.021),Vector3(width-.45,.026,.008),K.flat(Color("c3fff969")),0)
		K.box(panel,Y*(span*.5-.05),Vector3(width-.32,.123,.414),shine,.042,2)
		K.box(panel,Y*(span*.5+.58)+Z*.172,Vector3(width*.719,.153,.036),blue,.037,2)
		K.box(panel,Y*(span*.5+.58)+Z*.193,Vector3(width*.625,.041,.046),neon,.012,2)
		for s in [-1,1]:
			var nose=K.node(panel,X*s*(width*.5-.604))
			K.box(nose,Y*(span*.5+.526)+Z*.176,Vector3(.113,.31,.069),blue,.021)
			K.box(nose,Y*(span*.5+.526)+Z*.211,Vector3(.047,.208,.027),gold,.009)
			K.box(nose,Y*(-span*.5+.321)+Z*.026,Vector3(.439,.059,.022),shine,.009,1)
		var upper=K.node(panel,Y*(span*.5-.331)-Z*.515)
		K.rod(upper,X*(.144-width*.5),X*(width*.5-.144),.064,titanium,10)
		for j in 3:
			var lamp=K.node(upper,X*(j-1)*width*.295)
			K.cyl(lamp,Y*-.036,.13,.177,blue,.03,12)
			K.cyl(lamp,Y*-.132,.122,.035,shine,.008,12)
		if width>5.2:
			K.box(panel,O,Vector3(.122,span,.172),blue,.042,2)
		# Wall consoles seen through the glazing and diagnostic strips below.
		var back=K.node(glass,-Z*(depth*.5-.21))
		K.box(back,O,Vector3(width-.157,span,.353),blue,.08,2)
		var count=3 if width>5.35 else 2
		for j in count:
			var x=(j-(count-1)*.5)*(width-.51)/count
			var sw=(width-.67)/count-.139
			screen(back,Vector3(x,.152,.176),sw,minf(span*.56,sw*.665),j+side+idx)
		var rail=K.node(panel,Vector3(0,-span*.5+.369,-.61))
		K.box(rail,O,Vector3(width-1.08,.157,.634),ivory,.06,2)
		K.box(rail,Vector3(0,-.196,0),Vector3(width-1.21,.423,.313),blue,.067,2)
		for j in 2:
			var x=(j-.5)*(width-1.1)*.48
			screen(rail,Vector3(x,.389,0),minf((width-1.21)*.41,.84),.419,j+2).rotation.x=.317
		var strip=K.node(panel,Vector3(0,-level+bottom*.54,.167))
		K.box(strip,O,Vector3(width*.73,bottom*.352,.062),ivory,.039,2)
		for j in 4:
			K.box(strip,Vector3(-width*.154,(j-1.5)*.117,.05),Vector3(width*.29,.064,.042),blue,.021,2)
		for s in [-1,1]:
			K.box(strip,Vector3(s*width*.33,0,.026),Vector3(.086,bottom*.314,.044),blue,.016,2)
			K.box(strip,Vector3(s*width*.33,-bottom*.049,.055),Vector3(.051,bottom*.118,.028),gold,.012,1)
		K.box(strip,-Y*bottom*.169+Z*.023,Vector3(width*.644,.026,.057),titanium,.007)
		var label=C.ZONES[sector].short+"  /  "+("%02d"%(idx+1))
		K.label(strip,Vector3(width*.167,0,.052),label,.297,deck.palette[2],deck.palette[2],0)
	var pos=Vector3(sx*.151,level,sz*.151)
	K.box(n,pos+Y*(span*.5-.08),Vector3(w*.48,.082,d*.42),shine,.041,2)
	# The abandoned console has small frozen-in-time props above it.
	var loose=K.node(n,pos-Y*.08)
	loose.set_meta("dynamic",true)
	for j in 4:
		var corner=Vector3(rng.randf_range(-.62,.62),rng.randf_range(-.37,.491),rng.randf_range(-.41,.41))
		var sheet=K.node(loose,corner)
		K.box(sheet,O,Vector3(.302,.013,.446),ivory,0)
		K.box(sheet,Vector3(-.059,.007,-.131),Vector3(.113,.004,.031),accent,0)
		for k in 5:K.box(sheet,Vector3(0,.008,.044*k-.065),Vector3(.231,.005,.009),blue,0)
		sheet.rotation=Vector3(rng.randf()*3,rng.randf()*2,rng.randf()*3)
	K.cyl(loose,Y*.27,.165,.372,accent,.037,16)
	K.ring(loose,Y*.267+X*.171,.103,.023,gold,true,16)
	K.ring(loose,Y*.462,.151,.018,ivory,false,16)
	K.cyl(loose,Y*.459,.131,.009,K.mat("543224",.21,.028),0.,16)
	for k in 3:K.ball(loose,Vector3(.033*cos(k),.561+k*.137,.067*sin(k)),.074/(.76+k*.29),K.mat("70422c",.13,.098),12)
	K.batch(loose)
	frozen.append([loose,loose.position,idx*1.76])

func finish():
	K.batch(self,2,true)

func animate(t:float,dt:float):
	var charge=1.
	for timer in deck.g.device_timers:
		charge=minf(charge,1.-timer/E.Laws.PERIODS[sector])
	var released=deck.overhead.reaction
	for m in material:
		m.set_shader_parameter("phase",t)
		m.set_shader_parameter("charge",charge)
		m.set_shader_parameter("fault",released if deck.flashes else .0)
	for cell in capillaries:
		cell.set_shader_parameter("phase",-t*.167)
		cell.set_shader_parameter("charge",charge)
	for motion in overlay:
		motion[0].rotation.x=sin(t*.561+motion[2])*.466
		motion[1].rotation.y=sin(t*1.17+motion[2])*.956
	for elem in propellers:elem[0].rotation.y+=dt*elem[1]
	for elem in frozen:
		elem[0].rotation=Vector3(sin(t*.24+elem[2])*.34,t*.16+elem[2],cos(t*.41+elem[2])*.71)
		elem[0].position.y=elem[1].y+.14*sin(t*.71+elem[2])
