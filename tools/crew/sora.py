"""Sora Venn • fleet dress armour."""
from math import pi
import numpy as np
import body
import rig
from face import Face, bell
from mesh import X, Y, Z, rgb, mix, rotation, spline, TAU

NAVY, BLUE, INK = "252b49", "344374", "111729"
GOLD, IVORY, LIGHT = "efb85c", "f7e6d4", "78faff"
SKIN = "cc8562"


class Commander(Face):
    def dimensions(self, y):
        w,d,c = super().dimensions(y)
        return w*(1+.052*bell((y-1523)/17)),d,c

    def relief(self, x, y):
        h = super().relief(x,y)
        a = abs(x)
        h -= 3.2*bell((a-68)/20)*bell((y-1556)/17)
        h -= 1.4*bell((a-8)/2.8)*bell((y-1642)/12)
        h -= 1.6*bell((a-23+.62*(y-1565))/4)*bell((y-1555)/14)
        return h

    def eye(self, s):
        # Narrow the opening while preserving the original span and gaze.
        start = {k: len(v) for k,v in self.m.parts.items()}
        super().eye(s)
        for mat, parts in self.m.parts.items():
            if mat == "hair":
                continue
            for part in parts[start.get(mat,0):]:
                p = part[0]
                x,y = p[:,0]*1000,p[:,1]*1000
                axis = 1613+(abs(x)-46.5*self.width)*4.1*self.tilt/(26*self.eyes)
                new_y = axis+.855*(y-axis)
                p[:,1] = new_y*.001
                p[:,2] += .001*(self.z(x,new_y)-self.z(x,y))
        # Face.eye emits its brow last in the hair batch. Positions are
        # already stored in metres by Model.add at this point.
        p = self.m.parts["hair"][-1][0]
        u = np.abs(p[:,0])/.080
        p[:,1] += .002*u-.002+(.002 if s < 0 else 0)
        p[:,2] -= .001
        for line in ([(6,1632),(7,1641),(11,1654)],
                     [(21,1568),(33,1558),(42,1540)],
                     [(70,1610),(76,1609),(82,1606)]):
            x,y = spline(line,5).T
            self.m.tube(self.at(s*x,y,.55),.55*np.sin(np.linspace(.05,3.1,len(x))),
                        self.skin*[.88,.79,.76],"Head","skin",n=5,sub=1)


