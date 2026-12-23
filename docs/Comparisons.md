# Visual comparisons

These are native Direct3D 12 captures of Parallax Protocol. Each row uses the same scene, camera setup and input sequence. The first column was recorded after the final menu review. Open an image at its native resolution to inspect a small part. The [polish log](PolishLog.md) describes the work and the test limits.

The [equipment and enemy camera log](evidence/CameraViews.csv) records the seed, hero, loadout, position, orientation, field of view and frame size for 116 poses per pass. The [test driver](../tests/collection.gd) places each enemy in front of the player and turns it into its attack. For the close-ups, it hides the weapon and HUD so the entire silhouette can be seen. Weapon views use the normal in-game camera and inspection controls.

Chambers and combat use [scripted movement](../tests/benchmark.gd) or [specialist input sequences](../tests/power_views.gd). [Laboratory captures](../tests/lab_views.gd) follow a fixed approach path. The [menu test](../tests/menu_matrix.gd) supplies complete inventories, different unlock states and input events. The menu, laboratory and combat views can differ in animation phase, procedural particles and the HUD.

## Equipment and suits

| View | After menu review | Wave 1 | Wave 2 |
| --- | --- | --- | --- |
| Ayla inspecting Lumen | [After menu review](captures/wave0/grip.png) | [Wave 1](captures/wave1/grip.png) | [Wave 2](captures/wave2/grip.png) |
| Ivo holding Sunburst | [After menu review](captures/wave0/suit.png) | [Wave 1](captures/wave1/suit.png) | [Wave 2](captures/wave2/suit.png) |
| Mica inspecting Kelvin | [After menu review](captures/wave0/syrup.png) | [Wave 1](captures/wave1/syrup.png) | [Wave 2](captures/wave2/syrup.png) |
| PAX-9 inspecting Carom | [After menu review](captures/wave0/operator.png) | [Wave 1](captures/wave1/operator.png) | [Wave 2](captures/wave2/operator.png) |
| Sora inspecting Cyclotron | [After menu review](captures/wave0/rotor.png) | [Wave 1](captures/wave1/rotor.png) | [Wave 2](captures/wave2/rotor.png) |
| Faraday during reload | [After menu review](captures/wave0/canister.png) | [Wave 1](captures/wave1/canister.png) | [Wave 2](captures/wave2/canister.png) |
| Quasar in an alternate finish | [After menu review](captures/wave0/finish.png) | [Wave 1](captures/wave1/finish.png) | [Wave 2](captures/wave2/finish.png) |
| Sunburst and pendant | [After menu review](captures/wave0/clock.png) | [Wave 1](captures/wave1/clock.png) | [Wave 2](captures/wave2/clock.png) |
| Halo and pendant | [After menu review](captures/wave0/cat.png) | [Wave 1](captures/wave1/cat.png) | [Wave 2](captures/wave2/cat.png) |
| Lumen during reload | [After menu review](captures/wave0/charge.png) | [Wave 1](captures/wave1/charge.png) | [Wave 2](captures/wave2/charge.png) |

## Manifestations and guardians

| View | After menu review | Wave 1 | Wave 2 |
| --- | --- | --- | --- |
| Fleck | [After menu review](captures/wave0/grit.png) | [Wave 1](captures/wave1/grit.png) | [Wave 2](captures/wave2/grit.png) |
| Ray | [After menu review](captures/wave0/ray.png) | [Wave 1](captures/wave1/ray.png) | [Wave 2](captures/wave2/ray.png) |
| Anvil turning to attack | [After menu review](captures/wave0/anvil.png) | [Wave 1](captures/wave1/anvil.png) | [Wave 2](captures/wave2/anvil.png) |
| Resonator | [After menu review](captures/wave0/drum.png) | [Wave 1](captures/wave1/drum.png) | [Wave 2](captures/wave2/drum.png) |
| Dipole | [After menu review](captures/wave0/arc.png) | [Wave 1](captures/wave1/arc.png) | [Wave 2](captures/wave2/arc.png) |
| The Iris | [After menu review](captures/wave0/iris.png) | [Wave 1](captures/wave1/iris.png) | [Wave 2](captures/wave2/iris.png) |
| Magnetar | [After menu review](captures/wave0/gauss.png) | [Wave 1](captures/wave1/gauss.png) | [Wave 2](captures/wave2/gauss.png) |
| The Binary in profile | [After menu review](captures/wave0/sol.png) | [Wave 1](captures/wave1/sol.png) | [Wave 2](captures/wave2/sol.png) |
| Atlas | [After menu review](captures/wave0/atlas.png) | [Wave 1](captures/wave1/atlas.png) | [Wave 2](captures/wave2/atlas.png) |
| The Choir | [After menu review](captures/wave0/choir.png) | [Wave 1](captures/wave1/choir.png) | [Wave 2](captures/wave2/choir.png) |
| The Choir turning | [After menu review](captures/wave0/choir-side.png) | [Wave 1](captures/wave1/choir-side.png) | [Wave 2](captures/wave2/choir-side.png) |
| Event Horizon turning | [After menu review](captures/wave0/umbra.png) | [Wave 1](captures/wave1/umbra.png) | [Wave 2](captures/wave2/umbra.png) |

