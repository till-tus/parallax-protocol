"""Shared tailoring patterns. Every applique follows the same skin as its garment."""
from math import pi
import numpy as np
import rig
from mesh import Model, X, Y, Z, rgb, mix, rotation, spline, TAU
from rig import smooth, side

GOLD = "e9ad54"
CREAM = "f1e4d3"
NAVY = "202438"


class Coat:
    """Reusable surface coordinates for panels on top of the torso."""
    def __init__(self, m, rows, chest=0):
        self.m = m
        self.rows = spline(rows, 5)
        self.chest = chest

    def at(self, height, angle, outset=0):
        y, t = np.broadcast_arrays(height, angle)
        w, d, z = (np.interp(y, self.rows[:, 0], v) for v in self.rows.T[1:])
        x = w*np.sin(t)
        # A structured jacket rounds the front and narrows at the underarm.
        relief = np.exp(-((y-1249)/78)**2-((abs(x)-74)/75)**2)*smooth(.0,.82,np.cos(t))
        return np.stack(((w+outset)*np.sin(t), y, z-(d+outset)*np.cos(t)-self.chest*relief), -1)

    def shell(self, color, mat="cloth"):
        t = np.linspace(0, TAU, 48, endpoint=False)
        self.m.grid(self.at(self.rows[:, :1], t[None, :]), color, rig.trunk, mat, wrap=True)

    def panel(self, rows, color, mat="ceramic", *, outset=3., n=12, sub=3):
        """Triples of [height, starting angle, ending angle] in radians."""
        y, a, b = spline(rows, sub).T
        t = a[:, None]+(b-a)[:, None]*np.linspace(0,1,n)
        p = self.at(y[:, None], t, outset)
        self.m.grid(p, color, rig.trunk, mat, flip=b.mean()<a.mean())
        return p

    def trim(self, rows, color=GOLD, r=3, outset=5., mat="metal"):
        y, a = spline(rows, 5).T
        self.m.tube(self.at(y, a, outset), r, color, rig.trunk, mat, n=7, sub=1)

    def badge(self, s=-1, height=1322, angle=.48, size=1., outset=9):
        """The gold open triangle sewn onto each flight suit."""
        t = s*angle
        pts = [(height+16*size,t-.16*size),(height+13*size,t+.16*size),
               (height-21*size,t+.025*size)]
        p = np.array([self.at(y,a,outset) for y,a in pts])
        self.m.tube(p,4.4*size,"64391e","Chest","leather",n=9,sub=1,closed=True)
        self.m.tube(p-Z*2.7,3.8*size,"ffca6c","Chest","metal",n=10,sub=1,closed=True)

    def belt(self, y=1005, width=59, color=NAVY, buckle=GOLD, loops=True):
        m = self.m
        for offset, extent, tint in ((7, width+5, "141725"), (11, width, color)):
            self.panel([(y-extent*.5,-pi,pi),(y,-pi,pi),(y+extent*.5,-pi,pi)],
                       tint,"leather",outset=offset,n=55,sub=1)
        for k in (-1,1):
            self.trim([(y+k*(width*.5-4),t) for t in np.linspace(-pi,pi,15)],
                      rgb(color)*1.48,1.,12,"cloth")
        center = self.at(y,0,19)
        m.box(center,(85,width+12,19),buckle,rig.trunk,bevel=5)
        m.box(center-Z*9,(65,width-7,8),color,rig.trunk,"leather",bevel=3)
        m.box(center-Z*14+X*21,(28,7,5),buckle,rig.trunk)
        if loops:
            for t in (-2.35,-1.23,-.52,.52,1.23,2.35):
                m.box(self.at(y,t,14),(21,width+10,17),color,rig.trunk,"leather",
                      rot=rotation(Y,-t),bevel=4)