def coiffure(m):
    # The crop follows the skull below the longer, off-centre wave.
    a = np.linspace(0,TAU,56,endpoint=False)[None,:]
    b = np.interp(np.cos(a),[-1,-.4,0,.4,.7,1],[-1.04,-.64,-.22,.04,.40,.56])
    t = b+(pi/2-b)*np.linspace(0,1,18)[:,None]
    p = np.stack((115*np.cos(t)*np.sin(a),1640+143*np.sin(t),
                  9-132*np.cos(t)*np.cos(a)),-1)
    m.grid(p,lambda q: mix("665b61","bdb2b6",rig.smooth(1540,1760,q[...,1])),"Head","hair",wrap=True)
    def wave(rows, shade="c8bfc2", up=Y, flat=.69, twist=0, bone="Head", n=26):
        line = np.array(rows)
        def carve(q,a):
            c = q.mean(axis=1,keepdims=True)
            return c+(q-c)*(1+.045*np.sin(6*a)+.019*np.sin(10*a))[...,None]
        def tint(q):
            u = np.linspace(0,1,len(q))[:,None]
            v = np.linspace(0,TAU,n,endpoint=False)[None,:]+u*twist
            value = .93+.096*np.sin(6*v-.45)+.054*np.cos(11*v)
            value *= .69+.38*rig.smooth(0,.35,u)-.1*u+.09*bell((u-.71)/.11)
            return rgb(shade)*value[...,None]
        m.tube(line[:,:3],line[:,3],tint,bone,"hair",n=n,sub=4,up=up,
               flat=flat,twist=twist,deform=carve,caps=False)

    for s in (-1,1):
        for j in range(6):
            a = (j+.5)*.274
            x,z = np.sin(a)*s,np.cos(a)
            wave([(-27,1746,-31,5),(x*64,1756,z*76,30),
                  (x*102,1700,10+z*119,32),(x*110,1640,12+z*125,26),
                  (x*97,1589+17*j/5,20+z*110,22),(x*65-12,1524+12*j,16+z*75,1)],
                 ["afa6ad","c4b8b8","b9aeb2"][j%3],(z,0,-x),.61,.45*s,n=18)
    # Tucked temple on her left.
    for j in range(4):
        wave([(-33,1709,-70+18*j,5),(-65,1718+7*j,-82+21*j,24),
              (-101,1690+8*j,-57+23*j,27),(-111,1654+7*j,-22+21*j,22),
              (-105,1624+6*j,7+21*j,16),(-81,1575+5*j,53+14*j,1)],
             ["ded3d0","b3a9ae","cbbfc0","d9cdca"][j],Y,.58,.73)
    wave([(-63,1697,-72,5),(-96,1667,-63,16),(-104,1635,-39,12),
          (-97,1599,-32,.3)],"d5caca",Z)
    # Broad overlapping sweeps from the part across the crown.
    for j in range(5):
        d = j*29
        wave([(-44,1696,-78+d,6),(-39,1746,-89+d,25),(8,1774-j*2,-87+d,39),
              (68,1753-j*3,-74+d,43),(108,1707,-43+d*.8,38),
              (122-4*j,1663-j*7,-13+d*.74,26),(133-10*j,1647-j*12,18+d*.65,14),
              (150-21*j,1659-j*24,42+d*.56,1)],["d2c8c8","b9afb4","ded4d0","beb4b9","d9cecd"][j],
             Z,.72,-.44)
    # Dark roots fold back under the bright leading lock.
    for j in range(4):
        wave([(-46,1684,-86,3),(-29,1704+j*5,-106,14),
              (5,1710+j*8,-114,17),(39,1691+j*9,-111,16),
              (77,1653+j*9,-81,1)],["626071","797585","9c98a7","b9b6c4"][j],Y,.79,n=20)
    for s in (-1,1):
        for j in range(4):
            wave([(s*98,1668+12*j,19+7*j,2),(s*109,1625+15*j,40+11*j,19),
                  (s*86,1596+13*j,79+12*j,22),(s*52,1564+13*j,93+13*j,19),
                  (s*9,1530+13*j,75+17*j,1)],"a19498",Y,.67,.4*s,n=18)
    wave([(-32,1682,-91,1),(-51,1696,-99,11),(-73,1694,-87,14),
          (-91,1679,-71,9),(-103,1651,-54,1)],"9693a2",Y,.73,-.24)
    wave([(-42,1687,-94,1),(-51,1708,-102,8),(-71,1713,-94,10),
          (-96,1695,-77,7),(-114,1663,-52,.2)],"e5d7d1",Y,.55,-.24)
    sway = {"Head":.73,"LockR":.27}
    wave([(36,1729,-79,6),(78,1695,-83,30),(109,1653,-52,33),
          (129,1621,-18,31),(128,1586,13,23),(113,1557,30,12),
          (127,1541,27,.4)],"bdb1b5",Z,.72,-.6,sway)
    wave([(-9,1748,-98,5),(44,1711,-108,29),(73,1665,-96,30),
          (111,1634,-72,28),(133,1603,-56,22),(136,1566,-47,13),
          (122,1539,-42,5),(111,1537,-39,.2)],"dbcfcc",X,.64,.41,sway)
    wave([(0,1748,-107,2),(39,1717,-117,14),(65,1662,-107,15),
          (94,1631,-87,12),(131,1613,-79,.3)],"f4e8df",X,.55,.3,sway)
    wave([(-43,1686,-86,2),(-41,1732,-107,19),(-10,1751,-124,24),
          (28,1730,-131,28),(74,1687,-126,26),(114,1668,-112,21),
          (146,1672,-89,12),(164,1694,-72,.2)],"e5d9d4",X,.64,1.04,sway,n=32)
    wave([(-39,1723,-92,2),(-9,1764,-113,14),(38,1750,-119,19),
          (88,1705,-116,15),(126,1692,-103,10),(151,1703,-81,.4)],
         "cbbec0",X,.58,.97,sway)
    wave([(-25,1738,-127,.2),(9,1734,-145,6),(62,1687,-140,7),
          (104,1662,-125,5),(147,1669,-103,.2)],"fff0e4",Y,.54,.35,sway,n=16)
    wave([(17,1733,-116,1),(57,1692,-124,9),(77,1656,-114,7),
          (107,1627,-94,6),(137,1618,-82,.2)],"e3d6d1",Y,.73,.6,sway,n=18)
    wave([(80,1656,-83,1),(119,1621,-80,9),(140,1588,-63,8),
          (140,1556,-55,4),(130,1540,-52,.1)],"f4e3db",X,.52,.2,sway,n=18)
    wave([(68,1744,-72,1),(102,1722,-83,11),(138,1708,-62,9),
          (156,1712,-48,5),(167,1727,-39,.3)],"e6d9d0",Y,.7,.2,sway,n=16)
    wave([(52,1684,-89,2),(91,1656,-72,11),(133,1641,-62,8),
          (155,1649,-52,5),(170,1668,-46,.3)],"ebdfd9",Y,.66,.2,sway,n=16)


