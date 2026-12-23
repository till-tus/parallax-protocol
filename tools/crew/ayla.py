"""Ayla Noor • flight whites, sunburst eyewear and a cascade of espresso curls."""
from math import pi
import numpy as np
import body
import rig
from face import Face, lock
from mesh import X, Y, Z, TAU, mix, rotation, spline
from rig import smooth, side

SKIN, GOLD, GOLD_L = "cd805e", "eeb051", "ffda84"
IVORY, PEARL, NAVY, TEAL = "efe2d1", "fff2dd", "25243a", "076472"
ROOT, COCOA, CHESTNUT = "160f19", "24171c", "362021"


def spectacles(m):
    # The open rims wrap back slightly and tilt inwards below the eyes.
    for s in (-1, 1):
        a = np.linspace(0, TAU, 56, endpoint=False)
        x, y = 52+40*np.cos(a), 1599+35*np.sin(a)
        z = -117+.273*(x-52)-.067*(y-1603)
        p = np.stack((s*x,y,z),-1)
        m.tube(p,1.82,GOLD,"Head","metal",closed=True,n=10,sub=1)
        m.tube(p[1:25]-1.58*Z,.43,GOLD_L,"Head","shine",n=5,sub=1)
        m.tube([(s*84,1620,-110),(s*92,1627,-104),(s*103,1629,-76),
                (s*108,1620,-26),(s*109,1605,1),(s*103,1586,13)],
               [3,3.8,2.5,2.3,4,2],GOLD,"Head","metal")
        m.box((s*89,1625,-107),(10,7,6),GOLD_L,"Head",bevel=2)
        m.disk((s*90,1625,-110),-Z,2,1.4,TEAL,"Head",n=10)
        m.ball((s*13,1597,-122),(3,7,5),"b27849","Head","glass",n=10)
        m.disk((s*100,1566,-14),-Z,6,6,GOLD,"Head",n=16)
        m.ball((s*100,1566,-17),(4,4,2),TEAL,"Head","glass",n=10)
        m.ring((s*100,1556,-9),[s*.65,0,-1],10,1.9,GOLD,"Head",n=20)
    m.tube([(-14,1613,-128),(-7,1617,-129),(0,1618,-130),
            (7,1617,-129),(14,1613,-128)],2.45,GOLD,"Head","metal")


def wave(m, rows, color=COCOA, bone="Head", twist=1., flat=.77, fine=False):
    """Comb chestnut and copper strands along the moving surface of a curl."""
    p = np.array(rows)
    n = 10 if fine else 16
    shell = lock(m,p[:,:3],p[:,3],color,bone,flat=flat,twist=twist,
                 sub=4,n=n,strands=4 if fine else 5,shine=.48)
    center = shell.mean(axis=1)
    u = np.linspace(0,pi,len(shell))
    for j in range(1,n,5 if fine else 4):
        strand = shell[:,j]
        r = np.minimum(1.25, np.linalg.norm(strand-center,axis=1)*.056)
        m.tube(strand,.025+r*np.sin(u)**.65,"68402e" if j==1 else "462727",
               bone,"hair",sub=1,n=5,caps=False)


