"""Dr. Niko Sen • field engineer."""
from math import pi
import numpy as np
from mesh import X, Y, Z, rgb, rotation, spline, frame
from face import Face, bell, lock
import rig
import body

SKIN = "89543f"
INK = "211b20"
BRASS = "efb752"
OLIVE = "495923"
LIME = "757e35"
LINEN = "ead6bb"
HIDE = "39292c"
SEAM = "714938"


class Sen(Face):
    def relief(self, x, y):
        return (super().relief(x,y) + 4*bell(x/14)*bell((y-1596)/31)
                + 3*bell((abs(x)-61)/22)*bell((y-1583)/13)
                - 3*bell((abs(x)-61)/17)*bell((y-1552)/17))

    def eye(self, s):
        m = self.m
        # Replace the stock brow with individually posed locks.
        start=len(m.parts["hair"])
        super().eye(s)
        del m.parts["hair"][start:]
        def line(path, r, color):
            x,y = spline(path,4).T
            m.tube(self.at(x*s,y,.72),.04+r*np.sin(np.linspace(0,pi,len(x))),
                   color,"Head","skin",n=6,sub=1)
        for i in range(3):
            line([(66,1615-i*2),(76,1617-i*5),(85,1621-i*9)],.81,"5f3126")
        line([(23,1602),(42,1596),(61,1599),(75,1606)],.76,"6a372b")
        line([(20,1572),(32,1567),(41,1561),(44,1557)],1.05,"623126")
        line([(25,1572),(36,1566),(43,1559)],1.12,"a5694a")
        line([(6,1630),(10,1643),(8,1657)],.91,"61382b")
        line([(0,1661),(25,1664),(51,1662)],.64,"704030")
        line([(0,1669),(23,1672),(42,1671)],.5,"714132")
        bone = "Brow"+rig.side(s)
        lift = 13 if s<0 else -4
        brow = np.array([[12,1638+lift*.48],[20,1636+lift*.52],[41,1642+lift],[61,1649+lift],
                         [72,1648+lift],[80,1640+lift*.69],[86,1628+lift*.44]])
        x,y=brow.T
        lock(m,self.at(s*x,y-3,3),[.2,6,8,10,7,4,.1],INK,bone,up=Y,flat=.78,n=12)
        for i in range(3):
            x,y = brow.T
            lock(m,self.at(s*x,y+3*i-2,3+i),np.array([.3,8,9,8,6,4,.1])*(1-.23*i),
                 [INK,"302326","473534"][i],bone,up=Y,flat=.64,sub=3,n=10)
        for i in range(4):
            x=18+i*5
            lock(m,self.at(s*np.array([x+7,x,x-4]),np.array([1636+i,1640+i,1646+i])+lift*.52,7),
                 [.3,1.1,.1],"3c2c2a",bone,n=7,sub=2)

    def mouth(self):
        super().mouth()
        m = self.m
        for s in (-1,1):
            # Waxed tips lift clear of the cheek.
            path = np.array([[-3,1558,-119],[9,1558,-121],[24,1555,-117],
                             [40,1553,-111],[56,1556,-103],[65,1565,-101],
                             [63,1572,-103],[58,1573,-104]])*[s,1,1]
            lock(m,path,[2,9,10,8,5,3,1.3,.1],INK,up=Y,flat=.89,n=18)
            for i in range(3):
                lock(m,path[:6]+np.array([[0,4-i*4,-6]]*4+[[0,0,-3],[0,0,0]]), [.1,2.4,3,1.9,.94,.06],
                     ["39292a","2a2022","453539"][i],up=Y,n=8,sub=3)
            for j in range(6):
                x = 7*j+3
                y = 1532 if j<2 else 1514+2*j
                lock(m,[self.at(x*s,y,-3),self.at(x*s,y-9,4),
                        [s*(x*.8+3),1496,-108+j*2],[s*x*.62,1482+j*2,-101],
                        [s*x*.4,1472+j*3,-89]],
                     [.3,7,10,8,.2],["2b2124","342628",INK,"403131","292024","63534b"][j],
                     up=X,flat=1.26,n=11,sub=3)
            for i in range(9):
                x=4*i+1
                y=1532-i if i<4 else 1511+i
                lock(m, [self.at(s*x,y,1),self.at(s*(x+3),y-6,9),
                         [s*(x*.86+4),1498,-118+i],[s*x*.61,1486+i,-110+i*.9],
                         [s*x*.45,1479+i,-99]],
                     [.1,1.8,2.6,2,.1],["493839",INK,"352929","65534a"][i%4],
                     up=X,n=8,sub=2)
        m.ball([0,1494,-95],[32,22,17],INK,"Head","hair")