def gorget(m):
    # Split, flared standing collar with a rolled gold edge and inset running lights.
    for s in (-1,1):
        def surface(h,a,pad=0):
            h,a = np.broadcast_arrays(h,a)
            r = 83+14*h+pad
            y = 1375+107*h+11*np.sin(a*.84)-24*np.exp(-((a-.18)/.21)**2)*h
            return np.stack((s*r*np.sin(a),y,6-(r+4)*np.cos(a)),-1)
        def panel(lo,hi,start,end,pad,c,mat):
            h = np.linspace(lo,hi,9)[:,None]
            base = np.linspace(start,end,32)[None,:]
            a = base+.11*h*rig.smooth(2.9,1.8,base)
            p = surface(h,a,pad)
            m.grid(p,c,"Chest",mat,flip=(s<0) != (pad<0))
            return p
        outer = panel(0,1,.09,pi,0,NAVY,"leather")
        inner = panel(0,1,.09,pi,-12,INK,"leather")
        m.grid([outer[-1],inner[-1]],INK,"Chest","leather",flip=s<0)
        m.grid([outer[:,0],inner[:,0]],INK,"Chest","leather",flip=s>0)
        q = panel(.045,.93,.21,3.015,4,BLUE,"ceramic")
        m.tube(np.vstack((q[:-1,0],q[-1])),4.6,GOLD,"Chest","metal",sub=1)
        m.tube(outer[-1],2.3,"83715d","Chest","metal",sub=1)
        for pad,r,c,mat in [(5,8,INK,"leather"),(9,4,LIGHT,"light")]:
            path = surface(.739,np.linspace(.5,1.14,12),pad)
            m.tube(path,r,c,"Chest",mat,sub=1)
            for x in path[[0,-1]]:
                m.ball(x,r,c,"Chest",mat,n=10)


