extends Node3D
# All dimensions in metres. The bore points down local -Z. The same
# physical model is used on the floor, in the hands and in the armoury.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const Fittings=preload("res://world/fittings.gd")
const Finish=preload("res://world/instrument.gdshader")
const Sight=preload("res://world/sight.gdshader")
const Ion=preload("res://world/ion_cell.gdshader")
const V=Vector3.ZERO
const UP=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const SHELL="f3e7d4"
const STEEL="929fb5"
const DARK="242f48"
const GRIP="111828"
const BRASS="db9d4b"
const FACE="081524"
const GRIP_ORIGIN=Vector3(0,-.154,.005)
const GRIP_RAKE=-.31
# Half-width, height of the palm contact surface and forward position.
const HOLDS={
	"scatter":Vector3(.069,-.177,-.394),"spinner":Vector3(.068,-.209,-.348),
	"bounce":Vector3(.062,-.148,-.348),"tesla":Vector3(.061,-.153,-.372),
	"rail":Vector3(.059,-.142,-.371),"rocket":Vector3(.071,-.208,-.381),
	"syrup":Vector3(.065,-.16,-.368),"fire":Vector3(.064,-.146,-.366),
	"disc":Vector3(.068,-.175,-.37),"swarm":Vector3(.065,-.153,-.357)
}
var hold_anchor:Node3D
var trigger:Node3D
static func hold(key:String) -> Vector3:
	var h=HOLDS.get(key,Vector3(.059,-.45,.07))
	return Vector3(0,h.y,h.z)
var id:String
var muzzle:Node3D
var side_depth:=0.077
var light_color:String
var casing
var ink
var rubber
var bolt
var steel
var gold
var accent
var glow
var pivot
var slide
var rotor
var mag
var latch
var display:Label3D
var display_face:Node3D
var charge_bar:Node3D
var screen_light
var sight_glass:ShaderMaterial
var charge_light:StandardMaterial3D
var reserve:StandardMaterial3D
var boost:=0.
var coolant:=0.
var discharge:=0.
var tuning:StandardMaterial3D
var moving_parts=[]
var charges=[]
var iris=[]
var emitters=[]
var big:bool
var held:bool
var elapsed:=0.0
var rest_mag:=V
var insert:=false
var cell_height:=0.0
var gun_length:=0.0
var body_color
var charms:Dictionary
var magazine_capacity:=0

static func finish(color:String,roughness:float=0.28,metals:float=0.3,display_glass:bool=false) -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=Finish
	mat.set_shader_parameter("tint",Color(color))
	mat.set_shader_parameter("metal",metals)
	mat.set_shader_parameter("rough",roughness)
	mat.set_shader_parameter("glass",float(display_glass))
	return mat

func build(gun_id:String,paint:int=0,first_person:bool=false,fitted:Dictionary={}):
	id=gun_id
	charms=fitted
	held=first_person
	var data=C.GUNS[id]
	light_color=data.color
	body_color=SHELL if paint==0 else C.PAINTS[paint].color
	casing=finish(body_color,0.212,0.111 if paint!=5 else 0.77)
	ink=finish(DARK if paint==0 else C.PAINTS[paint].accent,0.298,0.38)
	rubber=finish(GRIP,0.53,0.071)
	bolt=finish("384459",0.231,0.55)
	steel=finish(STEEL,0.264,0.66)
	gold=finish(BRASS,0.179,0.84)
	accent=finish(data.trim,0.26,0.51)
	glow=K.light(light_color,1.52)
	if held:glow=glow.duplicate()
	reserve=K.light("ff5f32",1.24)
	tuning=K.light("ffd578",1.29)
	pivot=K.node(self)
	slide=K.node(self)
	mag=K.node(self)
	rotor=K.node(self)
	latch=K.node(self)
	big=id in ["spinner","rocket","disc","swarm"]
	side_depth=0.098 if big else 0.081
	if id in ["popper","snub"]:side_depth=0.069
	var back_length=0.104
	if id=="popper":receiver(side_depth,back_length)
	else:architecture(side_depth,back_length)
	stock()
	match id:
		"popper":lumen()
		"snub":quasar()
		"scatter":sunburst()
		"spinner":cyclotron()
		"tesla":faraday()
		"rail":meridian()
		"fire":solstice()
		"syrup":kelvin()
		"bounce":carom()
		"rocket":nova()
		"disc":halo()
		"swarm":perseid()
	Fittings.install(self)
	magazine()
	if HOLDS.has(id):saddle()
	var carrier=pivot if id in ["scatter","spinner"] else slide
	muzzle=K.node(carrier,Vector3(0,.018 if id=="snub" else cell_height,gun_length))
	if held:readout(back_length)
	else:stowed(back_length)
	for part in [pivot,slide,mag,rotor]:K.batch(part,3,false,Finish)
	if held:
		for part in [pivot,slide,mag,rotor]:part.set_meta("dynamic",true)

# Oblique edges are modelled profiles instead of flat markings. Raised
# trim catches a separate highlight from the underlying ceramic panels.
func shell(n:Node3D,p:Vector3,w:float,h:float,depth:float,col,chamfer:float=0.19,rounding:float=0.08):
	var a=w*0.5
	var b=h*0.5
	var c=minf(w,h)*chamfer
	var pts=PackedVector2Array([Vector2(-a+c,-b),Vector2(a-c,-b),Vector2(a,-b+c),Vector2(a,b-c),Vector2(a-c,b),Vector2(-a+c,b),Vector2(-a,b-c),Vector2(-a,-b+c)])
	return K.stamp(n,p,K.rounded(pts,0.085),depth,col,rounding)

func trim_plate(n:Node3D,p:Vector3,extent:Vector3,col,rounding:float=0.004):
	return K.box(n,p,extent,col,rounding,2)

func screw(n:Node3D,p:Vector3,s:float=0.006):
	K.rod(n,p-X*0.001,p+X*0.001,s,bolt,12)
	trim_plate(n,p,Vector3(0.0026,s*0.24,s*1.22),steel,0).rotation.x=-0.71

func beam_tube(n:Node3D,p:Vector3,r:float,h:float,col:String="",energy:float=0.83):
	var mat=ShaderMaterial.new()
	mat.shader=Ion
	mat.set_shader_parameter("ion",Color(col if not col.is_empty() else light_color))
	mat.set_shader_parameter("length",h)
	mat.set_shader_parameter("power",energy)
	var glass=K.barrel(n,p,r,h,mat,0.001,40)
	charges.append(mat)
	return glass

func band(n:Node3D,z:float,r:float,d:float,col,y:float=0.0):
	return K.barrel(n,Vector3(0,y,z),r,d,col,minf(d*0.21,0.004),36)