## Chambers and combat

| View | After menu review | Wave 1 | Wave 2 |
| --- | --- | --- | --- |
| Prism Hall | [After menu review](captures/wave0/prism.png) | [Wave 1](captures/wave1/prism.png) | [Wave 2](captures/wave2/prism.png) |
| Relay Stack | [After menu review](captures/wave0/electrical.png) | [Wave 1](captures/wave1/electrical.png) | [Wave 2](captures/wave2/electrical.png) |
| Heat Exchange | [After menu review](captures/wave0/thermal.png) | [Wave 1](captures/wave1/thermal.png) | [Wave 2](captures/wave2/thermal.png) |
| Orbital Mill | [After menu review](captures/wave0/gravity.png) | [Wave 1](captures/wave1/gravity.png) | [Wave 2](captures/wave2/gravity.png) |
| Baffle Array | [After menu review](captures/wave0/sound.png) | [Wave 1](captures/wave1/sound.png) | [Wave 2](captures/wave2/sound.png) |
| Elliptic Orbit | [After menu review](captures/wave0/singularity.png) | [Wave 1](captures/wave1/singularity.png) | [Wave 2](captures/wave2/singularity.png) |
| Continuum at the start of wave 34 | [After menu review](captures/wave0/continuum.png) | [Wave 1](captures/wave1/continuum.png) | [Wave 2](captures/wave2/continuum.png) |
| Optics in motion | [After menu review](captures/wave0/beam.png) | [Wave 1](captures/wave1/beam.png) | [Wave 2](captures/wave2/beam.png) |
| Continuum in motion | [After menu review](captures/wave0/relay.png) | [Wave 1](captures/wave1/relay.png) | [Wave 2](captures/wave2/relay.png) |
| Continuum under fire | [After menu review](captures/wave0/shower.png) | [Wave 1](captures/wave1/shower.png) | [Wave 2](captures/wave2/shower.png) |
| Time dilation | [After menu review](captures/wave0/volley.png) | [Wave 1](captures/wave1/volley.png) | [Wave 2](captures/wave2/volley.png) |
| Deep freeze with motion and flashes off | [After menu review](captures/wave0/quiet.png) | [Wave 1](captures/wave1/quiet.png) | [Wave 2](captures/wave2/quiet.png) |

## Station hardware

| View | After menu review | Wave 1 | Wave 2 |
| --- | --- | --- | --- |
| Sealed portal | [After menu review](captures/wave0/station.png) | [Wave 1](captures/wave1/station.png) | [Wave 2](captures/wave2/station.png) |
| Open portal | [After menu review](captures/wave0/unlocked.png) | [Wave 1](captures/wave1/unlocked.png) | [Wave 2](captures/wave2/unlocked.png) |
| Electromagnetism approach | [After menu review](captures/wave0/laboratory.png) | [Wave 1](captures/wave1/laboratory.png) | [Wave 2](captures/wave2/laboratory.png) |
| Low cover | [After menu review](captures/wave0/block.png) | [Wave 1](captures/wave1/block.png) | [Wave 2](captures/wave2/block.png) |
| Observation gallery | [After menu review](captures/wave0/glass.png) | [Wave 1](captures/wave1/glass.png) | [Wave 2](captures/wave2/glass.png) |
| Gallery from below | [After menu review](captures/wave0/desk.png) | [Wave 1](captures/wave1/desk.png) | [Wave 2](captures/wave2/desk.png) |
| Laboratory readout | [After menu review](captures/wave0/jam.png) | [Wave 1](captures/wave1/jam.png) | [Wave 2](captures/wave2/jam.png) |
| Sample bank | [After menu review](captures/wave0/ampoules.png) | [Wave 1](captures/wave1/ampoules.png) | [Wave 2](captures/wave2/ampoules.png) |
| Cold containment | [After menu review](captures/wave0/defrost.png) | [Wave 1](captures/wave1/defrost.png) | [Wave 2](captures/wave2/defrost.png) |
| Acoustic test | [After menu review](captures/wave0/apparatus.png) | [Wave 1](captures/wave1/apparatus.png) | [Wave 2](captures/wave2/apparatus.png) |
| Induction rig | [After menu review](captures/wave0/coil.png) | [Wave 1](captures/wave1/coil.png) | [Wave 2](captures/wave2/coil.png) |
| Singularity experiment | [After menu review](captures/wave0/observatory.png) | [Wave 1](captures/wave1/observatory.png) | [Wave 2](captures/wave2/observatory.png) |
| Quartermaster on approach | [After menu review](captures/wave0/supplies.png) | [Wave 1](captures/wave1/supplies.png) | [Wave 2](captures/wave2/supplies.png) |
| Recovery pickup | [After menu review](captures/wave0/biogel.png) | [Wave 1](captures/wave1/biogel.png) | [Wave 2](captures/wave2/biogel.png) |