def uniform(m):
    coat = body.jacket(m,NAVY,broad=.08,chest=31,skin=SKIN)
    for s in (-1,1):
        def panel(rows,c=IVORY,pad=4,mat="ceramic"):
            return coat.panel([(y,s*a,s*b) for y,a,b in rows],c,mat,outset=pad,n=18)
        def trim(rows,r=2,c=GOLD,pad=6):
            coat.trim([(y,s*a) for y,a in rows],c,r,pad)
        front = [(967,.7),(1055,.67),(1149,.69),(1215,.88),(1282,1.04),
                 (1320,.99),(1367,.83),(1404,.92),(1426,.78)]
        panel([(y,.047,a) for y,a in front])
        trim(front,3)
        # Recessed lapel facet following the armoured neckline.
        edge = [(1330,.966),(1352,.74),(1373,.51),(1398,.34),(1413,.32)]
        panel([(y,a,b) for (y,a),b in zip(edge,[.98,.89,.82,.86,.81])],
              "d6c3b4",6)
        trim(edge,2.4,"a77a4b",7)
        trim([(1333,.964),(1355,.748),(1376,.519),(1399,.365),(1415,.35)],
             1.65,"ffda91",8)
        trim([(y,.047) for y,a in front],1.6,"cbbba9")
        trim([(1034,.42),(1120,.44),(1202,.55),(1275,.69),(1327,.91)],2)
        panel([(1163,.7,.74),(1195,.84,1.12),(1261,1,1.4),(1333,.97,1.3),
               (1385,.87,1.13)],BLUE,3,"leather")
        rear = [(964,2.45),(1102,2.38),(1182,2.22),(1243,2.13),(1318,2.27),
                (1391,2.13),(1429,1.54)]
        panel([(y,a,3.015) for y,a in rear])
        trim(rear,2.6)
        trim([(y,3.015) for y,a in rear],2)
        panel([(1225,3.01,3.03),(1266,2.65,3.03),(1336,2.26,3.03),
               (1380,2.19,3.03),(1414,2.12,3.03)],BLUE,8)
        trim([(1225,3.01),(1266,2.65),(1336,2.26),(1380,2.19)],3,GOLD,10)
        trim([(1290,2.92),(1320,2.67),(1347,2.48)],3,LIGHT,10)
    coat.panel([(968,-.045,.045),(1140,-.045,.045),(1240,-.045,.045),(1360,-.045,.045),
                (1430,-.045,.045)],"decebc",outset=4,n=4)
    coat.badge(height=1341,angle=.422,size=1.04,outset=12)
    coat.belt(y=991,width=55,color=NAVY,buckle=GOLD)
    for y in (981,1001):
        m.disk(coat.at(y,-.13,26),-Z,3,4,GOLD,rig.trunk,n=10)
    # Neck facing and clasp close the top edge of the cuirass.
    m.lathe([(1393,86,82,3),(1413,81,79,4),(1438,67,65,6),(1446,61,61,7)],
            INK,"Chest","leather",sub=2)
    for s in (-1,1):
        m.tube([coat.at(y,s*a,7) for y,a in ((1397,0),(1407,.21),(1414,.45),
                (1420,.69),(1425,.82))],3,GOLD,"Chest","metal")
    gorget(m)


def cap(m,s):
    joint = "UpperArm"+rig.side(s)
    a = np.linspace(0,TAU,48,endpoint=False)[None,:]
    for i,(cx,cy,w,h,d,c) in enumerate([(244,1258,85,94,89,IVORY),
                                         (225,1312,98,97,104,IVORY),
                                         (202,1366,121,110,124,BLUE)]):
        # Contoured lames kick out over the deltoid.
        lip = -.12-.44*s*np.sin(a)+.045*np.cos(2*a)-.09*np.cos(4*a)
        v = np.linspace(0,1,13)[:,None]
        if i==2:
            u = lip+(pi*.5-lip)*v
            normal = np.stack((np.sin(a)*np.cos(u),np.sin(u),-np.cos(a)*np.cos(u)),-1)
            p = normal*[w,h,d]+[cx*s,cy,0]
        else:
            # Taper underneath the next lame before it turns over the shoulder.
            y = cy+lip*83+v*87
            scale = 1-.15*v-.18*v**4
            normal = np.stack(np.broadcast_arrays(np.sin(a),v*.25,-np.cos(a)),-1)
            p = np.stack((s*(289-(y-1085)*.319)+w*scale*np.sin(a),y,
                          -d*scale*np.cos(a)),-1)
        m.grid(p,c,joint,"ceramic",wrap=True)
        inside = p-10*normal-4*Y
        m.grid(inside,INK,joint,"leather",wrap=True,flip=True)
        m.grid([inside[0],p[0]],GOLD,joint,"metal",wrap=True)
        m.tube(p[0],5 if i==2 else 3.3,GOLD,joint,"metal",n=8,sub=1,closed=True)
        if i==2:
            for k in (-1,1):
                index = (s*5 if k==1 else 24-s*5)%48
                axis = normal[2,index]
                pos = p[2,index]
                m.disk(pos+axis*1.6,axis,5,4,GOLD,joint,n=12)
            border = p[:2]+normal[:2]*2
            m.grid(border,"d6b17c",joint,"metal",wrap=True)
            m.tube(border[1],1.8,GOLD,joint,"metal",n=6,sub=1,closed=True)
            for k in (-1,1):
                arc = np.arange(12*s-4,12*s+5)
                path = p[6,arc]+normal[6,arc]*2
                path[:,1] -= 18*(1-abs(np.linspace(-1,1,9)))
                path[:,0] += 10*s*(1-abs(np.linspace(-1,1,9)))
                m.tube(path+Y*(k*6),3.7,GOLD,joint,"metal",n=7,sub=1)
        else:
            m.tube(p[2],1.6,"bf914e",joint,"metal",n=6,sub=1,closed=True)


