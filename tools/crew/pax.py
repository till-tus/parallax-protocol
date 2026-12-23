"""PAX-9 • long baseline survey unit. All measurements in rig millimetres."""
from math import pi
import numpy as np
import rig
from mesh import X, Y, Z, unit, rotation, spline, mix

IVORY, PEARL, GOLD, EDGE = 'f7e6d5', 'd4bcae', 'efa53d', 'ffda81'
VIOLET, PLUM, GRAPHITE, BLACK = '67469a', '392657', '352f40', '171421'
UV, HOT = 'bc5aff', 'ffcdff'
H, C, P = 'Head', 'Chest', 'Pelvis'


def bead(m, line, r, color, bone, mat='metal', closed=False):
    m.tube(line, r, color, bone, mat, n=7, sub=1, closed=closed)


def drum(m, center, axis, radius, length, color, bone, mat='metal', bevel=1., n=24):
    # Explicit cap normals and a narrow highlight bevel on machined edges.
    d = unit(axis)
    u = unit(np.cross(d, Z if abs(d[2]) < .95 else Y))
    a = np.arange(n)[:,None]*2*pi/n
    circle = np.cos(a)*u+np.sin(a)*np.cross(u,d)
    h = length*.5
    b = min(bevel,.44*length,.45*radius)
    profile = [(-h,.01),(-h,radius-b),(-h+b,radius),(h-b,radius),(h,radius-b),(h,.01)]
    m.grid([center+d*y+circle*r for y,r in profile],color,bone,mat,wrap=True)