def coiffure(m):
    m.lathe([(1534,31,26,65),(1564,83,50,59),(1611,105,82,49),
             (1650,114,100,35),(1697,111,120,12),(1737,96,98,8),
             (1762,64,69,4),(1773,1,1,4)],INK,"Head","hair",n=40)
    for s in (-1,1):
        for i in range(6):
            # Rear courses fold down and in at the nape.
            t=i/5
            lock(m, np.array([[7+78*t,1748-39*t,7],[20+91*t,1734-49*t,82-50*t],
                            [18+94*t,1678-54*t,127-65*t],[14+87*t,1606-31*t,123-73*t],
                            [6+69*t,1551-13*t,90-50*t],[3+53*t,1527,51-31*t]])*[s,1,1],
                 [9,32,31,24,16,.3],["30262a",INK,"3b3132"][i%3],
                 {"Head":.86,"Hair":.14},up=X,flat=.8,n=12,sub=3)
        for j in range(6):
            path=np.array([[69+j*5,1694-j*12,-62+j*5],[96+j*3,1694-j*13,-56+j*5],
                           [122,1687-j*12,-12],[132-j,1671-j*11,35],
                           [117-j,1657-j*13,62],[83-j,1648-j*15,76]])*[s,1,1]
            lock(m,path,[2,16,19,17,10,.2],
                 ["524347","99867a","d6c6b0","b6a598","958579","54484a"][j],
                 up=Y,flat=.87,twist=.4,n=14,sub=3)
            lock(m,path+[s*8,2,-8],[.1,4,6,4,2,.1],
                 "e1d3c3" if j in (2,3,4) else "65565a",up=Y,n=8,sub=3)
        for i in range(9):
            y=1690-6*i
            lock(m,np.array([[78,y,-51],[102,y+1,-49],[125,y+3,-29],
                             [139,y-4,9],[128,y-18,40],[99,y-24,64]])*[s,1,1],
                 [.1,2.4,3.8,3,2,.1],["685751","f4e3ce","998274"][i%3],
                 up=Y,flat=.78,n=8,sub=3)
        for j in range(3):
            lock(m, np.array([[81+j*5,1663,-64],[96+j*4,1636,-46],
                              [99+j*3,1609,-37],[96,1581+j*5,-30]])*[s,1,1],
                 [2,10,7,.1],["4c3b37","89746a","bfae9a"][j],up=X,n=10)
    # Part over the left eye, short swept wing and long S-wave over the right.
    for i in range(5):
        path=np.array([[-26,1693,-93],[-61,1711,-87],[-99,1710,-62],
                       [-128,1699,-19],[-139,1688,31],[-110,1684,68],[-74,1674,78]])
        path=path+[i*3,8*i,11*i]
        lock(m,path,[4,23,26,23,16,9,.2],["302326","45383a",INK,"30272a",INK][i],
             up=Y,n=16,sub=3)
    wave=np.array([[-38,1692,-86],[-17,1716,-109],[17,1725,-116],
                   [54,1707,-102],[91,1699,-82],[127,1711,-51],[137,1727,-25],[112,1724,2]])
    for j in range(4):
        lock(m,[[-37,1683+j*2,-95],[-14,1691+j*4,-112],[13,1695+j*5,-115],
                [39,1695+j*3,-105],[71,1687+j*3,-89],[91,1687,-62]],
             [.1,6,9,10,7,.1],["2c2425","3d3031","21191c","4b3b39"][j],up=Y,n=11)
    for i in range(7):
        p=wave+np.array([[0,3,12],[0,9,12],[0,9,13],[1,8,14],[1,6,15],
                         [-1,3,16],[-4,-2,16],[-7,-6,16]])*i
        lock(m,p,[3,21,28,28,24,19,9,.2],["241c21","45393a","261f23","393034",INK,"392e2d",INK][i],
             {"Head":.85,"Hair":.15},up=Y,flat=.92,n=18,sub=4,twist=-.52)
    for i in range(4):
        p=np.array([[47,1711,-73],[88,1688,-76],[123,1679,-49],
                    [149,1688,-13],[143,1699,12],[111,1695,39]])+[-i*3,i*4,i*18]
        lock(m,p,[6,19,21,16,8,.1],["342829",INK,"3b3033",INK][i],up=Y,n=14)
    for i in range(5):
        lock(m,wave[:6]+[0,i*7-13,-15+i*2],[.1,5,6,5,4,.1],
             ["393034",INK,"54464a","30272b","5e514e"][i],up=Y,n=9,sub=3)


