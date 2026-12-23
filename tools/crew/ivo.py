"""Ivo Kade — quilted flight jacket, pressure bottles and high-tied locs."""
from math import pi
import numpy as np
import body
import rig
from face import Face, bell, lock
from mesh import X, Y, Z, TAU, rgb, mix, rotation, unit
from rig import smooth, side

SKIN = "613d2d"
HAIR = "28191a"
CREAM = "e5cdb1"
ORANGE = "d3661e"
RUST = "9e4019"
HIDE = "473033"
DARK = "261e28"
BRASS = "fac263"
HEAD = "Head"


class Kade(Face):
    def relief(self, x, y):
        u = abs(x)/self.nose
        # Broader, softer tip with full nostril wings and a shorter profile.
        tip = (20*bell(u/15.5)*bell((y-1575)/14.5) - 2.5*bell(u/4.7)*bell((y-1567)/5)
               - (22+3*self.strong)*bell(u/13.7)*bell((y-1574)/10.3))
        wing = 4*bell((u-14)/6.7)*bell((y-1572)/8.5)
        return (super().relief(x,y) + tip + wing + 4*bell((abs(x)-60)/24)*bell((y-1581)/20)
                - 3*bell((abs(x)-55)/6)*bell((y-1555)/9))

    def mouth(self):
        m = self.m
        def edges(u):
            arc = 1541 + 13*u*u + 1.8*u
            w = np.maximum(0,1-u*u)
            return arc-12*w, arc+8*w, w
        u = np.linspace(-1,1,71)
        x = 56*u
        v = np.linspace(0,1,9)[:,None]
        lo,hi,w = edges(u)
        bottom = lo-9*w**.74
        top = hi+6*w**.72
        for a,b,col,lift in [(lo,hi,"3b141b",0),(bottom,lo,"8c4f41",6),(hi,top,"592e25",4)]:
            y = a+(b-a)*v
            pad = 1.8 + lift*w*np.sin(v*pi)**.75
            m.grid(self.at(x,y,pad),rgb(col)*(.86+.14*np.sin(v*pi))[...,None],HEAD,"mouth")
        # A continuous enamel line, with individually rounded incisal edges.
        for s in (-1,1):
            for i,(a,b) in enumerate(zip([0,11,21,30,38],[11,21,30,38,45])):
                t = np.linspace(0,1,10)
                xx = s*(a+(b-a)*t)
                l,h,_ = edges(xx/56)
                y = h-.12-(h-l)*(.72-.045*i-.072*(2*t-1)**6)*v
                pad = 2.45 + .84*np.sin(t*pi)**.6 + .34*np.sin(v*pi)
                tint = (1-.036*i-.08*(2*t-1)**6-.095*(1-v)**3)
                m.grid(self.at(xx,y,pad),rgb("fff6df")*tint[...,None],HEAD,"eye",flip=s>0)
            for coords,radii in [([(26,1572),(43,1569),(57,1560),(61,1551),(59,1542)],
                                  [.1,1,1.8,1.55,.1]),
                                 ([(49,1550),(55,1554),(58,1554),(59,1551)],[.1,2.1,1.6,.15])]:
                xx,yy = np.array(coords).T
                m.tube(self.at(s*xx,yy,1),radii,"673327",HEAD,"skin",n=7)
            # Moustache follows the lift of the smile.
            xx = np.array([0,9,23,38,51,60,65])
            yy = np.array([1555,1558,1559,1559,1557,1551,1539])+s*xx*.026
            lock(m,self.at(s*xx,yy,2),[3,5,5.8,5.2,4.6,4,1],HAIR,
                 up=Y,flat=.87,shine=.48)
        m.tube(self.at(x[24:43],lo[24:43]-4,7.99),np.sin(np.linspace(0,pi,19))*.65,
               "b46c58",HEAD,"mouth",sub=1,n=6)