## Crew, focus and menus

| View | After menu review | Wave 1 | Wave 2 |
| --- | --- | --- | --- |
| Launch bay | [After menu review](captures/wave0/menu.png) | [Wave 1](captures/wave1/menu.png) | [Wave 2](captures/wave2/menu.png) |
| Saved expedition | [After menu review](captures/wave0/route.png) | [Wave 1](captures/wave1/route.png) | [Wave 2](captures/wave2/route.png) |
| Ayla Noor | [After menu review](captures/wave0/pilot.png) | [Wave 1](captures/wave1/pilot.png) | [Wave 2](captures/wave2/pilot.png) |
| Lumi Bell | [After menu review](captures/wave0/crew.png) | [Wave 1](captures/wave1/crew.png) | [Wave 2](captures/wave2/crew.png) |
| PAX-9 | [After menu review](captures/wave0/pax.png) | [Wave 1](captures/wave1/pax.png) | [Wave 2](captures/wave2/pax.png) |
| Late-game equipment | [After menu review](captures/wave0/kit.png) | [Wave 1](captures/wave1/kit.png) | [Wave 2](captures/wave2/kit.png) |
| Inspection by pointer | [After menu review](captures/wave0/pointer.png) | [Wave 1](captures/wave1/pointer.png) | [Wave 2](captures/wave2/pointer.png) |
| Inspection by navigation | [After menu review](captures/wave0/comparison.png) | [Wave 1](captures/wave1/comparison.png) | [Wave 2](captures/wave2/comparison.png) |
| Supply with credits | [After menu review](captures/wave0/shop.png) | [Wave 1](captures/wave1/shop.png) | [Wave 2](captures/wave2/shop.png) |
| Guide, essentials | [After menu review](captures/wave0/field.png) | [Wave 1](captures/wave1/field.png) | [Wave 2](captures/wave2/field.png) |
| Guide, weapons | [After menu review](captures/wave0/gear.png) | [Wave 1](captures/wave1/gear.png) | [Wave 2](captures/wave2/gear.png) |
| Guide, findings | [After menu review](captures/wave0/research.png) | [Wave 1](captures/wave1/research.png) | [Wave 2](captures/wave2/research.png) |
| Guide, pendant collection | [After menu review](captures/wave0/keepsakes.png) | [Wave 1](captures/wave1/keepsakes.png) | [Wave 2](captures/wave2/keepsakes.png) |
| Settings | [After menu review](captures/wave0/controls.png) | [Wave 1](captures/wave1/controls.png) | [Wave 2](captures/wave2/controls.png) |
| Victory report | [After menu review](captures/wave0/debrief.png) | [Wave 1](captures/wave1/debrief.png) | [Wave 2](captures/wave2/debrief.png) |

## Repeating these views

Use [gallery.py](../tools/gallery.py) from the project root on Windows with the portable Godot build described in the [README](../README.md). It starts an isolated test session for each selected case. Its output goes under `.work/gallery` in a fresh directory. It checks the captured equipment and enemy camera log when running the poses case.

```powershell
python tools/gallery.py --cases poses lab services menu
python tools/gallery.py --cases timing
```

Omit `--cases` to capture all available views. The timing case uses Cinematic quality at 1600 × 900. Run it on its own when comparing speed. [Frame measurements](evidence/FrameTimes.csv) retain the full seven-scene data, including the slowest sampled frame, warm-up peak and separate chamber assembly time. In the scene names, CON is a high-density Continuum wave. The other six entries use regular combat rooms. Each timed segment lasts 420 rendered frames after 110 warm-up frames. Playback uses a fixed simulation step. A test grants temporary invulnerability so the view survives the entire comparison.