def stud(m,center,axis,r,length,color,bone,n=16):
    # A chamfered cylinder with a continuous radial frame across the end caps.
    u,v=frame(axis)
    t=np.linspace(0,2*pi,n,endpoint=False)[:,None]
    radial=u*np.cos(t)+v*np.sin(t)
    h=length/2
    b=min(1.6,h*.7,r*.3)
    p=np.array([center+axis*y+radial*w for y,w in
                [(-h,.01),(-h,r-b),(b-h,r),(h-b,r),(h,r-b),(h,.01)]])
    m.grid(p,color,bone,"metal",wrap=True)


def uniform(m):
    c=body.Coat(m,[(939,155,108,5),(957,183,130,6),(979,177,121,5),
                   (1020,163,116,3),(1100,159,114,0),(1165,174,122,0),
                   (1240,199,136,-4),(1300,209,132,1),(1368,213,114,5),
                   (1400,187,99,6),(1433,97,81,3),(1440,68,64,1)],11)
    c.shell(OLIVE)
    m.lathe([(1385,85,81,9),(1435,62,60,8),(1482,55,57,9),(1543,64,69,1),
             (1560,68,71,2)],rgb(SKIN)*.83,rig.neck,"skin",n=28)
    m.lathe([(816,82,87,2),(874,165,118,0),(931,184,126,4),(978,167,119,5)],
            "413637","Pelvis","cloth",n=36)
    c.panel([(1255,-.06,.06),(1290,-.126,.126),(1370,-.19,.19),(1438,-.4,.4)],
            LINEN,"cloth",outset=4)
    for s in (-1,1):
        for a in (.017,.055):
            c.trim([(1256,s*a*.4),(1333,s*a),(1435,s*a*2)],"bc997a",1,5,"cloth")
        c.trim([(1254,s*.065),(1290,s*.126),(1370,s*.19),(1437,s*.4)],BRASS,5,7)
        c.trim([(962,s*.49),(979,s*.39),(1164,s*.51),(1244,s*.91),(1312,s*1.14),
                (1379,s*1.16),(1425,s*1.22)],"554225",3,3,"leather")
        # Broad contrast yoke and asymmetrical double-breasted closure.
        rows=[(958,.20,.33),(1020,.2,.34),(1153,.22,.38),(1204,.12,.43),
              (1256,.065,.72),(1308,.14,.84),(1376,.2,.92),(1423,.37,1.31)]
        rows=[(y,s*a,s*b) for y,a,b in rows]
        c.panel(rows,LIME,"cloth",outset=6)
        c.trim([(r[0],r[2]) for r in rows],BRASS,5,8)
        c.trim([(961,s*2.33),(1100,s*2.55),(1260,s*2.31),(1365,s*2.12),
                (1423,s*1.77)],"bda555",3,4)
        c.panel([(1272,s*pi,s*3.13),(1320,s*pi,s*2.36),(1386,s*pi,s*1.91),
                 (1430,s*pi,s*1.95)],LIME,"cloth")
        c.trim([(1272,s*pi),(1320,s*2.36),(1386,s*1.91),(1430,s*1.95)],BRASS,4)
    c.trim([(956,.18),(1171,.2),(1200,.16),(1233,-.03),(1256,-.065)],BRASS,5,10)
    c.panel([(958,-.21,.21),(1010,-.21,.21),(1146,-.23,.21),(1198,-.21,.15),
             (1239,-.112,.105),(1256,-.07,.07)],LIME,"cloth",outset=7)
    for y in (1068,1112,1156,1200):
        p=c.at(y,.057,11)
        stud(m,p,-Z,12,8,"895023",rig.trunk,n=16)
        stud(m,p-Z*4,-Z,10,7,BRASS,rig.trunk,n=16)
        m.ball(p-Z*7,[6,6,3],"d6862c",rig.trunk,"metal",n=10)
    tri=np.array([c.at(h,a,16) for h,a in [(1340,-.60),(1339,-.335),(1301,-.47)]])
    m.tube(tri,6,"693e22","Chest","leather",closed=True,sub=1)
    m.tube(tri-Z*5,4.6,BRASS,"Chest","metal",closed=True,sub=1)
    for r,h,a,tint in [(73,1463,.065,LINEN),(112,1494,.46,OLIVE)]:
        t=np.linspace(a,2*pi-a,52)
        v=np.linspace(0,1,9)[:,None]
        y=1390+(h-1390)*v-43*(1-v)*np.cos(t)
        if r>80:
            y-=25*v*np.maximum(0,np.cos(t))**3
        radius=r+8*(1-v)-9*np.sin(v*pi)
        p=np.stack(np.broadcast_arrays(radius*np.sin(t),y,6-(radius+5)*np.cos(t)),-1)
        m.grid(p,tint,"Chest","cloth")
        inner=p-[1,0,1]*np.stack(np.broadcast_arrays(8*np.sin(t),y,-8*np.cos(t)),-1)
        m.grid(inner,"493422" if r>80 else "bb9477","Chest","cloth",flip=True)
        for edge in (p[-1],p[:,0],p[:,-1]):
            m.tube(edge,6 if r>80 else 4,BRASS if r>80 else LINEN,"Chest",
                   "metal" if r>80 else "cloth",n=9,sub=1)
    c.trim([(1255,.065),(1243,.035),(1234,-.024)],BRASS,4,10)
    c.belt(width=56,color=HIDE,buckle=BRASS)
    # Shoulder sling, keeper and sliding buckle.
    strap=[(1036,1.19),(1145,1.05),(1250,.74),(1357,.65),(1404,.91),(1424,1.42)]
    c.panel([(y,a-.142,a+.142) for y,a in strap],HIDE,"leather",outset=14)
    for k in (-1,1):
        c.trim([(y,a+k*.119) for y,a in strap],SEAM,1.75,16,"leather")
    for h in (1312,1356):
        c.trim([(h,a) for a in (.52,.67,.81)],BRASS,5,21)
    for a in (.52,.81):
        c.trim([(1312,a),(1334,a),(1356,a)],BRASS,5,21)
    c.trim([(1333,.53),(1333,.60),(1333,.68)],BRASS,3.5,24)
    for a in (-.88,2.88):
        rot=rotation(Y,-a)
        p=c.at(980,a,34)
        for offset,size,color,finish in [
                ((0,0,0),(124,113,54),HIDE,"leather"),((0,27,-25),(128,67,26),SEAM,"leather"),
                ((0,30,-29),(126,63,26),HIDE,"leather"),((0,31,-43),(23,62,7),BRASS,"metal"),
                ((0,7,-46),(34,10,7),"bd823e","metal")]:
            m.box(p+rot@offset,size,color,rig.trunk,finish,rot=rot,bevel=10)
    c.panel([(962,.32,.94),(981,.32,.94),(1000,.32,.94)],HIDE,"leather",outset=24)
    for i,a in enumerate((.39,.62,.85)):
        p=c.at(995,a,29)
        axis=rotation(Z,-.13-.08*i)@Y
        for height,r,length,tint in [(0,16,104,HIDE),(24,17,46,"c17d32"),
                                     (42,18,6,BRASS),(5,18,5,BRASS),(54,12,21,INK),
                                     (67,9,13+25*(i==1),BRASS)]:
            stud(m,p+axis*height,axis,r,length,tint,rig.trunk,n=14)
        stud(m,p-axis*23,axis,18,18,SEAM,rig.trunk)
        stud(m,p-axis*49,axis,16,6,BRASS,rig.trunk)
        if i==1:
            m.ball(p+axis*86,13,BRASS,rig.trunk,"metal",n=12)