def beard(m, f):
    # Wrap below the jaw, then grow up to a tapered cheek line and sideburn.
    a = np.linspace(-2.04,2.04,133)
    t = abs(a)
    high = np.interp(t,[0,.12,.19,.32,.49,.59,.72,.95,1.19,1.34,1.51,1.76,2.04],
                     [1520,1519,1509,1507,1516,1530,1549,1559,1577,1608,1580,1554,1539])
    low = 1490+50*(t/2.04)**2
    v = np.linspace(0,1,21)[:,None]
    y = low+(high-low)*v
    w,d,c = f.dimensions(y)
    x = w*np.sin(a)
    z = np.where(np.cos(a)>0,f.z(x,y),c-d*np.cos(a))
    noise = np.random.default_rng(42).normal(size=y.shape)
    pad = (3+9*(1-v)**.6+.6*noise)*smooth(2.04,1.6,t)
    x += pad*np.sin(a)
    z -= pad*np.cos(a)
    y -= 13*(1-v)**2*smooth(1.95,.43,t)
    p = np.stack((x,y,z),-1)
    shade = rgb(HAIR)*(1+.12*noise+.15*v)[...,None]
    m.grid(p,shade,HEAD,"hair")
    m.grid(np.stack((p[-1],p[-1]+np.stack((-5*np.sin(a),1+0*a,5*np.cos(a)),-1))),
           HAIR,HEAD,"hair")
    # Round off the underside from chin to the rear corners of the jaw.
    rim = p[0]
    inner = rim*[.76,1,.6] + [0,7,10]
    bottom = rim*[.95,1,.93] + [0,-1,0]
    m.grid(np.stack((inner,bottom,rim)),HAIR,HEAD,"hair")
    m.grid(np.stack((p[:,0]+[6,1,-2],p[:,0]),axis=1),HAIR,HEAD,"hair")
    m.grid(np.stack((p[:,-1],p[:,-1]+[-6,1,-2]),axis=1),HAIR,HEAD,"hair")
    for j in range(5,len(a)-4):
        k = 18+j%3
        m.tube([p[k,j],p[k-3,j],p[k-6,j],p[k-9,j]],
               [.2,1.6,1.35,.1],shade[k,j]*1.18,HEAD,"hair",n=5,sub=1)


def hair(m):
    # Tight fade into swept rows converging at the leather tie.
    a = np.linspace(0,TAU,88,endpoint=False)
    start = np.interp(np.cos(a),[-1,-.38,0,.24,.52,.86,1],
                      [1554,1570,1614,1619,1645,1681,1688])
    v = np.linspace(0,1,22)[:,None]
    y = start+(1777-start)*v
    r = np.sqrt(np.maximum(.001,1-((y-1648)/129)**2))
    r *= 1+.025*np.cos(20*a+v*1.6)*smooth(1605,1700,y)
    p = np.stack((r*117*np.sin(a),y,6-r*129*np.cos(a)),-1)
    m.grid(np.stack((p[0]*[.79,1,.79]+Y*3,p[0])),HAIR,HEAD,"hair",wrap=True)
    m.grid(p,mix("50312a",HAIR,smooth(1554,1630,y)),HEAD,"hair",wrap=True)
    for i in range(0,88,4):
        path = list(p[3:20:4,i]) + [[15,1766,85]]
        lock(m,path,[1,7,10,12,14,9],HAIR,up=Y,flat=.75,sub=3,n=10,shine=.46)
    tie = np.array([14,1750,88])
    axis = unit([.19,.76,.62])
    drum(m,tie,axis,54,55,HIDE,HEAD,"leather",bevel=6)
    for j in (-19,14):
        m.ring(tie+j*axis,axis,54,3,BRASS,HEAD)
    rng = np.random.default_rng(70)
    for i in range(23):
        angle = TAU*i/15+.28
        outward = np.cos(angle)*X+np.sin(angle)*unit([0,.63,-.78])
        spread = (.89 if i<15 else .54)*rng.uniform(.83,1.07)
        length = rng.uniform(84,147)
        bend = rng.uniform(60,114)
        def strand(u):
            return (tie+axis*length*u+outward*spread*(25+129*np.sin(u*1.59))
                    -Y*bend*u**2.5+X*(14*u+4*np.sin(10*u+i)))
        path = np.array([strand(u) for u in [0,.16,.32,.48,.64,.8,.93,1,1.054]])
        bone = {"Head":.14,"Hair":.86}
        lock(m,path,[15,20,20,19,19,18,16,12,.2],rgb("2c1e1b")*rng.uniform(.82,1.12),
             bone,flat=.94,sub=3,n=13,twist=4,shine=.55)
        # Fine irregular ridges break up the outer curl.
        for j in range(3):
            off = 16*(np.cos(j*2.1)*outward+np.sin(j*2.1)*np.cross(axis,outward))
            m.tube(path[1:8]+off*np.array([.67,1,1,1,.98,.85,.43])[:,None],
                   [.3,2,2.4,2,2.6,1.8,.1],rgb("422820")*rng.uniform(.78,1.07),
                   bone,"hair",n=5,sub=1)
        if i in (0,5,8,12,17):
            drum(m,path[5],path[6]-path[4],19.5,12,BRASS,bone,n=16)