def hair(m):
    # Hairline sweeps up from the nape into a low side part.
    a = np.linspace(-pi,pi,64,endpoint=False)
    base = np.interp(abs(a),[0,.55,.88,1.26,1.6,2.,2.6,pi],
                     [1693,1700,1677,1640,1616,1563,1536,1530])
    u = np.linspace(0,1,24)[:,None]
    t = a+.20*np.sin(pi*u)
    b = np.arcsin((base-1642)/151)
    b = b+(pi/2-.002-b)*u
    r = np.cos(b)*(1+.013*np.cos(23*t+6*u))
    crown = np.stack((119*r*np.sin(t),1642+151*np.sin(b),12-142*r*np.cos(t)),-1)
    m.grid(crown,mix(ROOT,COCOA,.5+.48*np.sin(t*23+6*u)),"Head","hair",wrap=True)
    for s in (-1,1):
        for i in range(4):
            wave(m,[(s*86,1667-i*23,-47+i*24,9),(s*(113-i*3),1692-i*37,-6+i*25,22),
                    (s*(99-i*7),1713-i*35,70+i*11,25),(s*61,1733-i*22,122+i*6,22),
                    (24,1756-i*8,146,6)],COCOA if i%2 else ROOT,twist=s*1.6)
    # Large quiff flowing over the right temple and smaller tucked waves opposite.
    wave(m,[(-30,1685,-92,2),(-9,1737,-107,36),(38,1745,-108,47),
            (91,1710,-90,43),(128,1689,-49,34),(122,1712,13,22),(80,1757,83,4)],COCOA)
    wave(m,[(-29,1685,-96,1),(-7,1718,-130,16),(40,1711,-141,24),
            (78,1683,-125,25),(117,1675,-91,20),(132,1707,-38,11),(112,1721,-6,.2)],CHESTNUT,twist=-1.9)
    wave(m,[(-38,1716,-80,9),(-14,1763,-75,29),(42,1777,-60,32),
            (96,1742,-43,26),(136,1723,-17,13),(141,1748,10,.3)],COCOA)
    wave(m,[(-29,1698,-89,2),(-58,1731,-93,26),(-93,1713,-74,33),
            (-123,1681,-40,24),(-119,1703,24,17),(-69,1756,89,6)],COCOA)
    wave(m,[(-28,1685,-96,1),(-66,1703,-109,12),(-94,1676,-86,17),
            (-132,1662,-44,14),(-136,1681,-9,7),(-117,1696,8,.2)],CHESTNUT)
    wave(m,[(-28,1684,-95,1),(-9,1703,-120,8),(21,1705,-132,10),
            (64,1672,-116,7),(92,1641,-90,2),(96,1615,-76,.1)],COCOA,fine=True)
    for s in (-1,1):
        bone = rig.chain(1,("Lock"+side(s),1648,39),"Head")
        wave(m,[(s*68,1702,-92,5),(s*88,1660,-86,12),(s*119,1635,-64,10),
                (s*143,1610,-48,8),(s*134,1585,-53,7),(s*124,1560,-57,5),
                (s*151,1531,-43,3),(s*140,1512,-30,.1)],COCOA,bone,twist=-s*2)
        wave(m,[(s*74,1696,-103,1),(s*80,1669,-99,4),(s*105,1644,-82,3),
                (s*137,1633,-67,2),(s*149,1604,-62,.1)],CHESTNUT,bone,fine=True)
        wave(m,[(s*84,1645,44,12),(s*98,1593,46,16),(s*84,1552,33,10),
                (s*95,1532,23,5),(s*108,1545,22,.1)],ROOT,bone,fine=True)
    wave(m,[(-26,1693,-96,1),(8,1724,-133,5),(54,1694,-154,6),
            (105,1659,-120,4),(148,1688,-76,2),(144,1714,-51,.1)],COCOA,fine=True)
    wave(m,[(-14,1710,-106,1),(23,1767,-129,7),(82,1752,-112,6),
            (119,1715,-91,3),(159,1728,-48,.1)],COCOA,fine=True)
    wave(m,[(-30,1682,-97,1),(-21,1702,-116,7),(3,1723,-135,12),
            (33,1717,-147,8),(60,1704,-140,.1)],COCOA,twist=1.6,fine=True)
    ponytail(m)


