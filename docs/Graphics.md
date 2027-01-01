# Graphics and frame times

## Godot 4.8 · Windows 1.7.1 · 2 January 2027

Run **Benchmark 1440p.cmd** beside the game. It runs once and writes **Benchmark 1440p.txt** in the same folder. The game uses a temporary profile, so the replay leaves your saved run and graphics settings alone.

The [replay](../game/benchmark.gd) runs six co-op fights with both pilots on this PC, then wave 34 of Continuum solo. Each fight gets 110 warm-up frames and 420 timed frames. The results pool the six campaign fights and report the solo wave separately. The 5% and 1% lows use the mean time of the slowest frames in each group, rounding the frame count up.

### One 1440p pass per build

The Windows builds ran on a Radeon RX 7600 with Direct3D 12 and Forward+. Both used native 2560 × 1440, Cinematic, TAA, 4× weapon MSAA, V-Sync off and no frame cap. All seven fights matched on final combat state, peak enemies and peak projectiles. The [logs and raw frame times](evidence/Godot48.zip) include the build hashes and all warm-up frames.

| Fight | Build | Average FPS | 5% low | 1% low |
|---|---|---:|---:|---:|
| Campaign | 1.6.2 · Godot 4.5.1 | 98.88 | 81.07 | 64.64 |
| Campaign | 1.7.1 · Godot 4.8 | 102.95 | 84.09 | 69.35 |
| Wave 34 | 1.6.2 · Godot 4.5.1 | 93.18 | 57.39 | 28.97 |
| Wave 34 | 1.7.1 · Godot 4.8 | 101.56 | 84.33 | 67.54 |

Across all 2,940 timed frames, the average rose from 98.03 to 102.75 FPS. Optics was the only room with a lower average, moving from 98.30 to 97.65 FPS. Background browser activity and shader cache state can affect a single pass. In particular, the wave 34 1% low covers just five frames, including an 85.6 ms frame on 1.6.2. These measurements describe the two builds on this PC.

The first 4.8 build used one large area light along each glazed wall. The three affected fights ran 15–17% slower. Version 1.7.1 keeps the original local lights and the floor shader’s window reflections. The new contact shadows, guided projectile trails and projected field markings stay enabled on Cinematic. Mesh detail follows projected size, with a tighter threshold for the weapon.

For frame-by-frame data, run `python tools/frametimes.py` from the project root. This uses the same one-pass defaults and puts the logs, raw timings and summaries in `.work`. To place the launcher beside a fresh export, run `python tools/frametimes.py --make-kit`.

## Archive · Windows 1.4 · 25 December 2026

The following measurements and launcher instructions describe the earlier 1.4 packages.

[Windows x64 game](../dist/Optimized/Parallax%20Protocol.exe) · [Game and benchmark ZIP](../dist/Parallax-Protocol-Optimized.zip) · [Results](evidence/optimized/Results.csv) · [Room statistics](evidence/optimized/Workload.csv) · [Raw timings and logs](evidence/optimized/FrameTimes.zip)

## Settings for two players

- **RX 7600, 2560 × 1440** — Keep **Cinematic** and **Preset scale**. Try **80 FPS** for quieter play. The game can use the extra frame time for difficult scenes. Choose **Uncapped** and disable **Vertical sync** to see maximum throughput.
- **GTX 1060 6 GB, 1920 × 1080** — Start on **Balanced** with a **60 FPS** limit. Keep the preset resolution if it holds 60. If large fights dip, try **FSR 85%**, then **FSR 70%** or **Economy**. FSR changes only the room. The gun, ammo display and HUD keep their own resolutions. Each player can choose settings independently.
- **Check the older PC** — Extract the ZIP to a writable folder and close the game. Run **Benchmark 1080p.cmd** and select **B** for Balanced. **F** and **G** test its FSR options. **E** tests Economy and **C** tests Cinematic. The benchmark writes a report next to the executable and leaves the player profile alone. Look at the 1% lows, try a real late fight together, then set the cap in the game.

In **Settings → Display**, drag **FPS limit** fully left for uncapped, or choose 30–360 FPS. Left and Right adjust one FPS at a time. Confirm cycles 60, 90, 120, 144, 165, 240, 360 and uncapped. The original game had a fixed 240 FPS ceiling in ordinary play. Existing profiles keep their sync and quality settings. The new background option reduces the limit to 30 FPS while another app has focus and restores the chosen cap on return. A lower screen refresh limit can still apply with Vertical sync enabled.