def helmet(m):
    # Polar sweep from the asymmetric aperture to the occipital service hatch.
    center = np.array([0, 1619, -4])
    size = np.array([132, 133, 138])
    outline = spline([(0,103),(36,94),(68,70),(89,36),(101,1),
                      (99,-19),(74,-43),(43,-75),(6,-88),(-34,-83),
                      (-71,-60),(-87,-20),(-105,10),(-101,20),
                      (-77,46),(-43,85)],6,True)
    az = np.arctan2(outline[:,0],outline[:,1])
    start = np.arcsin(np.linalg.norm(outline/size[:2],axis=1))

    def contour(d,scale):
        # Pull the jaw in under the radios, carrying the chin forward of the neck.
        jaw=np.maximum(0,-d[...,1])
        p=d*size*scale
        p[...,0]*=1-.39*jaw**1.65
        p[...,1]-=9*jaw**3
        p[...,2]-=29*jaw**2.5
        return center+p

    def shell(t, scale=1):
        a = start+(pi-start)*t
        d = np.stack((np.sin(a)*np.sin(az), np.sin(a)*np.cos(az), -np.cos(a)), -1)
        return contour(d,scale)

    def panel(levels, color, mat='ceramic'):
        m.grid([shell(t,k) for t,k in levels],color,H,mat,wrap=True)

    def visor(p):
        x,y,z = np.moveaxis((p-center)/size,-1,0)
        return mix('0d0918','504564',np.clip(.65*y+.12+.25*x*x,0,1))

    a,b=np.meshgrid(np.arange(80)*pi/40,np.linspace(-pi/2,pi/2,54))
    glass=np.stack((np.sin(a)*np.cos(b),np.sin(b),-np.cos(a)*np.cos(b)),-1)
    m.grid(contour(glass,.953),visor,H,'glass',wrap=True)
    panel([(-.016,.944),(-.016,.969),(-.009,.99),(0,.993)],GRAPHITE,'metal')
    panel([(-.003,.98),(0,.999),(.008,1.005),(.018,1.006)]+
          [(t,1.006) for t in np.linspace(.035,.57,25)]+[(.575,1.002),(.575,.95)],IVORY)
    bead(m,shell(0,1.001),1.25,EDGE,H,closed=True)
    panel([(.573,.964),(.574,.991),(.59,.991),(.59,.965)],GRAPHITE,'metal')
    panel([(.584,.95),(.584,1),(.591,1.005)]+
          [(t,1.005) for t in np.linspace(.61,.995,21)],VIOLET)
    bead(m,shell(.591,1.004),1.5,GOLD,H,closed=True)
    for i in [5*6,12*6]:
        line = [shell(t,1.006)[i] for t in np.linspace(.003,.576,36)]
        bead(m,line,1.55,GRAPHITE,H)
    # Survey optic. A dished violet iris, fine scale ticks and a luminous core.
    origin = np.array([-4,1604,-135])
    for radius,z,length,tint,finish in [
        (43,7,10,BLACK,'metal'),(39,3,6,PLUM,'glass'),(34,1,4,BLACK,'glass'),
        (28,0,4,'421764','ceramic'),(23,-2,3,'571593','shine')]:
        drum(m,origin+z*Z,-Z,radius,length,tint,H,finish,n=64)
    for r,z,w,col,mat in [(42,2,1.4,'755292','metal'),(36,-.4,1.9,'cd76ff','light'),
                          (28,-2,1.15,'a245df','shine'),(22,-4,1.55,UV,'light'),
                          (15,-6,1.8,'e88aff','light')]:
        m.ring(origin+z*Z,-Z,r,w,col,H,mat,n=64)
    for i in range(12):
        rot=rotation(Z,i*pi/6)
        m.box(origin+rot@(31*Y)-1.4*Z,(1.2,2.1,1),
              'ab61d2',H,'shine',bevel=.22,rot=rot)
    m.ball(origin-3*Z,(17,17,6),'e276ff',H,'light',n=36)
    m.ball(origin-7*Z,(12.5,12.5,4),HOT,H,'light',n=32)
    m.ball(origin-9*Z,(9,9,3),'ffffff',H,'light',n=32)
    for x,y,r in [(56,40,5),(48,49,2),(-22,31,1.7)]:
        z=-4-138*np.sqrt(.953**2-(x/132)**2-(y/133)**2)
        m.ball([x,1619+y,z],(r*.78,r*1.35,r*.34),'ffeddb',H,'shine',rot=rotation(Z,-.45))
    # Ceramic brow inlay swept over the left temple.
    def dome(x,y):
        return [x,1619+y,-4-141.5*np.sqrt(1-(x/133)**2-(y/134)**2)]
    for x,y,w,h in [(-78,72,6,9),(-66,79,2,3)]:
        diamond = np.array([[dome(x+w*(i-j),y+h*(i+j)) for i in np.linspace(-.5,.5,5)]
                            for j in np.linspace(-.5,.5,5)])
        m.grid(diamond,EDGE,H,'metal')
    for s in (-1,1):
        axis=unit([s,-.19 if s>0 else .06,-.18])
        base=np.array([109*s,1592 if s>0 else 1621,-4])
        for offset,r,l,col,mat in [(0,75,25,BLACK,'leather'),(12,72,15,GRAPHITE,'metal'),
                                   (21,66,15,GOLD,'metal'),(31,60,13,GOLD,'metal'),
                                   (38,49,6,EDGE,'metal'),(41,43,6,PLUM,'glass'),
                                   (44,33,5,VIOLET,'ceramic'),(47,25,5,GRAPHITE,'metal')]:
            drum(m,base+axis*offset,axis,r,l,col,H,mat,bevel=3,n=48)
        for offset,r,w,col,mat in [(25,64,1.4,EDGE,'metal'),(38,54,1.2,'a66727','metal'),
                                   (43,43,2,GOLD,'metal'),(46,35,1.8,UV,'light'),
                                   (49,23,1.1,'ae83ce','metal')]:
            m.ring(base+axis*offset,axis,r,w,col,H,mat,n=48)
        for a in np.arange(6)*pi/3:
            d=rotation(axis,a)@unit(np.cross(axis,Z))
            drum(m,base+axis*38+54*d,axis,2.4,2,GRAPHITE,H,n=10)
    pivot=np.array([-108,1677,17])
    tip=np.array([-146,1784,39])
    direction=unit(tip-pivot)
    m.ball(pivot,(18,23,18),GRAPHITE,H,'metal')
    m.tube([pivot,pivot+direction*24,tip],[10,8,3],GOLD,'Antenna','metal',n=18)
    for l,r,col in [(17,11,GOLD),(25,9,BLACK),(100,6,EDGE)]:
        drum(m,pivot+direction*l,direction,r,6,col,'Antenna',n=18)
    m.ball(tip,11,UV,'Antenna','light',n=24)
    m.ball(tip-7*Z,5,HOT,'Antenna','light')
    for z,r,col in [(130,46,GRAPHITE),(135,40,GOLD),(139,36,PLUM)]:
        drum(m,[0,1619,z],Z,r,7,col,H,n=40)
    for i in range(-2,3):
        m.box([0,1619+i*9,143],(47-6*abs(i),3,3),UV if i==0 else GRAPHITE,H,
              'light' if i==0 else 'metal')


