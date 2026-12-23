extends Node3D
# Small, short-lived, physical emissions in the instrument viewport.
# Their animation never draws from combat RNG or alters the aim trace.
const K=preload("res://world/kit.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
# impulse duration, corona radius, fan count, vapor duration
const RESPONSE={
	"popper":[.051,.109,4,.126],"scatter":[.068,.173,9,.146],
	"spinner":[.036,.084,4,.074],"bounce":[.052,.114,5,.134],
	"tesla":[.041,.097,3,.094],"rail":[.061,.132,4,.153],
	"rocket":[.067,.191,7,.191],"syrup":[.043,.089,6,.136],
	"fire":[.044,.099,5,.137],"disc":[.041,.13,4,.147],
	"snub":[.061,.144,6,.142],"swarm":[.043,.09,4,.092]
}
var gun:String
var spec:Array
var ink
var white
var core:Node3D
var crown:Node3D
var ring:Node3D
var sparks=[]
var conductors=[]
var lifetime:=0.
var age:=0.
var turn:=.0
var count:=0
var rotor:Node3D
var accent

func mount(model):
	gun=model.id
	rotor=model.rotor
	spec=RESPONSE[gun]
	position=-Z*.009
	lifetime=spec[3]
	age=lifetime
	ink=K.light(model.light_color,1.81)
	white=K.light("fff6db" if gun in ["snub","scatter","rocket","fire"] else "ecffff",2.32)
	accent=K.light("ffac41",1.56) if gun in ["snub","scatter","rocket"] else K.light(model.light_color,1.31)
	core=K.node(self)
	crown=K.node(self)
	var r=spec[1]
	match gun:
		"scatter":
			for s in [-1,1]:
				var tube=K.node(core,X*s*.054+Y*.017)
				jet(tube,.091,.304,5)
		"disc":
			K.ball(core,-Z*.108,Vector3(.279,.033,.301),white)
			K.ring(core,-Z*.113,.157,.019,ink,false,28)
		"tesla":
			for s in [-1,1]:
				var limb=K.node(crown)
				var path=[Vector3(s*.078,0,.033),Vector3(s*.143,.061,-.024),Vector3(s*.069,.053,-.097),Vector3(s*.126,.032,-.182),Vector3(s*.014,-.017,-.341)]
				K.curve(limb,path,.009,ink,8)
				conductors.append(limb)
			K.ball(core,-Z*.088,Vector3(.082,.104,.229),white,16)
		"fire","rocket","swarm":
			jet(core,r,.37 if gun=="rocket" else .28,6 if gun=="rocket" else 4)
			for i in 4:
				var p=K.node(core)
				p.rotation.z=i*PI/2.
				K.ball(p,Vector3(0,.39*r,-r*.78),Vector3(.44*r,.57*r,r*2.83),accent,14).rotation.x=.138
		"syrup":
			K.ball(core,-Z*.062,Vector3(.121,.12,.158),ink,18)
			for i in 5:
				var p=K.node(core)
				p.rotation.z=i*TAU/5
				K.ball(p,Vector3(0,.048,-.126),Vector3(.027,.018,.163),white,12).rotation.x=.156
		_:
			jet(core,r,.49 if gun=="rail" else .251,spec[2])
	if gun in ["disc","snub","bounce","rocket","rail","popper"]:
		ring=K.node(self)
		if gun=="disc":K.ring(ring,O,.139,.006,ink,false,32)
		else:K.ring(ring,O,r*.82,.006,ink,true,32)
		if gun=="bounce":
			K.ring(ring,-Z*.07,r*.694,.006,white,true,26)
			K.ring(ring,-Z*.14,r*.561,.004,ink,true,26)
	for i in spec[2]:
		var dart=K.node(crown)
		var tint=white if i%3==0 else accent
		if gun in ["syrup","bounce","disc"]:
			K.box(dart,O,Vector3(.024,.024,.021),tint,.004,1)
		else:
			K.ball(dart,O,Vector3(.016,.017,r*(.69+.38*absf(sin(i*3.47+2.)))),tint,10)
		sparks.append(dart)
	K.batch(core)
	visible=false

func jet(n,r:float,h:float,arms:int):
	K.star(n,-Z*r*.28,r,.014,ink,arms)
	K.star(n,-Z*r*.132,.62*r,.012,white,arms)
	K.ball(n,-Z*h*.411,Vector3(r*.77,r*.84,h),white,20)
	for i in arms:
		var head=K.node(n)
		head.rotation.z=TAU*(i+.5)/arms
		K.ball(head,Vector3(0,r*.806,-h*.23),Vector3(.15*r,.72*r,.271*h),ink,10).rotation.x=-.831

func ignite():
	turn=fmod(turn+2.399963,TAU)
	count+=1
	age=0.
	if gun=="swarm":
		position=Vector3((1.-2.*(count%2))*.071,((count/2)%3-1.)*.043,-.014)
	if gun=="spinner":position=(Y*.084).rotated(Z,rotor.rotation.z)
	if gun not in ["scatter","disc","tesla"]:core.rotation.z=turn
	crown.rotation.z=turn if gun not in ["disc","tesla"] else sin(turn)*.23
	for i in sparks.size():
		var a=TAU*(i+.425*sin(i*1.41+turn))/sparks.size()
		var v=Vector3(cos(a),sin(a),-.867-.46*sin(i*7.77+turn))
		if gun=="disc":v.y*=.19
		if gun=="rail":v.y*=.53
		sparks[i].quaternion=Quaternion(-Z,v.normalized())

func advance(dt:float,enabled:bool,motion:float,focus:float) -> float:
	age+=dt
	visible=enabled and age<lifetime
	if not visible:return 0.
	var u=clampf(age/lifetime,.0,1.)
	var blast=1.-smoothstep(.046,1.,age/spec[0])
	var level=(1.-.47*focus)*(.689+.311*motion)
	core.visible=blast>.009
	core.scale=Vector3.ONE*maxf(.007,level*blast)
	if ring:
		ring.position.z=-.014-.266*u
		ring.scale=Vector3.ONE*level*(.854+.568*u)
		ring.visible=u<.692
		if gun=="disc":ring.rotation.z=.203*u
	for limb in conductors:
		limb.rotation.x=sin(age*118.+turn)*.287
		limb.scale.y=maxf(.01,1.-u*.837)
		limb.visible=u<.777
	crown.visible=motion>.01
	for i in sparks.size():
		var dart=sparks[i]
		var dist=spec[1]*(.884+u*(1.71+sin(i*4.676+turn)*.853))
		var scale_value=maxf(.003,1.-smoothstep(.094,.938-.067*(i%3),u))*level
		dart.position=-dart.basis.z.normalized()*dist*level
		dart.position.y+=u*u*(.045 if gun in ["fire","rocket","swarm"] else -.052)
		dart.scale=Vector3.ONE*scale_value
	return blast*level
