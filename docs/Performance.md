# 1440p Cinematic performance · 24 December 2026

[Tested Windows x64 build (1.0)](../dist/Wave2/Parallax%20Protocol.exe) · [Results for each room and pass](evidence/Cinematic1440.csv) · [Raw frame timings](evidence/CinematicTraces.zip) · [Test program](../tools/frametimes.py) · [Replay](../tests/benchmark.gd)

**Vulkan is the default.** On the same unoptimized two-wave executable it led Direct3D 12 in all seven scenes. The aggregate for the six campaign fights was 102.4 against 90.4 FPS, a 13.2% advantage. Wave 34 ran at 69.2 against 65.9 FPS. These were the first retail passes in Vulkan-first order. The first paired development run also favored Vulkan, with roughly 107 against 93 FPS in the campaign rooms.

**Final build.** Windows later repeatedly failed Vulkan swapchain creation on this desktop. The same failure occurred in a minimal window on both Godot 4.5.1 and 4.6.3. The cause remains unknown. The [startup check](../game/boot.gd) gives Vulkan eight frames and retries the executable once on Direct3D 12 after sustained presentation failure, before touching the save. That recovery ran successfully. The final Vulkan timing attempt failed preflight and was excluded. There is no measured post-optimization Vulkan result.

## Standalone executable results

The first pair used a single pre-optimization EXE, first on Vulkan and then on Direct3D 12. All remaining columns use Direct3D 12. Values are frames per second. The last column gives the slowest complete one-second interval across the two final runs of each scene.

| Chamber | First Vulkan | First D3D12 | Warm D3D12 before | Final A | Final B | Low 1 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Optics | 97.5 | 90.3 | 92.5 | 93.9 | 93.8 | 88.5 |
| Electromagnetism | 98.1 | 91.7 | 92.7 | 94.3 | 93.2 | 82.2 |
| Thermodynamics | 103.5 | 89.1 | 88.8 | 90.4 | 90.3 | 85.9 |
| Gravity | 95.8 | 92.7 | 96.1 | 96.9 | 96.8 | 92.6 |
| Acoustics | 109.3 | 91.2 | 92.8 | 93.3 | 94.4 | 89.1 |
| Singularity | 112.1 | 87.7 | 91.3 | 93.3 | 97.3 | 84.3 |
| Continuum 34 | 69.2 | 65.9 | 72.5 | 76.0 | 79.5 | 58.0 |

Combining all timed frames from both final tests gives **93.9 FPS in the campaign samples** and **77.7 FPS in Continuum**. The warmed Direct3D baseline was 92.3 and 72.5 FPS respectively. Room-to-room differences can be close to the variation between repeats. The most useful change was that one large fight no longer stalled for nearly 60 ms while generating a group of new enemies.

**The 120 FPS target and a strict 60 FPS floor were not met.** During combat 70 of 5,880 frames exceeded 16.67 ms, including 63 in Continuum. Its 95th percentile frame times were 18.29 and 15.88 ms. Its slowest second was 58.02 FPS. The longest single frame across both final passes was 34.35 ms in Electromagnetism. All six campaign samples stayed above 82 FPS measured over any full second.

### Changes during the 20-minute pass

* The [formation planner](../world/formation.gd) uses the seeded species list to prepare models one at a time during countdowns. The simulation still rolls the real enemy attributes and positions. On Continuum frame 197, three simultaneous kills split into six new opponents. The warm baseline spent 36.37 ms in the game update and 58.38 ms on that frame. The final passes took 7.40 and 8.29 ms in the update, 22.61 and 25.76 ms overall. Holding models in reserve trades memory for smoother arrivals.
* The [cover index](../game/arena.gd) narrows the candidate list for small projectile sweeps, retaining obstacle order and exact segment intersections. Long sweeps retain the full search. The [equivalence test](../tests/spatial.gd) matched 105,000 pairs of shot and ground queries.
* Incoming rounds share an instanced mesh per payload. Animation on enemies well behind the camera can skip skeleton updates. Damage, links, trajectories and warnings continue. Sky and light shaders avoid evaluating invisible regions while keeping the overlapping horizon, volumetric samples and native world scale.
* The first unoptimized Vulkan frame in Optics took 9.25 seconds after assembly. The corresponding Direct3D frame took 6.82 seconds. First-use stalls also occurred inside timed combat. The export now embeds 75 Vulkan cache entries using the [Godot shader baker](https://docs.godotengine.org/en/4.5/tutorials/performance/pipeline_compilations.html#shader-baker). Hardware-specific pipelines still have to be created. First launch after installing or changing drivers may take several seconds. The final passes used warm driver caches and do not establish a new cold startup time.

### Method and reproduction

Windows x64, Ryzen 5 5600X, Radeon RX 7600, Godot 4.5.1 Forward+. Each test reads back the 2560 × 1440 framebuffer before the benchmark and checks the actual driver, 1.0 world scale, TAA, Cinematic and uncapped presentation. The game retains its effects, four-sample gun viewport and quality settings. Fixed gameplay input advances at 1/60 s per rendered frame. The off-screen native window has V-Sync disabled and an isolated memory profile. Audio processing runs through the dummy device. This is a repeatable workload, not a measurement of monitor latency.

The replay uses 110 settling frames followed by 420 timed frames per scene. No screenshot is taken between timed frames. Invulnerability keeps the route stable. It pans, fires, jumps and dashes. Wave 34 reaches 18 live opponents and 121 simultaneous shots. FPS is frame count divided by elapsed time. The one-second minimum uses sliding intervals with fractional boundary frames. Frame tails include hitches. The raw archive contains all 18,550 frames from the five accepted runs. Negative frame indices denote settling. The CSV separates the settling peak and synchronous room assembly from combat. The tests sample fixed routes, not every possible seed.

```powershell
python tools/frametimes.py --build dist --drivers vulkan d3d12 --rounds 2
python tools/frametimes.py --build dist --drivers d3d12 --rounds 2 --tag direct
```

The timing script deliberately bypasses automatic graphics recovery, so it rejects a failed driver instead of attributing another driver's work to it. Run the second command separately if Vulkan presentation fails. The pre-optimization binary was measured from `.work/Wave2Win45` with SHA-256 `40BFF6BD5E7CB5A7B2E95D1495C698BCF041A9CF11EDBB779C1A610925E60328`. The shipped binary is identified in the [verification report](Verification.md).