def cuirass(m):
    # Shell pattern with arched hem, rolled edges, and changing angular width.
    def bib(rows, color, bone, back=False, piping=GOLD):
        u = np.linspace(-1,1,39)[None,:]
        y,w,d,z,angle,rise = [v[:,None] for v in spline(rows,4).T]
        t = u*angle+pi*back
        p = np.stack((w*np.sin(t),y+rise*u**2,z-d*np.cos(t)),-1)
        inset = p.copy()
        inset[...,0] *= .87
        inset[...,2] = z+.86*(inset[...,2]-z)
        m.grid(p,color,bone,'ceramic')
        for edge,inner in [(p[0],inset[0]),(p[:,-1],inset[:,-1]),
                           (p[-1,::-1],inset[-1,::-1]),(p[::-1,0],inset[::-1,0])]:
            m.grid([inner,edge],PEARL,bone,'ceramic')
            bead(m,edge,2.4,piping,bone)
        return p

    m.lathe([(882,72,72),(932,141,100),(992,120,88),(1040,95,74),
             (1100,88,73),(1174,112,89),(1230,130,101),(1310,151,108),
             (1365,163,91),(1387,142,78),(1404,89,61),(1414,28,30)],
            GRAPHITE,rig.trunk,'metal',n=48)
    m.lathe([(1146,97,77),(1171,119,96),(1238,147,111),(1300,155,116),
             (1367,171,94),(1390,154,84),(1414,94,68),(1417,56,52)],
            VIOLET,C,'ceramic',n=48)
    front=bib([(1205,139,112,-6,.76,-49),(1234,149,128,-9,.82,-24),
               (1276,161,136,-11,.92,-5),(1313,166,130,-9,1,7),
               (1354,166,112,-5,.93,6),(1370,160,103,-3,.74,23)],IVORY,C)
    rear=bib([(1180,121,99,1,.69,-16),(1233,152,113,2,.81,4),
              (1310,156,121,0,.92,18),(1367,172,104,0,.96,12),
              (1398,142,84,0,.82,-4)],IVORY,C,True)
    for s in (-1,1):
        bead(m,front[:,19+s*14],1,PEARL,C)
        bead(m,rear[:,19+s*13],1.2,PEARL,C)
    # Squadron crest follows the tangent plane of the breastplate.
    points = front[[15,15,12],[7,13,10]]
    # Arc the three rails over the convex chest.
    rails=[]
    for a,b in zip(points,np.roll(points,-1,axis=0)):
        rails.extend((a-3*Z,(a+b)*.5-5*Z))
    bead(m,rails,5,'96551b',C,closed=True)
    bead(m,np.array(rails)-Z*2,3.8,EDGE,C,closed=True)
    for y,r,z,tint in [(1310,54,112,GRAPHITE),(1310,46,122,GOLD),
                       (1310,41,128,PLUM),(1310,31,132,GRAPHITE)]:
        drum(m,[0,y,z],Z,r,10,tint,C,n=40,bevel=3)
    m.ring([0,1310,138],Z,25,2,UV,C,'light')
    for s in [-1,1]:
        for i in range(3):
            m.box([s*64,1270+i*14,110],(26,5,7),GRAPHITE,C,rot=rotation(Y,s*.36))
    for back in (False,True):
        bib([(979,109,91,0,.62,8),(1030,108,87,0,.71,10),(1090,104,85,0,.68,24),
             (1141,119,102,0,.68,1),(1202,136,113,0,.72,-43),(1220,140,111,0,.74,-42)],
            IVORY,rig.trunk,back,PEARL)
        bib([(961,135,105,0,1.51,-18),(996,126,97,0,1.57,26),
             (1005,116,94,0,1.54,64)],IVORY,rig.trunk,back)
    # Transverse joint between the two abdominal shells.
    for sign in (-1,1):
        a=np.linspace(-.65,.65,27)
        line=np.stack((104*np.sin(a),1082+24*(a/.65)**2,sign*87*np.cos(a)),-1)
        bead(m,line,1.4,PEARL,rig.trunk)
    for s in [-1,1]:
        for sign in [-1,1]:
            line=spline([(s*86,1026,sign*34),(s*87,1097,sign*38),
                         (s*100,1150,sign*48),(s*128,1210,sign*43),(s*118,1232,sign*37)],6)
            bead(m,line,10,BLACK,rig.trunk)
            bead(m,line+[s*6,0,sign*4],4,GOLD,rig.trunk)
    m.lathe([(842,44,55),(870,104,87),(911,139,99),(946,140,100),
             (984,125,94)],VIOLET,P,'ceramic')
    bib([(843,70,69,0,.48,6),(891,138,107,0,.60,8),(949,149,110,0,.75,-4)],IVORY,P)
    m.lathe([(943,143,104),(946,151,112),(987,143,106),(991,131,98)],
            GRAPHITE,P,'leather',n=48,sub=2)
    for i in range(14):
        a=(i+.5)*pi/7
        m.box([146*np.sin(a),967,-109*np.cos(a)],(15,46,9),BLACK,P,'leather',
              rot=rotation(Y,-a),bevel=3)
    for z,w,h,d,col in [(-113,85,59,15,GOLD),(-121,70,45,5,'996023'),(-124,62,38,5,PEARL)]:
        m.box([0,966,z],(w,h,d),col,P,bevel=5)
    # Floating gorget and telescoping vertebrae.
    collar=m.lathe([(1380,67,68),(1410,84,76),(1430,78,73),(1434,65,68),
                    (1433,55,56),(1429,50,53),(1412,45,46)],
            IVORY,C,'ceramic',deform=lambda p,a:p-Y*(np.cos(a)*16)[...,None])
    bead(m,collar[12],2.5,GOLD,C,closed=True)
    m.lathe([(1389,56,58),(1417,57,57),(1456,42,45),(1493,50,53),(1521,59,60)],
            BLACK,rig.neck,'metal')
    for i in range(5):
        y=1420+18*i
        drum(m,[0,y,0],Y,48+abs(i-2)*4,13,GRAPHITE,rig.neck,bevel=2)
    for s in [-1,1]:
        m.tube([(s*39,1408,-40),(s*31,1455,-33),(s*43,1504,-38)],
               [9,6,9],GOLD,rig.neck,'metal')
    m.tube([(0,1400,-59),(0,1456,-50),(0,1497,-58)],3,UV,rig.neck,'light')


