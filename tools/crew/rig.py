"""Rest pose used by all eight crew meshes. Millimetres, Y up, forward -Z."""
import numpy as np


JOINTS = {}


def joint(name, parent, x, y, z):
    JOINTS[name] = (parent, np.array((x, y, z), dtype=float))


joint("Pelvis", None, 0, 922, 0)
joint("Spine", "Pelvis", 0, 1040, 0)
joint("Chest", "Spine", 0, 1210, 0)
joint("Neck", "Chest", 0, 1430, 0)
joint("Head", "Neck", 0, 1510, 0)
joint("Jaw", "Head", 0, 1550, -30)
joint("Hair", "Head", 0, 1690, 75)
joint("HairTip", "Hair", 0, 1520, 148)
joint("Antenna", "Head", 0, 1730, 0)
joint("Tail", "Pelvis", 0, 904, 111)
joint("TailMid", "Tail", 0, 708, 263)
joint("TailTip", "TailMid", 0, 588, 459)
for s, side in ((1, "R"), (-1, "L")):
    joint("Lid" + side, "Head", s*47, 1609, -113)
    joint("Eye" + side, "Lid" + side, s*47, 1614, -113)
    joint("Brow" + side, "Head", s*47, 1640, -110)
    joint("Lock" + side, "Head", s*94, 1658, -48)
    joint("Clavicle" + side, "Chest", s*56, 1385, 0)
    joint("UpperArm" + side, "Clavicle" + side, s*198, 1370, 0)
    joint("Forearm" + side, "UpperArm" + side, s*289, 1085, 0)
    joint("Hand" + side, "Forearm" + side, s*370, 831, 0)
    for finger, z, length in (("Index", -33, 38), ("Middle", -11, 42),
                              ("Ring", 11, 38), ("Pinky", 32, 32)):
        joint(finger + side, "Hand" + side, s*370, 745, z)
        joint(finger + "Tip" + side, finger + side, s*370, 745-length, z)
    joint("Thumb" + side, "Hand" + side, s*357, 798, -31)
    joint("ThumbTip" + side, "Thumb" + side, s*339, 769, -55)
    joint("Thigh" + side, "Pelvis", s*94, 922, 0)
    joint("Shin" + side, "Thigh" + side, s*106, 508, -24)
    joint("Foot" + side, "Shin" + side, s*118, 99, 0)
    joint("Toe" + side, "Foot" + side, s*118, 38, -111)


def point(name):
    return JOINTS[name][1]


def side(s):
    return "R" if s > 0 else "L"


def smooth(a, b, x):
    u = np.clip((x-a)/(b-a), 0, 1)
    return u*u*(3-2*u)


def chain(axis, *stops):
    """Linear skin weights with a smooth transition at each joint."""
    def skin(p):
        x = p[..., axis]
        remaining = np.ones_like(x)
        result = {}
        for bone, center, width in stops[:-1]:
            w = smooth(center-width, center+width, x)
            result[bone] = remaining*(1-w)
            remaining = remaining*w
        result[stops[-1]] = remaining
        return result
    return skin


trunk = chain(1, ("Pelvis", 1015, 85), ("Spine", 1172, 100), "Chest")
neck = chain(1, ("Chest", 1432, 37), ("Neck", 1510, 44), "Head")


def arm(s):
    end = side(s)
    return chain(1, ("Hand"+end, 827, 23), ("Forearm"+end, 1085, 61), "UpperArm"+end)


def leg(s):
    end = side(s)
    return chain(1, ("Foot"+end, 96, 42), ("Shin"+end, 508, 80),
                 ("Thigh"+end, 936, 74), "Pelvis")
