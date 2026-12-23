"""Rebuild one character for inspection or all the shipped skinned meshes."""
from argparse import ArgumentParser
from pathlib import Path
import importlib
from mesh import Model
import body

ROOT = Path(__file__).resolve().parents[2]
CREW = ("ayla","ivo","sora","pax","lumi","niko","vega","mica")


def fit(m):
    coat = body.jacket(m)
    coat.badge()
    coat.belt()
    body.sleeves(m)
    body.hands(m)
    for s in (-1,1):
        body.pauldron(m,s,"197e87")
    body.trousers(m)
    from face import Face
    Face(m,skin="d59168",freckles=37)


def build(name, preview):
    model = Model()
    if name=="fit":
        fit(model)
    else:
        importlib.import_module(name).build(model)
    path = ROOT/(".work" if preview or name=="fit" else "assets/crew")/(name+".glb")
    model.save(path)
    triangles = sum(len(part[-1]) for group in model.parts.values() for part in group)
    print(f"{path.name}: {triangles:,} triangles, {len(model.parts)} surfaces, {path.stat().st_size/1e6:.2f} MB")


if __name__ == "__main__":
    cli = ArgumentParser(description=__doc__)
    cli.add_argument("names",nargs="*")
    cli.add_argument("--preview",action="store_true",help="write to .work for the review turntable")
    args = cli.parse_args()
    for name in args.names or CREW:
        build(name,args.preview)
