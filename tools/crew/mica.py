"""Mica • ring-tailed flight engineer."""
from math import pi
import numpy as np
from mesh import X, Y, Z, rotation, mix, rgb, spline, TAU
import body
import rig
from rig import smooth

HEAD = 'Head'
MILK, HONEY, BRASS, HIDE = 'ffe7cb', 'ef9d15', 'ffc05b', '493337'
SNOW, RED, COCOA = 'fff1dc', 'c84e1f', '692619'
AQUA = '50faff'


def ear(m, s):
    # A continuous cupped shell from the velvet centre over the rolled rim to the back.
    loop = spline([(-57,-35),(-42,14),(-12,48),(22,63),(40,59),(50,40),
                   (51,5),(38,-35),(18,-57),(-20,-56)], 5, True)
    layers = spline([(.001,6),(.36,3),(.55,-10),(.69,-28),(.83,-32),
                     (.96,-19),(1,0),(.93,20),(.65,32),(.001,42)], 3)
    r,z = layers.T[:, :, None]
    x,y = loop.T
    p = np.stack(np.broadcast_arrays(s*(107+r*x),1701+r*y,z-31+.16*r*x),-1)
    c = mix('41191b','ac543d',smooth(.25,.67,r))
    c = mix(c,SNOW,smooth(.49,.74,r))
    c = mix(c,mix('913020','e16b2b',smooth(1660,1750,p[...,1])),smooth(-13,15,z)*smooth(15,22,np.arange(len(z))[:,None]))
    m.grid(p,c,HEAD,'fur',wrap=True,flip=s<0)
    for i in range(4):
        m.tube([(87*s,1677,-61),((92+i*3)*s,1696,-60),
                ((94+i*8)*s,1721-i*6,-55+i*2)], [9,7,.1],MILK,HEAD,'fur',n=9)


def eyes(m,s):
    lid = 'Lid'+rig.side(s)
    gaze = 'Eye'+rig.side(s)
    # Almond aperture and dark lash line. All layers collapse together on a blink.
    def surface(x,y):
        return -139+.30*(x-49)+.005*(x-49)**2+.009*(y-1613)**2
    def coords(x,y,d=0):
        return np.stack(np.broadcast_arrays(s*x,y,surface(x,y)-d),-1)
    u = np.linspace(-1,1,39)
    v = np.linspace(0,1,13)[:,None]
    x = 50+27*u
    lo = 1607+4*u-4.8*(1-u*u)
    hi = 1607+4*u+24*(1-u*u)**.73
    m.grid(coords(x,lo+(hi-lo)*v),'fff2de',lid,'eye',flip=s<0)
    for y,r,tint in [(hi,4,'26131a'),(lo,1.8,'4a201c'),(hi+4,3,'773126')]:
        m.tube(coords(x,y,.5),r*(1-.82*u**6),tint,lid,'ink',n=8,sub=1)
    m.tube([(s*69,1622,-128),(s*77,1612,-121),(s*85,1618,-114)],
           [2,3,.1],'27151a',lid,'ink')
    # Domed, gradient amber iris with a deep limbal ring.
    a = np.linspace(0,TAU,36,endpoint=False)
    r = np.array([.001,.48,.65,.68,.79,.91,.94,1])[:,None]
    x,y = 46+11.3*r*np.cos(a),1614+11*r*np.sin(a)-2.4*(1-r*r)
    c = mix('e89127','602211',smooth(1606,1623,y))
    c = mix('180f17',c,smooth(.65,.68,r)*smooth(.94,.91,r))
    m.grid(coords(x,y,3.8-1.6*r*r),c,gaze,'eye',wrap=True,flip=s>0)
    for dx,dy,rad in [(-4,6,3.2),(1,8,1.15),(6,-6,1.35)]:
        m.ball(coords(46+s*dx,1612+dy,4.3),[rad,rad,1.3],'ffffff',gaze,'shine',n=12)
    brow = 'Brow'+rig.side(s)
    for j in range(3):
        m.tube([(s*(21+j*3),1637+j*2,-129),(s*38,1651+j*2,-124),
                (s*58,1656+j*2,-115),(s*(83+j*3),1645-j*4,-98)],
               [.4,10-j*2,9-j*2,.1],SNOW,brow,'fur',n=12,up=Y,flat=.78)


