"""Lumi Bell • polar research suit and windblown copper ringlets."""
from math import pi, sin, cos
import numpy as np
import body
import rig
from face import Face, lock
from mesh import X, Y, Z, rgb, rotation, TAU, unit

SKIN = "f7b190"
BLUE, ICE, SEAM = "87a9ce", "b0cee5", "577395"
INK, SHELL, GLOVE = "222135", "394d71", "3c3043"
GOLD, CREAM, LAMP = "f4b755", "f7e7d6", "63ecff"


def portrait(m):
    face = Face(m, skin=SKIN, iris="3186b8", brow="632e22", lips="cc5141",
                width=1.02, jaw=.97, nose=1.04, eyes=1.11, tilt=.85, arch=.98,
                smile=1.29, grin=.92, asym=.16, freckles=97, lashes=1.21)
    # Fine enamel separations follow the smiling arc of the teeth.
    for x in (-30,-21,-11,0,11,21,30):
        u = x/(36+7*face.grin)
        h = face.grin*(1-u*u)
        top = 1543+face.smile*(u*u*10-1)+face.asym*u*6+5*h
        y = top-h*np.array([1,5,9.7])
        m.tube(face.at(x,y,2.02),[.04,.17,.48],"dbb5a2","Head","eye",n=5,sub=2)
    for s in (-1, 1):
        m.tube(face.at(s*np.array([39,43,46,46.6]), np.array([1551,1555,1559,1562])+s),
               [.1,1.15,.84,.05],"aa5444","Head","mouth",n=6)
        m.ball([s*105,1568,-14],7,GOLD,"Head","metal",n=10)
    # The dark inner volume is recessed behind individually swept waves.
    m.lathe([(1494,17,14,87),(1519,101,63,80),(1572,144,105,66),
             (1641,137,123,45),(1697,117,127,7),(1748,91,101,4),
             (1776,51,58,1),(1782,1,1,1)],"712918","Head","hair",
             deform=lambda p,a: p+Z*(55*rig.smooth(1701,1663,p[...,1])
                                       *rig.smooth(.18,.9,np.cos(a)))[...,None])
    def curl(points, sizes, color, bone="Head", front=True, twist=.6):
        ring = lock(m, points, sizes, rgb(color)*[.70,.63,.66], bone, flat=.82, up=X if front else None,
                    twist=twist,n=18 if front else 12,sub=4 if front else 3,strands=4,shine=.36)
        if front:
            # Fine warm filaments painted along the cambers of the waves.
            for j in (3, 10):
                pts = ring[1:-1,j]
                rad = np.sin(np.linspace(.01,pi-.01,len(pts)))**.6
                m.tube(pts,rad*(1.15 if j==3 else .81),"c36b35",bone,"hair",n=5,sub=1)
    rng = np.random.default_rng(2026)
    for t in np.linspace(1.7,TAU-1.7,6):
        radial = X*sin(t)-Z*cos(t)
        tangent = X*cos(t)+Z*sin(t)
        path = [Y*y+radial*r+tangent*d+Z*10 for y,r,d in
                [(1750,80,0),(1717,147,14),(1671,176,-18),(1620,185,12),
                 (1596,194,20),(1560,168,-6),(1556,150,-28),(1577,152,-16)]]
        lock(m,path,[4,12,16,14,12,9,5,.1],"893818",
             rig.chain(1,("HairTip",1540,70),("Hair",1681,85),"Head"),
             flat=.76,n=12,sub=4,twist=1.6)
    for i,t in enumerate(np.linspace(1.16,TAU-1.16,15)):
        phase = i*1.95
        radial = X*sin(t)-Z*cos(t)
        tangent = X*cos(t)+Z*sin(t)
        pts = []
        for j,(y,r) in enumerate([(1763,9),(1767,63),(1732,106),(1695,126),
                                   (1650,151),(1612,158),(1574,155),(1544,130),
                                   (1534,105),(1550,97)]):
            a = phase+j*1.93
            pts.append(Y*(y+rng.uniform(-11,11))+radial*(r+15*sin(a))
                       +tangent*(19*cos(a))+Z*10)
        hair = rig.chain(1,("HairTip",1540,70),("Hair",1681,85),"Head")
        curl(pts,[6,31,34,32,34,34,30,22,12,.4],
             ("9e3919","cf5d2f","682317","bb5326")[i%4],hair,False,1.8)
    for s in (-1,1):
        def wave(points, sizes, tint, weight=.72):
            def bounce(p):
                w = weight*rig.smooth(1750,1550,p[...,1])
                return {"Head":1-w,"Lock"+rig.side(s):w}
            p = np.array(points,float)*[s,1,1]
            p[:,1] += (s-1)*np.sin(np.arange(len(p)))*6
            wave_color = tint if s>0 else rgb(tint)*.94
            curl(p,sizes,wave_color,bounce,True,s*1.2)
        wave([(0,1748,-62),(78,1746,-72),(120,1706,-59),(135,1663,-54),
              (175,1630,-44),(166,1590,-62),(145,1573,-57),(153,1546,-37),
              (179,1558,-40),(176,1573,-48)],
             [11,33,33,29,30,27,19,15,9,.2],"b84b21")
        wave([(8,1738,-77),(63,1726,-107),(108,1697,-84),(118,1652,-85),
              (148,1613,-99),(136,1582,-97),(102,1552,-80),(111,1525,-61),
              (136,1527,-66),(137,1541,-71),(124,1543,-77)],
             [15,34,29,26,27,23,21,16,12,7,.2],"832f18")
        wave([(15,1730,-97),(55,1717,-114),(95,1688,-107),(94,1641,-95),
              (112,1605,-91),(107,1578,-95),(86,1566,-81),(83,1546,-75),
              (98,1540,-78),(100,1552,-84)],
             [8,24,20,14,16,14,12,10,7,.3],"c75422")
        wave([(46,1754,-40),(110,1743,-46),(133,1704,-61),(166,1694,-39),
              (181,1668,-37),(206,1635,-13),(202,1609,-2),(184,1598,4)],
             [4,13,12,9,7,5,3,.1],"d96529")
    # Uneven rolled fringe, cowlick and loose tips.
    for i in range(5):
        x = i*25-51
        y = 1669+.005*x*x+6*sin(2*i)
        z = -124+.0028*x*x
        curl([(15,1756,-69),(x*.6+13,1749,-105),(x+12,1720,z),
              (x,1693,z-3),(x+3,y,z+6),(x+15,y+3,z+11),(x+16,y+14,z+9)],
             [7,20,23,19,12,6,.1],("8c341b","cf5f28","b0441a")[i%3])
    curl([(2,1731,-106),(45,1753,-87),(79,1790,-57),(64,1820,-46),
          (35,1821,-39),(30,1809,-42),(41,1808,-46)],
         [8,16,12,7,4,2,.1],"c75b20")
    curl([(2,1731,-109),(-30,1763,-89),(-73,1764,-70),(-113,1727,-70),
          (-149,1724,-58),(-163,1736,-49)],[4,16,15,10,5,.1],"da6528")