def ponytail(m):
    bone = rig.chain(1,("HairTip",1510,147),("Hair",1735,101),"Head")
    m.tube([(8,1734,89),(15,1759,117),(25,1776,148)],54,NAVY,"Head","leather")
    for pos in [(11,1744,101),(19,1767,132)]:
        m.ring(pos,[.26,.68,1],54,5,GOLD,"Head")
    # Arch up out of the clasp and stream across her right shoulder.
    lock(m,[(18,1762,131),(60,1842,172),(125,1812,220),(161,1690,243),
            (202,1570,254),(225,1450,270),(211,1400,275)],
         [25,66,85,91,84,53,1],ROOT,bone,flat=.78,n=18)
    for i in [-1,1]:
        wave(m,[(18,1766,131,12),(37+i*36,1842,143,27),(74+i*52,1888,178,26),
                (101+i*60,1872,217,27),(119+i*50,1830,249,21),(100,1790,222,1)],
             COCOA,bone,twist=2*i)

    def cascade(rows,shade,spin):
        # Round bends before sweeping so the inside of a curl never folds sharply.
        control = np.array(rows)
        mid = .5*(control[1:]+control[:-1])
        rounded = np.vstack((control[0],mid,control[-1]))
        # Ease the broad turns but preserve the tightly curled ends.
        rounded[2:-4] = (.19*rounded[1:-5]+.62*rounded[2:-4]+.19*rounded[3:-3])
        wave(m,rounded,shade,bone,twist=spin,flat=.84)

    for i in range(13):
        a = i*TAU/13
        x,z = np.cos(a),np.sin(a)
        h = 1340+31*np.sin(3*a)+47*z
        offset = 36*np.cos(3*a+.6)
        bend = 21*np.sin(4*a)
        rows = [(17+24*x,1760,120+18*z,19),(25+41*x,1850,148+30*z,32),
                (72+71*x,1888+offset,196+53*z,37),(143+86*x,1835+offset,226+72*z,42),
                (183+95*x+bend,1749+offset,230+75*z,44),(112+94*x-bend,1688+offset,254+73*z,43),
                (194+96*x,1624+offset,267+74*z,46),(269+94*x+bend,1557+offset,242+72*z,41),
                (166+94*x-bend,1481+offset,270+71*z,36),(194+92*x,h+62,308+60*z,28),
                (270+88*x+1.6*bend,h+30,292+64*z,21),(286+90*x+1.6*bend,h-4,244+58*z,14),
                (252+90*x+1.6*bend,h-23,221+59*z,8),(227+88*x+1.6*bend,h+4,228+58*z,.1)]
        cascade(rows,[COCOA,ROOT,CHESTNUT,COCOA][i%4],2.8*x)
    cascade([(58,1840,175,1),(122,1890,133,19),(214,1852,159,24),
             (261,1785,175,25),(203,1734,151,23),(228,1674,157,18),
             (321,1688,195,14),(338,1737,210,9),(309,1747,211,4),
             (301,1729,204,.1)],CHESTNUT,-2)
    cascade([(163,1674,258,1),(225,1645,233,18),(271,1636,208,23),(352,1597,215,22),
             (354,1530,198,21),(278,1496,194,17),(306,1441,172,13),
             (367,1465,164,9),(372,1492,177,4),(351,1494,185,.1)],COCOA,2)


def collar(m):
    # Lined, flared stand with rounded lapel corners and a gold rolled edge.
    y,w,d,opening = spline([(1385,88,84,.18),(1423,97,90,.31),
                            (1470,105,98,.37),(1490,112,105,.43),
                            (1498,116,107,.59)],4).T
    t = opening[:,None]+(TAU-2*opening[:,None])*np.linspace(0,1,49)
    for r,c in [(-7,NAVY),(0,TEAL)]:
        p = np.stack(((w[:,None]+r)*np.sin(t),y[:,None]-17*np.cos(t),
                      6-(d[:,None]+r)*np.cos(t)),-1)
        m.grid(p,c,"Chest","leather",flip=r<0)
        edge = np.concatenate((p[:-1,0],p[-1],p[-2::-1,-1]))
        m.tube(edge,4.7,GOLD if not r else NAVY,"Chest","metal",sub=1,n=9)
    for i in [2,-3]:
        m.ball(p[-5,i],4,GOLD,"Chest","metal",n=9)