func port(n:Node3D,at:Vector3,r:float,col=null):
	var p=K.node(n,at)
	K.barrel(p,V,r,0.043,ink if col==null else col,0.006,28)
	K.barrel(p,-Z*0.022,r*0.74,0.008,rubber,0.002,28)
	K.ring(p,-Z*0.027,r*0.54,maxf(0.0015,r*0.093),glow,true,28)
	K.barrel(p,-Z*0.026,r*0.35,0.009,bolt,0.001,24)
	K.ring(p,Z*0.011,r*1.01,0.003,gold,true,24)

# Distinguish weapons at the end of the barrel that the player actually
# sees. Moving assemblies carry energy from the receiver to the muzzle.
func mechanism(n:Node3D,kind:String,side:float=1.0):
	n.set_meta("dynamic",true)
	moving_parts.append([n,kind,side,n.position,n.rotation])

func two_tone(n:Node3D,at:Vector3,w:float,h:float,depth:float,col,bevel:float):
	shell(n,at,w,h,depth,col,bevel)
	shell(n,at+Z*(depth*.5-.006),w*1.013,h*1.013,.011,gold,bevel)
	shell(n,at+Z*(depth*.5+.002),w*.967,h*.951,.017,ink,bevel)

func architecture(r:float,z0:float):
	var width=r*2
	var end=Vector3(0,0,z0)
	var base=Vector3(0,0,z0-.101)
	var copper=finish("bd6444",.221,.676)
	var ivory=finish("fff2d6",.33,.16)
	shell(pivot,base-UP*.044-Z*.028,width*.836,.073,.237,ink,.215)
	shell(pivot,base-UP*.069-Z*.064,width*.691,.042,.242,rubber)
	match id:
		"scatter":
			# A broad break-action breech, two brass cartridge heads and an
			# articulated latch echo the double diffraction tubes ahead.
			two_tone(slide,base-UP*.008,.194,.134,.192,casing,.24)
			for s in [-1,1]:
				var tube=K.node(slide,Vector3(.047*s,.043,.005))
				K.barrel(tube,V,.053,.19,ink,.011,24)
				K.barrel(tube,Z*.057,.054,.03,accent,.004,24)
				K.barrel(tube,Z*.091,.047,.021,gold,.004,24)
				K.barrel(tube,Z*.103,.036,.009,steel,.002,24)
				K.ring(tube,Z*.109,.029,.003,glow,true,22)
				var plate=K.node(slide,Vector3(s*.091,-.007,.005))
				trim_plate(plate,V,Vector3(.026,.068,.151),accent,.011)
				for k in 4:
					trim_plate(plate,Vector3(s*.013,.002,.048-k*.024),Vector3(.006,.041,.009),ink,.002).rotation.x=.18
				for k in [-1,1]:screw(plate,Vector3(s*.014,-.011,.062*k))
			var lever=K.node(pivot,Vector3(0,.084,.013))
			shell(lever,Z*.028,.064,.034,.129,gold,.189)
			trim_plate(lever,Z*.082,Vector3(.041,.045,.036),rubber,.008)
			trim_plate(lever,Vector3(0,.008,.102),Vector3(.026,.006,.003),glow,.001)
			mechanism(lever,"latch")
		"spinner":
			band(pivot,-.004,.111,.202,bolt)
			band(pivot,.052,.113,.048,casing)
			band(pivot,.082,.107,.026,ink)
			var cage=K.node(pivot,Z*.094)
			for i in 12:
				var p=K.node(cage)
				p.rotation.z=i*TAU/12
				trim_plate(p,UP*.094,Vector3(.039,.032,.032),accent if i%3==0 else steel,.006)
				trim_plate(p,UP*.095+Z*.018,Vector3(.022,.007,.006),glow,.001)
			mechanism(cage,"ratchet")
			K.ring(pivot,end,.084,.006,gold,true,36)
			for s in [-1,1]:
				var block=K.node(pivot,Vector3(s*.093,.006,-.007))
				shell(block,V,.077,.124,.144,ink,.142)
				shell(block,Z*.052,.079,.127,.039,accent,.139)
				for j in 4:
					trim_plate(block,Vector3(s*.039,.011,-.049+j*.025),Vector3(.013,.072,.009),steel,.003).rotation.x=-.24
			# Three stepped fins are visible above the breech under spin-up.
			for i in 3:
				var louvre=K.node(pivot,Vector3(0,.1,.041-i*.046))
				shell(louvre,V,.083,.045,.031,casing,.21)
				trim_plate(louvre,Vector3(0,.005,.017),Vector3(.053,.01,.004),glow,.001)
				mechanism(louvre,"heat",i+1)
		"bounce":
			K.ball(pivot,V,Vector3(.189,.155,.254),casing,28)
			band(pivot,.066,.081,.079,accent)
			band(pivot,.091,.085,.033,gold)
			var wheel=K.node(pivot,Vector3(0,.024,-.014))
			K.ring(wheel,V,.103,.009,ink,true,38)
			for i in 3:
				var spoke=K.node(wheel)
				spoke.rotation.z=TAU*i/3
				K.ball(spoke,UP*.103,.038,gold,18)
				K.ball(spoke,UP*.103+Z*.013,.023,glow)
			mechanism(wheel,"bearing")
			for s in [-1,1]:
				var side=K.node(pivot,Vector3(.076*s,.027,.02))
				trim_plate(side,V,Vector3(.037,.068,.174),rubber,.015)
				beam_tube(side,X*.019*s,.016,.133)
				for k in [-1,1]:K.barrel(side,X*.019*s+Z*.067*k,.021,.022,gold,.004,16)
		"tesla":
			band(pivot,.012,.082,.206,ink)
			band(pivot,.067,.088,.05,casing)
			band(pivot,.094,.084,.018,gold)
			for s in [-1,1]:
				var column=K.node(pivot,Vector3(.071*s,.049,-.007))
				column.rotation.z=-s*.188
				trim_plate(column,-UP*.046,Vector3(.039,.068,.14),accent,.014)
				beam_tube(column,V,.032,.177,"7edfff")
				for k in 5:K.ring(column,Z*(.058-k*.028),.036,.005,copper,true,24)
				K.barrel(column,Z*.086,.038,.024,ink,.005,16)
				K.ring(column,Z*.101,.023,.003,glow,true,20)
				K.ball(column,Z*.102,.019,glow,16)
				var prong=K.node(column,Vector3(0,.041,-.076))
				K.cyl(prong,V,.009,.061,gold,.002,10)
				K.ball(prong,UP*.029,.032,steel,16)
				mechanism(prong,"contact",s)
		"rail":
			two_tone(pivot,base,.153,.144,.186,ink,.121)
			for s in [-1,1]:
				var panel=K.node(pivot,Vector3(.071*s,-.013,.009))
				shell(panel,V,.039,.127,.202,casing,.12)
				for k in 3:
					trim_plate(panel,Vector3(.019*s,.014,-.039+k*.02),Vector3(.006,.052,.009),accent,.002).rotation.x=-.41
				trim_plate(panel,Vector3(s*.021,-.021,.001),Vector3(.006,.008,.137),gold,.001)
			var action=K.node(pivot,Vector3(-.083,.028,.064))
			K.rod(action,V,Vector3(-.037,.023,0),.011,gold)
			K.ball(action,Vector3(-.048,.029,0),.039,ink,16)
			K.barrel(action,Vector3(-.048,.029,.016),.011,.008,glow,.002,16)
			mechanism(action,"bolt")
		"rocket":
			band(pivot,-.004,.113,.211,ink)
			band(pivot,.031,.118,.123,casing)
			band(pivot,.078,.124,.038,accent)
			band(pivot,.102,.107,.026,steel)
			K.ring(pivot,end+Z*.013,.096,.006,gold,true,40)
			for i in 8:
				var flap=K.node(pivot)
				flap.rotation.z=TAU*i/8
				shell(flap,Vector3(0,.112,.002),.059,.028,.157,ink,.204)
				trim_plate(flap,Vector3(0,.126,.012),Vector3(.026,.006,.094),accent,.001)
				trim_plate(flap,Vector3(0,.112,.082),Vector3(.037,.013,.008),glow,.002)
				mechanism(flap,"vent",i)
			for j in [-1,1]:
				var pipe=[]
				for i in 10:
					var alpha=PI*i/9.
					pipe.append(Vector3(j*(.083+.066*sin(alpha)),.035,-.083+.126*cos(alpha)))
				K.curve(pivot,pipe,.014,gold,12)
		"syrup":
			two_tone(pivot,base-UP*.014,.158,.147,.196,accent,.263)
			for s in [-1,1]:
				var tank=K.node(pivot,Vector3(s*.056,.056,.003))
				K.barrel(tank,V,.053,.165,casing,.013,24)
				beam_tube(tank,Z*-.04,.042,.127)
				K.barrel(tank,Z*.064,.054,.03,ink,.007,24)
				K.barrel(tank,Z*.083,.048,.025,gold,.004,24)
				var gauge=K.node(tank,Z*.099)
				K.barrel(gauge,V,.038,.007,ivory,.002,24)
				for k in 9:
					var mark=K.node(gauge)
					mark.rotation.z=2.1-.525*k
					trim_plate(mark,Vector3(0,.029,.005),Vector3(.003,.008,.003),ink if k<7 else accent,0)
				var needle=K.node(gauge,Z*.007)
				trim_plate(needle,UP*.011,Vector3(.003,.03,.004),accent,.001)
				K.ball(needle,V,.009,bolt,10)
				mechanism(needle,"pressure",s)
				var hose=[Vector3(s*.079,.026,.004),Vector3(s*.118,.021,-.077),Vector3(s*.106,.046,-.216),Vector3(s*.053,.052,-.303)]
				K.curve(pivot,hose,.011,ink,12)
		"fire":
			two_tone(pivot,base,.175,.149,.209,ink,.274)
			for s in [-1,1]:
				var side=K.node(pivot,Vector3(.078*s,.002,.006))
				trim_plate(side,V,Vector3(.048,.107,.17),accent,.021)
				trim_plate(side,Vector3(s*.022,.006,0),Vector3(.015,.083,.131),rubber,.007)
				for k in 4:
					trim_plate(side,Vector3(s*.031,.006,-.046+k*.03),Vector3(.009,.058,.014),glow,.003).rotation.x=.32
			for i in 4:
				var radiator=K.node(pivot,Vector3(0,.071,.071-i*.042))
				shell(radiator,V,.143,.044,.024,copper,.211)
				trim_plate(radiator,UP*.016+Z*.013,Vector3(.074,.006,.006),glow,.002)
				mechanism(radiator,"heat",i+1)
		"disc":
			two_tone(pivot,base-UP*.012,.192,.117,.198,accent,.27)
			for j in [-1,1]:
				var wing=K.node(pivot,Vector3(.089*j,.023,-.017))
				wing.rotation.z=-j*.42
				shell(wing,V,.077,.136,.19,casing,.26)
				shell(wing,Z*.074,.078,.137,.018,ink,.26)
				K.barrel(wing,Z*.097,.022,.011,gold,.002,18)
				K.barrel(wing,Z*.101,.014,.013,glow,.003,16)
				trim_plate(wing,Vector3(j*.039,.011,-.002),Vector3(.009,.018,.112),glow,.002)
				mechanism(wing,"wing",j)
			var disk=K.node(pivot,Vector3(0,.067,-.037))
			K.cyl(disk,V,.102,.027,bolt,.006,28)
			K.ring(disk,V,.099,.009,glow,false,40)
			for k in 4:
				var trace=K.node(disk)
				trace.rotation.y=PI*k*.5
				trim_plate(trace,Z*.078+UP*.014,Vector3(.012,.004,.03),gold,.001)
			mechanism(disk,"wheel")
		"snub":
			two_tone(slide,base,.137,.144,.186,ink,.186)
			band(pivot,.084,.083,.045,gold)
			K.ring(pivot,Z*.108,.075,.005,accent,true,34)
			for j in [-1,1]:
				var brace=K.node(slide,Vector3(.058*j,.002,-.009))
				trim_plate(brace,V,Vector3(.041,.107,.133),casing,.011)
				K.rod(brace,Vector3(.019*j,.013,.016),Vector3(.026*j,.013,.016),.029,gold,20)
				screw(brace,Vector3(.027*j,.013,.016),.016)
				for k in 3:
					trim_plate(brace,Vector3(.022*j,-.027,-.02+k*.024),Vector3(.004,.012,.014),accent,.002)
			var hammer=K.node(pivot,Vector3(0,.069,.062))
			trim_plate(hammer,Vector3(0,.011,.017),Vector3(.04,.038,.072),ink,.009)
			trim_plate(hammer,Vector3(0,.028,.047),Vector3(.035,.035,.038),gold,.006).rotation.x=-.25
			for i in 3:trim_plate(hammer,Vector3(0,.022+i*.009,.066),Vector3(.023,.003,.006),bolt,.001)
			mechanism(hammer,"hammer")
		"swarm":
			two_tone(pivot,base,.183,.148,.204,ink,.098)
			for s in [-1,1]:
				var node=K.node(pivot,Vector3(.079*s,.027,.014))
				shell(node,V,.082,.182,.147,casing,.146)
				shell(node,Z*.067,.085,.18,.018,accent,.127)
				shell(node,Z*.081,.066,.153,.013,rubber,.138)
				for k in 4:
					var indicator=K.barrel(node,Vector3(0,.049-k*.032,.089),.012,.01,glow,.002,12)
					indicator.set_meta("dynamic",true)
					emitters.append(indicator)
				for k in 3:
					trim_plate(node,Vector3(s*.043,.024,-.042+k*.031),Vector3(.008,.066,.014),ink,.003).rotation.x=.26
				mechanism(node,"rack",s)
			var sensor=K.node(slide,Vector3(0,.076,-.073))
			K.ball(sensor,V,Vector3(.091,.086,.129),gold)
			K.ring(sensor,V,.044,.004,glow,false)