def hood(m):
    # Split standing collar, backed by a ribbed navy neck gaiter.
    m.lathe([(1373,88,84),(1439,68,70),(1457,71,71),(1463,68,70),
             (1471,69,67),(1476,58,58)],INK,rig.neck,n=32,sub=2)
    p = m.lathe([(1354,91,99),(1387,95,101),(1437,103,103),(1458,107,105)],
                BLUE,"Chest",n=42,start=.24,span=TAU-.48,
                deform=lambda p,a:p+Y*(38*rig.smooth(1410,1350,p[...,1])
                                         *(-np.cos(a)))[...,None])
    m.grid(p*.96+Y*p[...,1:2]*.04,SEAM,"Chest",flip=True)
    m.tube(p[-1],5,GOLD,"Chest","metal",sub=1)
    for j in (0,-1):
        m.tube(p[:,j],5,GOLD,"Chest","metal",sub=1)
    path = [(57,1385,-100),(114,1431,-83),(187,1463,-43),(212,1475,34),
            (177,1483,113),(96,1471,174),(0,1467,185)]
    pts = np.array(path+ [(-x,y,z) for x,y,z in path[-2::-1]])
    m.tube(pts-Y*36+Z*9,[9,38,53,60,67,72,76,72,67,60,53,38,9],
           lambda p: rgb(BLUE)*(.79+.21*rig.smooth(1368,1440,p[...,1:2])),
           "Chest","cloth",n=28,sub=5)
    for s in (-1,1):
        m.tube([(s*20,1234,176),(s*58,1264,207),(s*104,1319,212),(s*130,1388,197)],
               3,SEAM,"Chest","cloth",n=7)
    m.ball([0,1352,144],[184,124,84],BLUE,"Chest",n=26)
    rng = np.random.default_rng(72)
    # Each tuft sweeps over the hood and hooks back into the fleece.
    fur = m.tube(pts+Y*9,[10,39,50,53,54,55,57,55,54,53,50,39,10],
                 "edd9c4","Chest","fur",n=24,sub=9,up=Y)
    for i in range(3,len(fur)-3,2):
        tangent = unit((fur[i+1]-fur[i-1]).mean(0))
        for j in range((i//2)%2,24,2):
            normal = unit(fur[i,j]-fur[i].mean(0))
            outward = unit(fur[i].mean(0)*[1,0,1])
            if normal[1] < -.43 or (normal@outward < -.38 and normal[1] < .81):
                continue
            across = unit(np.cross(normal,tangent))
            scale = rng.uniform(.78,1.14)*min(1,(min(i,len(fur)-i)+4)/14)
            root = fur[i,j]+tangent*rng.uniform(-6,6)
            bias = rng.uniform(-1.35,1.35)
            axis = unit(across+bias*tangent)
            path = [root+scale*(axis*x+normal*y+tangent*z) for x,y,z in
                    [(-16,-12,0),(-12,1,1),(-4,10,2),(8,12,0),(16,6,-3),(14,-2,-7),(7,-5,-9)]]
            m.tube(path,scale*np.array([6,12,14,13,9,6,.1]),
                   rgb("ffefdc")*rng.uniform(.91,1.06),"Chest","fur",
                   n=6,sub=1,up=tangent,flat=.69,caps=False)


def coat(m):
    starts = {key: len(parts) for key,parts in m.parts.items()}
    c = body.Coat(m,[(842,192,138,2),(852,216,155,2),(897,207,149,3),
                     (972,182,124,3),(1009,157,110,4),(1044,155,109,4),
                     (1061,160,113,4),(1075,149,104,4),(1114,143,101,2),
                     (1176,158,109,2),(1244,189,129,-4),(1300,195,124,1),
                     (1368,202,105,6),(1400,175,94,5),(1433,81,69,3),
                     (1440,58,56,1)],24)
    c.shell(BLUE)
    lining = c.at(c.rows[c.rows[:,0] < 990, :1],np.linspace(0,TAU,48,endpoint=False),-1)
    m.grid(lining,SEAM,rig.trunk,"cloth",wrap=True,flip=True)
    for y,tint,r in [(850,SEAM,6),(861,ICE,2)]:
        c.trim([(y,t) for t in np.linspace(-pi,pi,26)],tint,r,3,"cloth")
    m.lathe([(1396,69,64,7),(1462,57,58,8),(1497,54,57,8),(1544,65,66,2)],
            rgb(SKIN)*.83,rig.neck,"skin",n=28)
    hood(m)
    for s in (-1,1):
        def panel(rows,tint,depth=4,mat="cloth"):
            return c.panel([(y,s*a,s*b) for y,a,b in rows],tint,mat,outset=depth)
        edge = [(854,.69,.88),(926,.55,.72),(1012,.39,.57),(1110,.34,.49),
                (1180,.33,.43),(1198,.33,.41)]
        panel(edge,CREAM)
        c.trim([(y,s*a) for y,a,b in edge],GOLD,2.4,6)
        c.trim([(y,s*b) for y,a,b in edge],SEAM,1.7,5,"cloth")
        panel([(844,1.06,2.09),(924,1.19,1.94),(1050,1.02,2.09),
               (1180,.87,2.35),(1292,.68,2.57),(1368,.58,2.46)],SEAM,2)
        for y in (1054,1169,1325):
            c.trim([(y+15*sin(t*3),s*t) for t in np.linspace(.48,2.7,8)],ICE,2,4,"cloth")
        # Curved dark leather harness with raised piping and two keepers.
        strap = [(1014,1.40,1.68),(1078,1.35,1.65),(1121,1.25,1.56),(1165,1.03,1.33),(1240,.81,1.06),
                 (1310,.68,.91),(1374,.57,.81),(1410,.67,.95)]
        r = panel(strap,GLOVE,10,"leather")
        for j in (0,-1):
            m.tube(r[:,j],3,INK,rig.trunk,"leather",sub=1,n=7)
        for y,t in [(1192,1.04),(1324,.787)]:
            rot = rotation(Y,-s*t)@rotation(Z,s*.25)
            o = c.at(y,t*s,18)
            m.box(o,(55,39,19),GOLD,rig.trunk,bevel=4,rot=rot)
            m.box(o-rot@Z*10,(39,24,6),GLOVE,rig.trunk,"leather",rot=rot)
        panel([(1014,1.40,1.68),(1080,1.51,1.81),(1120,1.94,2.23),(1330,2.5,2.78)],GLOVE,10,"leather")
    # Quilted bib with an arched lower edge and an enamel insignia.
    t = np.linspace(-1,1,29)
    f = np.linspace(0,1,17)[:,None]
    p = c.at(1209+161*f-(24+12*f)*t**2,t*(.49-.14*np.sin(pi*f)-.15*f),8)
    m.grid(p,CREAM,rig.trunk,"cloth")
    for line in (p[:,0],p[:,-1],p[-1]):
        m.tube(line,2.7,GOLD,rig.trunk,"metal",n=7,sub=1)
    m.tube(p[0],5,"e0c7ac",rig.trunk,"cloth",sub=1)
    c.badge(height=1329,angle=0,size=1.04,outset=16)
    c.belt(1009,57,GLOVE,GOLD,False)
    m.box(c.at(1009,0,31),(61,48,7),CREAM,rig.trunk,"ceramic",bevel=3)
    for t in (-2.36,-1.64,-.6,.6,1.64,2.36):
        m.box(c.at(1009,t,15),(21,66,21),GOLD,rig.trunk,rot=rotation(Y,-t),bevel=4)
    # Let the skirt ride up with each thigh during the crouch. Only affect
    # coat and trim below the belt, keeping their shared shell continuous.
    names = list(rig.JOINTS)
    for key,parts in m.parts.items():
        for pos,_,_,_,joints,weights,_ in parts[starts.get(key,0):]:
            below = pos[:,1] < .978
            if not below.any():
                continue
            x,y,z = pos[below].T
            right = rig.smooth(-.055,.055,x)
            flare = rig.smooth(.979,.85,y)
            flex = flare*(.46+.38*rig.smooth(.07,-.12,z))
            pos[below,0] += .009*flare*np.sign(x)*rig.smooth(.07,.18,abs(x))
            pos[below,2] += .017*flare*np.sin(10*z)
            joints[below] = [names.index(b) for b in ("Pelvis","ThighR","ThighL","Spine")]
            weights[below] = np.stack((1-flex,flex*right,flex*(1-right),0*x),axis=1)
    for s in (-1,1):
        m.box([s*155,991,-67],(44,59,45),GLOVE,"Pelvis","leather",bevel=8)
        canister(m,[s*183,987,-87],"Pelvis",.75)
    # Thermal circulation unit and reserve cartridges.
    m.box([0,1171,120],(181,227,71),SHELL,"Spine","ceramic",bevel=23)
    m.box([0,1166,157],(127,153,23),ICE,"Spine","ceramic",bevel=10)
    for y in (1120,1135,1150):
        m.box([0,y,170],(81,8,7),INK,"Spine","leather")
    for s in (-1,1):
        canister(m,[s*99,1154,134],"Spine",1.14)
    instrument(m,[0,1192,171],Z,34,"Spine")


def canister(m, pos, bone, k):
    o = np.array(pos)
    m.disk(o,Y,34*k,168*k,SHELL,bone,"ceramic",bevel=7,n=16)
    for y,r,h,color in [(-66,37,17,GOLD),(65,37,17,GOLD),(84,24,21,INK),(99,13,16,GOLD)]:
        m.disk(o+Y*y*k,Y,r*k,h*k,color,bone,n=16)
    for i in range(5):
        rot = rotation(Y,i*TAU/5)
        m.box(o+rot@Z*34*k,np.array([13,87,6])*k,LAMP,bone,"light",rot=rot)


def instrument(m, pos, normal, r, bone):
    o = np.array(pos)
    for d,rad,tint,mat in [(0,r,GOLD,"metal"),(3,.83*r,INK,"glass"),(6,.38*r,LAMP,"light")]:
        m.disk(o+d*normal,normal,rad,5,tint,bone,mat,n=18)
    for i in range(8):
        rot = rotation(normal,i*pi/4)
        m.box(o+normal*6+rot@Y*r*.64,(3,6,3),CREAM,bone,"ceramic",rot=rot)


def sleeves(m):
    body.hands(m,GLOVE,GLOVE,plate=INK,trim=SEAM)
    for s in (-1,1):
        bone = "UpperArm"+rig.side(s)
        def fold(p,t):
            y = p[...,1]
            return p+Y*(np.sin(2*t+y*.027)*7+np.sin(t)*s*11)[...,None]
        # The elbow reinforcement is sewn into the sleeve topology. Its
        # vertices get identical deformation even at maximum flexion.
        def fabric(p):
            color = np.broadcast_to(rgb(BLUE),p.shape).copy()
            # Follow the same longitudinal seams through each baffle.
            color[10:21,8*s-6:8*s+7] = rgb(CREAM)
            return color
        sleeve = body.sleeve(m,s,[(842,37),(869,49),(899,56),(917,54),(940,63),
                         (1000,72),(1058,69),(1085,76),(1116,79),(1139,70),
                         (1155,81),(1173,79),(1184,75),(1254,84),(1330,82),
                         (1379,71),(1410,53),(1428,9)],fabric,deform=fold,sub=2,n=32)
        # Recessed stitching in the rolled seams between baffles.
        for j in (20,24):
            m.tube(sleeve[j],1.7,SEAM,rig.arm(s),"cloth",closed=True,n=6,sub=1)
        body.sleeve(m,s,[(929,64),(939,74),(994,80),(1009,75),(1014,67)],
                    ICE,sub=2)
        for y,r,w,t,mat in [(902,57,6,SEAM,"cloth"),(941,76,6,BLUE,"cloth")]:
            body.cuff(m,s,y,r,w,t,mat)
        for y,r,h,color in [(849,52,42,INK),(844,55,19,GOLD)]:
            center = np.array([s*(289-(y-1085)*.319),y,0])
            m.disk(center,unit([-s*.319,1,0]),r,h,color,"Forearm"+rig.side(s),bevel=3)
        if s<0:
            instrument(m,[-316,965,-79],-Z,30,"ForearmL")
        p = body.pauldron(m,s,SHELL,width=124,depth=118,height=100,y=1350,fall=.32)
        line = p[2,np.arange(0,17)*s]
        normal = unit(line-[s*201,1350,0])
        m.tube(line-normal*3,11,INK,bone,"ceramic",n=10,sub=2)
        m.tube((line+normal*1.5)[1:-1],7,LAMP,bone,"light",n=8,sub=2)
        m.disk([s*269,1428,-51],unit([s*.54,.76,-.41]),19,11,GOLD,bone)


def snowboots(m):
    body.trousers(m,"5c7da3",SHELL,boot=INK,trim=GOLD,armor=ICE,bulk=1.04)
    for s in (-1,1):
        thigh,shin = "Thigh"+rig.side(s),"Shin"+rig.side(s)
        m.box([s*178,725,-7],(51,143,118),SHELL,thigh,"leather",bevel=19)
        m.box([s*201,758,-7],(21,62,123),BLUE,thigh,"cloth",bevel=9)
        m.box([s*212,732,-7],(9,43,32),GOLD,thigh,"metal")
        for y,w,d,z,tint,bone in [(617,84,99,-18,GLOVE,thigh),(414,78,89,-6,CREAM,shin),
                                  (183,66,79,0,BLUE,shin)]:
            x = s*(118-(y-99)*.029)
            m.lathe([(y+j,w+k,d+k,z,x) for j,k in [(-20,-8),(-14,0),(14,0),(20,-8)]],
                    tint,bone,"fur" if y==414 else "leather",n=22,sub=2)
        m.box([s*106,506,-126],(52,10,6),LAMP,shin,"light")
        for y in (237,271,305):
            m.box([s*180,y,-4],(18,15,68),SEAM,shin,"ceramic",bevel=6)


def build(m):
    portrait(m)
    coat(m)
    sleeves(m)
    snowboots(m)