def uniform(m):
    coat = body.jacket(m,IVORY,chest=35,skin=SKIN)
    collar(m)
    coat.panel([(1380,-.01,.01),(1410,-.33,.33),(1439,-.72,.72)],NAVY,"leather",outset=5)
    m.lathe([(1412,75,71,3),(1438,71,69,3),(1450,61,60,7),(1451,54,54,7)],NAVY,rig.neck,"leather",n=24)
    coat.trim([(970,0),(1100,0),(1240,0),(1350,0),(1382,0)],"b69476",1.75,3,"cloth")
    coat.belt(y=991,width=46,color=NAVY,buckle=GOLD,loops=False)
    coat.badge(angle=.51,size=1.05)
    for s in (-1,1):
        panel = [(965,.95,2.1),(1070,1.,2.15),(1155,1.08,2.09),
                 (1205,1.27,1.98),(1250,1.04,2.21),(1328,1.15,2.04),(1396,1.38,1.7)]
        coat.panel([(y,s*a,s*b) for y,a,b in panel],NAVY,"leather")
        for i in [1,2]:
            coat.trim([(row[0],s*row[i]) for row in panel],"bb9673",2)
        coat.trim([(978,s*.64),(1101,s*.61),(1206,s*.65),(1284,s*.77),
                   (1331,s*.98),(1385,s*1.35)],GOLD,2.6)
        coat.trim([(970,s*2.59),(1122,s*2.61),(1270,s*2.43),(1389,s*1.97)],GOLD,2.4)
        coat.panel([(1331,s*.77,s*.79),(1389,s*.63,s*1.38),
                    (1418,s*.84,s*1.55)],NAVY,"leather")
        # Raised shoulder yoke with a stitched edge above the insignia.
        coat.panel([(1346,s*.02,s*.08),(1363,s*.12,s*.57),(1392,s*.23,s*.69),
                    (1418,s*.44,s*.83)],PEARL,"cloth",outset=3.5)
        coat.trim([(1346,s*.02),(1354,s*.27),(1361,s*.54),(1380,s*.68),
                   (1412,s*.8)],"c2a887",1.3,4,"cloth")
        coat.trim([(1380,0),(1393,s*.15),(1411,s*.34)],GOLD,1.9,6)
        for t in [.71,1.4,2.47]:
            rot = rotation(Y,-s*t)
            m.box(coat.at(991,s*t,16),(53,58,14),GOLD,rig.trunk,bevel=4,rot=rot)
            m.box(coat.at(991,s*t,23),(39,42,6),IVORY if t<1 else NAVY,
                  rig.trunk,"leather",rot=rot)
        arm(m,s)
    # Back yoke and nested navigation chevrons.
    coat.panel([(1210,3.13,3.15),(1285,2.65,TAU-2.65),(1394,1.89,TAU-1.89),
                (1428,2.17,TAU-2.17)],TEAL,"ceramic",outset=6,n=24)
    for s in [-1,1]:
        coat.trim([(1210,pi),(1285,pi+s*.49),(1394,pi+s*1.25)],GOLD,3,8)
        for y in [1287,1311]:
            coat.trim([(y,pi),(y+32,pi+s*.24)],GOLD_L,4,10)
    body.hands(m,NAVY,SKIN,plate="37384c",trim=GOLD)