def arm(m,s):
    end=rig.side(s)
    body.sleeve(m,s,[(850,36),(902,43),(993,59),(1046,58),(1085,53),(1145,51)],
                SKIN,"skin")
    def drape(p,t):
        y=p[...,1]
        p[...,1]+=np.sin(t*2+y*.025)*6+np.sin(t)*s*13
        return p
    body.sleeve(m,s,[(1064,53),(1085,71),(1114,72),(1127,66),(1146,81),
                     (1161,75),(1171,67),(1192,83),(1216,81),(1232,74),(1281,86),
                     (1351,83),(1401,62),(1424,14)],LINEN,deform=drape)
    body.sleeve(m,s,[(1036,56),(1030,65),(1038,74),(1080,79),(1101,80),(1109,68)],
                "f1dbc2",deform=drape)
    body.sleeve(m,s,[(808,31),(818,43),(854,44),(877,47),(907,56),(919,53),(921,43)],
                HIDE,"leather")
    for y,r,w,t in ((820,45,9,SEAM),(859,48,20,BRASS),(910,58,8,SEAM)):
        body.cuff(m,s,y,r,w,t,"metal" if t==BRASS else "leather")
    m.box([s*361,861,-45],[32,26,8],"955a2b",rig.arm(s),rot=rotation(Z,s*.31),bevel=4)
    stud(m,np.array([s*361,861,-50]),-Z,8,5,BRASS,rig.arm(s),n=12)
    # Arched epaulette, with separate leather lining and gilt binding.
    bone="UpperArm"+end
    a=np.linspace(-1.39,1.48,24)[:,None]
    m.ball([s*205,1354,0],[79,76,88],LINEN,bone,"cloth",n=24)
    for lo,hi,r,depth,tint,mat in [(-66,80,95,21,HIDE,"leather"),(-64,79,102,10,OLIVE,"cloth"),
                             (-44,28,108,8,HIDE,"leather"),(-38,22,114,7,BRASS,"metal"),
                             (-31,15,117,4,"99743b","leather")]:
        x=np.linspace(lo,hi,13)
        p=np.stack(np.broadcast_arrays(s*(201+x),1353+r*np.cos(a)-.135*x-.0017*x*x,
                                       (r-.0019*x*x)*np.sin(a)),-1)
        m.grid(p,tint,bone,mat,flip=s<0)
        inner=p.copy()
        inner[...,1]-=np.cos(a)*depth
        inner[...,2]-=np.sin(a)*depth
        m.grid(inner,HIDE,bone,"leather",flip=s>0)
        for outer,inside,flip in [(p[0],inner[0],s<0),(p[-1],inner[-1],s>0),
                                  (p[:,0],inner[:,0],s>0),(p[:,-1],inner[:,-1],s<0)]:
            m.grid(np.stack([outer,inside]),tint,bone,mat,flip=not flip)
        if tint==OLIVE:
            for edge in (p[0],p[-1],p[:,0],p[:,-1]):
                m.tube(edge,6,BRASS,bone,"metal",n=8,sub=1)
    for pos in (p[2,6],p[-3,6]):
        m.ball(pos,6,BRASS,bone,"metal",n=10)


