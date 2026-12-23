extends RefCounted
# Small physical specimens, with gold jump rings, enamel inlays and clear
# silhouettes that survive at both pendant and field-journal sizes.
const K=preload("res://world/kit.gd")
const C=preload("res://game/catalog.gd")
const E=preload("res://world/experiment.gd")
const Enamel=preload("res://world/enamel.gdshader")
const G="dca455"
const INK="1a2946"
const W="fff4da"
const V=Vector3.ZERO
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT

static func enamel(color:String,metal:float=.36,power:float=0.):
	var mat=ShaderMaterial.new()
	mat.shader=Enamel
	mat.set_shader_parameter("dye",Color(color))
	mat.set_shader_parameter("metal",metal)
	mat.set_shader_parameter("power",power)
	return mat

static func build(root:Node,id:String,rank:int=1,with_loop:bool=true) -> Node3D:
	var n=K.node(root)
	var meta=C.KEEPSAKES[id] if id in C.KEEPSAKES else C.CHARMS.get(id,{"color":"ff667d" if id=="heart" else "55e5ff"})
	var c=enamel(meta.color,.39)
	var emit=enamel(meta.color,.18,.89)
	var gold=enamel(G,.677)
	var dark=K.mat(INK,0.28,0.41)
	var bone=K.mat(W,0.24,0.21)
	if with_loop:
		n.set_meta("inlay",emit)
		K.ring(n,Y*0.944,0.139,0.047,gold,true,20)
		# A short gold ferrule meets the top of each specimen, including
		# the lower brow of Observer and the angled tail of Halley.
		var top={"cat":.421,"orrery":.643,"moth":.433,"micro":.544,"comet":.24}.get(id,.648)
		K.rod(n,Y*top,Y*.814,.061,gold,16)
		K.ball(n,Y*.799,.199,gold,18)
		K.cyl(n,Y*.744,.126,.091,dark,.026,16)
		K.cyl(n,Y*.714,.132,.047,gold,.013,16)
		for i in rank:
			var mount=Vector3((i-(rank-1)*.5)*.136,.767,.113)
			K.ball(n,mount,.179,gold,14)
			K.ball(n,mount+Z*.048,.134,emit,14)
	match id:
		"orrery":
			K.ball(n,V,0.677,K.mat("249ca4",0.17,0.53),28)
			for j in 2:
				var p=K.node(n)
				p.rotation=Vector3(0.42+j*0.88,0,0.46-j*1.16)
				K.ring(p,V,0.681+j*0.161,0.047,gold,true,32)
				K.ball(p,X*(0.662+j*0.145)*(1 if j==0 else -1),0.282,emit if j==0 else bone)
			K.ball(n,Z*0.222,0.322,emit)
			K.rod(n,Y*0.28,Y*0.832,0.052,gold)
			K.ring(n,V,.337,.021,gold,true,24)
			K.ring(n,V,.367,.028,bone,false,28).rotation.z=.37
			K.ball(n,Vector3(-.117,.172,.34),.101,bone,12)
		"glass":
			K.barrel(n,V,0.707,0.335,gold,0.062,38)
			K.barrel(n,Z*0.173,0.601,0.072,dark,0.028,32)
			K.ring(n,Z*0.204,0.507,0.025,c,true,28)
			for j in 12:
				var h=K.node(n)
				h.rotation.z=TAU*j/12.
				K.box(h,Vector3(0,.448,.232),Vector3(.048,.104,.045),emit if j%3==0 else gold,.014)
			K.rod(n,Z*.265,Vector3(-.292,.212,.265),.044,bone,10,true)
			K.rod(n,Z*.269,Vector3(.212,.478,.269),.037,bone,10,true)
			K.ball(n,Z*.293,.164,emit)
			K.cyl(n,Y*.714,.165,.2,gold,.025,14)
			K.ring(n,Z*.164,.656,.033,bone,true,34)
			for s in [-1,1]:
				var winder=K.node(n)
				winder.rotation.z=s*.74
				K.cyl(winder,Y*.721,.071,.104,dark,.027,14)
				K.cyl(winder,Y*.816,.093,.092,gold,.023,12)
		"micro":
			K.barrel(n,V,.685,.25,gold,.072,32)
			K.ball(n,V,1.31,K.mat("302357",.13,.732))
			for j in 3:
				var p=K.node(n)
				p.rotation.z=j*TAU/3+.21
				shape(p,[[-.44,.24],[-.57,.82],[-.15,.642],[.358,.614],[.55,.29],[.111,.46]],emit,.183)
			K.ring(n,Z*.472,.431,.057,emit,true)
			K.ball(n,Z*.487,.773,enamel("0a0626",.53))
			K.ring(n,V,.95,.055,c,false).rotation=Vector3(.338,.12,-.33)
		"vial":
			for s in [-1,1]:
				var tube=K.node(n,Vector3(s*.296,-.032,0))
				tube.rotation.z=s*.163
				K.cyl(tube,V,.23,1.14,c if s==1 else K.mat("54cfff",.116,.41),.091,18)
				K.cyl(tube,Y*.566,.262,.245,gold,.039,18)
				K.ring(tube,-Y*.405,.238,.042,bone,false,18)
				K.ring(tube,Y*.407,.231,.031,dark,false,18)
				for k in 3:K.box(tube,Z*.231+Y*(.08-k*.153),Vector3(.158,.04,.034),bone,.012,2)
				K.ball(tube,Z*.194+Y*.23,.132,emit if s==1 else K.light("99feff",1.3))
				K.rod(tube,Y*.56,Vector3(-s*.27,.755,0),.052,gold)
			K.ring(n,V,.726,.052,gold).rotation.z=.294
		"moth":
			for s in [-1,1]:
				var wing=K.node(n)
				if s<0:wing.rotation.y=PI
				var pts=[[0,.21],[.414,.676],[1.04,.714],[.838,.126],[.555,-.011],[.76,-.295],[.368,-.796],[.086,-.381]]
				shape(wing,pts,gold,.213)
				for k in [-1,1]:
					var spot=K.node(wing,Z*k*.117)
					spot.scale=Vector3(.84,.84,.59)
					shape(spot,pts,K.mat("36e7ee",.117,.23),.131)
					K.ball(spot,Vector3(.641,.365,k*.11),.269,dark,14)
					K.ball(spot,Vector3(.641,.365,k*.186),.19,emit,14)
					K.rod(spot,Vector3(.126,.04,.16*k),Vector3(.43,-.586,k*.16),.042,bone)
				K.rod(wing,Y*.348,Vector3(.26,.677,0),.036,gold,8,true)
			K.ball(n,V,Vector3(.329,1.25,.428),emit)
			K.ball(n,Y*.486,.344,gold)
			K.ball(n,Y*.491+Z*.127,.199,dark,16)
			K.ball(n,Y*.49+Z*.191,.118,c,16)
		"jar":
			K.cyl(n,V,.539,1.177,K.mat("1a365b",.103,.4),.117,26)
			for j in [-1,1]:
				K.cyl(n,Y*j*.552,.57,.181,gold,.052,24)
				K.ring(n,Y*j*.381,.536,.028,c)
				var p=K.node(n,Z*j*.546)
				if j<0:p.rotation.y=PI
				shape(p,[[-.27,-.436],[-.024,-.062],[-.35,-.061],[.022,.412],[.342,.414],[.122,.095],[.36,.083]],emit,.121)
			K.cyl(n,Y*.646,.321,.216,steel(),.035,18)
			for j in 2:
				K.box(n,X*(j-.5)*.98,Vector3(.089,.96,.355),bone,.026)
				for k in 4:K.box(n,Vector3(.396*(1-j*2),.277-k*.187,.397),Vector3(.123,.045,.086),c,.017)
		"fork":
			for s in [-1,1]:
				K.rod(n,X*s*.344+Y*.74,X*s*.344-Y*.137,.116,gold,16,true)
				K.rod(n,X*s*.344-Y*.122,-Y*.41,.115,gold,16,true)
				K.cyl(n,X*s*.344+Y*.549,.134,.217,c,.04,18)
				K.rod(n,X*s*.344+Y*.74,Y*.797,.035,gold)
			K.rod(n,-Y*.36,-Y*.862,.139,gold,16,true)
			K.ball(n,Y*.124,.411,emit)
			K.ring(n,Y*.124,.211,.021,dark,true,20)
			K.cyl(n,Y*-.68,.157,.22,c,.03,18)
			K.ring(n,Y*.146,.733,.033,c,false,24).rotation.z=.118
		"comet":
			var root2=K.node(n,Vector3(-.034,.083,0))
			root2.rotation.z=-.42
			for i in 3:
				var v=Vector3((i-1)*.321,-.26,0)
				K.rod(root2,v,v+Y*(1.09-.32*abs(i-1)),.113,c if i!=1 else gold,12,true)
			K.ball(root2,-Y*.339,1.116,gold)
			K.ring(root2,-Y*.34,.634,.093,c,true)
			K.star(root2,Vector3(0,-.339,.511),.502,.127,emit)
			K.ring(root2,Vector3(0,-.339,.374),.514,.039,dark,true,26)
			K.rod(n,Y*.448,Vector3(.235,.584,0),.052,gold)
		"horizon":
			var pts=[[0,.855],[.187,.244],[.759,.036],[.772,-.059],[.206,-.233],[0,-.917],[-.206,-.233],[-.772,-.059],[-.759,.036],[-.187,.244]]
			shape(n,pts,gold,.274)
			K.ring(n,V,.695,.051,c,true)
			K.ring(n,Z*.188,.453,.127,emit,true)
			K.ball(n,Z*.172,.697,K.mat("180c25",.13,.59))
			K.ring(n,Z*.222,.71,.041,gold).rotation.z=-.401
			K.ring(n,Z*.391,.389,.022,bone,true,26)
		"cat":
			var pts=[[-.703,.732],[-.275,.455],[.246,.455],[.703,.732],[.727,-.16],[.456,-.54],[0,-.706],[-.456,-.54],[-.727,-.16]]
			shape(n,pts,gold,.42)
			var p=K.node(n,Z*.225)
			p.scale=Vector3(.892,.892,.7)
			shape(p,pts,dark,.179)
			for s in [-1,1]:
				K.ball(p,Vector3(s*.347,-.068,.147),Vector3(.28,.432,.199),emit)
				K.ball(p,Vector3(s*.347,-.068,.23),Vector3(.096,.287,.08),dark,12)
				for j in 2:
					K.rod(p,Vector3(.28*s,-.282-j*.086,.161),Vector3(s*.972,-.207-j*.243,.149),.027,gold)
			K.ball(p,Vector3(0,-.299,.187),.172,c)
			K.star(p,Vector3(0,.222,.121),.131,.054,gold,4)
			K.barrel(n,Y*.466,.117,.088,gold,.023,17)
		"lens","mass":
			K.ring(n,V,.734,.119,gold,true,32)
			K.ball(n,V,Vector3(1.38,1.38,.54),c,24)
			for i in 3:
				K.ring(n,Z*.278,.128+i*.165,.03,emit,true,28)
			if id=="mass":
				for i in 4:
					var v=K.node(n)
					v.rotation.z=i*PI/2
					shape(K.node(v,Z*.34),[[-.15,.73],[.15,.73],[0,.354]],bone,.088)
			else:
				K.rod(n,Vector3(.5,-.51,0),Vector3(.84,-.914,0),.115,dark,12,true)
		"cavity":
			for i in [-1,1]:
				var v=K.node(n)
				v.rotation.z=.47
				K.barrel(v,X*i*.576,.325,.28,gold,.055,16)
				K.box(v,X*i*.537,Vector3(.174,1.27,.392),c,.071)
				K.rod(v,Y*.381,X*i*.53+Y*.551,.031,gold)
				K.rod(v,-Y*.33,X*i*.53-Y*.55,.039,gold)
				for j in 3:K.rod(v,Y*(j-1)*.166,X*i*.49+Y*(j-1)*.166,.053,emit)
		"coil":
			for s in [-1,1]:
				K.box(n,Y*s*.645,Vector3(1.14,.161,.69),gold,.047)
			K.cyl(n,V,.235,1.36,dark,.037,16)
			for i in 6:
				K.ring(n,Y*(i-2.5)*.171,.442,.078,c if i%2 else gold,false,24).rotation.z=.18
		"link":
			for i in [-1,1]:
				var chain=K.node(n,Vector3(i*.306,i*.297,0))
				chain.rotation=Vector3(i*.434,.135,-.79)
				var part=K.ring(chain,V,.37,.11,gold if i<0 else c,true,28)
				part.scale.y=1.556
				K.ball(chain,Y*i*.476,.263,emit)
		"coolant":
			K.box(n,V,Vector3(1.173,1.345,.582),steel(),.118)
			for i in range(-2,3):
				K.box(n,Vector3(0,i*.219,.28),Vector3(1.044,.152,.181),dark,.022)
				K.box(n,Vector3(0,i*.219,.373),Vector3(.83,.066,.059),emit,.018)
			K.cyl(n,Y*.703,.274,.197,gold,.061,12)
		"plasma":
			shape(n,[[-.021,.858],[.391,.414],[.563,.046],[.725,.21],[.681,-.471],[.241,-.823],[-.225,-.838],[-.652,-.483],[-.686,.323],[-.372,.095]],gold,.33)
			var p=K.node(n,Z*.196)
			shape(p,[[-.06,.464],[.396,.042],[.45,-.391],[.074,-.715],[-.347,-.487],[-.435,-.07],[-.23,-.183]],emit,.174)
			K.ball(p,Vector3(0,-.441,.127),.314,bone)
		"anchor":
			K.rod(n,Y*.79,-Y*.641,.111,gold,12,true)
			K.rod(n,Y*.396+X*.482,Y*.396-X*.482,.093,c,12,true)
			for s in [-1,1]:
				K.rod(n,-Y*.646,Vector3(.619*s,-.297,0),.132,gold,14,true)
				K.star(n,Vector3(.636*s,-.22,.025),.283,.166,c,4)
			K.ball(n,Z*.147,.42,emit)
		"pulse","resonator":
			var count=5 if id=="pulse" else 7
			for i in count:
				var p=Vector3((i-(count-1)*.5)*1.58/count,0,0)
				var h=1.469 if i==count/2 else (.63+.414*abs(sin(i*2.35)))
				K.rod(n,p-Y*h*.46,p+Y*h*.46,.092,c if i%2 else gold,12,true)
			if id=="resonator":K.ring(n,V,.752,.061,emit,true)
			else:K.rod(n,X*.821,-X*.821,.053,bone)
		"leak":
			for i in range(-1,2):
				K.ball(n,Vector3(i*.54,i*.346,0),.748-i*.217,c if i!=0 else gold,16)
			for j in 3:
				K.ball(n,Vector3(-.25+j*.411,.354+j*.176,0),.165,emit)
				K.ball(n,Vector3(.19+j*.292,-.659+j*.139,0),.166,gold)
		"echoes":
			for i in range(-1,2):
				var root3=K.node(n,Vector3(i*.374,i*.144,-abs(i)*.263))
				root3.rotation.z=i*-.17
				K.barrel(root3,V,.525,.219,dark,.082,6)
				K.ring(root3,Z*.066,.484,.063,c if i!=0 else gold,true,6)
				K.star(root3,Z*.157,.359,.127,emit,4)
		"mint":
			K.ring(n,V,0.727,0.092,gold,true,32)
			K.ring(n,V,0.597,0.042,dark,true,26)
			K.barrel(n,V,0.194,0.34,gold,0.035,20)
			K.ball(n,Z*0.146,0.24,emit)
			for i in 6:
				var p=K.node(n)
				p.rotation.z=i*PI/3.0
				shape(p,[[-0.09,0.12],[0.06,0.16],[0.36,0.52],[0.06,0.652],[-0.161,0.33]],c,0.151)
		"can":
			K.cyl(n,V,0.486,1.21,dark,0.071,22)
			for s in [-1,1]:
				K.cyl(n,Y*0.608*s,0.536,0.197,gold,0.045,24)
				K.cyl(n,Y*0.732*s,0.316,0.171,steel(),0.022,20)
			for i in range(-2,3):K.ring(n,Y*i*0.196,0.453,0.076,emit,false,24)
			K.box(n,Z*0.502,Vector3(0.137,1.17,0.115),bone,0.028)
		"star","tag":
			K.ball(n,V,0.79,K.mat("181631",0.125,0.77),22)
			K.ring(n,V,0.723,0.055,gold,true,38)
			K.ring(n,V,0.96,0.081,c,false,34).rotation.z=0.36
			K.ring(n,Z*0.09,0.444,0.044,emit,true,30)
			K.ball(n,Vector3(0.647,0.35,0.22),0.274,emit)
			K.ball(n,Vector3(-0.49,-0.23,0.66),0.15,gold)
		"ice":
			for i in 6:
				var arm=K.node(n)
				arm.rotation.z=TAU*i/6.0
				K.rod(arm,Y*0.05,Y*0.837,0.076,c,8,true)
				for s in [-1,1]:K.rod(arm,Y*0.392,Vector3(s*0.221,0.585,0),0.057,emit,8,true)
			K.barrel(n,V,0.313,0.23,gold,0.046,6)
			K.ball(n,Z*0.113,0.352,emit)
		"fuse","clover":
			var count=3 if id=="fuse" else 4
			for i in count:
				var p=K.node(n)
				p.rotation.z=TAU*i/count
				K.ring(p,Y*0.394,0.412,0.055,gold,true,20).rotation.y=0.55
				K.ball(p,Y*0.562,0.437,c,16)
			K.ball(n,Z*0.17,0.522,dark)
			K.ball(n,Z*0.335,0.303,emit,16)
		"bolt":
			var pts=[[-0.47,-0.98],[-0.12,-0.131],[-0.65,-0.061],[0.076,0.789],[0.592,0.821],[0.212,0.21],[0.681,0.197]]
			shape(n,pts,gold,0.41)
			var p=K.node(n,Z*0.209)
			p.scale=Vector3(0.81,0.81,0.5)
			shape(p,pts,emit,0.122)
		"twin":
			for s in [-1,1]:
				var prism=K.node(n,Vector3(s*0.305,-0.022,0))
				prism.rotation.z=0.38*s
				E.gem(prism,V,0.328,1.68,c,gold,4)
				K.ring(prism,V,0.36,0.034,gold)
			K.ring(n,-Y*0.047,0.94,0.031,emit).rotation.z=0.23
		"pepper":
			K.ball(n,V,1.06,emit)
			K.ring(n,V,0.621,0.076,gold,true,26)
			for i in 10:
				var p=K.node(n)
				p.rotation.z=TAU*i/10
				shape(p,[[-0.13,0.565],[0.185,0.57],[0.17,0.93]],c,0.171)
			K.ball(n,Z*0.493,0.18,bone)
		"crown":
			for i in 3:
				var shape_root=K.node(n,Y*(0.39-0.42*i))
				var pts=[[-0.72,-0.13],[0,0.26],[0.72,-0.13],[0.72,-0.4],[0,-0.03],[-0.72,-0.4]]
				shape(shape_root,pts,gold if i==0 else c,0.29)
				K.ball(shape_root,Z*0.167+Y*0.107,0.142,emit,12)
		"glove":
			for i in 3:
				var r=0.248+i*0.231
				K.ring(n,Y*(0.49-i*0.427),r,0.092,c if i==1 else gold,false,26)
			K.cyl(n,V,0.512,1.24,dark,0.064,16,0.13)
			K.cyl(n,Y*0.662,0.212,0.242,emit,0.03,16,0.112)
			K.ball(n,-Y*0.596,Vector3(0.83,0.38,0.83),emit)
			n.rotation.x=0.31
		"magnet":
			var pts=[]
			for i in 17:pts.append(Vector3(cos(PI*i/16.0)*0.55,sin(PI*i/16.0)*0.55+0.14,0))
			K.curve(n,pts,0.195,c,16)
			for side in [-1,1]:
				K.cyl(n,Vector3(side*0.55,-0.169,0),0.195,0.662,c,0,16)
				K.cyl(n,Vector3(side*0.55,-0.474,0),0.218,0.084,gold,0.02,16)
				K.cyl(n,Vector3(side*0.55,-0.643,0),0.19,0.28,bone,0.037,16)
		"shoe":
			shape(n,[[0,0.85],[-0.729,-0.72],[0,-0.32],[0.729,-0.72]],gold,0.298)
			var center=K.node(n,Z*0.16)
			shape(center,[[0,0.59],[-0.522,-0.49],[0,-0.196],[0.522,-0.49]],c,0.093)
			K.ball(n,Vector3(0,-0.572,0),0.25,emit)
		"ufo":
			K.cyl(n,V,0.38,0.914,gold,0.077,16)
			K.barrel(n,Z*0.279,0.305,0.254,dark,0.036,18)
			K.ball(n,Z*0.398,0.341,emit)
			K.rod(n,Y*0.23,Y*0.818,0.052,gold)
			for s in [-1,1]:
				K.rod(n,V,X*s*0.81,0.076,steel())
				K.box(n,X*s*0.697,Vector3(0.463,1.15,0.148),gold,0.044)
				for j in 3:
					K.box(n,Vector3(s*0.697,(j-1)*0.352,0.076),Vector3(0.388,0.289,0.051),c,0.024)
		"time":
			for s in [-1,1]:
				K.cyl(n,Y*0.687*s,0.522,0.19,gold,0.033,16)
				var crystal=K.node(n)
				if s<0:crystal.rotation.z=PI
				K.cyl(crystal,Y*0.318,0.055,0.581,c,0.015,16,0.39)
				K.rod(n,Vector3(s*0.458,0.66,0),Vector3(s*0.458,-0.66,0),0.034,steel())
			K.ball(n,V,0.224,emit)
		"donut":
			K.ring(n,V,0.567,0.205,c,true)
			for i in 12:
				var p=K.node(n)
				p.rotation.z=TAU*i/12
				K.ring(p,Y*0.565,0.211,0.047,gold if i%2==0 else bone,false,14).rotation.y=0.16
		"wing":
			shape(n,[[-0.46,-0.833],[-0.59,0.03],[-0.19,0.776],[0.804,0.521],[0.558,-0.061]],gold,0.235)
			for i in 3:
				var p=K.node(n,Vector3(-0.126-0.061*i,0.54-i*0.364,0.158))
				shape(p,[[-0.219,-0.286],[0.044,0.131],[0.848-i*0.142,-0.02],[0.468-i*0.109,-0.241]],c if i<2 else emit,0.158)
		"missile":
			K.cyl(n,V,0.356,1.02,bone,0.084,24)
			K.cyl(n,Y*0.617,0.366,0.471,c,0.051,24,0.047)
			K.cyl(n,-Y*0.473,0.397,0.166,gold,0.026,18)
			K.barrel(n,Z*0.324,0.221,0.126,gold,0.037,20)
			K.ball(n,Z*0.391,0.273,emit)
			K.ball(n,-Y*0.688,Vector3(0.42,0.55,0.42),emit)
			for s in [-1,1]:
				var arm=K.node(n)
				arm.rotation.y=PI if s==-1 else 0
				shape(arm,[[0.21,0.054],[0.58,-0.23],[0.67,-0.736],[0.21,-0.378]],c,0.173)
		"tooth":
			for i in 2:
				K.ring(n,V,0.405+i*0.31,0.074,c if i==0 else gold,true,30)
			K.ball(n,V,0.391,emit)
			for i in 4:
				var arm=K.node(n)
				arm.rotation.z=PI*0.5*i
				K.box(arm,Y*0.583,Vector3(0.11,0.619,0.151),gold,0.036)
		"ghost":
			for i in 3:
				var p=K.node(n,Vector3((i-1)*0.184,0,(1-i)*0.21))
				p.rotation.z=PI/4
				K.box(p,V,Vector3(0.994,0.994,0.179),c if i!=1 else gold,0.085)
			K.ball(n,Vector3(-0.184,0,0.338),0.443,emit)
		"ball":
			K.rod(n,Vector3(-0.73,0.629,0),Vector3(0.73,0.629,0),0.085,gold,12,true)
			K.rod(n,Y*0.629,Y*0.868,0.066,gold)
			for i in 3:
				var arm=K.node(n,Vector3((i-1)*0.494,0.623,0))
				arm.rotation.z=-0.486 if i==0 else 0.0
				K.rod(arm,V,-Y*0.912,0.032,steel())
				K.ball(arm,-Y*1.042,0.511,c if i!=1 else gold)
		"egg":
			K.ball(n,V,Vector3(1.35,1.57,1.27),c)
			K.ring(n,V,0.706,0.067,gold).rotation.z=0.36
			for j in 3:
				var p=K.node(n,Vector3(0,0,0.646))
				p.rotation.z=j*TAU/3
				shape(p,[[-0.092,0.146],[0.116,0.146],[0.204,0.413],[-0.202,0.413]],dark,0.092)
			K.ball(n,Z*0.677,0.208,emit)
		"bell":
			var p=K.node(n)
			p.rotation.z=0.39
			K.box(p,V,Vector3(1.108,1.19,0.436),gold,0.166)
			K.box(p,Z*0.19,Vector3(0.97,1.046,0.16),dark,0.08)
			K.box(p,Z*0.281,Vector3(0.71,0.309,0.155),c,0.07)
			K.ball(p,Z*0.367+X*0.182,0.366,bone)
			for s in [-1,1]:
				for j in 3:
					K.rod(p,X*(j-1)*0.292,X*(j-1)*0.292+Y*s*0.846,0.065,steel(),8)
		"shield":
			var points=[[-0.707,0.519],[0,0.818],[0.707,0.519],[0.618,-0.34],[0,-0.928],[-0.618,-0.34]]
			shape(n,points,gold,0.355)
			var p=K.node(n,Z*0.19)
			p.scale=Vector3(0.824,0.824,0.565)
			shape(p,points,c,0.135)
			var jewel=E.gem(n,Z*0.258,0.241,0.92,emit,null,4)
			jewel.rotation.y=0.43
		"biogel":
			# Biogel changes max health. Its injector and heart are distinct
			# from the round medical cross on a one-off first aid dose.
			var shell=K.mat("e94070",.151,.36)
			var serum=K.light("ff4e83",.64)
			var holder=K.node(n)
			holder.rotation.z=-.29
			K.cyl(holder,Y*.113,.432,1.26,dark,.097,32)
			K.cyl(holder,V,.451,.873,shell,.058,32)
			for s in [-1,1]:
				K.cyl(holder,Y*s*.485,.492,.181,bone,.043,28)
				K.cyl(holder,Y*s*.372,.463,.047,gold,.013,28)
				K.cyl(holder,Y*s*.616,.381,.097,steel(),.021,24)
				K.ring(holder,Y*s*.53,.471,.034,gold,false,32)
			K.cyl(holder,Y*.713,.264,.14,gold,.034,24)
			K.cyl(holder,Y*.796,.327,.15,bone,.052,28)
			K.cyl(holder,Y*.884,.216,.041,serum,.013,20)
			K.cyl(holder,Y*-.701,.362,.122,dark,.024,24)
			K.ring(holder,Y*-.752,.321,.036,serum,false)
			for side in [-1,1]:
				K.rod(holder,Vector3(side*.378,-.338,.263),Vector3(side*.378,.338,.263),.037,gold,12)
			var heart=K.node(holder,Z*.44)
			shape(heart,[[-.298,.062],[-.273,.202],[-.144,.248],[0,.163],[.144,.248],[.273,.202],[.298,.062],[0,-.254]],bone,.084)
			for i in 3:
				K.box(holder,Vector3(-.442,.188-i*.168,.12),Vector3(.048,.038,.115),serum,.012)
		"heart":
			K.barrel(n,V,0.825,0.38,bone,0.048,32)
			K.ring(n,Z*0.18,0.684,0.081,gold,true,30)
			for j in 2:
				K.box(n,Z*0.23,Vector3(0.326,1.064,0.257),c,0.051).rotation.z=j*PI/2
	K.batch(n)
	return n

static func steel():
	return K.chrome("a6c8dd")

static func shape(root:Node3D,points:Array,mat,d:float):
	var poly=PackedVector2Array()
	for p in points:poly.append(Vector2(p[0],p[1]))
	return K.stamp(root,V,K.rounded(poly,0.084),d,mat,0.113)
