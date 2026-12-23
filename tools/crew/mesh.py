"""Small offline surface modeller. Models are standard, editable skinned glTFs."""
from collections import defaultdict
from math import pi
import json
import struct
import numpy as np
from rig import JOINTS, point

TAU = 2*pi
X, Y, Z = np.eye(3)


def unit(v):
    a = np.asarray(v, float)
    return a / np.maximum(1e-10, np.linalg.norm(a, axis=-1, keepdims=True))


def rgb(c):
    if isinstance(c, str):
        return np.array(tuple(bytes.fromhex(c.lstrip("#")))) / 255.
    return np.asarray(c, float)


def mix(a, b, t):
    return rgb(a)+(rgb(b)-rgb(a))*np.asarray(t)[..., None]


def rotation(axis, radians):
    x, y, z = unit(axis)
    w = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(radians)*w + (1.-np.cos(radians))*(w@w)


def spline(points, sub=4, closed=False):
    """Interpolate smooth paths, including radius and colour channels."""
    p = np.asarray(points, float)
    if sub == 1:
        return p
    extended = np.concatenate((p[-1:], p, p[:2]) if closed else
                              (2*p[:1]-p[1:2], p, 2*p[-1:]-p[-2:-1]))
    a, b, c, d = (extended[i:len(extended)-3+i, None] for i in range(4))
    t = np.arange(sub)[None, :, None]/sub
    v = b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)))
    v = v.reshape(-1, p.shape[-1])
    return v if closed else np.concatenate((v, p[-1:]))


def gradient(p, axis, closed):
    if closed:
        return np.roll(p, -1, axis)-np.roll(p, 1, axis)
    return np.gradient(p, axis=axis)


def frame(axis):
    t = unit(axis)
    u = unit(np.cross(t, Z if abs(t[2]) < .9 else Y))
    return u, np.cross(u, t)


# Roughness, metalness. The game applies the same material responses in
# both the LAN world and the title bay. No lights or cameras are embedded.
FINISH = {
    "skin": (.59, 0), "mouth": (.45, 0), "eye": (.28, 0), "shine": (.19, .05),
    "hair": (.51, .04), "fur": (.78, 0), "cloth": (.69, 0), "leather": (.48, .06),
    "ceramic": (.29, .21), "metal": (.24, .73), "light": (.23, .06),
    "glass": (.14, .29), "ink": (.66, 0)
}