func receiver(r:float,z0:float):
	var width=2*r
	var h=0.163 if big else (0.13 if r<0.07 else 0.148)
	var length=0.213 if big else 0.184
	var at=Vector3(0,0.001,z0-0.5*length)
	shell(pivot,at-Vector3(0,0.015,0.022),width*0.952,h*1.04,length+0.038,ink)
	shell(slide,at,width,h,length,casing,0.188,0.083)
	shell(slide,at-Z*(length*0.5-0.012),width*1.005,h*1.015,0.012,gold,0.193)
	shell(slide,at-Z*length*0.5,width*0.954,h*0.967,0.019,bolt)
	shell(slide,at+Z*(length*0.5+0.002),width*0.89,h*0.89,0.026,ink,0.19,0.117)
	for s in [-1,1]:
		var left=K.node(slide,at+X*s*(r-0.001))
		trim_plate(left,Vector3(0,0.009,0.005),Vector3(0.009,0.035,0.101),rubber,0.004)
		trim_plate(left,Vector3(s*0.005,0.011,0.006),Vector3(0.004,0.013,0.074),glow,0.002)
		trim_plate(left,Vector3(0,-0.023,0.012),Vector3(0.006,0.002,0.066),gold,0)
		screw(left,Vector3(s*0.0016,-0.023,-0.037),0.0044)
		trim_plate(left,Vector3(0,-0.021,0.059),Vector3(0.004,0.015,0.004),steel,0.0007)
	if id not in ["rail","tesla"]:
		var sight=K.node(slide,Vector3(0,h*0.5,0.051))
		shell(sight,V,width*0.62,0.036,0.079,ink,0.24)
		for s in [-1,1]:
			shell(sight,Vector3(s*width*0.212,0.014,-0.006),0.024,0.026,0.063,bolt,0.22)
			trim_plate(sight,Vector3(s*width*0.212,0.016,0.027),Vector3(0.011,0.006,0.003),glow,0.001)
		trim_plate(sight,Vector3(0,0.014,0.013),Vector3(0.021,0.009,0.04),rubber,0.002)
	trim_plate(pivot,Vector3(0,-h*0.45,-0.068),Vector3(r*1.52,0.048,0.26),ink,0.014)
	for s in [-1,1]:
		trim_plate(pivot,Vector3(s*r*0.82,-h*0.47,-0.023),Vector3(0.009,0.024,0.113),accent,0.003)