def muzzle(m):
    # Chin, split muzzle and grin share a curved lip boundary.
    u = np.linspace(-1,1,53)
    v = np.linspace(0,1,14)[:,None]
    x = u*53
    smirk = 4*u**3+1.6*u
    top = smirk+1557+4*u*u+7*u**8+3*np.exp(-(u/.17)**2)
    bottom = 1532+36*np.abs(u)**2.6+smirk
    def at(x,y,d=0):
        z = -173+.009*x*x+.006*(y-1551)**2-d
        return np.stack(np.broadcast_arrays(x,y,z),-1)
    m.ball((0,1548,-104),(73,54,59),MILK,HEAD,'fur',n=40)
    m.grid(at(x,bottom+v*(top-bottom)),lambda p:mix('842e34','270e18',
           smooth(1530,1555,p[...,1])),HEAD,'mouth')
    m.tube(at(x,bottom,1),2.3,'41161a',HEAD,'ink',sub=1)
    m.tube(at(x,top,1),2.4,'381618',HEAD,'ink',sub=1)
    m.tube(at(x,bottom-5,-.4),6*(1-u**6),MILK,HEAD,'fur',n=12,sub=1)
    for s in (-1,1):
        m.ball(at(s*8+4,1538,1),(14,4.8,2.4),'f68682',HEAD,'mouth',n=16)
        m.ball(at(s*8,1560+s*.4,1),(6.8,3.3,2.4),MILK,HEAD,'eye',n=14)
        m.tube([at(s*34,1563+s*2,2),at(s*34,1558+s*2,2),at(s*33,1552+s*2,3)],
               [4,3.6,.4],SNOW,HEAD,'eye',n=12)
        m.tube([at(s*1,1580,1),at(s*16,1578,1),at(s*36,1577+s*2,1),at(s*54,1573+s*5,-3),
                at(s*64,1576+s*5,-10)],[18,19.5,16,8,.2],SNOW,HEAD,'fur',up=Y,flat=.86,n=24)
        for i in range(3):
            m.tube([(s*38,1575+i*3,-165),(s*71,1573+9*i,-162),
                    (s*112,1564+19*i,-154),(s*(140-8*i),1550+30*i,-140)],
                   [.65,.8,.55,.06],MILK,HEAD,'fur',n=6)
        for xx,y in [(28,1574),(35,1579),(40,1573)]:
            m.ball(at(s*xx,y,14),1.25,'874e35',HEAD,'fur',n=8)
    m.ball((0,1591,-145),(23,28,26),SNOW,HEAD,'fur',n=24)
    m.tube([(0,1583,-192),(0,1570,-189),(0,1560,-175)],[1.6,1.2,1],'431d1a',HEAD,'ink')
    m.lathe([(1576,2,2,-188),(1580,11,8,-188),(1588,20,12,-187),
             (1595,18,11,-185),(1600,11,8,-184),(1602,1,1,-184)],
            '38212a',HEAD,'leather',n=32)
    for s in (-1,1):
        m.ball((s*11,1587,-197),(4,2.8,1.8),'160e15',HEAD,'ink',rot=rotation(Z,s*.55))
    m.ball((3,1596,-195),(5,1.5,1),'b68d80',HEAD,'eye',n=12)