def goggles(m):
    a = np.linspace(.59,TAU-.59,60)
    p = np.stack((120*np.sin(a),1646+43*np.cos(a),5-134*np.cos(a)),-1)
    m.tube(p,16,HIDE,HEAD,"leather",up=Y,flat=.36,sub=1,n=12)
    for s in (-1,1):
        m.tube(p+Y*11*s+np.stack((4*np.sin(a),0*a,-4*np.cos(a)),-1),1.7,"ba8659",HEAD,"leather",sub=1,n=6)
        c = np.array([s*51,1701,-97])
        rot = rotation(Y,-s*.44)@rotation(X,.51)
        axis = rot@(-Z)
        drum(m,c,axis,48,32,DARK,HEAD,"leather",n=40,bevel=6)
        drum(m,c+axis*14,axis,44,17,"aa6433",HEAD,n=40,bevel=3)
        m.ring(c+axis*22,axis,39,4,BRASS,HEAD,n=44)
        m.ring(c+axis*23,axis,34,2,RUST,HEAD,n=44)
        m.ball(c+axis*20,[35,35,13],lambda p:mix("ffae25","98290e",smooth(1689,1739,p[...,1])),
               HEAD,"glass",rot=rot,n=36)
        arc = np.linspace(.25,1.35,12)
        m.tube(c+np.stack((26*np.cos(arc),26*np.sin(arc),arc*0-29.1),-1)@rot.T,
               np.sin(np.linspace(.1,3,12))*1.6,"ffe2a3",HEAD,"shine",n=6,sub=1)
        m.box([s*106,1667,-63],[16,39,23],BRASS,HEAD,rot=rotation(Y,-s*1.03),bevel=4)
        drum(m,[s*114,1667,-68],[s,0,-.55],6,5,DARK,HEAD)
    m.tube([[-20,1691,-121],[0,1696,-128],[20,1691,-121]],7,HIDE,HEAD,"leather")
    m.tube([[-19,1696,-127],[0,1701,-134],[19,1696,-127]],3,BRASS,HEAD)


def build(m):
    f = Kade(m,skin=SKIN,iris="8e481b",brow=HAIR,strong=1.35,width=1.06,jaw=1.08,
             nose=1.4,eyes=.97,tilt=.42,arch=.77,grin=1,lashes=.58,age=.73)
    beard(m,f)
    hair(m)
    goggles(m)


    jacket(m)
    for s in (-1,1):
        arms(m,s)
        legs(m,s)
    body.hands(m,HIDE,SKIN,plate=DARK,trim=BRASS)


def drum(m,center,normal,radius,length,color,bone,mat="metal",*,n=24,bevel=1):
    # Avoid coincident tangent samples at the capped ends.
    h = length*.5
    b = min(bevel,h*.8)
    path = np.array(center)+np.array([-h,-h+.01,-h+b,h-b,h-.01,h])[:,None]*unit(normal)
    m.tube(path,[.02,radius-b,radius,radius,radius-b,.02],color,bone,mat,n=n,sub=1,caps=False)


