# Flight rig and crew models

The eight editable, skinned glTFs share the same 56 rest joints. Godot animates them through [puppet.gd](../../world/crew/puppet.gd). The skeleton lives entirely in the renderer. The sim and the first-person view model have no dependency on these meshes.

## Authoring

Python 3 and NumPy are enough to rebuild the assets. The artist sources live here so the skinned models can be regenerated without a DCC plug-in. Run commands from the project root. For example, to work on Ayla, use

```powershell
python tools/crew/build.py ayla --preview
& .\.tools\Godot_v4.5.1-stable_win64_console.exe --path . --windowed --resolution 960x960 --position "-3400,-2100" --audio-driver Dummy --disable-vsync --quit-after 180 --script res://tests/crew_view.gd -- ayla
```

The first command writes a temporary GLB in `.work`. The second loads the file directly into the Godot review scene and captures `.work/ayla_face.png`, `ayla_eyes.png`, `ayla_portrait.png`, `ayla_front.png`, `ayla_back.png`, `ayla_run.png`, `ayla_grip.png` and `ayla_down.png`. Pass `--quick` after the name for just the first three images. Use `fit` as the name to see a neutral fitting model. Use `--imported` after a specialist's name to check the imported asset.

Run `python tools/crew/build.py` to bake the whole cast in `assets/crew`, or supply names to update a subset. Run a Godot import after baking. The baked files ship with the project, so Python isn't needed to run it.

## Coordinates and surfaces

* Each character module provides `build(m)`, where `m` is a `mesh.Model`. Design in millimetres. Y is up, -Z is forward, +X is the character's right (viewer left). The floor is 0, pelvis 922, shoulders 1370, chin 1490, eyes 1614, scalp 1763. Use `rig.py` for the exact rest coordinates. All rest bases are identity.
* `m.ball(center, radii, color, bone, mat)` takes half-extents. `m.box(center, size, color, bone, mat)` takes full lengths. Both accept `rot=rotation(axis,radians)`. `m.disk(center, normal, radius, length, color, bone, mat)` makes a bevelled cylinder, `m.ring` takes tube radius instead of length.
* `m.tube(points, radii, color, bone, mat)` sweeps a Catmull-Rom path with a scalar or per-point radius. `n` controls the section, `sub` samples each path interval. Use `up` and `flat` for ovals. `m.lathe` joins horizontal sections of ascending [Y, X radius, Z radius, optional Z centre, optional X centre]. Angle zero faces forward and positive angles go towards +X. `m.grid` makes freeform parametric surfaces. Normals are row derivative cross column derivative. Reverse with `flip=True`. Materials are single-sided.
* Colours are six-digit sRGB, floats 0–1 or a function of the (...,3) position array. Finishes are skin, mouth, eye, shine, hair, fur, cloth, leather, ceramic, metal, light, glass and ink. Glass is polished opaque material. Use actual openings for transparent details. Use shine for small eye glints, light for energy and illuminated strips. Colour and finish are batched by surface.
* Bind rigid accents to a bone name, blend with a dict of bone weights, or use `rig.trunk`, `rig.neck`, `rig.arm(s)`, `rig.leg(s)` or `rig.chain` for continuous surfaces. Sides are +1 for R, -1 for L. Bind flexible hair to Head plus Hair, HairTip or LockL/R. The tail and antenna have separate secondary motion. LidR/L blink. EyeR/L are their children and follow gaze. BrowR/L lift independently. Rigged hands are provided by `body.hands`.
* `body.jacket` returns a Coat for panels, seams, crest, belt and gear using the garment surface. `body.sleeve`, `body.pauldron` and `body.trousers` provide starting patterns. Set your own shapes, palette, materials and detailing. The shared fitted reference in `build.py` illustrates the basics.
* `face.Face` sculpts a human face, with parameters for proportions, colour, eye shape, expression and age. `Face.at` gives positions on the facial surface. `face.lock` creates tapered locks with longitudinal highlights. Design hair from all sides, including crown, temples, nape and back. The head profile and landmark heights are in `face.py`.
* The design references are `assets/crew/team.png` and `assets/crew/reserve.png` in row-major order. The upper body carries the identifying features. Extrapolate the boots, legs, gloves and rear of each design from the portrait. Check both the title-camera close-up and three-quarter gameplay poses.