The GTX 1060 guidance is a starting point. All performance figures below were measured on one Windows PC with a **Radeon RX 7600** (driver 32.0.32029.2010) and **Ryzen 5 5600X**. The requested 200 FPS average is a target for this PC. GPU time, processor load and the cost of individual effects differ across systems.

## Paired combat results

Values are FPS. Each row pools four runs of the same six two-player fights for **10,080 timed frames per build**. Both builds used Godot 4.5.1 Forward+ on Direct3D 12 with the same window and framebuffer size, V-Sync off, no cap and no FSR override. With the display off, the packaged game detected a Vulkan swap-chain failure on this PC and automatically restarted once on Direct3D 12. The fallback completed its combat, audio and restore self-check. No Vulkan timings enter this comparison. Normal startup still tries Vulkan and retains the existing Direct3D 12 fallback.

### 2560 × 1440

On Cinematic the slowest complete second improved from 68.0 to 91.8 FPS. The longest timed frame fell from 20.87 to 14.39 ms.

| Preset | Original avg | 5% low | 1% low | New avg | 5% low | 1% low | Avg change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 144.02 | 95.17 | 75.94 | 275.06 | 164.92 | 134.90 | +91.0% |
| Balanced | 128.96 | 80.19 | 64.89 | 198.39 | 134.18 | 112.17 | +53.8% |
| Cinematic | 93.77 | 77.65 | 65.57 | 101.52 | 88.26 | 84.88 | +8.3% |

### 1920 × 1080

Balanced exceeded 200 FPS overall. Individual room averages ranged from 194.9 in The Singularity to 257.1 in Optics. Godot reported a peak of 1,555 MiB on the optimized preset.

| Preset | Original avg | 5% low | 1% low | New avg | 5% low | 1% low | Avg change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 141.47 | 94.82 | 80.64 | 273.54 | 169.59 | 144.97 | +93.4% |
| Balanced | 129.38 | 85.73 | 71.73 | 221.23 | 135.21 | 112.26 | +71.0% |
| Cinematic | 116.46 | 85.15 | 75.46 | 136.32 | 115.68 | 107.42 | +17.1% |

### 1920 × 1080, fifth-sector Meltdown

Two additional rounds per build put two upgraded pilots into late formations across all six environments. Each cell covers **5,040 timed frames**. Every room reached ten enemies, with up to 26 simultaneous projectiles. Balanced had the strongest 1% low here. Economy averaged just under 200 FPS.

| Preset | Original avg | 5% low | 1% low | New avg | 5% low | 1% low | Avg change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 118.79 | 81.80 | 70.31 | 195.89 | 113.20 | 92.02 | +64.9% |
| Balanced | 111.37 | 82.42 | 72.67 | 173.38 | 115.50 | 101.65 | +55.7% |
| Cinematic | 105.44 | 76.76 | 68.31 | 129.40 | 107.62 | 95.11 | +22.7% |

Across the standard and Meltdown comparisons, none of the 75,600 optimized co-op frames on this PC exceeded the 16.67 ms budget for 60 FPS. The longest was 15.09 ms. That excludes room loads and warm-up, and says nothing definitive about a different GPU.

### Continuum wave 34, solo

This is a separate high-density wave with the swarm loadout. These tables use the four regular rounds, **1,680 timed frames per build and preset**. The co-op numbers above exclude this wave.

**2560 × 1440**

| Preset | Original avg | 5% low | 1% low | New avg | 5% low | 1% low | Avg change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 87.67 | 59.18 | 50.45 | 148.08 | 104.70 | 93.08 | +68.9% |
| Balanced | 78.07 | 55.44 | 49.09 | 125.75 | 85.57 | 75.91 | +61.1% |
| Cinematic | 76.32 | 55.79 | 48.51 | 98.60 | 79.48 | 69.27 | +29.2% |

**1920 × 1080**

| Preset | Original avg | 5% low | 1% low | New avg | 5% low | 1% low | Avg change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 86.78 | 65.10 | 58.71 | 148.40 | 106.16 | 95.27 | +71.0% |
| Balanced | 80.96 | 53.91 | 43.95 | 127.29 | 87.74 | 77.12 | +57.2% |
| Cinematic | 76.89 | 55.70 | 46.91 | 113.27 | 70.82 | 58.14 | +47.3% |