func saddle():
	var width=HOLDS[id].x*2
	hold_anchor=K.node(slide if id=="scatter" else pivot,hold(id))
	hold_anchor.set_meta("dynamic",true)
	shell(hold_anchor,UP*.041,width,.082,.188,rubber,.19)
	shell(hold_anchor,UP*.073,width+.006,.032,.205,ink,.156)
	shell(hold_anchor,UP*.091,width*.82,.04,.143,bolt,.193)
	for i in [-1,1]:
		trim_plate(hold_anchor,Vector3(i*width*.497,.049,0),Vector3(.004,.012,.16),accent,.002)
		trim_plate(hold_anchor,Vector3(i*width*.486,.023,0),Vector3(.005,.027,.161),rubber,.002)
		for j in 6:
			trim_plate(hold_anchor,Vector3((width*.5-.001)*i,.024,(j-2.5)*.021),Vector3(.005,.021,.005),ink,.002)

func stock():
	var grip=K.node(pivot,GRIP_ORIGIN)
	grip.rotation.x=GRIP_RAKE
	shell(grip,V,0.089,0.191,0.105,rubber,0.11)
	trim_plate(grip,Vector3(0,0,0.034),Vector3(0.084,0.168,0.066),ink,0.022)
	trim_plate(grip,Vector3(0,-0.091,0),Vector3(0.098,0.027,0.133),bolt,0.008)
	for i in 6:
		trim_plate(grip,Vector3(0,-0.055+0.019*i,0.006),Vector3(0.092,0.007,0.096),bolt,0.002)
	var tg=[Vector3(0,-0.069,-0.151),Vector3(0,-0.13,-0.123),Vector3(0,-0.143,-0.082),Vector3(0,-0.14,-0.019)]
	K.curve(pivot,tg,0.012,ink,12)
	trigger=K.node(pivot)
	trigger.set_meta("dynamic",true)
	K.curve(trigger,[Vector3(0,-0.058,-0.089),Vector3(0,-0.106,-0.073),Vector3(0,-0.125,-0.09)],0.009,gold,10)
	for s in [-1,1]:
		K.rod(pivot,Vector3(0,-0.071,0.031),Vector3(s*0.063,-0.071,0.031),0.015,gold,14)

func lumen():
	gun_length=-0.478
	# Floating sapphire capillary between two milled collars.
	beam_tube(pivot,Vector3(0,0,-0.211),0.052,0.224)
	for s in [-1,1]:
		trim_plate(pivot,Vector3(s*0.038,-0.046,-0.212),Vector3(0.017,0.023,0.263),gold,0.005)
	trim_plate(pivot,Vector3(0,-0.067,-0.212),Vector3(0.086,0.037,0.284),ink,0.012)
	for z in [-0.108,-0.317]:
		band(pivot,z,0.067,0.032,gold)
		band(pivot,z+0.016,0.0595,0.009,bolt)
		band(pivot,z-0.017,0.062,0.009,ink)
	for j in [-1,1]:
		var spring=K.node(pivot,Z*(-.212+j*.065))
		K.ring(spring,V,.052,.0021,steel,true,36)
		K.ring(spring,Z*.0034*j,.052,.0011,gold,true,36)
		for s in [-1,1]:
			trim_plate(spring,Vector3(.037*s,-.038,.001*j),Vector3(.012,.009,.014),bolt,.003)
		mechanism(spring,"compress",j)
	shell(slide,Vector3(0,0,-0.389),0.137,0.133,0.129,casing)
	shell(slide,Z*-0.447,0.13,0.12,0.025,gold)
	shell(slide,Vector3(0,0.068,-0.404),0.054,0.027,0.059,ink)
	trim_plate(slide,Vector3(0,0.078,-0.372),Vector3(0.013,0.009,0.006),glow,0.002)
	for s in [-1,1]:
		trim_plate(slide,Vector3(s*0.069,0,-0.385),Vector3(0.006,0.034,0.066),gold,0.002)
		trim_plate(slide,Vector3(s*0.071,0,-0.385),Vector3(0.006,0.023,0.055),bolt,0.002)
	port(slide,Z*-0.457,0.052)