def hinge(m, bone, s, r):
    p=rig.point(bone)
    m.ball(p,r,GRAPHITE,bone,'metal',n=24)
    for k,rad,length,color in [(.42,.88,.38,GOLD),(.66,.80,.23,GRAPHITE),
                               (.8,.63,.17,VIOLET),(.91,.42,.13,GOLD),(.99,.31,.12,BLACK)]:
        drum(m,p+X*s*k*r,X,rad*r,length*r,color,bone,bevel=2,n=20)
    drum(m,p+X*s*1.05*r,X,.14*r,2,UV,bone,'light',n=12)


def segment(m,bone,end,s,rows,flat=1.):
    # Local coordinates run from the proximal to distal pivot. The ceramic
    # vane wraps most of the circumference, exposing a tapered dorsal spine.
    p,q=rig.point(bone),rig.point(end)
    d=unit(q-p)
    u=unit(np.cross(Z,d))
    v=np.cross(u,d)
    levels=spline(rows,3)
    def surface(angle,delta=0):
        t,r,width=levels.T
        a=angle[None,:]
        if delta:
            a=a*width[:,None]
        offset=u*np.sin(a)[...,None]+v*flat*np.cos(a)[...,None]
        return p+(q-p)*t[:,None,None]+offset*(r+delta)[:,None,None]
    barrel=surface(np.arange(32)*pi/16)
    m.grid(barrel,VIOLET,bone,'ceramic',wrap=True,flip=True)
    skin=surface(np.linspace(-1,1,29),4)
    m.grid(skin,IVORY,bone,'ceramic',flip=True)
    inner=surface(np.linspace(-1,1,29),-2)
    for edge,under in [(skin[0],inner[0]),(skin[:,-1],inner[:,-1]),
                       (skin[-1,::-1],inner[-1,::-1]),(skin[::-1,0],inner[::-1,0])]:
        m.grid([edge,under],PEARL,bone,'ceramic')
    for edge in (skin[:,0],skin[:,-1]):
        bead(m,edge,2,GOLD,bone)
    for i in [0,-1]:
        t,r,_=rows[i]
        drum(m,p+(q-p)*t,d,r+6,10,GOLD,bone,bevel=2)
    m.tube([p,q],[rows[0][1]*.82,rows[-1][1]*.82],GRAPHITE,bone,'metal',n=20,sub=1)
    if bone.startswith(('Thigh','Shin')):
        # Sweep a pointed enamel insert around the outside of each leg.
        h = np.linspace(0,1,len(levels))
        a = s*(.88+.34*np.cos(pi*h))
        span = .025+.35*np.sin(pi*h)**1.4
        arc = a[:,None]+span[:,None]*np.linspace(-1,1,11)
        offset = u*np.sin(arc)[...,None]+v*flat*np.cos(arc)[...,None]
        patch = p+(q-p)*levels[:,0,None,None]+offset*(levels[:,1,None,None]+5.5)
        m.grid(patch,PLUM,bone,'ceramic',flip=True)
        for edge in (patch[:,0],patch[:,-1]):
            bead(m,edge,1.8,GOLD,bone)
        for j in (3,4,5):
            bead(m,barrel[j,14:19],3,GRAPHITE,bone)
        bead(m,patch[3:7,5],2,UV,bone,'light')
    line=skin[:,14-s*7]
    bead(m,line,1,PEARL,bone)
    for t,r,_ in [rows[1],rows[-2]]:
        drum(m,p+(q-p)*t+v*r*flat,v,3,10,GOLD,bone,n=10)