## GPU use and frame limits

The [Windows counter sampler](../tools/gpu_load.py) measures the busiest 3D engine for the game process every quarter second. Values are time-weighted over sample intervals fully inside a single 820-frame fight. Godot timestamps give the mean GPU time in each view and renderer CPU time. These run partly in parallel with game logic. The CPU column covers rendering work only. The first five measurements use the same Electromagnetism fight. The last three use the separate wave-34 test.

| Setup | Avg | 5% low | 1% low | GPU 3D busy | Room GPU ms | Gun GPU ms | Renderer CPU ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1440p Cinematic, uncapped | 102.59 | 90.71 | 87.91 | 98.5% | 7.18 | 2.26 | 1.33 |
| 1440p Cinematic, 80 FPS | 80.01 | 71.67 | 65.76 | 75.8% | 7.08 | 2.23 | 1.52 |
| 1080p Balanced, uncapped | 226.48 | 138.26 | 112.88 | 74.3% | 2.15 | 0.97 | 1.16 |
| 1080p Balanced, 60 FPS | 60.01 | 55.62 | 52.57 | 30.1% | 3.46 | 1.37 | 1.36 |
| 1080p Economy, uncapped | 282.34 | 167.69 | 132.56 | 63.5% | 1.55 | 0.51 | 0.81 |
| 1080p Balanced, solo wave 34 | 120.31 | 82.64 | 69.70 | 61.2% | 3.53 | 1.33 | 1.48 |
| 1080p Balanced, wave 34 at FSR 85% | 124.37 | 83.89 | 69.69 | 59.9% | 3.23 | 1.35 | 1.48 |
| 1080p Balanced, wave 34 at FSR 70% | 127.50 | 89.79 | 76.97 | 55.9% | 2.77 | 1.38 | 1.44 |

Cinematic spent almost all the available 3D time drawing at 1440p. An 80 FPS limit reduced the measured share from 98.5% to 75.8%. Balanced at 1080p went from 74.3% to 30.1% with a 60 FPS limit. These measurements show reduced GPU work per second. They cannot establish a particular fan speed, temperature or power saving.

In the same uncapped scene, the original Cinematic build already occupied 96.3% of the 3D engine. The optimized weapon view cost 2.26 ms of GPU time on average, down from 2.94 ms, with room cost almost unchanged. At 1080p the game can now submit work faster. GPU use went from 63.0% to 74.3% for Balanced and from 37.5% to 63.5% for Economy, even as the GPU time per frame fell.

On the lower presets, CPU work in simulation, scene updates and draw submission becomes more important. A useful sign is how little the 1080p and 1440p Economy averages differ even though 1440p has 78% more output pixels. Reducing the room resolution can help a slower GPU. It cannot remove a simulation bottleneck.

Single 1080p Balanced campaign runs measured 227.45 FPS at FSR 85% and 228.97 FPS at FSR 70%. The margin over the four-round preset result of 221.23 FPS is small on the RX 7600, and the 85% run had a lower 1% low. Start at the preset scale. Reserve FSR for a GPU-limited PC.

### Frame pacing with a limit

These are separate six-fight runs with 2,520 timed frames each. “Slowest 1 s” is the lowest sustained frame rate across any complete second within a room.

| Limit test | Avg | 5% low | 1% low | Slowest 1 s | Median ms | P99 ms | Worst ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1080p Balanced, Meltdown, 60 FPS | 60.01 | 55.10 | 51.91 | 59.73 | 16.60 | 18.44 | 24.05 |
| 1440p Cinematic, campaign, 80 FPS | 80.01 | 71.39 | 66.62 | 79.35 | 12.50 | 14.38 | 17.95 |

At 60 FPS the target frame time is 16.67 ms. In Meltdown, 93.3% of measured frames fell within 1 ms of that target. Four took over 20 ms. Frame-by-frame variation explains why the 1% low can be below 60 while each full second stays close to 60.

### Two processes over TCP

For a separate wall-clock test, both exported games ran on this PC and exchanged actual game packets over 127.0.0.1. Only the host rendered graphics. The headless client simulated the second player independently on the same CPU. This exercised the network code and its synchronization checks without introducing a second GPU workload or a physical network. The host rendered as many frames as it could between 60 Hz simulation ticks.