def head(m):
    def coat(p):
        x,y,z = np.moveaxis(p,-1,0)
        x = abs(x)
        c = mix(COCOA,'cc5020',smooth(1512,1690,y))
        temple = smooth(66,128,x)*smooth(1570,1670,y)
        c = mix(c,'953118',temple)
        blaze = smooth(15,1,abs(x-19-.37*(y-1655)))*smooth(1640,1668,y)*smooth(1725,1684,y)
        c = mix(c,'e47331',blaze*smooth(0,-80,z))
        mask = smooth(1648,1614,y+.007*(x-53)**2)*smooth(0,-95,z)
        c = mix(c,'68251a',mask)
        stripe = smooth(24,7,x+.6*(y-1596))*smooth(-90,-132,z)*smooth(1570,1594,y)*smooth(1616,1597,y)
        cheek = smooth(77,102,x)*smooth(1631,1608,y)*smooth(-20,-79,z)
        return mix(c,MILK,np.maximum(stripe,cheek))
    m.lathe([(1495,4,8,-9),(1504,86,79,-5),(1532,142,111,0),
             (1573,166,135,2),(1610,155,140,4),(1654,138,133,6),
             (1696,102,107,9),(1721,61,73,10),(1732,1,1,12)],coat,HEAD,'fur',n=128,sub=9)
    for s in (-1,1):
        ear(m,s)
        eyes(m,s)
        # Layered cheek fans wrap the temples into the nape.
        for i in range(6):
            y = 1642-21*i
            m.tube([(s*108,y+14,4),(s*137,y,5),(s*160,y-10,7),
                    (s*(171+12*np.sin(i*.8)),y-6-i*4,11)],
                   [26,36,21,.1],mix('dd6324','862b1a',i/5),HEAD,'fur',up=Z,flat=.78,n=14)
        m.lathe([(1506,1,1,-57,s*124),(1519,39,29,-56,s*118),
                 (1545,49,40,-62,s*118),(1572,48,41,-73,s*113),
                 (1598,38,31,-87,s*104),(1618,1,1,-103,s*89)],
                lambda p: mix('f5cda8',SNOW,smooth(1510,1580,p[...,1])),HEAD,'fur',n=32)
        for i in range(6):
            y = 1606-i*10
            col = mix(SNOW,'f2cca8',i/10)
            m.tube([(s*(72+abs(i-3)*2),y+6,-114+i*3),(s*111,y,-101+i*2),
                    (s*(135+i*2),y-11,-92+i*2),(s*(165+10*np.sin(i*.55)),y-21+i,-61)],
                   [.1,10,10,.1],col,HEAD,'fur',n=12,up=Y,flat=1.16)
        for i in range(10):
            t = i/9
            x = 86+62*t
            y = 1518+16*(2*t-1)**2
            z = -88+15*t**2
            m.tube([(s*x,y+32,z+19),(s*(x+4),y+14,z),
                    (s*(x+10),y+2,z+5),(s*(x+17),y-15+4*np.sin(i*3),z+10)],
                   [3,9,7,.1],mix('ffedd6','eab48a',.42*t),HEAD,'fur',n=10)
        # Fine locks catch the light across the edge of each larger marking.
        for i in range(8):
            t = i/12
            y = 1609-69*t
            x = 76+11*t
            z = -117+19*t
            m.tube([(s*x,y,z+6),(s*(x+18),y-3,z-3),
                    (s*(x+37),y-9,z-2),(s*(x+56+6*np.sin(i*2)),y-18,z+5)],
                   [.1,4.8,4,.07],mix('fff2da','f6cfaa',t),HEAD,'fur',n=8)
        for i in range(4):
            m.tube([(s*54,1635-i*17,104),(s*96,1629-i*19,93),
                    (s*135,1612-i*21,76),(s*164,1605-i*24,46)],
                   [13,25,18,.2],mix(RED,'aa3f1b',i/4),HEAD,'fur',n=12)
    for i in range(5):
        x = i*17-38
        m.tube([(x,1689,-57),(x+8,1714,-51),(x+19,1729-abs(i-2)*5,-35),
                (x+52,1747-abs(i-2)*7,-18)],[10,15,10,.1],
               mix('df6021','b93816',i/6),HEAD,'fur',n=12)
    muzzle(m)


def tail(m):
    # Band boundaries follow cross sections even around the upturned tip.
    line = spline([(0,910,70,42),(0,817,181,67),(0,708,263,84),(0,622,367,99),
                   (0,588,459,103),(0,604,575,94),(0,655,665,73),
                   (0,702,708,42),(0,740,726,.4)],12)
    def stripe(p):
        u = np.linspace(0,1,len(p))[:,None]
        a = np.linspace(0,TAU,p.shape[1],endpoint=False)
        t = u+.009*np.sin(7*a+22*u)+.004*np.cos(13*a)
        return mix('862e1a','ef782f',smooth(-.32,.32,np.cos(9*pi*t)))
    m.tube(line[:,:3],line[:,3],stripe,rig.chain(2,('Tail',257,110),
           ('TailMid',458,105),'TailTip'),'fur',up=X,sub=1,n=42)