def leg(m,s):
    end=rig.side(s)
    bone=rig.leg(s)
    toe=rig.chain(2,("Toe"+end,-110,35),"Foot"+end)
    def section(rows,tint,mat="cloth",skin=bone):
        return m.lathe([[y,w,d,z,s*(118-max(y-99,0)*.029)] for y,w,d,z in rows],
                       tint,skin,mat,n=26,sub=2)
    m.ball([s*44,888,3],[112,87,102],"413637","Pelvis","cloth")
    p=section([(324,61,65,0),(393,74,78,-3),(421,79,85,-9),(439,67,77,-14),
               (458,73,78,-18),(491,69,76,-21),(534,73,80,-21),(561,79,87,-20),
               (580,76,83,-19),(693,90,100,-13),(811,99,112,-6),(887,98,119,1),
               (949,85,99,4)],"413637")
    m.tube(p[:,s*6],4,"a98c48",bone,"cloth",sub=1,n=7)
    # Gusseted thigh pocket, its flap and two brass snaps.
    rot=rotation(Y,-s*1.04)
    pocket=np.array([s*178,720,-64])
    for offset,size,tint in [((0,0,0),(97,135,28),HIDE),((0,5,-12),(88,120,21),"56403a"),
                             ((0,43,-23),(93,43,12),HIDE)]:
        m.box(pocket+rot@offset,size,tint,bone,"leather",rot=rot,bevel=7)
    for x in (-27,27):
        stud(m,pocket+rot@[x,36,-30],rot@(-Z),5,4,BRASS,bone,n=10)
    for y,r,d in [(467,74,84),(546,76,85)]:
        section([(y-10,r-2,d-2,-20),(y,r,d,-20),(y+10,r,d,-20)],HIDE,"leather")
    m.ball([s*106,506,-93],[64,75,31],HIDE,bone,"leather")
    m.ball([s*106,506,-108],[53,60,21],"726e32",bone,"leather")
    for j in (-1,0,1):
        m.box([s*106,506+j*21,-128+abs(j)*2],[62-abs(j)*14,6,6],
              "c79a51",bone,bevel=2)
    section([(60,59,68,0),(116,60,74,0),(152,63,76,0),(172,58,71,0),
             (219,61,74,2),(322,78,92,7),(376,77,91,4),(385,66,79,3)],HIDE,"leather")
    for y,r,d,t in [(163,65,78,SEAM),(342,80,96,SEAM),(370,80,95,OLIVE),(384,79,93,BRASS)]:
        section([(y-9,r-2,d-2,4),(y-7,r,d,4),(y+6,r,d,4),(y+9,r-2,d-2,4)],t,
                "metal" if t==BRASS else "leather")
    for y,d in ((163,73),(342,89)):
        m.box([s*137,y,-d],[38,27,9],BRASS,bone,bevel=4)
        m.box([s*137,y,-d-4],[26,15,7],HIDE,bone)
    section([(0,62,132,-55),(7,68,139,-55),(28,68,139,-55),(35,64,134,-55)],
            "211e23","leather",toe)
    section([(31,65,136,-55),(36,67,138,-55),(42,64,135,-55)],"b07c43","leather",toe)
    section([(36,63,134,-55),(69,64,131,-53),(85,60,120,-44),(117,55,80,-12),
             (151,54,67,1)],HIDE,"leather",toe)
    m.ball([s*118,66,-132],[61,29,59],"59403a",toe,"leather",n=20)
    for j in range(3):
        m.tube([[s*118+x,101+j*12-.008*x*x,-124+18*j] for x in (-44,-20,0,20,44)],
               4,"926c46",toe,"leather",n=7,sub=2)


def build(m):
    Sen(m,skin=SKIN,iris="945627",brow=INK,lips="773e31",strong=1.15,
        width=.995,jaw=1.02,nose=1.35,eyes=.93,tilt=.67,arch=1.2,
        smile=.93,asym=-.32,lashes=.52,age=1.25)
    coiffure(m)
    uniform(m)
    body.hands(m,HIDE,HIDE)
    for s in (-1,1):
        arm(m,s)
        leg(m,s)