Each preset ran once in each of the six late Meltdown fights at 1080p. After approximately 110 startup ticks, each scene contributed about seven seconds of gameplay. The builds took turns going first in successive rooms. Frame counts vary because these runs hold simulation time constant. Use the fixed replays above for exact frame-by-frame comparisons. [Per-room loopback data](evidence/optimized/Loopback.csv)

| 1080p Meltdown | Original avg | 5% low | 1% low | New avg | 5% low | 1% low |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Economy | 109.55 | 68.11 | 59.81 | 226.97 | 121.03 | 102.72 |
| Balanced | 108.48 | 75.79 | 67.54 | 187.59 | 105.29 | 86.57 |
| Cinematic | 83.64 | 56.46 | 50.42 | 127.53 | 90.52 | 77.24 |

With Balanced limited to 60 FPS the same six fights averaged **60.01 FPS** with a 53.96 FPS 5% low and a 50.05 FPS 1% low. The slowest full second was 59.59 FPS. The host and guest sustained 59.97–60.03 simulation ticks per second in these capped tests. Both mixed-version trials, with original 1.4 hosting and then the optimized build hosting, stayed synchronized through the 530-tick Singularity test.

## Where the savings came from

- **HUD and combat.** Health, sector, map, partner status and bindings reuse drawing commands until their inputs change. Moving indicators, compass, voice and hit feedback still update every frame. Short traces use a tighter grid and reject distant candidates before the exact collision checks.
- **Room and enemy rendering.** Repeated effects and mechanical parts share geometry. Rigid components are combined within each moving joint. Off-screen actors skip pose work with a margin for visible attacks and shadows. Room assembly reuses CPU mesh data, avoiding round trips to the GPU.
- **Weapons.** Both equipped guns stay ready for a swap. In combat the weapon camera omits an empty portion of its transparent buffer and preserves the original projection and pixel density. The wide view returns for reloads and inspection. Only the active view draws. This uses some additional video memory. At 1440p Cinematic, peak Godot video memory in the six fights rose from 1,702 to 2,347 MiB. On 1080p Balanced it rose from 1,122 to 1,555 MiB. These counters do not include every driver or desktop allocation.
- **Presets.** Cinematic keeps its original resolution policy, temporal anti-aliasing, full mesh detail, reflections, indirect lighting, soft shadows and volumetric effects. Balanced keeps full room resolution, glow, ambient occlusion and filtered dynamic shadows, using less expensive shadow filtering and projected-size mesh detail. Economy uses 78% room scale, simpler lighting and edge smoothing. The two optional FSR levels override room resolution independently of the preset.

In a separate 1080p Balanced test with ten weapon switches, the median recorded game step on weapon change fell from 13.78 ms to 0.63 ms. The longest rendered frame of the sequence fell from 36.11 ms to 6.13 ms.

### Matched views

I captured the same three ticks in Thermodynamics outside the timing runs. Godot’s mean absolute pixel differences for 1440p Cinematic were 0.067, 0.024 and 0.031 on the 0–255 scale. Some individual pixels differed more in effects and moving details. These samples check the selected poses and lighting. They cannot establish exact parity for every scene.

| Full-resolution PNGs | Original 1.4 | Optimized |
| --- | --- | --- |
| 1440p Cinematic | [Original](../dist/Optimized-Frames/Original-Cinematic-1440.png) | [Optimized](../dist/Optimized-Frames/Cinematic-1440.png) |
| 1080p Balanced | [Original](../dist/Optimized-Frames/Original-Balanced-1080.png) | [Preset scale](../dist/Optimized-Frames/Balanced-1080.png) · [FSR 85%](../dist/Optimized-Frames/Balanced-FSR85-1080.png) |
| 1080p Economy | — | [Preset scale](../dist/Optimized-Frames/Economy-1080.png) |

On 1080p Balanced, the median of the per-room peak primitive counts fell from 2.10 million to 0.95 million. The median setup time went from 240.5 to 214.5 ms. On 1440p Cinematic those primitive counts remained around 2.1 million, with setup time falling from 252.5 to 222 ms. Room loading still takes longer than a combat frame.

## Checks and limitations

The Windows package audit found 430 of 430 expected resources, including the five plain-text licenses and notices the shader baker warned about. Six test saves created by original 1.4 loaded in the new build and reopened in the original build. Progress, bindings, camera, selected settings and subsequent simulation state agreed across 1,800 continuation steps per direction. No existing player file was used. A separate simulation replay matched at all 6,720 sampled steps across both executables.