func quasar():
	gun_length=-0.506
	band(rotor,-0.178,0.085,0.162,ink)
	for i in 6:
		var arm=K.node(rotor)
		arm.rotation.z=i*TAU/6
		beam_tube(arm,Vector3(0,0.073,-0.177),0.025,0.125)
		for j in [-0.243,-0.116]:
			K.barrel(arm,Vector3(0,0.073,j),0.027,0.019,gold,0.003,16)
	for j in [-0.25,-0.103]:band(rotor,j,0.096,0.022,gold)
	shell(slide,Vector3(0,0.014,-0.369),0.126,0.15,0.232,casing,0.14)
	trim_plate(slide,Vector3(0,0.079,-0.268),Vector3(0.069,0.032,0.34),ink,0.009)
	for i in 4:
		for side in [-1,1]:
			trim_plate(slide,Vector3(side*0.063,0.013,-0.31-i*0.036),Vector3(0.007,0.056,0.019),ink,0.003).rotation.x=0.29
	port(slide,Vector3(0,0.018,-0.48),0.071,gold)

func sunburst():
	gun_length=-0.629
	shell(pivot,Vector3(0,-0.035,-0.201),0.157,0.155,0.262,ink,0.2)
	for s in [-1,1]:
		var p=K.node(pivot,X*0.054*s)
		beam_tube(p,Vector3(0,0.017,-0.196),0.048,0.18)
		for z in [-0.108,-0.292]:band(p,z,0.056,0.031,gold,0.017)
		band(p,-0.448,0.05,0.306,bolt,0.017)
		port(p,Vector3(0,0.017,-0.604),0.058)
		band(p,-0.562,0.056,0.021,accent,0.017)
	trim_plate(pivot,Vector3(0,0.056,-0.325),Vector3(0.043,0.029,0.488),ink,0.006)
	shell(slide,Vector3(0,-0.04,-0.394),0.218,0.139,0.218,casing,0.139)
	for j in 5:
		for s in [-1,1]:
			trim_plate(slide,Vector3(s*0.109,-0.051,-0.349-j*0.031),Vector3(0.014,0.052,0.012),accent,0.004).rotation.x=-0.28
	shell(pivot,Vector3(0,0.012,-0.524),0.222,0.131,0.058,casing,0.16)
	shell(pivot,Vector3(0,0.073,-0.524),0.044,0.018,0.036,accent,0.13)

func cyclotron():
	gun_length=-0.778
	shell(pivot,Vector3(0,0,-0.174),0.234,0.228,0.225,casing)
	shell(pivot,Vector3(0,0,-0.114),0.242,0.236,0.042,accent)
	for i in 5:
		trim_plate(pivot,Vector3(0,0.118,-0.14-i*0.026),Vector3(0.1,0.012,0.012),ink,0.004)
		for s in [-1,1]:
			trim_plate(pivot,Vector3(0.119*s,0.025,-0.14-i*0.026),Vector3(0.012,0.079,0.016),bolt,0.003)
	band(pivot,-0.316,0.132,0.081,ink)
	band(pivot,-0.352,0.133,0.016,gold)
	band(rotor,-0.55,0.051,0.41,bolt)
	for i in 6:
		var arm=K.node(rotor)
		arm.rotation.z=TAU*i/6.0
		beam_tube(arm,Vector3(0,0.084,-0.413),0.029,0.145)
		K.barrel(arm,Vector3(0,0.084,-0.61),0.033,0.286,steel,0.003,16)
		port(arm,Vector3(0,0.084,-0.753),0.034)
	for at in [-0.466,-0.685]:
		band(rotor,at,0.128,0.046,ink)
		band(rotor,at,0.13,0.015,gold)
	trim_plate(pivot,Vector3(0,-0.12,-0.282),Vector3(0.126,0.082,0.167),rubber,0.026)

func faraday():
	gun_length=-0.626
	shell(pivot,Vector3(0,-0.031,-0.195),0.133,0.097,0.245,ink)
	beam_tube(pivot,Vector3(0,0,-0.267),0.059,0.345)
	for i in 9:
		var m=K.ring(rotor,Vector3(0,0,-0.118-i*0.037),0.073+0.014*sin(i*0.39),0.01,gold,true,28)
		m.rotation.y=0.19*sin(i*0.74)
	for s in [-1,1]:
		var arm=K.node(slide,Vector3(0.078*s,0,-0.367))
		arm.rotation.y=-0.09*s
		shell(arm,V,0.068,0.092,0.349,casing)
		shell(arm,Vector3(0,0,-0.142),0.076,0.097,0.041,accent)
		K.barrel(arm,Z*-0.202,0.026,0.097,steel,0.01,20)
		K.ball(arm,Z*-0.239,0.067,glow)
		trim_plate(arm,Vector3(s*0.036,0,0),Vector3(0.006,0.018,0.23),glow,0.003)
	K.ring(pivot,Vector3(0,0.075,0.016),0.043,0.014,ink,true)
	K.ring(pivot,Vector3(0,0.075,0.016),0.034,0.003,glow,true)

func meridian():
	gun_length=-0.842
	shell(pivot,Z*-0.187,0.171,0.159,0.232,ink)
	beam_tube(pivot,Z*-0.524,0.036,0.498)
	for s in [-1,1]:
		var arm=K.node(slide,X*0.063*s)
		shell(arm,Z*-0.503,0.043,0.104,0.552,casing)
		trim_plate(arm,Vector3(s*0.021,0,-0.477),Vector3(0.006,0.025,0.345),accent,0.002)
		trim_plate(arm,Vector3(0,0.051,-0.465),Vector3(0.015,0.008,0.414),gold,0.002)
		for j in 5:
			trim_plate(arm,Vector3(s*0.026,0,-0.159-j*0.03),Vector3(0.009,0.088,0.016),glow,0.003)
	shell(pivot,Z*-0.769,0.179,0.139,0.07,ink)
	shell(pivot,Z*-0.803,0.147,0.11,0.028,gold)
	port(slide,Z*-0.819,0.052)
	optics(0.055,0.235)

func optics(r:float,h:float):
	var scope=K.node(pivot,Vector3(0,0.128,-0.147))
	trim_plate(scope,-UP*0.057,Vector3(r*1.49,0.087,h*0.63),bolt,0.016)
	K.barrel(scope,V,r,h,ink,0.008)
	for j in [-1,1]:
		K.barrel(scope,Z*j*h*0.47,r*1.19,0.049,casing,0.009)
		K.barrel(scope,Z*j*h*0.51,r*1.21,0.017,gold,0.003)
	K.barrel(scope,Z*(h*0.47+0.025),r*1.056,0.036,rubber,0.005)
	sight_glass=ShaderMaterial.new()
	sight_glass.shader=Sight
	sight_glass.set_shader_parameter("ink",Color(light_color))
	sight_glass.set_shader_parameter("radius",r*.86)
	K.barrel(scope,Z*(h*.47+.042),r*.86,.008,sight_glass,.002,42)
	K.ring(scope,Z*(h*.47+.045),r*.868,.0017,steel,true,43)
	for j in 4:
		var lens=K.node(scope,Z*(h*.47+.044))
		lens.rotation.z=(j+.5)*PI*.5
		trim_plate(lens,UP*(r*.963),Vector3(.004,.006,.003),gold,.001)