def collar(m):
    # Flared standing collar with a rolled welt on both faces.
    angle = np.linspace(.48,TAU-.48,113)
    v = np.linspace(0,1,13)[:,None]
    front = smooth(.04,1,np.cos(angle))
    y = 1391-51*front+v*(112-29*front-22*np.cos(angle))
    t = angle + (1-v)*.14*np.sin(angle)
    cell = np.sin(np.linspace(0,14*pi,len(angle)))**2
    puff = np.sin(pi*v)**.7*(2+5*cell)
    puff *= 1-.64*bell((v-.52)/.09)
    for sign,col in [(1,ORANGE),(-1,"c55819")]:
        d = sign*(9+puff)
        p = np.stack(((111+61*v+d)*np.sin(t),y,6-(100+53*v+d)*np.cos(t)),-1)
        m.grid(p,rgb(col)*(.76+.15*v+.026*puff)[...,None],"Chest","cloth",flip=sign<0)
        for j in range(8,len(angle)-1,8):
            m.tube(p[1:-1,j],1.05,RUST,"Chest","cloth",n=5,sub=1)
        m.tube(p[len(v)//2],1.2,RUST,"Chest","cloth",n=5,sub=1)
        if sign>0:
            lip = p[-1] - np.stack((9*np.sin(angle),0*angle,-9*np.cos(angle)),-1)
            m.tube(lip,10,"ed8925","Chest","leather",n=9,sub=1)
            m.tube(p[-2],1.85,"ffbf61","Chest","cloth",n=6,sub=1)
            for i in [0,-1]:
                m.tube(p[:,i],10,ORANGE,"Chest","leather",n=10,sub=1)
    m.lathe([(1361,127,116),(1412,117,107),(1440,101,94),(1451,94,88),(1452,76,72)],DARK,"Chest","cloth",n=32)
    m.ring([0,1449,0],Y,89,6,"544044","Chest","leather",n=36)
    m.lathe([(1389,99,94,9),(1434,84,82,5),(1490,75,74,7),(1534,71,68,4),(1559,63,60,2)],
            lambda p:rgb(SKIN)*(.93-.32*smooth(1465,1527,p[...,1:2])),rig.neck,"skin",n=36)


def jacket(m):
    coat = body.jacket(m,ORANGE,broad=1.09,chest=19,skin=None)
    # Match the trouser saddle to the legs using the same tailoring rows.
    lower = np.r_[coat.rows[coat.rows[:,0] < 980,0],981.]
    m.grid(coat.at(lower[:,None],np.linspace(0,TAU,48,endpoint=False),1.5),
           DARK,rig.trunk,"cloth",wrap=True)
    collar(m)
    for s in (-1,1):
        def panel(rows,color,d,mat="cloth"):
            return coat.panel([(y,s*a,s*b) for y,a,b in rows],color,mat,outset=d)
        front = [(954,0,.53),(1080,0,.59),(1240,0,.61),(1320,.14,.67),
                 (1372,.32,.78),(1406,.51,.89)]
        p = panel(front,CREAM,4)
        m.tube(p[:,-1],3,"c48952",rig.trunk,"leather",sub=1,n=7)
        m.tube(p[:,0],3.5,"be8052",rig.trunk,"leather",sub=1,n=7)
        panel([(1233,0,.02),(1315,0,.16),(1370,0,.36),(1422,0,.6)],DARK,5)
        coat.trim([(1236,0),(1315,s*.16),(1370,s*.36),(1406,s*.51)],ORANGE,9,9,"leather")
        coat.trim([(1030,s*.045),(1170,s*.04),(1240,s*.04)],"c99d78",1.3,5,"cloth")
        panel([(970,1.08,2.1),(1090,1.19,2.17),(1204,1.26,2.23),(1343,1.11,2.1)],HIDE,4)
        panel([(1032,2.44,pi),(1220,2.21,pi),(1355,2.12,pi),(1417,2.32,pi)],CREAM,4)
        # Webbing contours the ribcage on both sides, joined over the shoulder.
        for back in (False,True):
            rows = [(1006,.78,1.07),(1110,.71,1.0),(1264,.63,.89),
                    (1336,.63,.93),(1385,.71,1.09),(1405,.86,1.31)]
            if back:
                rows = [(y,pi-b,pi-a) for y,a,b in rows]
            for d,c in [(8,DARK),(14,HIDE)]:
                p = panel(rows,c,d,"leather")
            for j in [1,-2]:
                m.tube(p[:,j],1.25,"a57356",rig.trunk,"cloth",sub=1,n=6)
            for j in [0,-1]:
                m.tube(p[:,j],3,DARK,rig.trunk,"leather",sub=1,n=6)
        top = [[s*159,1379,-93],[s*156,1410,-74],[s*171,1423,0],
               [s*166,1412,71],[s*159,1379,96]]
        for k,r,col in [(0,32,DARK),(6,29,HIDE)]:
            m.tube(np.array(top)+Y*k,r,col,"Chest","leather",up=X,flat=.37,n=14)
        rot = rotation(Y,-s*.59)@rotation(X,.37)
        center = coat.at(1330,.775*s,23)
        m.box(center,[66,47,15],BRASS,"Chest",rot=rot,bevel=5)
        m.box(center-rot@Z*7,[50,28,5],DARK,"Chest","leather",rot=rot)
        m.box(center-rot@Z*10,[54,6,6],BRASS,"Chest",rot=rot)
        pivot = np.array([s*149,1400,-101])
        m.box(pivot,[66,63,19],"52454a","Chest","ceramic",rot=rotation(X,.76),bevel=7)
        m.box(pivot+[0,9,-9],[40,9,4],"72f9ff","Chest","light",rot=rotation(X,.76))
        for t in [.915,pi-.915]:
            m.box(coat.at(1019,s*t,21),[61,26,13],HIDE,rig.trunk,"leather",
                  rot=rotation(Y,-s*t),bevel=4)
    coat.badge(height=1306,angle=.405,size=.91,outset=14)
    coat.belt(y=1003,width=61,color=HIDE,buckle=BRASS)
    for y in (1279,1301,1323):
        drum(m,coat.at(y,0,9),-Z,3.8,4,BRASS,"Chest",n=10)
    # Back harness bridge and padded lumbar pack.
    coat.panel([(1251,2.25,TAU-2.25),(1278,2.25,TAU-2.25),
                (1304,2.25,TAU-2.25)],HIDE,"leather",outset=13,n=24)
    for y in [1255,1300]:
        coat.trim([(y,t) for t in np.linspace(2.26,TAU-2.26,10)],"ac795e",1.3,14,"cloth")
    m.box([0,1278,173],[89,67,20],DARK,"Chest","ceramic",bevel=8)
    for y in (1267,1284):
        m.box([0,y,185],[54,6,4],BRASS,"Chest")
    m.box([0,1064,139],[177,132,52],HIDE,rig.trunk,"leather",bevel=19)
    m.box([0,1097,165],[164,52,20],"714534",rig.trunk,"leather",bevel=9)
    for s in [-1,1]:
        m.box([s*54,1062,174],[23,42,10],BRASS,rig.trunk,bevel=4)
        x = s*194
        m.box([x,961,0],[64,137,123],HIDE,"Pelvis","leather",bevel=16)
        m.box([x+s*29,989,0],[22,76,116],"664234","Pelvis","leather",bevel=9)
        m.box([x+s*42,962,0],[9,14,80],BRASS,"Pelvis",bevel=4)
    m.ring([125,1007,-134],Z,25,5,"ebc495","Pelvis",n=22)
    for k in (-1,1):
        m.tube([[125+k*18,993,-159],[125+k*18,1001,-153],
                [125+k*18,1002,-134]],6,BRASS,"Pelvis","metal",n=8)
        c = np.array([125+k*18,941,-159])
        drum(m,c,Y,16,92,"4d4150","Pelvis","ceramic",bevel=6,n=16)
        for y,r,h in [(52,9,34),(33,18,16),(-34,18,12)]:
            drum(m,c+Y*y,Y,r,h,BRASS,"Pelvis",n=16)


def arms(m,s):
    joint = "UpperArm"+side(s)
    def sleeve(rows,color,mat="cloth",**kw):
        return body.sleeve(m,s,rows,color,mat,sub=2,**kw)
    def muscle(p,t):
        y = p[...,1]
        swell = 8*bell((y-986)/67)*(np.cos(t*3+s*y*.013)+.4)
        return p+np.stack((np.sin(t)*swell,0*y,-np.cos(t)*swell),-1)
    def complexion(p):
        x,y,z = p.transpose(2,0,1)
        across = x*s-289+(y-1085)*.319
        lift = (1-.24*bell((y-1060)/35)-.18*bell((y-893)/24)
                +.09*bell((across-23)/24)*bell((y-997)/68))
        return rgb(SKIN)*lift[...,None]
    sleeve([(815,34,41),(846,38,41),(907,44,48),(982,64,69),(1030,67,67),
            (1073,59,61),(1111,62,64),(1166,71,77)],complexion,"skin",deform=muscle)
    # Keep bands on the same sampling grid through the bending wrist.
    sleeve([(815,35),(818,52),(831,53),(851,53),(877,53),(895,52),(899,41)],
           DARK,"leather")
    sleeve([(850,53),(852,56),(875,56),(878,53)],HIDE,"leather")
    sleeve([(879,52),(881,57),(893,57),(896,51)],BRASS,"metal")
    sleeve([(833,52),(834,56),(839,56),(840,52)],"966247","leather")
    def fold(p,t):
        y = p[...,1]
        amp = smooth(1340,1170,y)
        d = amp*(4*np.sin(y*.092+2*np.sin(t*2))+3*np.cos(5*t))
        return p+np.stack((d*np.sin(t),amp*7*np.sin(t*2+y*.025),-d*np.cos(t)),-1)
    def fabric(col):
        def dye(p):
            x,y,z = p.transpose(2,0,1)
            variation = .96+.04*np.sin(.081*y+.013*x)+.024*np.cos(.117*z+.071*x)
            return rgb(col)*variation[...,None]
        return dye
    upper = sleeve([(1089,63),(1103,81),(1151,86),(1182,95),(1200,89),(1222,94),
                    (1242,90),(1276,91),(1342,97),(1397,82),(1424,57),(1430,1)],
                   fabric(CREAM if s>0 else ORANGE),deform=fold,n=32)
    for j in (3,13,19,29):
        m.tube(upper[5:18,j],1.95,"c59469" if s>0 else RUST,rig.arm(s),"cloth",n=6,sub=1)
    # Thick, closed rolls with an inner lining. Stitch the piping directly
    # onto each deformed row so it follows the cloth through elbow flexion.
    for y,r,col,edge in [(1148,101,ORANGE,RUST),(1091,94,CREAM,"c99268")]:
        def quilt(p,t):
            d = np.sin(6*t)**2 * bell((p[...,1]-y)/26)*4
            return fold(p+np.stack((d*np.sin(t),0*d,-d*np.cos(t)),-1),t)
        roll = sleeve([(y-22,46),(y-34,r-24),(y-32,r-10),(y-21,r),
                       (y+11,r+1),(y+30,r-7),(y+34,r-23),(y+20,46),(y-22,46)],
                      fabric(col),deform=quilt,n=48)
        for k in (5,10):
            m.tube(roll[k],2,edge,rig.arm(s),"cloth",closed=True,n=6,sub=1)
        for j in range(0,48,4):
            m.tube(roll[5:11,j],1.25,edge,rig.arm(s),"cloth",n=5,sub=1)
    # Close the bottom of the shell with a turned-in rim.
    a = np.linspace(0,TAU,40,endpoint=False)[None,:]
    b = -.14-.61*s*np.sin(a)+.10*np.cos(2*a)
    u = b+(pi*.5-.001-b)*np.linspace(0,1,13)[:,None]
    center = np.array([s*201,1347,0])
    p = center + np.stack((123*np.cos(u)*np.sin(a),93*np.sin(u),
                           -127*np.cos(u)*np.cos(a)),-1)
    bevel = center+(p[0]-center)*[.965,1,.965]-5*Y
    inside = center+(p[0]-center)*[.53,1,.53]+3*Y
    m.grid(np.concatenate(([inside,bevel],p)),CREAM,joint,"ceramic",wrap=True)
    m.tube(bevel,3.8,"ce9053",joint,"leather",closed=True,sub=1,n=7)
    q = p[3:]+(p[3:]-center)*.045
    m.grid(np.concatenate(([p[3]],q)),ORANGE,joint,"leather",wrap=True)
    m.tube(q[0],3.2,RUST,joint,"leather",closed=True,sub=1,n=7)
    # Domed underlay extends well inside the cuff at all elbow angles.
    center = np.array([s*364,1129,1])
    m.ball(center-s*X*19,[43,64,67],HIDE,joint,"leather",rot=rotation(Z,s*.31),n=18)
    rot = rotation(Z,s*.31)
    for d,w,col in [(0,41,HIDE),(19,15,"544146")]:
        m.box(center+rot@X*s*d,[w,94-d,104-d],col,joint,"leather",rot=rot,bevel=8)
    for z in (-29,29):
        drum(m,center+rot@[s*27,26,z],rot@X*s,5,4,BRASS,joint,n=10)


def legs(m,s):
    skin = rig.leg(s)
    end = side(s)
    shin,thigh,foot = "Shin"+end,"Thigh"+end,"Foot"+end
    def section(rows,col,mat="cloth",**kw):
        return m.lathe([[y,w,d,z,s*(118-(y-99)*.029)] for y,w,d,z in rows],
                       col,skin,mat,n=24,sub=2,**kw)
    m.ball([s*46,883,0],[106,82,106],DARK,"Pelvis",n=18)
    section([(330,71,81,4),(409,73,82,-5),(434,83,91,-12),(455,76,83,-17),
             (507,74,87,-21),(561,79,91,-22),(584,86,99,-21),(605,83,94,-20),
             (692,95,111,-13),(796,102,120,-4),(881,100,122,1),(952,84,108,3)],DARK)
    p = section([(561,81,93,-22),(584,88,101,-21),(605,85,96,-20),
                 (692,97,113,-13),(796,104,122,-4),(881,102,124,1),(952,86,110,3)],
                ORANGE,start=s*pi/2-.54,span=1.08)
    for j in [0,-1]:
        m.tube(p[:,j],2,BRASS,skin,"leather",n=6,sub=1)
    for y,r,d in [(644,98,118),(787,108,130)]:
        section([(y-14,r,d,-10),(y+14,r,d,-10)],HIDE,"leather")
    m.box([s*198,731,-11],[51,144,131],HIDE,thigh,"leather",bevel=17)
    m.box([s*223,775,-11],[21,61,126],"67433a",thigh,"leather",bevel=9)
    m.box([s*234,749,-11],[10,23,56],BRASS,thigh,bevel=4)
    for z,w,h,col in [(-94,146,153,HIDE),(-115,125,133,CREAM),(-130,94,94,ORANGE)]:
        m.box([s*106,505,z],[w,h,40],col,shin,"ceramic",bevel=19)
    for y in (490,508):
        m.box([s*106,y,-151],[54,6,6],RUST,shin)
    section([(64,63,79,0),(110,70,83,0),(166,63,78,1),(224,69,83,0),
             (326,84,98,1),(377,85,99,1),(402,76,89,0)],HIDE,"leather")
    for y,w,d,col in [(387,86,101,ORANGE),(366,89,103,BRASS),(171,71,86,DARK),(146,74,89,BRASS)]:
        section([(y-9,w-4,d-4,0),(y-6,w,d,0),(y+6,w,d,0),(y+9,w-4,d-4,0)],col,"ceramic")
    m.box([s*114,278,-84],[92,168,34],DARK,shin,"leather",rot=rotation(X,-.12),bevel=15)
    for y in (226,260,294,328):
        m.box([s*114,y,-100-(y-278)*.12],[74,17,11],"755044",shin,"leather",bevel=5)
        m.box([s*144,y,-106-(y-278)*.12],[13,19,7],BRASS,shin)
    toe = rig.chain(2,("Toe"+end,-110,35),foot)
    x = s*118
    def boot(rows,col,mat):
        m.lathe([[y,w,d,z,x] for y,w,d,z in rows],col,toe,mat,n=26,sub=2,
                deform=lambda p,t: p+np.stack((12*np.sin(2*t)*np.cos(t)+0*p[...,1],
                                               0*p[...,1],-6*np.sin(2*t)*np.sin(t)+0*p[...,1]),-1))
    boot([(7,61,136,-55),(12,66,142,-55),(36,66,142,-55),(42,61,135,-55)],DARK,"leather")
    boot([(34,65,141,-55),(42,66,141,-55),(47,61,135,-55)],ORANGE,"ceramic")
    boot([(41,62,137,-55),(68,62,135,-55),(91,57,119,-38),
          (124,51,84,-4),(150,48,68,0)],HIDE,"leather")
    m.box([x,63,-141],[120,56,112],"55464a",toe,"ceramic",bevel=24)
    for z in range(-163,74,39):
        m.box([x,9,z],[103,16,24],"191821",toe,"leather",bevel=5)
    drum(m,[s*195,105,0],s*X,29,12,DARK,foot,n=18)
    drum(m,[s*202,105,0],s*X,19,6,BRASS,foot,n=18)