def arms(m,s):
    body.sleeve(m,s,[(822,35),(863,46),(945,58),(1020,64),(1077,59),
                     (1097,66),(1115,61),(1134,69),(1154,64),(1178,70),
                     (1212,68),(1262,75),(1350,78),(1390,60),(1418,15)],NAVY)
    body.sleeve(m,s,[(808,35),(847,47),(941,59),(1012,66),(1064,62)],INK,"leather")
    body.cuff(m,s,837,49,21,GOLD)
    def slant(p,a):
        shift = -42*s*np.sin(a)*rig.smooth(1050,958,p[...,1])
        return p+shift[...,None]*(Y-.319*s*X)
    plate = body.sleeve(m,s,[(956,62),(962,67),(1011,74),(1060,71),
                            (1072,65)],IVORY,"ceramic",deform=slant,n=34)
    for j in (1,-2):
        m.tube(plate[j],3.7,GOLD,rig.arm(s),"metal",closed=True,sub=1,n=7)
    body.cuff(m,s,1021,76,6,"dbc4ac","ceramic")
    m.tube([(s*366,846,-46),(s*349,898,-54),(s*334,946,-60),(s*318,968,-64)],
           2.2,GOLD,rig.arm(s),"metal",n=7)
    # Fluted elbow panel follows the same tilted edge as the vambrace.
    for i in (0,17):
        m.tube(plate[1:-1,i],1.45,"c2a887",rig.arm(s),"metal",n=6,sub=1)
    cap(m,s)


def build(m):
    Commander(m,skin=SKIN,brow="3a2526",iris="754627",lips="99463b",
              strong=.43,jaw=1.057,tilt=1.39,eyes=.96,arch=.96,
              smile=.095,asym=.05,age=.76,lashes=1.24,freckles=19)
    coiffure(m)
    uniform(m)
    for s in (-1,1):
        pos = np.array([s*101,1562,-13])
        m.ball(pos,7.8,GOLD,"Head","metal")
        m.ball(pos-5*Z,4.2,"ffdc83","Head","ceramic",n=12)
        arms(m,s)
    body.hands(m,INK,INK,plate=NAVY,trim=GOLD)
    lower(m)