func solstice():
	gun_length=-0.688
	shell(pivot,Vector3(0,0.008,-0.219),0.17,0.159,0.257,casing)
	shell(pivot,Z*-0.117,0.172,0.165,0.042,accent)
	trim_plate(pivot,Vector3(0,0.092,-0.238),Vector3(0.126,0.025,0.164),ink,0.008)
	for i in 5:
		for s in [-1,1]:
			trim_plate(pivot,Vector3(s*0.086,0.008,-0.162-i*0.031),Vector3(0.012,0.072,0.013),glow,0.003).rotation.x=-0.26
		trim_plate(pivot,Vector3(0,0.105,-0.169-i*0.032),Vector3(0.102,0.016,0.016),gold,0.003)
	beam_tube(slide,Z*-0.432,0.063,0.18)
	for i in 5:
		var arm=K.node(slide)
		arm.rotation.z=TAU*i/5
		trim_plate(arm,Vector3(0,0.068,-0.436),Vector3(0.031,0.021,0.207),ink,0.004)
	shell(slide,Z*-0.542,0.165,0.154,0.096,ink)
	band(slide,-0.563,0.092,0.018,gold)
	for i in 5:band(slide,-0.583-i*0.016,0.078-i*0.005,0.014,bolt)
	port(slide,Z*-0.665,0.058,gold)

func kelvin():
	gun_length=-0.575
	shell(pivot,Vector3(0,-0.025,-0.19),0.161,0.118,0.254,ink)
	for s in [-1,1]:
		var filter=K.node(pivot,Vector3(s*0.069,0.042,-0.212))
		beam_tube(filter,V,0.054,0.208)
		for j in [-1,1]:
			shell(filter,Z*j*0.097,0.116,0.116,0.049,casing,0.275)
			K.barrel(filter,Z*j*0.074,0.055,0.014,gold,0.002)
			K.barrel(filter,Z*j*0.125,0.043,0.033,bolt,0.005)
			K.barrel(filter,Z*j*0.142,0.029,0.009,glow,0.002)
		var clip=K.node(filter)
		clip.rotation.y=s*PI/2
		K.barrel(clip,Z*0.054,0.027,0.029,gold,0.005,20)
		K.barrel(clip,Z*0.074,0.023,0.012,FACE,0.002,20)
		trim_plate(clip,Vector3(0,0.005,0.083),Vector3(0.0027,0.025,0.002),glow,0).rotation.z=0.46*s
	shell(slide,Z*-0.364,0.184,0.157,0.093,casing)
	band(slide,-0.421,0.081,0.046,ink)
	K.barrel(slide,Z*-0.49,0.091,0.125,accent,0.013)
	for i in 4:band(slide,-0.449-i*0.026,0.107-i*0.005,0.013,casing)
	port(slide,Z*-0.546,0.086)

func carom():
	gun_length=-0.529
	shell(pivot,Vector3(0,-0.035,-0.223),0.148,0.11,0.29,casing)
	rotor.position=Vector3(0,0.024,-0.224)
	K.ball(rotor,V,0.177,K.mat(light_color,0.152,0.41,0.31),32)
	for i in 3:
		var n=K.ring(rotor,V,0.102+i*0.009,0.008,gold,true,46)
		n.rotation=Vector3(0.28+i*0.62,0.57+i*0.49,0)
	for s in [-1,1]:
		var fork=K.node(pivot,Vector3(s*0.073,-0.021,-0.375))
		fork.rotation.y=0.18*s
		shell(fork,V,0.051,0.096,0.208,ink)
		trim_plate(fork,Vector3(0,0.049,0),Vector3(0.019,0.011,0.127),glow,0.003)
	band(pivot,-0.379,0.079,0.024,accent)
	beam_tube(pivot,Z*-0.411,0.057,0.083)
	shell(slide,Z*-0.462,0.163,0.146,0.067,casing)
	port(slide,Z*-0.504,0.06,gold)

func nova():
	gun_length=-0.659
	band(pivot,-0.176,0.116,0.19,ink)
	beam_tube(pivot,Vector3(0,0,-0.303),0.118,0.155)
	for s in [-1,1]:
		for i in [-1,1]:
			trim_plate(pivot,Vector3(s*0.088,i*0.074,-0.328),Vector3(0.048,0.058,0.204),gold,0.013)
	shell(slide,Z*-0.456,0.279,0.267,0.209,casing,0.26)
	shell(slide,Z*-0.443,0.283,0.271,0.051,accent,0.25)
	for i in 4:
		for s in [-1,1]:
			trim_plate(slide,Vector3(s*0.139,0,-0.462-i*0.019),Vector3(0.011,0.064,0.012),bolt,0.004)
	band(slide,-0.558,0.151,0.054,ink)
	band(slide,-0.601,0.142,0.052,gold)
	port(slide,Z*-0.635,0.142)
	var reticle=K.node(pivot,Vector3(-0.094,0.106,-0.157))
	K.ring(reticle,V,0.061,0.008,bolt,true)
	K.ring(reticle,V,0.051,0.0017,glow,true)
	for j in 4:
		var n=K.node(reticle)
		n.rotation.z=j*PI*0.5
		trim_plate(n,UP*0.044,Vector3(0.004,0.021,0.005),gold,0.001)
	trim_plate(reticle,-UP*0.082,Vector3(0.013,0.052,0.043),bolt,0.004)

func halo():
	gun_length=-0.579
	shell(pivot,Vector3(0,-0.011,-0.207),0.175,0.14,0.225,ink)
	trim_plate(pivot,Vector3(0,-0.065,-0.387),Vector3(0.14,0.077,0.291),bolt,0.018)
	for s in [-1,1]:
		var blade=K.node(slide,Vector3(s*0.14,0.006,-0.35))
		blade.rotation.y=0.13*s
		shell(blade,V,0.09,0.082,0.437,casing,0.194)
		trim_plate(blade,Vector3(0,0.041,0),Vector3(0.031,0.011,0.32),gold,0.002)
		trim_plate(blade,Vector3(-s*0.047,0.002,0),Vector3(0.011,0.03,0.38),glow,0.002)
		shell(blade,-Z*0.201,0.09,0.088,0.048,accent)
	rotor.position=Vector3(0,0.012,-0.342)
	K.cyl(rotor,V,0.138,0.048,ink,0.008,40)
	K.cyl(rotor,UP*0.017,0.113,0.032,steel,0.003,40)
	K.ring(rotor,V,0.151,0.012,glow,false,56)
	K.ring(rotor,UP*0.037,0.07,0.007,gold,false,44)
	K.ball(rotor,UP*0.026,Vector3(0.092,0.048,0.092),glow)
	for i in 8:
		var j=K.node(rotor)
		j.rotation.y=i*PI/4
		trim_plate(j,Vector3(0,0.034,0.098),Vector3(0.017,0.008,0.051),glow,0.003).rotation.y=0.38