def arm(m,s):
    side=rig.side(s)
    upper,lower,hand=[name+side for name in ('UpperArm','Forearm','Hand')]
    # Stationary socket on the clavicle and a rotating cuff on the humerus.
    socket='Clavicle'+side
    pivot=rig.point(upper)
    shaft=unit(rig.point(lower)-pivot)
    m.ball([145*s,1366,0],(46,63,70),PLUM,socket,'ceramic',n=32)
    for x,r,l,col in [(144,70,8,GOLD),(153,68,12,GRAPHITE),
                      (163,65,8,EDGE),(179,62,24,BLACK)]:
        drum(m,[x*s,1366,0],s*X,r,l,col,socket,bevel=3,n=32)
    hinge(m,upper,s,71)
    for t,r,l,col in [(34,64,32,GRAPHITE),(42,63,11,GOLD),
                      (53,59,13,PLUM),(58,57,6,EDGE)]:
        drum(m,pivot+t*shaft,shaft,r,l,col,upper,bevel=2,n=32)
    hinge(m,lower,s,45)
    hinge(m,hand,s,29)
    segment(m,upper,lower,s,[(.205,48,1.56),(.27,49,1.8),(.46,43,2.1),
                             (.74,37,2.48),(.84,39,2.57)],1.08)
    segment(m,lower,hand,s,[(.16,40,2.6),(.22,46,2.45),(.4,44,2.2),
                            (.74,30,1.53),(.89,29,1.22)],1.08)
    # A scalloped shoulder canopy, raised over the upper arm bearing.
    def scallop(p,t):
        p[...,1]+=np.cos(t*2)*np.clip((1447-p[...,1])/5,0,14)
        return p
    def cap(rows,col):
        return m.lathe([(y,w,d,0,s*x) for y,w,d,x in rows],col,upper,'ceramic',
                       n=40,deform=scallop)
    edge=cap([(1338,73,82,216),(1340,81,91,216),(1356,81,91,215),
              (1411,74,83,211),(1447,52,61,206),(1463,10,14,204),(1464,1,1,204)],IVORY)
    center=np.array([216*s,1363,0])
    m.grid([center+(edge[0]-center)*k for k in (.01,.84,1)],GRAPHITE,upper,'metal',wrap=True)
    bead(m,edge[3],2,GOLD,upper,closed=True)
    crown=cap([(1421,74,84,211),(1429,72,81,211),(1456,51,59,208),
               (1471,18,24,205),(1473,1,1,205)],VIOLET)
    bead(m,crown[0],1.7,EDGE,upper,closed=True)
    for i in [3,17,23,37]:
        bead(m,edge[3:12,i],1.25,PEARL,upper)
    glove(m,s)