def jacket(m, color=CREAM, *, broad=0., chest=22., mat="cloth", skin="d59168"):
    """Build the base layer. Broad ranges from 0 (tailored) to 1 (heavy)."""
    fitted = np.array([[838,110,80,7],[874,170,112,5],[923,183,120,7],[970,165,109,5],
                       [1030,145,98,3],[1100,132,94,0],[1165,149,102,0],[1240,177,119,-4],
                       [1300,184,114,1],[1368,202,99,5],[1400,175,88,6],[1433,81,69,3],
                       [1440,58,56,1]])
    large = np.array([[838,129,83,10],[874,178,119,4],[923,189,129,4],[970,178,121,5],
                      [1030,173,124,3],[1100,183,130,0],[1165,194,139,0],[1240,216,149,-4],
                      [1300,229,146,1],[1368,221,125,5],[1400,196,108,6],[1433,110,90,3],
                      [1440,76,71,1]])
    coat = Coat(m, fitted+(large-fitted)*broad, chest)
    coat.shell(lambda p: mix(NAVY,color,smooth(967,981,p[...,1])),mat)
    if skin:
        m.lathe([[1385,85,81,9],[1435,62,60,8],[1482,55,57,9],[1543,64,69,1],
                 [1560,68,71,2]],lambda p: rgb(skin)*(.72+.22*smooth(1502,1447,p[...,1:2])),
                rig.neck,"skin",n=26)
    return coat


def sleeve(m, s, rows, color, mat="cloth", *, n=26, sub=3, start=0, span=TAU, bone=None,
           deform=None):
    """Ascending rows [y, radius, optional depth, optional forward offset (+Z back)].
    Angles use the same frame on both arms. Radius is measured from the bone axis.
    """
    path = []
    for row in rows:
        y,r = row[:2]
        x = 289-(y-1085)*.319
        path.append([y, r, row[2] if len(row)>2 else r, row[3] if len(row)>3 else 0, s*x])
    return m.lathe(path, color, bone or rig.arm(s), mat, n=n, sub=sub, deform=deform,
                   start=start, span=span)


def cuff(m, s, y, radius, width, color, mat="metal"):
    sleeve(m,s,[(y-width*.5,radius-4),(y-width*.5+2,radius),
                (y+width*.5-2,radius),(y+width*.5,radius-4)],color,mat,n=24,sub=1)


def sleeves(m, color=CREAM, *, bulk=1., glove=NAVY, cuff_color=GOLD):
    for s in (-1,1):
        sleeve(m,s,[(823,34),(846,49),(883,53),(973,68),(1027,66),
                    (1074,61),(1095,69),(1110,65),(1145,71),(1256,79),
                    (1330,78),(1379,71),(1410,53),(1428,9)],
               color,deform=lambda p,t: p+np.stack(((p[...,0]-s*(289-(p[...,1]-1085)*.319))*(bulk-1),
                                                     p[...,1]*0,p[...,2]*(bulk-1)),-1))
        cuff(m,s,850,54*bulk,56,glove,"leather")
        cuff(m,s,877,56*bulk,10,cuff_color)


def pauldron(m, s, color, *, width=100, depth=106, height=104, y=1363,
             edge=GOLD, mat="ceramic", fall=.42):
    """Moulded cap, tilted down at the outside and following the upper arm."""
    joint = "UpperArm"+side(s)
    a = np.linspace(0, TAU, 32, endpoint=False)[None, :]
    f = np.linspace(0,1,11)[:,None]
    b = -.14+fall*(-s*np.sin(a))+.10*np.cos(2*a)
    u = b+(pi*.5-.005-b)*f
    dirs = np.stack((np.cos(u)*np.sin(a),np.sin(u),-np.cos(u)*np.cos(a)),-1)
    for delta, shade in ((-5,NAVY),(0,color)):
        p = dirs*([width,height,depth]+np.full(3,delta))+[s*201,y+2*delta,0]
        m.grid(p,shade,joint,mat,wrap=True)
        if delta==0:
            m.tube(p[0],5,edge,joint,"metal",n=8,sub=1,closed=True)
    return p