def lower(m):
    for s in (-1,1):
        bone = rig.leg(s)
        def section(rows,c,mat="cloth",n=28):
            return m.lathe([(y,w,d,z,s*(118-(y-99)*.029)) for y,w,d,z in rows],
                           c,bone,mat,n=n,sub=2)
        section([(220,48,57,0),(355,65,75,5),(436,60,70,-7),(496,67,81,-21),
                 (534,67,81,-21),(633,77,91,-19),(769,89,108,-10),(847,94,117,-2),
                 (915,92,113,3),(956,71,86,0)],NAVY)
        m.ball([s*48,880,0],[100,77,98],NAVY,"Pelvis","cloth",n=22)
        section([(70,56,71,1),(112,59,76,0),(187,55,74,0),(268,68,82,2),
                 (355,78,91,5),(390,74,88,0),(400,65,80,-1)],INK,"leather")
        for y,w,d,c in ((385,76,91,GOLD),(370,78,92,BLUE),(153,62,78,BLUE)):
            section([(y-8,w-2,d-2,1),(y-6,w,d,1),(y+6,w,d,1),(y+8,w-2,d-2,1)],c,"metal")
        # Continuous padded flex sleeve. Raised folds compress behind the knee.
        rows = [(419,58,68,-5),(433,64,74,-7),(445,65,77,-10)]
        for j in range(6):
            y = 450+j*19
            w = 66+min(6,j*2)
            z = max(-21,-12-3*j)
            rows.extend([(y,w,w+14,z),(y+6,w+3,w+18,z),
                         (y+12,w+3,w+18,z),(y+16,w,w+14,z)])
        rows.extend([(568,74,89,-21),(577,74,89,-20),(586,69,82,-20)])
        section(rows,"303853","leather")
        for y,w,d,z in [(437,66,79,-8),(573,76,92,-20)]:
            section([(y-7,w-2,d-2,z),(y-5,w,d,z),(y+5,w,d,z),(y+7,w-2,d-2,z)],BLUE,"leather")

        def plate(rows,angle,c,pad,delta):
            y,w,d,z,half = spline(rows,3).T[:,:,None]
            a = angle+half*np.linspace(-1,1,18)
            h = y+delta*(1-np.cos(a-angle))
            p = np.stack((s*(118-(h-99)*.029)+(w+pad)*np.sin(a),h,
                          z-(d+pad)*np.cos(a)),-1)
            m.grid(p,c,bone,"ceramic")
            inner = p-np.stack((np.sin(a),np.zeros_like(a),-np.cos(a)),-1)*6
            m.grid(inner,INK,bone,"leather",flip=True)
            m.grid([inner[0],p[0]],GOLD,bone,"metal")
            m.grid([p[-1],inner[-1]],GOLD,bone,"metal")
            for j in (0,-1):
                m.grid([p[:,j],inner[:,j]],GOLD,bone,"metal",flip=j==0)
            m.tube(np.vstack((p[:,0],p[-1,1:-1],p[::-1,-1],p[0,-2:0:-1])),
                   2.4,GOLD,bone,"metal",closed=True,n=6,sub=1)
        plate([(618,78,92,-19,.09),(703,85,101,-14,.45),(824,94,117,-5,.81),
               (909,92,115,3,.94),(954,76,89,1,.59)],s*1.35,BLUE,4,12)
        plate([(735,89,107,-13,.06),(819,94,117,-6,.43),(906,93,115,3,.72),
               (948,80,96,0,.49)],s*1.22,IVORY,8,7)
        plate([(129,58,77,0,.44),(206,60,80,0,.7),(325,77,90,4,1.02),
               (370,78,93,3,1.12)],0,BLUE,4,25)
        plate([(173,58,75,0,.09),(270,70,83,2,.34),(349,78,94,5,.55)],
              0,IVORY,9,24)
        plate([(428,58,68,-7,.42),(478,70,91,-20,1.12),(525,72,93,-22,1.24),
               (575,71,88,-20,.75)],0,IVORY,6,-18)
        plate([(461,65,83,-16,.13),(498,71,94,-22,.77),(547,72,91,-22,.68)],
              0,BLUE,10,-16)
        toe = rig.chain(2,("Toe"+rig.side(s),-110,35),"Foot"+rig.side(s))
        for rows,c,mat in [
                ([(1,60,131,-55),(5,66,138,-55),(25,66,138,-55),(29,64,136,-55)],INK,"leather"),
                ([(26,64,136,-55),(30,66,138,-55),(36,66,138,-55),(39,64,136,-55)],GOLD,"metal"),
                ([(37,65,137,-55),(63,64,134,-55),(82,61,119,-44),(117,54,81,-8),(155,48,65,0)],INK,"leather")]:
            m.lathe([(y,w,d,z,s*118) for y,w,d,z in rows],c,toe,mat,n=26,sub=2)
        m.ball([s*118,61,-127],[61,32,67],BLUE,toe,"ceramic",n=22)
        m.disk([s*173,118,0],s*X,29,9,GOLD,"Foot"+rig.side(s))
        m.disk([s*179,118,0],s*X,23,6,NAVY,"Foot"+rig.side(s))