func perseid():
	gun_length=-0.583
	shell(pivot,Z*-0.144,0.195,0.171,0.185,bolt)
	beam_tube(pivot,Z*-0.257,0.08,0.109)
	for s in [-1,1]:
		var pod=K.node(slide,Vector3(s*0.081,0.018,-0.385))
		shell(pod,V,0.154,0.19,0.31,casing)
		shell(pod,Z*0.116,0.159,0.196,0.02,accent)
		shell(pod,Z*0.152,0.126,0.157,0.027,ink)
		shell(pod,-Z*0.15,0.15,0.184,0.047,ink)
		for j in 4:
			var p=Vector3(0.027*(j%2*2-1),0.034*((j/2)*2-1),0)
			port(pod,p-0.173*Z,0.027,bolt)
			K.barrel(pod,p+0.168*Z,0.019,0.006,gold,0.001,14)
			K.ball(pod,p+Z*0.171,0.023,glow,14)
			trim_plate(pod,Vector3(0,0.096,0.064-j*0.041),Vector3(0.083,0.013,0.016),bolt,0.004)
		trim_plate(pod,Vector3(0.077*s,0,0),Vector3(0.009,0.035,0.18),glow,0.003)

func magazine():
	var pistol=id in ["popper","snub"]
	rest_mag=Vector3(0,-0.193,0.026) if pistol else Vector3(0,-0.16,-0.173)
	mag.position=rest_mag
	mag.rotation.x=-0.31 if pistol else 0.148
	var w=0.077 if pistol else 0.108
	shell(mag,V,w,0.176,0.103,ink,0.135)
	trim_plate(mag,Vector3(0,-0.079,0),Vector3(w+0.012,0.044,0.118),accent,0.008)
	trim_plate(mag,Vector3(0,-0.105,0),Vector3(w+0.017,0.013,0.124),gold,0.004)
	for s in [-1,1]:
		var edge=K.node(mag,X*s*w*.5)
		trim_plate(edge,UP*.013,Vector3(.005,.135,.059),rubber,.0023)
		trim_plate(edge,X*s*.002+UP*.013,Vector3(.004,.113,.034),glow,.0019)
		if not pistol:
			for j in 4:trim_plate(edge,Vector3(.004*s,-.022+j*.024,0),Vector3(.0026,.004,.046),bolt,.0012)
			for j in [-1,1]:
				trim_plate(edge,Vector3(.003*s,.011,.035*j),Vector3(.006,.114,.009),steel,.002)
				screw(mag,Vector3(s*(w*.5+.0068),-.079,.039*j),.005)
			trim_plate(edge,Vector3(.0066*s,-.079,0),Vector3(.0028,.014,.043),ink,.0012)
		trim_plate(mag,Vector3(.0,-.079,s*.059),Vector3(w*.58,.017,.004),rubber,.0017)
		trim_plate(mag,Vector3(.0,-.079,s*.061),Vector3(w*.39,.006,.003),steel,.0013)

# A pickup has its own dark transit cap on the exposed display socket.
# Only the equipped view model projects ammunition here.
func stowed(z:float):
	var parent=slide if id=="scatter" else pivot
	var at=Vector3(0,-.013,z+.007)
	var w=minf(.124,side_depth*1.52)
	shell(parent,at,w,.066,.032,bolt,.219)
	shell(parent,at+Z*.013,w*.91,.054,.013,rubber,.241)
	K.barrel(parent,at+Z*.020,.018,.006,gold,.002,20)
	K.barrel(parent,at+Z*.024,.011,.005,accent,.0017,18)

func readout(z:float):
	var dial=id in ["snub","rocket","tesla","bounce","spinner"]
	# Lumen's rear plate reciprocates with the slide. Anchoring the
	# readout to the frame lets the moving breech pass through the glass.
	display_face=K.node(slide if id in ["popper","scatter"] else pivot,Vector3(0,0.002,z+0.022))
	display_face.rotation.x=-0.13
	display_face.rotation.y=-0.115
	var w=minf(side_depth*1.455,0.127)
	var h=0.09 if not big else 0.103
	screen_light=finish(FACE,0.247,0.216,true)
	# Tapered flexible bellows underneath the canted instrument screen.
	shell(display_face,-Z*.017,w*.883,h*.833,.044,rubber,.18)
	if dial:
		var radius={"snub":.068,"rocket":.089,"tesla":.072,"bounce":.069,"spinner":.078}[id]
		var trim=gold if id in ["snub","rocket"] else accent
		K.barrel(display_face,V,radius+.007,.026,trim,.005,40)
		K.ring(display_face,Z*.009,radius-.003,.005,ink,true,42)
		K.ring(display_face,Z*.012,radius+.002,.00138,steel,true,42)
		K.barrel(display_face,Z*.014,radius-.005,.009,screen_light,.003,44)
		for j in 17:
			var parent=K.node(display_face)
			parent.rotation.z=lerpf(2.42,-2.42,j/16.)
			var tick=trim_plate(parent,Vector3(0,radius-.012,.019),Vector3(.007,.005,.002),glow,.0005)
			tick.set_meta("dynamic",true)
			iris.append(tick)
		w=radius*1.38
		h=radius*1.31
	elif id in ["scatter","disc","fire","rail"]:
		w=.136 if id!="rail" else .114
		h=.071 if id!="rail" else .083
		display_face.position.y=-.008
		if id=="rail":display_face.position.y=.002
		var b=.094 if id=="scatter" else (.337 if id=="disc" else .19)
		shell(display_face,V,w+.012,h+.009,.024,gold if id in ["rail","disc"] else bolt,b)
		shell(display_face,Z*.009,w,h,.018,ink,b)
		shell(display_face,Z*.018,w-.011,h-.011,.007,screen_light,b,.041)
		for s in [-1,1]:
			trim_plate(display_face,Vector3(s*(w*.5-.014),0,.022),Vector3(.003,.025,.002),glow,.001)
			if id!="disc":K.barrel(display_face,Vector3(s*(w*.5-.002),0,.017),.00256,.004,gold,.001,14)
	else:
		if id in ["swarm","syrup"]:
			w=.104
			h=.093
			display_face.position.y=-.013
			display_face.position.z+=.009
		shell(display_face,V,w+0.006,h+0.007,0.018,bolt,0.214)
		shell(display_face,Z*0.006,w+.002,h+.002,.008,gold,.215,.05)
		shell(display_face,Z*0.01,w,h,0.013,ink,0.215,0.059)
		shell(display_face,Z*0.018,w-0.012,h-0.013,0.006,screen_light,0.147,0.031)
	var dy=h*.051 if not dial else .002
	display=K.label(display_face,Vector3(0,dy,0.022),"18",0.075,"7afcff",FACE,0)
	display.material_override=null
	display.font=load("res://assets/fonts/BarlowCondensed.ttf")
	display.font_size=132
	display.pixel_size=0.078/132.0
	display.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	display.render_priority=3
	display.shaded=false
	charge_bar=K.node(display_face,Vector3(0,-h*.307,0.023))
	charge_bar.set_meta("dynamic",true)
	charge_light=K.light("65e9ff",1.3).duplicate()
	trim_plate(charge_bar,V,Vector3(w*.556,.0032,.001),charge_light,0)

