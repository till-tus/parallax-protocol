"""Stylised human head. All features sit on the same sculpted skin surface."""
from math import pi
import numpy as np
from mesh import rgb, mix, rotation, spline, X, Y, Z, TAU
from rig import smooth, side


def bell(u):
    return np.exp(-u*u)


class Face:
    def __init__(self, m, *, skin="cb805c", iris="8a5225", brow="2c1919", lips="a13d39",
                 strong=0., width=1., jaw=1., nose=1., eyes=1., tilt=1., arch=1.,
                 smile=.5, grin=0., asym=.14, freckles=0, lashes=1., age=0.):
        self.m = m
        self.skin, self.iris, self.brow, self.lips = map(rgb,(skin,iris,brow,lips))
        self.strong, self.width, self.jaw = strong,width,jaw
        self.nose, self.eyes, self.tilt, self.arch = nose,eyes,tilt,arch
        self.smile, self.grin, self.asym = smile, grin, asym
        self.lashes, self.age = lashes, age
        # Height, half width, front depth and back depth. A wider jaw
        # changes the cheeks and corners of the chin independently.
        self.profile = spline([[1490,2,76,-72],[1494,22,93,-49],[1506,45,103,-13],
                               [1526,67,108,33],[1553,84,108,73],[1585,98,106,102],
                               [1616,101,109,117],[1650,104,111,119],[1686,101,103,114],
                               [1715,90,88,103],[1742,65,58,79],[1758,33,23,46],
                               [1763,1,-9,12]],6)
        self.build(freckles)

    def dimensions(self, y):
        w, front, back = (np.interp(y,self.profile[:,0],a) for a in self.profile.T[1:])
        w = w*self.width*(1.+(self.jaw-1.+.14*self.strong)*smooth(1598,1514,y))
        return w, (front+back)*.5, (back-front)*.5

    def relief(self, x, y):
        x = np.abs(x)
        # Cheekbone, orbit, forehead ridge, upper lip, chin shelf.
        h = 9.8*bell((x-55)/29)*bell((y-1588)/23)
        h -= 6.4*bell((x-46)/28)*bell((y-1616)/15)
        h += (5.+4*self.strong)*bell((x-41)/34)*bell((y-1639)/13)
        h += 5.4*bell(x/41)*bell((y-1548)/22)+4.*bell(x/24)*bell((y-1512)/10)
        h -= 1.7*bell(x/4)*bell((y-1556)/8)
        # A continuous bridge flows out into the alae, then curves under.
        u = x/self.nose
        h += 17*bell(u/11.2)*bell((y-1596)/34)
        h += (22.+3*self.strong)*bell(u/13.7)*bell((y-1574)/10.3)
        h += 10.1*bell((u-13.)/6.4)*bell((y-1572)/6.7)
        h += 3.8*bell(u/4.7)*bell((y-1567)/5)
        return h

    def z(self, x, y):
        w,d,c = self.dimensions(y)
        v = np.maximum(0,1.-(x/w)**2)
        return c-d*np.power(v,.39)-self.relief(x,y)*smooth(.0,.45,v)

    def at(self,x,y,pad=0):
        """One or many positions on the face. Positive pad comes forward."""
        return np.stack(np.broadcast_arrays(x,y,self.z(x,y)-pad),-1)

    def build(self, freckles):
        m = self.m
        # Concentrate loops on the face, preserving cheek and nose detail.
        a = np.r_[np.linspace(-1.22,1.22,93,endpoint=False),np.linspace(1.22,TAU-1.22,36,endpoint=False)]
        y = np.r_[np.linspace(1490,1550,20,endpoint=False),np.linspace(1550,1647,48,endpoint=False),
                  np.linspace(1647,1763,23)][:,None]
        w,d,c = self.dimensions(y)
        x = w*np.sin(a)
        z = np.where(np.cos(a)>0,self.z(x,y),c-d*np.cos(a))
        p = np.stack(np.broadcast_arrays(x,y,z),-1)
        f = smooth(-.2,.43,np.cos(a))
        shade = 1.-.19*smooth(1554,1488,y)-.12*smooth(1664,1720,y)-.11*(1.-f)
        xx = abs(x)
        orbit = bell((xx-48)/31)*bell((y-1622)/19)
        blush = bell((xx-61)/32)*bell((y-1585)/18)
        nose = bell(xx/18)*bell((y-1573)/11)
        shadow = bell(xx/19)*bell((y-1566)/4)
        tint = self.skin*shade[...,None]
        tint *= 1.-(orbit*.26+shadow*.3+bell((y-1531)/4)*bell(x/25)*.15)[...,None]*f[...,None]
        tint = mix(tint,tint*[1.12,.72,.72],f*(.67*blush+.74*nose))
        tint *= 1.+(.085*bell(xx/8)*bell((y-1590)/32)+.078*bell((xx-51)/23)*bell((y-1594)/6))[...,None]*f[...,None]
        m.grid(p,tint,"Head","skin",wrap=True)
        for s in (-1,1):
            ear = np.array([s*99*self.width,1589,-2])
            rot = rotation(Z,-s*.2)@rotation(Y,-s*.46)
            m.ball(ear,(16,32,15),self.skin*.92,"Head","skin",rot=rot)
            m.ball(ear+np.array((s*4,2,-9)),(10,21,9),self.skin*[.81,.59,.56],"Head","skin",rot=rot)
            arc = np.linspace(-1.25,2.1,14)
            m.tube(ear+np.stack((s*(6+9*np.cos(arc)),3+22*np.sin(arc),np.full(14,-14)),axis=1),
                   np.linspace(2,3,14),self.skin,"Head","skin",n=7,sub=2)
            nx = np.linspace(5,16,10)*self.nose
            ny = 1568+2.42*np.sin(np.linspace(0,pi,10))+.09*(nx-5)
            m.tube(self.at(nx*s,ny,1.2),np.sin(np.linspace(.05,pi-.05,10))*1.68,
                   self.skin*[.37,.19,.19],"Head","ink",sub=2,n=8)
            self.eye(s)
        self.mouth()
        if freckles:
            rng = np.random.default_rng(763)
            for _ in range(freckles):
                x = rng.uniform(-78,78)
                y = 1587+rng.normal()*6
                m.ball(self.at(x,y,.23),rng.uniform(.43,1.23),self.skin*[.69,.55,.49],"Head","skin",n=6)

    def eye(self, s):
        m = self.m
        end = side(s)
        lid, pupil = "Lid"+end,"Eye"+end
        cx,cy = 46.5*self.width,1613.
        w = 26*self.eyes
        h = self.eyes*(1.-self.strong*.084)
        u = np.linspace(-1,1,39)
        x = cx+w*u
        root = cy+u*4.1*self.tilt
        shape = np.maximum(0.,1-u*u)
        top = root+10.9*h*shape**.83
        bottom = root-8.6*h*shape**.74
        def surface(q, y):
            rel = (q-cx)/w
            return self.z(q,y)-1.9-7.5*(1.-rel**2)+.049*(cy+rel*4.1*self.tilt-y)**2
        y = bottom+(top-bottom)*np.linspace(0.,1.,13)[:,None]
        z = surface(x,y)
        p = np.stack(np.broadcast_arrays(x*s,y,z),-1)
        white = mix("f9edde","ad8380",.39*u**4+.25*smooth(cy+2,cy+10,y))
        m.grid(p,white,lid,"eye",flip=s<0)
        # Iris and catchlights share the curved corneal surface. Restrict
        # the iris to the opening, including the occluded upper crescent.
        r = 11.6*h
        ex,ey = cx-1.5,cy+1.82
        dx = np.linspace(-.998,.998,30)
        xx = ex+dx*r
        sy = np.sqrt(1.-dx*dx)*r
        low = np.maximum(ey-sy,np.interp(xx,x,bottom)-.58)
        high = np.minimum(ey+sy,np.interp(xx,x,top)+.68)
        yy = low+(high-low)*np.linspace(0.,1.,27)[:,None]
        zz = surface(xx,yy)-.88
        iris = np.stack(np.broadcast_arrays(xx*s,yy,zz),-1)
        radius = np.hypot((xx-ex)/r,(yy-ey)/r)
        angle = np.arctan2(yy-ey,xx-ex)
        stria = .96+.058*np.cos(angle*23)+.032*np.cos(angle*41)
        dye = self.iris*((.41+.97*smooth(ey+7,ey-8,yy))*stria)[...,None]
        dye = mix(dye,"190f1e",smooth(.79,.98,radius))
        dye = mix(dye,"100a13",smooth(.57,.48,radius))
        m.grid(iris,dye,pupil,"eye",flip=s<0)
        for dx,dy,rad in ((3.8,3.8,2.),(-4.,-3.,.85)):
            px=ex+dx*s
            m.ball((s*px,ey+dy,surface(px,ey+dy)-1.48),rad,"fffbdf",pupil,"shine",n=9)
        # The lower waterline, liner and tapered upper lash compress
        # with the aperture. Brows have a separate expression control.
        up = np.stack((s*x,top,surface(x,top)-1.42),-1)
        low = np.stack((s*x,bottom,surface(x,bottom)-.93),-1)
        m.tube(low, .3+shape**.51*.93,self.skin*[.65,.43,.48],lid,"mouth",sub=1,n=7)
        m.tube(up, .47+shape**.44*(1.9+.78*u)*self.lashes,"21111c",lid,"ink",sub=1,n=9)
        if self.lashes>.6:
            for j in range(4):
                a = up[28+j*3]
                m.tube([a,a+[s*4.4,1,-2],a+[s*(7+j*.94),5.+j*.87,-1]],
                       [1.71*self.lashes,1.23,.04],"21111c",lid,"ink",n=6)
        crease = top+4+4.4*shape
        m.tube(self.at(s*x,crease,1.14),.12+.87*shape,self.skin*[.63,.43,.42],"Head","skin",n=7,sub=1)
        if self.age>0:
            m.tube(self.at(s*x,bottom-5.-3*shape,1.1),.04+self.age*.86*shape,self.skin*.78,"Head","skin",n=6,sub=1)
        brow_y = 1639+u*4.3+self.arch*(5.68*bell((u-.34)/.51)-5.25*u**4)
        brow_x = (cx+1.7+w*1.25*u)*s
        radius = (2.1+3.4*shape**.51+1.36*self.strong)*(1.-smooth(.4,1.06,u)*.86)
        m.tube(self.at(brow_x,brow_y,1.27),radius,self.brow,"Brow"+end,"hair",n=10,sub=1,
               up=Y,flat=.78)

    def mouth(self):
        m = self.m
        u = np.linspace(-1,1,51)
        x = u*(36+5*self.strong+7*self.grin)
        w = np.maximum(0,1-u*u)
        corner = 1543+self.smile*(u*u*10.-1.)+self.asym*u*6
        open_top = corner+self.grin*5*w
        open_bottom = corner-self.grin*12.2*w
        top = open_top+(6.6-1.25*self.strong)*w**.76*(1.+.36*bell((abs(u)-.28)/.16))
        bottom = open_bottom-(8.9-1.37*self.strong)*w**.88
        v = np.linspace(0,1,8)[:,None]
        for a,b,color,amount in ((bottom,open_bottom,self.lips*[1.23,1.39,1.36],5.7),
                                  (open_top,top,self.lips*[.89,.79,.78],4.8)):
            y = a+(b-a)*v
            pad = (1.1+amount*np.sin(v*pi)**.66)*w+.64
            m.grid(self.at(x,y,pad),color*(.86+.14*np.sin(v*pi))[...,None],"Head","mouth")
        if self.grin>0:
            m.grid(self.at(x,open_bottom+(open_top-open_bottom)*v,1.43),"491623","Head","ink")
            y = open_top-(open_top-open_bottom)*v*.59
            m.grid(self.at(x,y,1.88),mix("fff3de","bc8678",.73*abs(u)**3),"Head","eye",flip=True)
        else:
            m.tube(self.at(x,corner,2.7),.34+.87*w,"531a24","Head","ink",sub=1,n=7)
        m.tube(self.at(x[17:31],(bottom*.45+open_bottom*.55)[17:31],w[17:31]*7.1+.77),
               np.sin(np.linspace(.01,pi-.01,14))*.51,rgb(self.lips)*[1.49,1.73,1.65],
               "Head","mouth",sub=1,n=6)


def lock(m, points, radii, color, bone="Head", *, flat=.66, up=None, twist=.0, sub=4,
         n=14, strands=5, shine=.28, mat="hair"):
    """A tapered lock with longitudinal ridges and changing colour at the tip."""
    def comb(p,a):
        center = p.mean(axis=1,keepdims=True)
        groove = (1.+.045*np.sin(a*strands)+.017*np.sin(a*(strands+3)))[...,None]
        return center+(p-center)*groove
    def tint(p):
        u = np.linspace(0.,1.,len(p))[:,None]
        t = np.linspace(0.,TAU,n,endpoint=False)
        lift = .86+.16*np.sin(u*pi)+shine*(.5+.5*np.sin(t*strands-.48))**3
        return rgb(color)*lift[...,None]
    return m.tube(points,radii,tint,bone,mat,n=n,sub=sub,up=up,flat=flat,twist=twist,
                  deform=comb,caps=False)