def suit(m):
    coat = body.jacket(m,MILK,broad=.79,chest=13,skin=None)
    m.lathe([(1388,87,76),(1450,84,81),(1500,91,90),(1540,106,99)],
            '51241e',rig.neck,'fur')
    for s in (-1,1):
        def panel(rows,tint,d,mat='ceramic'):
            p = coat.panel([(y,s*a,s*b) for y,a,b in rows],tint,mat,outset=d)
            for edge in [p[:,0],p[:,-1]]:
                m.tube(edge,2.7,BRASS,rig.trunk,'metal',sub=1,n=7)
            return p
        panel([(975,.78,2.24),(1100,.73,2.45),(1210,.66,2.39),
               (1330,.83,2.26),(1404,1.08,2.17)],HONEY,4)
        p = panel([(1180,0,.62),(1265,0,.64),(1370,0,.46),(1425,0,.29)],'ffeed7',6)
        m.tube(p[0],3.4,'c18c57',rig.trunk,'leather',sub=1)
        panel([(1132,1.58,1.91),(1190,1.02,1.31),(1273,.73,1.04),
               (1366,.68,1.02),(1418,.99,1.38)],HIDE,11,'leather')
        panel([(1132,1.58,1.91),(1190,1.95,2.23),(1280,2.03,2.34),
               (1366,2.02,2.36),(1418,1.76,2.15)],HIDE,11,'leather')
        for y,a in [(1307,.84),(1202,1.09)]:
            center = coat.at(y,s*a,17)
            rot = rotation(Y,-s*a)
            m.box(center,(64,46,16),BRASS,rig.trunk,bevel=6,rot=rot)
            m.box(center-rot@Z*8,(45,28,8),HIDE,rig.trunk,'leather',rot=rot)
        rot = rotation(Y,-s*1.25)
        center = coat.at(980,s*1.25,24)
        m.box(center,(94,114,49),HIDE,'Pelvis','leather',bevel=12,rot=rot)
        m.box(center+Y*22-rot@Z*23,(92,60,14),'74504a','Pelvis','leather',bevel=6,rot=rot)
        m.disk(center+Y*10-rot@Z*30,-rot@Z,10,6,BRASS,'Pelvis')
    coat.badge(angle=.30,size=.88,outset=14)
    coat.belt(color=HIDE,buckle=BRASS)
    for y,r,w,c,mat in [(1444,121,54,HIDE,'leather'),(1420,126,11,BRASS,'metal'),
                        (1468,126,10,BRASS,'metal'),(1444,124,8,AQUA,'light')]:
        m.lathe([(y-w/2,r-5,r-12),(y-w/2+3,r,r-7),(y+w/2-3,r,r-7),
                 (y+w/2,r-5,r-12)],c,'Chest',mat,n=48,sub=1)
    m.lathe([(1466,124,117),(1472,121,114),(1472,80,74)],HIDE,'Chest','leather',sub=1)
    for d,w,h,c,mat in [(118,104,43,BRASS,'metal'),(126,86,31,HIDE,'leather'),
                        (131,65,13,AQUA,'light')]:
        m.box((0,1444,-d),(w,h,13),c,'Chest',mat,bevel=6)

    body.hands(m,HIDE,'53312b')
    for s in (-1,1):
        def folds(p,t):
            y = p[...,1]
            d = np.zeros_like(y)
            for h,tilt,depth in [(1050,13,6),(1104,-20,9),(1141,18,8),(1201,-22,5),(1250,15,4)]:
                u = (y-h-tilt*s*np.sin(t)-8*np.cos(2*t))/13
                d += depth*(np.exp(-u*u)-.8*np.exp(-(u+1.35)**2))
            return p+np.stack((d*np.sin(t),0*d,-d*np.cos(t)),-1)
        body.sleeve(m,s,[(825,36),(870,59),(889,66),(920,66),(986,74),(1021,71),
                         (1059,77),(1080,73),(1113,74),(1153,78),(1190,85),(1240,87),
                         (1280,90),(1340,87),(1380,77),(1410,53),(1428,9)],
                    MILK,n=40,sub=6,deform=folds)
        body.cuff(m,s,874,65,10,BRASS)
        body.sleeve(m,s,[(815,30),(820,53),(830,64),(860,64),(875,61)],HIDE,'leather')
        body.cuff(m,s,835,65,9,BRASS)
        body.sleeve(m,s,[(897,70),(914,75),(990,83),(1021,76)],HONEY,
                    'ceramic',start=s*1.45-1.11,span=2.22)
        for y,r in [(900,72),(1018,79)]:
            body.cuff(m,s,y,r,12,BRASS)
        joint = 'UpperArm'+rig.side(s)
        p = body.pauldron(m,s,HONEY,width=119,depth=117,height=97,edge=MILK)
        m.tube(p[1],3,BRASS,joint,'metal',sub=1,closed=True)
        # Flush shoulder lamp. The outer trim sinks into the cap at both ends.
        path = spline(p[3:8,5*s],4)
        normal = (path-[s*201,1363,0])/110
        for inset,offset,c,w,mat in [(0,0,BRASS,16,'metal'),(1,2,HIDE,13,'leather'),
                                    (2,4,AQUA,8,'light')]:
            arc = (path+normal*offset)[inset:len(path)-inset]
            radii = np.full(len(arc),w,dtype=float)
            radii[[0,-1]] = .2
            radii[[1,-2]] *= .85
            m.tube(arc,radii/3.5,c,joint,mat,n=16,sub=2,up=normal[inset],flat=3.5)
    coat.panel([(838,-pi,pi),(874,-pi,pi),(923,-pi,pi),(970,-pi,pi),(981,-pi,pi)],
               '553736','cloth',outset=2,n=56,sub=4)
    body.trousers(m,'553736',HONEY,boot=HIDE,trim=BRASS,armor=MILK,bulk=1.02)
    for s in (-1,1):
        bone = rig.leg(s)
        shin = 'Shin'+rig.side(s)
        toe = rig.chain(2,('Toe'+rig.side(s),-110,35),'Foot'+rig.side(s))
        # Layered toe shield and raised rib over the shin.
        m.lathe([(37,64,78,-119,s*118),(47,65,79,-119,s*118),
                 (78,59,68,-124,s*118),(97,47,51,-119,s*118),(109,1,1,-113,s*118)],
                MILK,toe,'ceramic',n=32)
        m.lathe([(36,65,79,-119,s*118),(40,66,80,-119,s*118),(46,65,79,-119,s*118)],
                BRASS,toe,'metal',n=32,sub=1)
        for side in (-1,1):
            m.tube([(s*116+side*24,180,-77),(s*114+side*39,252,-78),
                    (s*112+side*43,321,-79),(s*110+side*33,347,-82)],
                   [5,8,7,3],BRASS,shin,'metal')
        m.box((s*114,267,-89),(51,111,12),HONEY,shin,'ceramic',bevel=5)
        for y in (237,267,297):
            m.box((s*114,y,-96),(36,8,6),HIDE,shin,'leather',bevel=2)
        m.disk((s*190,329,0),s*X,22,10,BRASS,shin)
        m.disk((s*196,329,0),s*X,14,6,HIDE,shin)
        # Thigh pockets, elastic securing bands and boot gaiters.
        for y,w,d,z,r,h,c in [(678,86,103,-16,3,33,HIDE),(687,86,103,-16,4,5,BRASS),
                               (196,64,82,1,1,70,HIDE),(353,82,96,3,1,15,HIDE)]:
            m.lathe([(u,w+dr,d+dr,z,s*(118-(u-99)*.029))
                     for u,dr in [(y-h/2,0),(y-h/2+2,r),(y+h/2-2,r),(y+h/2,0)]],
                    c,bone,'metal' if c==BRASS else 'leather',n=28,sub=1)
        rot = rotation(Y,-s*.98)
        center = np.array([s*171,724,-72])
        m.box(center,(99,134,39),HIDE,bone,'leather',bevel=13,rot=rot)
        m.box(center+Y*32-rot@Z*19,(96,64,13),'795049',bone,'leather',bevel=6,rot=rot)
        m.box(center+Y*10-rot@Z*25,(34,20,7),BRASS,bone,'metal',bevel=3,rot=rot)


def build(m):
    suit(m)
    tail(m)
    head(m)