The release passed first session, controls, transactions, 10 weapon swaps, exits from five game states and a 36-session teardown test. Some development runs logged a Direct3D resource-release error after the last check at shutdown. Limiting the brief shutdown drain to 30 FPS reduced empty frame submissions. The packaged build exited cleanly in both 36-session checks, with 283 active nodes and zero orphans after each cycle. Focus and V-Sync transitions, controller and keyboard limit changes, FSR switching, HUD redraw comparisons, arena collision checks and a two-player TCP session were also tested.

The existing fresh-profile autopilot still fails its victory assertion on seed 129623. Both original 1.4 and the optimized simulation lost to Event Horizon on tick 49,983 after 40 rooms and 591 eliminations. The upgraded pilot cleared all 41 fights and five guardians with a save and resume in the packaged build, passing 254 of 254 checks. The comparison preserves this difference between loadouts.

## Reproduce the comparison

The original executable is in `dist/1.4`. Both versions run the [same replay](../tests/benchmark.gd) in exported Windows binaries with an in-memory profile, off-screen window, real hardware rendering and a silent audio device. The [runner](../tools/frametimes.py) reads back the framebuffer before timing. It checks size, backend, preset, world scale, weapon MSAA, TAA, V-Sync and frame limit, then compares peak foe count, peak projectile count and final combat state for each fight. The original 240 FPS gameplay limit is bypassed by the common test mode. The game never changes the user's desktop mode for a replay.

The campaign uses seed 384735 and two local input streams. Both players move, aim and shoot. The lead also jumps and dashes. The replay runs one 1/60 s co-op simulation tick **per rendered frame** to keep the workload identical at every quality level. At over 60 FPS that exercises more simulation steps per real second than a live match. Socket jitter is excluded. The standalone 1080p launcher uses the same standard run once.

Each process plays six fixed encounters and a separate solo wave. The runner alternates the order of the builds and reverses the order of the presets each round. Each room starts with 110 warm-up frames, followed by 420 consecutive timed frames. Room assembly and first-use stalls are recorded separately. Timings are wall-clock intervals between Godot post-draw signals, including game work, rendering and frame pacing. They do not measure display scanout, input latency or fan noise.

The average is 1,000 divided by mean frame time in milliseconds. To compute each low, sort the combined frame times from longest to shortest, keep the slowest 5% or 1% rounded **up** to a whole frame count, and use that same formula. The CSV files also contain frame-time percentiles and the slowest complete one-second window for each fight. All 60 processes in the three paired comparisons completed on their first attempt. All timed frames are included.

From the project directory on Windows with Python 3.10 or later, run

```powershell
python tools/frametimes.py --build dist/1.4 --compare dist/Optimized --drivers d3d12 --height 1440 --presets 0 1 2 --duo --rounds 4 --frames 420 --tag compare1440
python tools/frametimes.py --build dist/1.4 --compare dist/Optimized --drivers d3d12 --height 1080 --presets 1 2 0 --duo --rounds 4 --frames 420 --tag compare1080
python tools/frametimes.py --build dist/1.4 --compare dist/Optimized --drivers d3d12 --height 1080 --presets 0 1 2 --duo --late --rounds 2 --frames 420 --tag compareLate
python tools/frametimes.py --build dist/Optimized --drivers d3d12 --height 1080 --presets 1 --duo --zone 1 --cap 60 --gpu-load --rounds 1 --frames 820 --tag check60
```

The fixed-replay commands and diagnostic settings are listed in `Commands.txt` inside the [evidence archive](evidence/optimized/FrameTimes.zip). The loopback instructions are in `Readme.txt` inside the same ZIP. The fixed replay CSVs keep the 110 warm-up frames with negative frame indices. Use only frames with index 0 or higher for the FPS tables.

| File | SHA-256 |
| --- | --- |
| Original 1.4 EXE | `f682c0043c712eb43e7e9474edcd73555271746692a1dd4b1dc2ee351e3cd936` |
| Optimized EXE | `6eb35bdae3662915b1867ce6f1de36d6963ba651bdc81dfeefe9208e2237fc70` |
| Optimized game and benchmark ZIP | `af16ef227af95e27f50c91e44b7b56dc9fb44895f3bdec1957755bd0e7d2369d` |