def arm(m,s):
    bone = rig.arm(s)
    profile = [(841,28),(855,44),(901,50),(995,65),(1050,59),
               (1070,64),(1083,59),(1100,68),(1116,64),(1140,68),
               (1254,76),(1342,77),(1392,67),(1426,13)]
    body.sleeve(m,s,profile,IVORY)
    forearm = "Forearm"+side(s)
    body.sleeve(m,s,[(809,28,38),(826,39,47),(843,46,48),(866,50,51)],NAVY,"leather")
    for lo,hi,r,c in [(830,881,54,NAVY),(870,881,57,GOLD),(831,836,56,GOLD)]:
        body.sleeve(m,s,[(lo,37),(lo,r-2),(lo+2,r),(hi-2,r),(hi,r-2),(hi,39)],
                    c,"leather" if c==NAVY else "metal",sub=1,bone=forearm)

    # Pattern both sleeve inserts on the underlying sleeve, tapering into darts.
    heights,radii = spline(profile,3).T
    for upper in [False,True]:
        v = np.linspace(0,1,18)[:,None]
        u = np.linspace(-1,1,21)
        if upper:
            y = 1149+192*v+34*u*u*(1-v)
            span = .44+.56*smooth(0,.71,v)
        else:
            y = 884+143*v+20*u*u*v
            span = 1.17-.33*v
        a = s*pi/2+span*u
        r = np.interp(y,heights,radii)+2.5
        panel = np.stack((s*(289-(y-1085)*.319)+r*np.sin(a),y,-r*np.cos(a)),-1)
        m.grid(panel,PEARL,bone,"cloth" if upper else "ceramic")
        for path in [panel[:,0],panel[:,-1],panel[0],panel[-1]]:
            m.tube(path,1.65,"b69974" if upper else GOLD,bone,"metal",n=6,sub=1)
        if upper:
            for j in [6,12]:
                m.tube(panel[j],1.3,"c8af8f",bone,"cloth",n=6,sub=1)
    joint = "UpperArm"+side(s)
    # Keep the lining inside the shell even along the low outside edge.
    a = np.linspace(0, TAU, 40, endpoint=False)
    base = -.14-.34*s*np.sin(a)+.10*np.cos(2*a)
    u = base+(pi/2-.002-base)*np.linspace(0,1,13)[:,None]
    center = np.array([s*201,1375,0])
    cap = center+np.stack((117*np.cos(u)*np.sin(a),96*np.sin(u),
                           -110*np.cos(u)*np.cos(a)),-1)
    m.grid(cap,TEAL,joint,"ceramic",wrap=True)
    inner = center+.93*(cap-center)
    m.grid(inner,NAVY,joint,"leather",wrap=True,flip=True)
    m.grid(np.stack((inner[0],cap[0])),NAVY,joint,"leather",wrap=True)
    edge = center+(cap[1]-center)*1.012
    m.tube(edge,1.35,"419797",joint,"ceramic",n=6,sub=1,closed=True)
    m.tube(cap[0],5,GOLD,joint,"metal",n=8,closed=True,sub=1)
    m.tube(cap[0]-Y*8,5,NAVY,joint,"leather",n=7,closed=True,sub=1)
    for i in [0,20]:
        m.ball(cap[2,i],5,GOLD,joint,"metal",n=10)


def boots(m):
    body.trousers(m,NAVY,TEAL,boot="26283c",trim=GOLD,armor=IVORY)
    for s in [-1,1]:
        skin = rig.leg(s)
        # Scalloped thigh inserts and boot side guards.
        for rows,c in [([(563,73,88,-20),(653,83,98,-18),(766,95,113,-10),(885,100,122,1)],IVORY),
                       ([(168,62,79,1),(260,72,86,2),(350,82,95,5),(370,81,94,4)],TEAL)]:
            y,w,d,z = spline(rows,4).T[:,:,None]
            a = s*pi/2+np.linspace(-1,1,14)*(.82-.49*smooth(rows[1][0],rows[0][0],y))
            p = np.stack((s*(118-(y-99)*.029)+w*np.sin(a),y+0*a,z-d*np.cos(a)),-1)
            m.grid(p,c,skin,"ceramic")
            for path in [p[:,0],p[:,-1],p[0],p[-1]]:
                m.tube(path,2.4,GOLD,skin,"metal",n=6,sub=1)
            if c==IVORY:
                m.tube(p[:,7],5,TEAL,skin,"ceramic",n=7,sub=1)
                for j in [7,9]:
                    m.tube(p[j,2:-2],2.7,GOLD,skin,"metal",n=6,sub=1)
        for y,x,z in [(331,193,2),(502,166,-46)]:
            m.disk((s*x,y,z),s*X,21,10,GOLD,skin,n=16)
            m.disk((s*(x+6),y,z),s*X,15,5,NAVY,skin,n=16)
            m.disk((s*(x+9),y,z),s*X,8,2,"68e3dd",skin,"light",n=12)


def build(m):
    Face(m,skin=SKIN,iris="895022",brow=ROOT,lips="a6443e",width=1.02,
         jaw=1.04,nose=1.03,eyes=1.05,tilt=1.13,arch=1.36,smile=.85,
         asym=-.37,freckles=41,lashes=1.08)
    spectacles(m)
    hair(m)
    uniform(m)
    boots(m)