def hands(m, glove=NAVY, fingers="ce835c", *, plate=None, trim=GOLD):
    for s in (-1,1):
        end = side(s)
        palm = "Hand"+end
        m.lathe([[739,10,36,0,s*370],[752,23,46,-1,s*370],[776,25,48,-2,s*370],
                 [802,27,42,-3,s*368],[826,29,39,0,s*367],[850,36,43,0,s*364]],
                glove,rig.arm(s),"leather",n=22,sub=2)
        if plate:
            m.ball([s*392,781,0],[9,32,40],plate,palm,"ceramic")
            for i in range(-1,2):
                m.box([s*400,778+11*i,-1],(3,4,36-7*abs(i)),trim,palm,"metal")
        for name,z,length,r in (("Index",-33,38,11.8),("Middle",-11,42,12),
                                ("Ring",11,38,11.5),("Pinky",32,32,10.2)):
            joint = name+end
            tip = name+"Tip"+end
            skin = rig.chain(1,(tip,745-length,12),(joint,745,10),palm)
            path = [[s*370, y, z] for y in (761,746,729,752-length,745-length,735-length,751-2*length,744-2*length)]
            m.tube(path[:5],[r*.76,r*1.08,r,r*1.06,r],glove,skin,"leather",n=10,sub=2)
            m.tube(path[3:],[r*.85,r*.96,r*.95,r*.8,1.],fingers,skin,"skin",n=10,sub=2)
        thumb = rig.chain(1,("ThumbTip"+end,769,12),("Thumb"+end,798,17),palm)
        m.tube([(s*370,807,-17),(s*356,798,-28),(s*345,780,-46),(s*339,770,-55)],
               [12,22,18,14],glove,thumb,"leather",n=12)
        m.tube([(s*343,777,-51),(s*339,770,-55),(s*333,751,-62),(s*332,743,-64)],
               [11,14,12,.5],fingers,thumb,"skin",n=12)


def trousers(m, color=NAVY, accent="167677", *, boot=NAVY, trim=GOLD, armor=CREAM, bulk=1.):
    for s in (-1,1):
        end = side(s)
        shin = "Shin"+end
        foot = "Foot"+end
        skin = rig.leg(s)
        def section(rows,tint,mat="cloth"):
            return m.lathe([[y,w*bulk,d*bulk,z,s*(118-(y-99)*.029)] for y,w,d,z in rows],
                           tint,skin,mat,n=26,sub=2)
        section([(90,48,57,0),(216,58,73,3),(356,72,84,5),(436,60,70,-7),(496,67,81,-21),
                 (534,67,81,-21),(633,77,91,-19),(769,89,108,-10),(847,94,117,-2),
                 (915,92,113,3),(956,71,86,0)],color)
        # A flexible saddle between the thighs underneath the belt.
        m.ball([s*48,880,0],[100,77,98],color,"Pelvis","cloth",n=24)
        section([(70,56,71,1),(112,59,76,0),(187,55,74,0),(268,68,82,2),
                 (355,78,91,5),(390,74,88,0),(400,65,80,-1)],boot,"leather")
        for y,w,d,shade in ((385,76,91,trim),(370,78,92,accent),(153,62,78,accent)):
            section([(y-7,w-2,d-2,1),(y-5,w,d,1),(y+5,w,d,1),(y+7,w-2,d-2,1)],shade,"metal")
        m.ball([s*106,505,-84],[67,78,37],armor,shin,"ceramic",n=22)
        m.ball([s*106,498,-101],[54,59,26],accent,shin,"ceramic",n=20)
        m.box([s*115,258,-75],[62,119,24],armor,shin,"ceramic",bevel=11)
        m.box([s*115,258,-87],[11,85,3],trim,shin,bevel=1)
        toe = rig.chain(2,("Toe"+end,-110,35),foot)
        m.lathe([[14,56,129,-55,s*118],[38,64,135,-55,s*118],[68,63,131,-54,s*118],
                 [89,60,119,-41,s*118],[119,53,80,-6,s*118],[152,48,64,1,s*118]],
                boot,toe,"leather",n=24,sub=2)
        for y,shade in ((13,"111426"),(31,trim)):
            m.lathe([[y-12,61,132,-55,s*118],[y-9,66,138,-55,s*118],
                     [y+8,66,138,-55,s*118],[y+11,62,135,-55,s*118]],
                    shade,toe,"leather" if y==13 else "ceramic",n=24,sub=1)
        m.ball([s*118,66,-127],[59,29,63],armor,toe,"ceramic",n=18)