def glove(m,s):
    side=rig.side(s)
    palm='Hand'+side
    m.lathe([(740,13,39,0,s*370),(753,20,45,0,s*370),(784,24,44,0,s*370),
             (809,22,32,0,s*370),(825,18,25,0,s*370)],BLACK,palm,'leather',n=22)
    for direction in [-1,1]:
        m.ball([s*direction*17+s*370,780,1],(11,37,43),IVORY,palm,'ceramic',n=20)
    center=rig.point(palm)+s*X*27-51*Y
    drum(m,center,X,17,5,GOLD,palm,n=20)
    drum(m,center+s*X*3,X,14,4,PLUM,palm,n=20)
    m.ring(center+s*X*5,X,9,1,UV,palm,'light',n=20,m=6)
    for name,r in [('Index',10.7),('Middle',11),('Ring',10.6),('Pinky',9.5),('Thumb',14)]:
        base=name+side
        tip=name+'Tip'+side
        p,q=rig.point(base),rig.point(tip)
        d=unit(q-p)
        length=np.linalg.norm(q-p)
        if name=='Thumb':
            d2=unit([-s*7,-26,-9])
            length=29
        else:
            d2=d
        for point,b in [(p,base),(q,tip)]:
            m.ball(point,r,GRAPHITE,b,'metal',n=12)
        drum(m,(p+q)/2,d,r,length-11,IVORY,base,'ceramic',n=14,bevel=2)
        drum(m,q-d*8,d,r*1.04,3,GOLD,base,n=14)
        drum(m,q+d2*7,d2,r,3,GOLD,tip,n=14)
        m.tube([q,q+d2*10,q+d2*(length-9),q+d2*(length-3),q+d2*length],
               [r*.82,r,r*.9,r*.64,.7],GRAPHITE,tip,'leather',n=12,sub=2)


def leg(m,s):
    side=rig.side(s)
    thigh,shin,foot,toe=[name+side for name in ('Thigh','Shin','Foot','Toe')]
    hinge(m,thigh,s,76)
    hinge(m,shin,s,57)
    hinge(m,foot,s,40)
    segment(m,thigh,shin,s,[(.14,72,1.5),(.22,76,1.7),(.41,69,1.91),
                            (.69,52,2.32),(.855,48,2.52)],1.13)
    segment(m,shin,foot,s,[(.14,49,2.5),(.23,58,2.36),(.38,59,2.12),
                           (.71,37,1.58),(.89,34,1.29)],1.16)
    p=rig.point(shin)
    m.ball(p-41*Z,(50,65,33),IVORY,shin,'ceramic',n=24)
    m.ball(p-54*Z+9*Y,(41,51,24),VIOLET,shin,'ceramic',n=22)
    for i in [-1,1]:
        m.box(p-77*Z+Y*(8+i*7),(32,4,4),GOLD if i>0 else UV,shin,'metal' if i>0 else 'light')
    skin=rig.chain(2,(toe,-111,33),foot)
    def shoe(rows,color,mat):
        def shape(p,t):
            p[...,0]+=s*118
            return p
        return m.lathe(rows,color,skin,mat,n=36,sub=2,deform=shape)
    shoe([(0,41,108,-60),(3,54,132,-61),(15,56,134,-61),(26,54,130,-61)],
          BLACK,'leather')
    shoe([(20,54,132,-61),(26,56,132,-61),(34,55,131,-61),(40,53,128,-61)],GOLD,'metal')
    shoe([(32,55,131,-61),(43,56,129,-61),(62,52,117,-55),(78,46,82,-28),
          (99,43,57,-11),(117,34,42,-5),(119,8,9,0)],IVORY,'ceramic')
    for i in range(5):
        m.box([118*s,3,-143+i*44],(77,6,22),GRAPHITE,skin,'leather')
    m.ball([118*s,76,-68],(41,25,67),VIOLET,skin,'ceramic',rot=rotation(X,-.24))
    for i in range(3):
        m.box([118*s,90+i*4,-104+i*16],(55,7,7),GRAPHITE,skin,rot=rotation(X,-.24))
    drum(m,[118*s,59,61],Z,22,12,GRAPHITE,foot,bevel=3)
    drum(m,[118*s,59,68],Z,14,5,GOLD,foot)


def build(m):
    helmet(m)
    cuirass(m)
    for s in (-1,1):
        arm(m,s)
        leg(m,s)