class Model:
    def __init__(self):
        self.parts = defaultdict(list)

    def grid(self, p, color, bone, mat="cloth", *, wrap=False, loop=False, flip=False,
             normals=None, uv=None):
        """A grid of XYZ points. Outward normal is row derivative cross column derivative."""
        p = np.asarray(p, float)
        rows, cols, _ = p.shape
        if normals is None:
            normals = np.cross(gradient(p, 0, loop), gradient(p, 1, wrap))
            if flip:
                normals = -normals
        if uv is None:
            v, u = np.mgrid[0:rows, 0:cols]
            uv = np.stack((u/(cols-1+int(wrap)), v/(rows-1+int(loop))), axis=-1)
        idx = np.arange(rows*cols).reshape(rows, cols)
        if wrap:
            idx = np.concatenate((idx, idx[:, :1]), axis=1)
        if loop:
            idx = np.concatenate((idx, idx[:1]), axis=0)
        a, b, c, d = idx[:-1, :-1], idx[1:, :-1], idx[:-1, 1:], idx[1:, 1:]
        tri = np.stack((a,b,c, c,b,d), axis=-1).reshape(-1, 3)
        if flip:
            tri = tri[:, ::-1]
        self.add(p, normals, uv, tri, color, bone, mat)

    def add(self, p, normals, uv, tri, color, bone, mat):
        assert mat in FINISH, mat
        col = rgb(color(p) if callable(color) else color)
        col = np.broadcast_to(col, p.shape).reshape(-1, 3)
        weights = bone(p) if callable(bone) else bone if isinstance(bone, dict) else {bone: 1.}
        assert 1 <= len(weights) <= 4, list(weights)
        joint = np.zeros((p.size//3, 4), dtype=np.uint8)
        w = np.zeros_like(joint, dtype=float)
        for i, (name, value) in enumerate(weights.items()):
            joint[:, i] = list(JOINTS).index(name)
            w[:, i] = np.broadcast_to(value, p.shape[:-1]).reshape(-1)
        w /= w.sum(axis=1, keepdims=True)
        self.parts[mat].append((p.reshape(-1, 3)*.001, unit(normals.reshape(-1, 3)),
                                uv.reshape(-1, 2), col, joint, w, tri))

    def lathe(self, profile, color, bone, mat="cloth", *, n=36, sub=3, deform=None,
              start=0, span=TAU, flip=False):
        """Horizontal sections [height, x radius, z radius, optional z, optional x].
        Angles sweep from the front towards the character's right hand.
        """
        rows = spline([list(row)+[0.]*(5-len(row)) for row in profile], sub)
        y, rx, rz, zc, xc = (x[:, None] for x in rows.T)
        wrap = abs(span-TAU)<1e-6
        t = np.linspace(start, start+span, n, endpoint=not wrap)[None, :]
        p = np.stack(np.broadcast_arrays(xc+np.sin(t)*np.maximum(.05,rx), y,
                                          zc-np.cos(t)*np.maximum(.05,rz)), axis=-1)
        if deform:
            p = deform(p, t)
        self.grid(p, color, bone, mat, wrap=wrap, flip=flip)
        return p

    def ball(self, center, radii, color, bone, mat="cloth", *, n=18, m=None, rot=None):
        r = np.broadcast_to(np.asarray(radii, float), (3,))
        a = np.linspace(0, TAU, n, endpoint=False)[None, :]
        b = np.linspace(-pi/2, pi/2, m or n//2+2)[:, None]
        v = np.stack(np.broadcast_arrays(np.cos(b)*np.sin(a), np.sin(b), -np.cos(b)*np.cos(a)), -1)
        p, normal = r*v, v/r
        if rot is not None:
            p, normal = p@rot.T, normal@rot.T
        self.grid(p+center, color, bone, mat, wrap=True, normals=normal)

    def tube(self, path, radii, color, bone, mat="cloth", *, n=10, sub=3, closed=False,
             up=None, flat=1., twist=0., deform=None, caps=True):
        """Parallel-transport sweep, with scalar or per-control-point radii."""
        path = np.asarray(path)
        r = np.broadcast_to(radii, (len(path),))
        line = spline(np.column_stack((path, r)), sub, closed)
        p, radius = line[:, :3], np.maximum(.015, line[:, 3:4])
        tangent = unit(gradient(p, 0, closed))
        if up is None or abs(np.dot(unit(up), tangent[0])) > .999:
            up = frame(tangent[0])[0]
        u = np.empty_like(p)
        for j,t in enumerate(tangent):
            up = up-np.dot(up, t)*t
            up = up/max(1e-9, np.linalg.norm(up))
            u[j] = up
        v = np.cross(u, tangent)
        if closed:
            twist += np.arctan2(np.dot(u[0], v[-1]), np.dot(u[0], u[-1]))
        spin = np.linspace(0, twist, len(p), endpoint=not closed)[:, None]
        a = np.linspace(0, TAU, n, endpoint=False)[None, :]+spin
        ring = p[:, None]+(u*radius)[:, None]*np.cos(a)[..., None]+(v*radius*flat)[:, None]*np.sin(a)[..., None]
        if deform:
            ring = deform(ring, a)
        if not closed and caps:
            ring = np.concatenate((p[:1]+(ring[:1]-p[:1])*.0001, ring,
                                   p[-1:]+(ring[-1:]-p[-1:])*.0001))
        self.grid(ring, color, bone, mat, wrap=True, loop=closed)
        return ring

    def ring(self, center, normal, radius, width, color, bone, mat="metal", *, n=32, m=8):
        u,v = frame(normal)
        a = np.linspace(0, TAU, n, endpoint=False)[:, None]
        self.tube(center+radius*(u*np.cos(a)+v*np.sin(a)), width, color, bone, mat,
                  n=m, sub=1, closed=True, up=normal)

    def disk(self, center, normal, radius, length, color, bone, mat="metal", *, bevel=1., n=24):
        t = unit(normal)
        b = min(bevel, radius*.45, length*.45)
        levels = np.array([-length/2, -length/2, -length/2+b, length/2-b, length/2, length/2])
        r = np.array([.01, radius-b, radius, radius, radius-b, .01])
        # Duplicate axis levels form the flat caps, so transport the frame
        # from the cylinder axis instead of estimating endpoint tangents.
        u,v = frame(t)
        a = np.linspace(0, TAU, n, endpoint=False)[:,None]
        radial = u*np.cos(a)+v*np.sin(a)
        self.grid(center+levels[:,None,None]*t+r[:,None,None]*radial,
                  color,bone,mat,wrap=True)

    def box(self, center, size, color, bone, mat="metal", *, bevel=1.5, rot=None):
        """Rounded box, full XYZ lengths."""
        ext = np.asarray(size)*.5
        b = min(np.min(ext)*.95, max(.001, bevel))
        inner = ext-b
        for k in range(3):
            i, j = (k+1)%3, (k+2)%3
            def levels(axis):
                return np.array([-ext[axis], -inner[axis], inner[axis], ext[axis]])
            for s in (-1, 1):
                xyz = np.empty((4,4,3))
                xyz[..., k] = ext[k]*s
                xyz[..., i] = levels(i)[:, None]*s
                xyz[..., j] = levels(j)[None, :]
                core = np.clip(xyz, -inner, inner)
                normal = unit(xyz-core)
                xyz = core+normal*b
                if rot is not None:
                    xyz, normal = xyz@rot.T, normal@rot.T
                self.grid(xyz+center, color, bone, mat, normals=normal)

    def save(self, path):
        doc = {"asset":{"version":"2.0","generator":"Parallax Protocol crew modeller"},
               "scene":0, "scenes":[{"nodes":[0,len(JOINTS)]}], "meshes":[{"primitives":[]}],
               "accessors":[], "bufferViews":[], "nodes":[], "materials":[]}
        data = bytearray()

        def pack(a, dtype="<f4", bounds=False):
            arr = np.ascontiguousarray(a, dtype=dtype)
            assert np.isfinite(arr).all()
            while len(data)%4:
                data.append(0)
            view = {"buffer":0, "byteOffset":len(data), "byteLength":arr.nbytes}
            doc["bufferViews"].append(view)
            data.extend(arr.tobytes())
            desc = {"bufferView":len(doc["bufferViews"])-1, "count":len(arr),
                    "type":{1:"SCALAR", 2:"VEC2", 3:"VEC3", 4:"VEC4", 16:"MAT4"}[arr.shape[1]],
                    "componentType":{"<f4":5126,"<u4":5125,"u1":5121,"<u2":5123}[dtype]}
            if bounds:
                desc.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
            doc["accessors"].append(desc)
            return len(doc["accessors"])-1

        binds = []
        for i,(name,(parent,pos)) in enumerate(JOINTS.items()):
            delta = pos-point(parent) if parent else pos
            node = {"name":name, "translation":(delta*.001).tolist()}
            if parent:
                doc["nodes"][list(JOINTS).index(parent)].setdefault("children",[]).append(i)
            doc["nodes"].append(node)
            inv = np.eye(4)
            inv[3,:3] = -pos*.001
            binds.append(inv.flatten())
        doc["skins"] = [{"name":"FlightRig","joints":list(range(len(binds))),
                         "skeleton":0,"inverseBindMatrices":pack(binds)}]
        doc["nodes"].append({"name":"Suit","mesh":0,"skin":0})
        for i,(material, pieces) in enumerate(self.parts.items()):
            p, normal, uv, col, joint, weight, tri = zip(*pieces)
            offset = np.cumsum([0]+[len(a) for a in p[:-1]])
            indices = np.concatenate([ids+off for ids,off in zip(tri,offset)])
            rough, metal = FINISH[material]
            doc["materials"].append({"name":material,"pbrMetallicRoughness":{
                "roughnessFactor":rough, "metallicFactor":metal}})
            srgb = np.clip(np.concatenate(col), 0., 1.)
            linear = np.where(srgb<=.04045, srgb/12.92, ((srgb+.055)/1.055)**2.4)
            normal = np.concatenate(normal)
            normal[np.linalg.norm(normal,axis=1)<.01] = Y
            attributes = {"POSITION":pack(np.concatenate(p), bounds=True),
                          "NORMAL":pack(normal), "TEXCOORD_0":pack(np.concatenate(uv)),
                          "COLOR_0":pack(linear), "JOINTS_0":pack(np.concatenate(joint),"u1"),
                          "WEIGHTS_0":pack(np.concatenate(weight))}
            ids = pack(indices.reshape(-1,1), "<u2" if indices.max()<65536 else "<u4")
            doc["meshes"][0]["primitives"].append({"attributes":attributes,"indices":ids,"material":i})
        data.extend(b"\0"*((-len(data))%4))
        doc["buffers"] = [{"byteLength":len(data)}]
        desc = json.dumps(doc,separators=(",",":")).encode()
        desc += b" "*((-len(desc))%4)
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("wb") as out:
            out.write(struct.pack("<4sIII4s",b"glTF",2,28+len(desc)+len(data),len(desc),b"JSON"))
            out.write(desc)
            out.write(struct.pack("<I4s",len(data),b"BIN\0"))
            out.write(data)