func animate_mechanism(g,dt:float,fire:float,opening:float,feed:float,movement:float):
	for item in moving_parts:
		var n=item[0]
		var sign_x=item[2]
		match item[1]:
			"compress":
				n.position=item[3]-Z*sign_x*(.015*opening+.021*fire+.005*boost)
			"latch":
				n.rotation.x=-.59*opening-.17*fire
				n.position=item[3]+UP*opening*.036+Z*fire*.014
			"ratchet":n.rotation.z+=dt*(.24+g.spin*4.77+.872*boost)*movement
			"bearing":n.rotation.z+=dt*(.53+fire*7.+opening*4.71+.924*boost)*movement
			"pressure":n.rotation.z=lerpf(2.04,-1.84,feed*clampf(.983+sign_x*.024,.91,1.))+.255*fire+.034*movement*sin(elapsed*8.01)
			"heat":
				var heat=maxf(g.spin*movement,coolant)+fire*.196
				n.position=item[3]+UP*(opening*.018+heat*.003*sign_x)
				n.rotation.x=heat*.34+.21*opening
			"vent":
				var delta=Vector3(sin(-sign_x*PI*.25),cos(sign_x*PI*.25),0)
				n.position=item[3]+delta*(.023*opening+.018*fire+.004*coolant)
			"bolt":
				n.position=item[3]+Z*(fire*.034+opening*.045)
				n.rotation.z=-opening*1.13-.432*fire
			"wing":
				n.rotation.z=item[4].z-sign_x*(.49*fire+.23*opening)
			"contact":n.rotation.z=sign_x*(.28*fire+.073*movement*sin(elapsed*5.7))
			"hammer":n.rotation.x=-.18+.84*fire+.41*opening-.12*coolant
			"rack":
				n.position=item[3]+Vector3(sign_x*.022*opening,.037*opening,.029*fire*float((g.gun_ticks%2==0)==(sign_x<0)))
			"wheel":n.rotation.y+=dt*(2.46+fire*12.3+boost*2.7)*movement
	for j in iris.size():
		iris[j].material_override=(reserve if feed<=.20 else (tuning if boost>.0 else glow)) if float(j)/iris.size()<feed else steel
	for j in emitters.size():
		# Paired racks expend their charges down alternating columns.
		var socket=(j%4)*2+int(j>=4)
		emitters[j].material_override=(tuning if boost>0.0 else glow) if float(socket)/emitters.size()<feed else steel

func motion(dt:float,g,trigger:float,reload:float,mag_drop:float,movement:float,flashes:bool,focus:float):
	# A landing, the catch seating or a hit can shake the weapon, but
	# only a shot can drop the hammer and drive the internal pistons.
	elapsed+=dt*movement
	var age=.127-trigger
	var power=smoothstep(.0,.032,age+dt)*(1.-smoothstep(.028,.127,age))
	discharge=power*movement
	var fire=discharge
	var response=1. if flashes else 0.
	boost=smoothstep(.0,.237,g.perfect_buff)
	coolant=lerpf(coolant,fire,1.-exp(-dt*(30. if fire>coolant else 4.1)))
	glow.emission_energy_multiplier=1.12+.35*boost+.34*response*fire+.13*coolant
	if sight_glass:
		sight_glass.set_shader_parameter("brace",focus)
		sight_glass.set_shader_parameter("bolt",fire)
		sight_glass.set_shader_parameter("boost",boost)
	var opening=sin(reload*PI)
	var reloading=g.reload_left>0
	var fraction=g.run.ammo()/float(g.run.capacity())
	var feed=clampf(fraction,0.0,1.0)
	if reloading:feed=maxf(feed,smoothstep(0.39,0.76,reload))
	if display:
		display.text="%02d"%g.run.ammo()
		var point=.048 if g.run.ammo()>99 else (.052 if id in ["disc","fire","scatter"] else .059)
		display.pixel_size=point/132.
		var tint=Color("54faff").lerp(Color("ffdf80"),boost)
		if fraction<=.2:tint=Color("ff753c")
		display.modulate=tint*1.4
		display.modulate.a=1
		screen_light.set_shader_parameter("readout",tint)
		var bar=Color("5af7ba") if g.ready_to_reload() else tint
		charge_light.emission=bar
		charge_light.albedo_color=bar
		charge_bar.scale.x=maxf(0.015,feed)
	animate_mechanism(g,dt,fire,opening,feed,movement)
	for mat in charges:
		mat.set_shader_parameter("charge",feed)
		mat.set_shader_parameter("phase",elapsed)
		mat.set_shader_parameter("tuning",boost)
		mat.set_shader_parameter("response",response*movement)
		mat.set_shader_parameter("discharge",age*10.35 if trigger>0. else 2.)
		mat.set_shader_parameter("power",.767+response*(fire*.372+.065*sin(elapsed*3.4))+.112*boost)
	slide.position.z=fire*(0.043 if id=="scatter" else 0.027)+opening*0.026
	match id:
		"spinner":rotor.rotation.z+=dt*(.39+g.spin*29.84)*movement
		"bounce","disc":rotor.rotation.y+=dt*(3.52+fire*13.4)*movement
		"snub":rotor.rotation.z=lerp_angle(rotor.rotation.z,g.gun_ticks*PI/3,1.-exp(-dt*18))
		"tesla":rotor.rotation.z+=dt*(1.9+fire*13.0)*movement
	# Move straight down the well until the cartridge clears the grip,
	# then arc it out to the side and cant the exposed cell in the palm.
	var free=smoothstep(.48,.97,mag_drop)
	mag.position=rest_mag+Vector3.DOWN.rotated(X,mag.rotation.x)*(.313*mag_drop)+Vector3(-.078,-.029,.032)*free
	mag.rotation.z=-.249*free
	if id=="scatter":slide.rotation.x=opening*.237
	if id=="snub":rotor.position.x=-.096*opening
	if id=="disc":rotor.position.y=.047+.033*opening-.012*fire
