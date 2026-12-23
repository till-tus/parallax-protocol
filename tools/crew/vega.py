"""Vega Rhee • acoustic specialist. Coordinates are in the shared flight rig."""
from math import pi
import numpy as np
import body
import rig
from face import Face
from mesh import X, Y, Z, TAU, rgb, mix, rotation, spline, unit

GOLD = "f5b954"
BRASS = "af612f"
PLUM = "31192c"
WINE = "661831"
ROSE = "872049"
IVORY = "ffe7ca"
LEATHER = "30202f"
GLOW = "ff512a"
SKIN = "663e2e"
HEAD = "Head"


def braid(m, controls, radius, color, bone=HEAD, bands=(), sub=6):
    """Twisted double lobes with undercut valleys and fine strand highlights."""
    path = spline(controls, sub)
    d = np.r_[0., np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    r = np.interp(d/d[-1], np.linspace(0, 1, len(radius)), radius)
    phase = (d / max(radius) * 2.45)[:, None]
    a = np.linspace(0, TAU, 12, endpoint=False)
    strands = 2*a + phase
    groove = (.5-.5*np.cos(strands))**3
    lift = 1.05-.23*groove+.049*np.sin(3*strands+.6)
    tint = rgb(color)*(1.02-.31*groove+.065*np.cos(5*a+2*phase))[..., None]
    if bone == HEAD or (isinstance(bone,dict) and 'LockR' in bone):
        root = rgb("362026")*(1.12-.4*groove)[...,None]
        tint = mix(root,tint,rig.smooth(12,56,d[:,None]+4*np.cos(strands)))
    m.tube(path, r, tint, bone, "hair", n=12, sub=1, caps=False,
           deform=lambda p,t: path[:, None]+(p-path[:, None])*lift[..., None])
    for index in (0,-1):
        if r[index] > 1:
            m.ball(path[index], r[index]*.94, tint[index].mean(axis=0), bone, "hair", n=8)
    for fraction in bands:
        i = np.clip(np.searchsorted(d, d[-1]*fraction), 1, len(d)-2)
        axis = unit(path[i+1]-path[i-1])
        w = r[i]*(.46+.21*np.sin(17*fraction))
        m.disk(path[i], axis, r[i]*1.09, w*2, GOLD, bone, bevel=1.6, n=16)
        for k in (-1, 1):
            m.ring(path[i]+axis*w*k*.72, axis, r[i]*1.085, .9, BRASS, bone, n=16, m=5)


def hair(m, face):
    # Scalloped hairline and closely cropped roots underneath the plaits.
    t = np.linspace(0, TAU, 72, endpoint=False)
    base = 1611+92*np.cos(t)-9*np.cos(4*t)+3*np.sin(8*t)
    y = base+(1762-base)*np.linspace(0, 1, 19)[:, None]
    w, d, c = face.dimensions(y)
    x = w*np.sin(t)
    z = np.where(np.cos(t)>0, face.z(x,y), c-d*np.cos(t))
    pad = 1.4+6*rig.smooth(0, 23, y-base)+1.4*np.sin(36*t+.04*y)
    p = np.stack((x+pad*np.sin(t), y, z-pad*np.cos(t)), -1)
    m.grid(p, mix("311b22", "563236", .5+.47*np.sin(25*t+.047*y)), HEAD, "hair", wrap=True)

    # A chignon of overlapping coiled ropes, tied high behind the head.
    bun = {HEAD:.62, "Hair":.38}
    m.ball((0,1738,139), (110,100,100), "b08a72", bun, "hair", n=28)
    colors = ("ffead3","eacaad","fff1dc","f7dbc3")
    for j in range(-4,5):
        a = np.linspace(-.97, 4.77, 65)
        size = np.sqrt(1-(j*.217)**2)
        path = np.stack((j*27+13*np.sin(2*a+j),1739+size*103*np.cos(a),
                         137+size*103*np.sin(a)), -1)
        path = (path-[0,1739,137])@rotation(Z,.32).T+[0,1739,137]
        braid(m,path,[8,19,19,18,8],colors[j%4],bun,(.48,) if j in (-3,1) else (),1)
    for s in (-1,1):
        for j in range(2):
            a = np.linspace(-1.6, 4.5, 50)
            path = np.stack((s*(88+20*j+26*np.sin(a)),1736+(100-28*j)*np.cos(a),
                             140+(100-24*j)*np.sin(a)), -1)
            braid(m,path,[7,16,19,16,7],colors[2-j],bun,(.3,) if j else (),1)
        # Tight finishing coils over the two ends of the bun.
        a = np.linspace(-1.3, 7.5, 65)
        size = np.linspace(72,10,65)
        path = np.stack((s*(115+23*np.sin(np.linspace(0,2.1,65))),1737+size*np.cos(a),
                         141+size*np.sin(a)), -1)
        braid(m,path,[14,18,17,14,2],colors[2],bun,(.4,),1)
        braid(m,[(s*86,1641,-47),(s*102,1656,-48),(s*111,1661,-38),(s*119,1687,-12),
                 (s*116,1712,35),(s*106,1730,86),(s*86,1750,122)],
              [3,9,10,11,13,14,10],colors[0],bands=(.43,))
        # Gathered rows fan out from the part to the nape.
        for j in range(5):
            angle = s*(.098+.228*j+.017*np.sin(3*j+s))
            root = np.interp(angle%TAU,t,base)+3
            def anchor(dy,pad):
                y = root+dy
                x = face.dimensions(y)[0]*np.sin(angle)
                return face.at(x,y)+pad*np.array([np.sin(angle),0,-np.cos(angle)])
            x = 6+21*j
            path = [anchor(-2,-7),anchor(7,3),anchor(19,10),
                    (s*(x+6),1735-2.7*j*j,-84+2.7*j*j),
                    (s*(x+15),1762-3.1*j*j,-43+2*j*j),
                    (s*(x+15),1777-3.3*j*j,9+1.6*j*j),
                    (s*(x+12),1779-3*j*j,61),
                    (s*x*.83,1774-2*j*j,112)]
            wraps = {(1,1):(.29,),(-1,2):(.25,.32),(1,4):(.35,),(-1,4):(.41,)}
            braid(m,path,[3,10,13,14,15,16,16,10],colors[(j+s)%4],
                  bands=wraps.get((s,j),()),sub=5)
        for j in range(4):
            path = [(s*(99-j*15),1644-j*28,-31+j*29),
                    (s*(112-j*13),1653-j*26,13+j*28),
                    (s*(109-j*10),1678-j*23,60+j*23),
                    (s*(94-j*8),1708-j*20,94+j*20),
                    (s*70,1730-j*20,135+j*9)]
            braid(m,path,[5,12,15,16,8],colors[j],sub=5)
    braid(m,[(11,1699,-93),(20,1716,-106),(47,1734,-101),(78,1716,-92),(92,1684,-81),
             (99,1650,-63),(101,1627,-53)], [3,12,14,11,8,4,.2], IVORY,
          {HEAD:.82,"LockR":.18},(.63,),8)


def headset(m):
    # Padded headband crosses the gathered hair just ahead of the bun.
    a = np.linspace(-pi/2,pi/2,32)
    path = np.stack((125*np.sin(a),1620+177*np.cos(a),30+20*np.cos(a)), -1)
    m.tube(path,19,LEATHER,HEAD,"leather",up=Z,flat=.38,sub=1)
    for k in (-1,1):
        m.tube(path+Z*k*16,3,GOLD,HEAD,"metal",sub=1,n=7)
    for s in (-1,1):
        axis = s*X
        center = np.array([s*112,1589,-3])
        for offset, r, depth, shade, mat in (
            (-4,58,27,LEATHER,"leather"), (11,55,17,PLUM,"ceramic"),
            (20,54,9,GOLD,"metal"), (26,48,8,BRASS,"metal"),
            (31,43,9,GOLD,"metal"),(36,36,6,LEATHER,"glass"),
            (40,25,5,ROSE,"metal"),(43,20,5,PLUM,"glass")):
            m.disk(center+axis*offset,axis,r,depth,shade,HEAD,mat,n=36,bevel=3)
        for offset,r,width,shade,mat in ((39,30,3.8,GLOW,"light"),(43,20,1.8,GOLD,"metal"),
                                        (24,51,1.6,IVORY,"metal")):
            m.ring(center+axis*offset,axis,r,width,shade,HEAD,mat,n=36)
        for j in range(-2,3):
            h = [5,10,14,8,4][j+2]
            m.tube([center+axis*46+Z*j*5+Y*k*h*.65 for k in (-1,1)],
                   1.25,GLOW,HEAD,"light",sub=1,n=6)
        for k in (-1,1):
            m.disk(center+axis*35+Z*39*k,axis,3,3,BRASS,HEAD,n=10)
        m.box(center+Y*62+Z*26,(18,24,36),GOLD,HEAD,bevel=4,rot=rotation(X,.33))
    pivot = np.array([135,1560,-44])
    m.disk(pivot,X,12,15,GOLD,HEAD,bevel=3)
    m.disk(pivot+8*X,X,7,3,PLUM,HEAD)
    path = [pivot,(131,1540,-66),(108,1516,-102),(75,1509,-129),(46,1510,-143)]
    m.tube(path,4.3,GOLD,HEAD,"metal")
    axis = unit([-1,.03,-.38])
    tip = np.array(path[-1])
    m.disk(tip,axis,8,32,LEATHER,HEAD,"leather",bevel=3)
    m.disk(tip-11*axis,axis,8.5,4,GOLD,HEAD)
    m.disk(tip+14*axis,axis,5,4,PLUM,HEAD)
    m.ball(tip-7.8*Z,2.4,GLOW,HEAD,"light",n=8)

def uniform(m):
    coat = body.jacket(m, PLUM, chest=34, skin=SKIN)
    # A curved lower edge and flared sides on the ivory breastplate.
    for s in (-1,1):
        for rows, shade, finish, offset in (
            ([(996,0,.57),(1100,0,.48),(1175,0,.56),(1220,0,.64)],IVORY,"ceramic",4),
            ([(997,.56,2.12),(1030,.52,1.96),(1074,.51,1.1),(1093,.49,.5)],WINE,"leather",3),
            ([(1151,.72,.74),(1184,.59,1.12),(1237,.66,1.66),(1312,.83,1.36),
              (1362,.81,1.19),(1410,.48,1.22),(1430,.32,1.21)],WINE,"ceramic",4),
            ([(1172,.62,.63),(1199,.15,.65),(1204,0,.68),(1270,0,.8),
              (1327,0,.85),(1355,0,.67),(1376,.44,.49)],IVORY,"ceramic",8),
            ([(1005,2.12,pi),(1117,2.46,pi),(1199,2.32,pi),(1280,1.8,pi),
              (1360,1.73,pi),(1410,1.46,pi),(1431,1.31,pi)],WINE,"ceramic",4)):
            coat.panel([(y,s*a,s*b) for y,a,b in rows],shade,finish,outset=offset,n=16)
        # Moulded flank armor curves under the breastplate.
        edge = [(1151,.72),(1184,1.12),(1237,1.66),(1312,1.36)]
        coat.trim([(y,s*t) for y,t in edge],BRASS,4.5,4)
        coat.trim([(y+8,s*t) for y,t in edge],GOLD,1.7,5)
        for rows,r,depth in (
            ([(994,.57),(1100,.48),(1175,.56)],3.7,5),
            ([(1172,.62),(1220,.71),(1270,.8),(1327,.85),(1355,.67),(1376,.49),
              (1356,.09),(1352,0)],3.3,9),
            ([(1172,.62),(1188,.47),(1200,.26),(1204,0)],3,9),
            ([(1039,.76),(1111,.92),(1151,1.24),(1142,1.67),(1078,1.95),(1035,2.12)],3,4),
            ([(1005,2.12),(1117,2.46),(1199,2.32),(1280,1.8),(1360,1.73),(1410,1.46)],3,5)):
            coat.trim([(y,s*a) for y,a in rows],GOLD,r,depth)
        coat.trim([(y,s*.21) for y in (1020,1100,1192)],"ce9f88",1,5,"cloth")
    coat.trim([(1206,0),(1251,0),(1302,0),(1350,0)],"d5a77f",1.6,9)
    coat.badge(height=1310,angle=.49,size=1.09,outset=15)
    # Floating hip guards flare around the tops of the legs.
    m.lathe([(824,110,96,5),(854,158,121,4),(931,185,126,5),(984,166,116,5),
             (1012,149,101,4)],PLUM,"Pelvis","leather",n=42)
    for s in (-1,1):
        def flare(p,a):
            f = rig.smooth(996,870,p[...,1])
            v = np.sin(2*a)**2*f
            return p+np.stack((s*19*v,22*np.cos(2*a)*f,-20*np.cos(a)*v),-1)
        guard = rig.chain(1,("Thigh"+rig.side(s),913,63),"Pelvis")
        p = m.lathe([(868,208,158,3),(916,205,149,5),(965,186,133,5),(994,161,111,4)],
                    WINE,guard,"ceramic",start=.52 if s>0 else -pi+.42,span=pi-.94,n=25,
                    deform=flare)
        inner = p*[.955,1,.945]
        m.grid(inner,PLUM,guard,"leather",flip=True)
        for line,lining in ((p[0],inner[0]),(p[:,0],inner[:,0]),(p[:,-1],inner[:,-1])):
            m.tube((line+lining)*.5,5.5,BRASS,guard,"metal",sub=1,n=8)
        m.tube(p[1],1.9,GOLD,guard,"metal",sub=1,n=7)
        for path in (p[0],p[:,0],p[:,-1]):
            m.tube(path,3,GOLD,guard,"metal",sub=1,n=7)
    coat.belt(1007,54,LEATHER,GOLD)
    for t in (1.13, -1.6):
        rot = rotation(Y,-t)
        for y,offset,size,shade,finish in (
            (974,19,(81,111,46),LEATHER,"leather"), (1002,42,(79,50,12),WINE,"leather"),
            (981,50,(27,21,6),GOLD,"metal")):
            m.box(coat.at(y,t,offset),size,shade,"Pelvis",finish,rot=rot,bevel=5)
    # Rear resonance unit, with a ceramic housing and level bars.
    for y,offset,size,shade,mat in (
        (1294,10,(139,169,36),PLUM,"leather"), (1297,26,(124,152,28),GOLD,"metal"),
        (1297,34,(115,143,22),IVORY,"ceramic"), (1299,46,(87,103,10),LEATHER,"glass")):
        m.box(coat.at(y,pi,offset),size,shade,"Chest",mat,bevel=12)
    for i,h in enumerate((16,37,25,71,44,55,22)):
        m.box(coat.at(1299,pi,53)+X*(i-3)*10,(5,h,4),GLOW,"Chest","light")

    # Open flared, lined mandarin collar. Match the raised rim on both sides.
    for s in (-1,1):
        for off,shade,flip in ((-9,LEATHER,True),(0,WINE,False)):
            u = np.linspace(0,1,10)[:,None]
            t = .20+(pi-.20)*np.linspace(0,1,34)
            a = t+.16*u*(1-t/pi)
            p = np.stack((s*(84+25*u+off)*np.sin(a),1372+u*(113-22*np.cos(a))+24*(1-np.cos(a))*(1-u),
                          6-(95+6*u+off)*np.cos(a)), -1)
            m.grid(p,shade,"Chest","leather" if flip else "ceramic",flip=(s<0)^flip)
            if not flip:
                m.tube(np.concatenate((p[:-1,0],p[-1])),6.6,GOLD,"Chest","metal",sub=1)
                m.tube(p[-1]-Y*8,2.2,BRASS,"Chest","metal",sub=1)
                m.tube(p[7,2:9],6,PLUM,"Chest","ceramic",sub=1)
                m.tube(p[7,2:9]+[s*3,0,-4],3.4,GLOW,"Chest","light",sub=1)


def greaves(m,s):
    shin = "Shin"+rig.side(s)
    # Tapered, convex shell with a flared lip over the boot.
    def sculpt(p,a):
        y = p[...,1]
        p[...,1] += (19*rig.smooth(300,392,y)-15*rig.smooth(200,114,y))*np.cos(a*2)
        p[...,2] -= 6*np.cos(a)**6
        return p
    plate = m.lathe([[122,57,79,0,s*117],[162,61,87,0,s*116],[229,68,99,1,s*114],
                     [315,79,108,3,s*112],[369,83,106,4,s*110],[393,81,97,3,s*110]],
                    ROSE,shin,"ceramic",start=-1.24,span=2.48,n=21,deform=sculpt)
    for line in (plate[:,0],plate[:,-1],plate[0],plate[-1]):
        m.tube(line,4.2,GOLD,shin,"metal",n=7,sub=1)
    m.tube(plate[-3],3,PLUM,shin,"leather",n=6,sub=1)
    inset = plate[2:-2,7:14].copy()
    inset[...,2] -= 3
    m.grid(inset,IVORY,shin,"ceramic")
    for line in (inset[:,0],inset[:,-1]):
        m.tube(line,2.4,GOLD,shin,"metal",n=6,sub=1)
    m.tube(inset[3:-1,3],3.7,WINE,shin,"ceramic",n=7,sub=1)
    m.tube(inset[-5:-1,3]-Z*3,1.9,GLOW,shin,"light",n=6,sub=1)
    toe = rig.chain(2,("Toe"+rig.side(s),-110,35),"Foot"+rig.side(s))
    for j in range(2):
        t = np.linspace(-1.41,1.41,17)
        line = np.stack((s*118+64*np.sin(t),54+(63+8*j)*np.cos(t),-107+29*j+9*np.cos(t)), -1)
        m.tube(line,9,WINE,toe,"leather",sub=1,n=8)
        m.tube(line+Y*8,2,GOLD,toe,"metal",sub=1,n=6)


def limbs(m):
    body.hands(m,LEATHER,"392837",plate=PLUM,trim=GOLD)
    body.trousers(m,PLUM,WINE,boot=LEATHER,trim=GOLD,armor=IVORY,bulk=.96)
    for s in (-1,1):
        end = rig.side(s)
        body.sleeve(m,s,[(822,35),(853,46),(955,59),(1037,61),(1077,56),
                        (1094,62),(1114,57),(1144,66),(1250,76),(1332,76),(1390,62),(1421,8)],PLUM)
        greaves(m,s)
        body.sleeve(m,s,[(1150,62),(1156,72),(1170,74),(1191,76),(1200,73),
                         (1211,77),(1260,81),(1342,80),(1400,54)],WINE,"leather")
        for y,r,width,color in ((842,48,25,LEATHER),(856,50,12,GOLD),(1157,76,11,PLUM)):
            body.cuff(m,s,y,r,width,color,"leather" if color==LEATHER else "metal")
        sleeve = body.sleeve(m,s,[(1178,82),(1190,85),(1240,91),(1292,92),(1342,89)],
                             ROSE,"ceramic",start=s*pi/2-1.11,span=2.22,n=17,
                             deform=lambda p,a:p+Y*(np.cos(2*a)*13)[...,None])
        for path in (sleeve[0],sleeve[:,0],sleeve[:,-1]):
            m.tube(path,3.8,BRASS,rig.arm(s),"metal",n=7,sub=1)
        m.tube(sleeve[2],2.2,GOLD,rig.arm(s),"metal",n=7,sub=1)
        for j in (5,11):
            m.tube(sleeve[2:,j],2,PLUM,rig.arm(s),"leather",n=6,sub=1)
        bracer = body.sleeve(m,s,[(862,49),(895,57),(960,67),(1017,77),(1042,82),(1051,80)],
                             ROSE,"ceramic",start=s*1.57-2.37,span=4.74,
                             deform=lambda p,a:p+Y*(np.sin(a)*s*15)[...,None])
        for path in (bracer[:,0],bracer[:,-1],bracer[-1]):
            m.tube(path,4.4,GOLD,rig.arm(s),"metal",n=7,sub=1)
        m.tube(bracer[-3],3,PLUM,rig.arm(s),"leather",n=6,sub=1)
        # Recessed gold-rimmed channel in the outer vambrace.
        channel = bracer[2:-3,12:14].mean(axis=1)
        m.tube(channel,7,PLUM,rig.arm(s),"leather",sub=1)
        m.tube(channel+X*s*5,3.8,GOLD,rig.arm(s),"metal",sub=1)
        m.tube(channel[-5:]+X*s*8,2,GLOW,rig.arm(s),"light",sub=1)
        cap = body.pauldron(m,s,ROSE,width=111,depth=115,height=99,fall=.45)
        joint = "UpperArm"+end
        center = np.array([s*201,1363,0])
        for row,rad,shade in ((1,4,BRASS),(2,1.6,GOLD)):
            m.tube(cap[row],rad,shade,joint,"metal",n=7,sub=1,closed=True)
        path = np.concatenate((cap[:,0],cap[-2::-1,16]))
        m.tube(path,4,PLUM,joint,"leather",sub=1,n=7)
        m.tube(path+unit(path-center)*3,2,GOLD,joint,"metal",sub=1,n=7)
        for j in (2*s,14*s):
            rivet = cap[2,j]
            m.disk(rivet,unit(rivet-center),4.3,5,GOLD,joint,n=12)
        k = 8*s
        m.tube(cap[3,k-2:k+3],5,PLUM,joint,"glass",sub=1)
        m.tube(cap[3,k-2:k+3]+s*4*X,3,GLOW,joint,"light",sub=1)
        # Reprise the acoustic rings on knee hinges and boot heels.
        shin = "Shin"+end
        for y,x,z,r in ((499,164,-40,26),(123,169,4,19)):
            pos = np.array([s*x,y,z])
            m.disk(pos,s*X,r,14,GOLD,shin,n=18)
            m.disk(pos+s*X*8,s*X,r-5,6,WINE,shin,n=18)
        for y,z in ((190,70),(336,87)):
            m.box([s*110,y,z-4],(53,16,19),WINE,shin,"ceramic",bevel=4)
            m.box([s*110,y,z+6],(33,5,3),GLOW,shin,"light")
        # Outer thigh quilting runs between the knee and the hip guard.
        rows = [(576,72,86,-21),(642,79,94,-19),(754,89,108,-11),(866,94,117,-2)]
        panel = m.lathe([[y,w,d,z,s*(118-(y-99)*.029)] for y,w,d,z in rows],
                        WINE,rig.leg(s),"leather",n=12,sub=3,start=s*pi/2-.62,span=1.24)
        for path in (panel[:,0],panel[:,-1],panel[0]):
            m.tube(path,2.4,LEATHER,rig.leg(s),"leather",n=6,sub=1)
        for i in (3,5):
            m.tube(panel[i],2,ROSE,rig.leg(s),"ceramic",n=7,sub=1)
        m.tube(panel[:,5]+s*X*1.8,2.7,GOLD,rig.leg(s),"metal",sub=1,n=7)


class VegaFace(Face):
    def mouth(self):
        # A shallow arch, fuller rolled lower lip and shaded corners.
        u = np.linspace(-1,1,51)
        x = u*41
        w = np.maximum(0,1-u*u)
        line = 1542+8.2*u*u+1.4*u
        high = line+3.8*w**.65
        low = line-8.3*w**.62
        bow = np.exp(-((abs(u)-.28)/.18)**2)
        top = high+(7.1+2*bow)*w**.68
        bottom = low-9.2*w**.7
        v = np.linspace(0,1,9)[:,None]
        for a,b,color,amount in ((bottom,low,"a54c46",6.4),(high,top,"63252a",5.2)):
            pad = (1+amount*np.sin(v*pi)**.65)*w+.8
            tint = rgb(color)*(.82+.18*np.sin(v*pi))[...,None]
            self.m.grid(self.at(x,a+(b-a)*v,pad),tint,HEAD,"mouth")
        self.m.grid(self.at(x,low+(high-low)*v,1.52),"431821",HEAD,"ink")
        u = np.linspace(-.9,.9,45)
        x = u*41
        w = 1-u*u
        high = 1542+8.2*u*u+1.4*u+3.8*w**.65
        teeth = high-7.9*v*w**.58
        tint = mix("fff2db","713633",.8*(abs(u)/.9)**3+.16*(1-v))
        self.m.grid(self.at(x,teeth,1.93),tint,HEAD,"eye",flip=True)
        x = np.linspace(-14,12,12)
        self.m.tube(self.at(x,1529+11*(x/41)**2,8.5),.44,"d38472",HEAD,"mouth",n=5,sub=1)


def build(m):
    face = VegaFace(m,skin=SKIN,iris="813c1b",brow="27151a",
                width=1.02,jaw=1.03,nose=1.17,eyes=1.04,tilt=1.28,freckles=23,
                arch=1.37,lashes=1.72)
    for s in (-1,1):
        # Taper the corners into short smile creases.
        x = np.array([38,40,41.5,42.5,42])*s
        y = 1550.2+s*1.4+np.array([-1,0,1,2.4,4])
        m.tube(face.at(x,y,1.15),[.25,1,.8,.42,.04],"472227",HEAD,"mouth",n=7)
    hair(m,face)
    headset(m)
    uniform(m)
    limbs(m)
