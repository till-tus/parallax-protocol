# Verification • Parallax Protocol

## Windows 1.7.1 · Godot 4.8 · 2 January 2027

The [Windows game](../dist/Parallax%20Protocol.exe) reports 1.7.1.0. Its embedded pack passed the [resource audit](../tools/audit_release.gd) for all 501 files. On the Vulkan startup path the executable entered combat, fired seven shots for 149 damage, played a radio cue and restored a checkpoint. The [1440p comparison](Graphics.md) used Direct3D 12 on the same RX 7600.

- **Save compatibility.** Six live saves generated with 1.6.2 matched their original combat state over 300 further ticks each. The 1.6.2 code could also read the resaved copies. The final pack passed 783 checks on 35 earlier checkpoints. Tests used isolated files and in-memory profiles.
- **LAN.** The final pack passed 113 co-op checks and 26 loopback session checks, including version mismatch handling. Use the same build on both PCs.
- **Graphics.** All ten targeted suites passed after the final lighting and mesh detail changes. These covered lighting, assembly, weapon displays, field markings, trails, swaps, display settings, HUD positions, retained readouts and loading. The test display only supported SDR. The HDR preference and fallback were verified.
- **Campaign.** The full 4.8 regression run before the last lighting adjustment passed 61 of 62 suites. The fresh-profile pilot on seed 129623 failed the victory assertion. The 1.6.2 control and the 4.8 pilot matched all 40 room results, 593 eliminations and defeat by Event Horizon on tick 51,152. With lab research unlocked, the 4.8 pilot passed 254 of 254 checks, including all 41 fights, a resume and five guardians.

## Earlier Windows builds

Tests on 24 December 2026 ran on Windows x64 with a Radeon RX 7600 and Godot 4.5.1 Forward+ over Vulkan and Direct3D 12. Tests use memory profiles or separate files in the project's `.work` folder. This is an automated and visual check on one machine.

## Windows 1.2 · Specialist labs and paired charms

[Play 1.2](../dist/Parallax%20Protocol.exe) · [Notices](../dist/THIRD_PARTY.txt) · [Rules and balance study](Pairings.md)

The local Windows x64 build reports version 1.2.0.0. Its 154,518,376 bytes have SHA-256 `C9AE4083946C6203E487B21B4457B8B904946610A3E227C5A48C261271E50AB3`. The shipped copy matched the tested candidate and its notices byte for byte. The previous build is preserved in [Balance11](../dist/Balance11). Version 1.2 used Vulkan for the packaged playthrough and UI checks. There was no frame-rate or graphics API comparison in this release.

The last balance pass changed automatic electrical discharges, the Stopped hour timer, Fusion cascade and enemy damage scaling. The full expedition and Continuum replays below used the first 1.2 export. The [balance notes](Pairings.md) distinguish those measurements from tests of the final tuning.

The default launch check used the Vulkan driver on the RX 7600, entered combat, fired seven shots for 149 damage and restored an isolated checkpoint. The export stored 77 Vulkan shader cache entries. The shader scanner reported that the four plain text font licenses were not importable resources. The [package audit](../tools/audit_release.gd) read each one as text and checked that it contained a font license. It loaded **414/414** assets and scripts, including 733.9 seconds of audio. The standalone notices file is also present. The restricted headless editor can print a root certificate store diagnostic on exit. The local tests do not require a connection.

| Check | Result |
| --- | --- |
| [Source regressions and migrations](../tools/verify.py) | 30/30 suites. Migration passed 783/783 checks on 35 checkpoints from five earlier builds, including 1.1. |
| [Paired charms](../tests/pairs.gd) | 26,968/26,968 checks. Both orders and both replacement slots for every pair, each base interaction and rare finding, cancellation, re-entry, lost ranks, and 6,000 eligible drafts. |
| [Specialist gear and labs](../tests/specialists.gd) | 22,166/22,166 checks. All eight specialists, twelve weapons, four fitting types and three ranks, daily starts, legacy ownership, separate spending and disk reloads. |
| [Pendants](../tests/pendant.gd) | 151,885/151,885 checks. Tested all 240 weapon and ordered dual-charm arrangements, plus 60 individual weapon and charm combinations. The closest two simplified body envelopes stayed 0.05216 model units apart. |
| [Checkpoint replay](../tests/continuity.gd) with the first 1.2 export | 49,058/49,058 checks on 192 active encounters. Paired simulations replayed 47,522 input steps, with 3,295 projectiles and 70 hazards at the save points. |
| [Menu matrix](../tests/menu_matrix.gd) before the final balance adjustment | 31,476/31,476 checks, 288 screen states at three interface sizes, 3,351 pointer and 3,351 focus checks, no layout warnings. Includes new, partially discovered and complete guides. |
| [Final packaged rule tests](../tests/interactions.gd) | Passed 3,770 interaction and 669 rank checks, including conduction, magazine effects and clearing projectiles. Reran the pair, specialist and economy suites against the installed executable as well. |
| [Packaged input replays](../tools/release_playtest.py) | First session 23/23, controls and audio 147/147, transactions 137/137 including ten disk reloads, five shutdown paths 42/42. |
| Packaged expedition before the final balance adjustment | 250/250 checks on seed 129623. Ayla cleared 41 fights and five guardians with a fresh lab. The replay logged 614 eliminations, 2,802 shots, 97 perfect reloads, 53 door transitions, one save and resume, and 41 data. |
| Packaged Continuum before the final balance adjustment | 68/68 checks. Mica completed 18 waves and three guardians on Overdrive with full research, used eight reward breaks, resumed once and fell to Corona. Peak simultaneous projectiles reached 114. |
| [Continuum rules](../tests/continuum.gd) | 292,092/292,092 checks across 61 waves, six guardian types, six relay patterns, 12 supply breaks, new mid-cycle Arsenals and Redline. |
| [Economy](../tests/pacing.gd) | 7,959/7,959 checks against source and packaged logic. Compared the two Windows builds across 512 opening seeds on two route policies. |

The playable expedition and Continuum checks drive input and menus in the exported game. They accelerate time and draw selected frames. The native session, controls and transaction scripts use isolated saves. They do not operate on a player's career. Balance estimates and their limits are documented separately in [Two charms](Pairings.md).

## Windows 1.1 • Balance and navigation

[Play 1.1](../dist/Balance11/Parallax%20Protocol.exe) · [Notices](../dist/Balance11/THIRD_PARTY.txt) · [Rewards and research](Pacing.md)

The 154,317,072-byte release has SHA-256 `594A6FD6C538F8DEB8686921B52758DEF86A01C26A145F2C1D456520DB9445BA`. The shipped copy matches the tested executable byte for byte. Its self-check used Vulkan on the RX 7600, loaded the title and Optics on seed 384735, fired seven shots for 149 damage, played one radio cue, restored the run and exited with code 0. The shader bake recorded 75 Vulkan cache entries. The [package audit](../tools/audit_release.gd) loaded 414/414 files, including all four plain text font notices flagged by the shader scanner, and counted 733.9 seconds of audio.

| Test | Result |
| --- | --- |
| [Packaged Vulkan replays](../tools/release_playtest.py) | First session 23/23, controls and audio 147/147, five shutdown paths 42/42 |
| Expedition | 250/250 checks, 41 fights, 5 guardians, 614 eliminations, 2,284 shots, 53 door transitions, one disk restore |
| Continuum | 67/67 checks, 18 waves, 3 guardians, one disk restore, 130 simultaneous projectiles |
| [Economy](../tests/pacing.gd) in source and packaged logic | 7,959/7,959 checks in each, 512 opening sectors |
| [Navigation](../tests/wayfinding.gd) at 2560 × 1440 Vulkan | 27,131/27,131 checks in 792 rendered frames. All 456 grey and 72 blue destination labels matched the actual rooms. |
| [Map](../tests/chart.gd) | 1,008/1,008 checks on 198 layouts with 2,262 labels |
| [Menu matrix](../tests/menu_matrix.gd) | 28,713/28,713 checks on 252 populated states at three interface sizes, 3,015 pointer and 3,015 focus checks, zero layout warnings |
| [Milestones](../tests/milestones.gd) and [transactions](../tests/transactions.gd) | 6,145/6,145 and 91/91 checks, including seven disk reloads |
| [Migration](../tests/migrate.gd) | 610/610 checks on 28 saved states produced by the three station previews and the previous 1.0 release |

The full headless run passed 27/27 suites. The migration tests preserve settings, achievements, credited data and unfinished transactions through repeated reloads. They verify the actual Biogel increase against each version’s starting health. The controls suite exercises both FOV sliders, mouse, keyboard and controller adjustment, the 50° and 110° limits, the independent weapon camera, and changes while paused. The replays use scripted input with test profiles. They check that the full game loop works. The [separate campaign study](Pacing.md) measures progression.

The occasional one-to-two-second stall was not reproduced. The [timing diagnostic](../game/main.gd) records a foreground gameplay interval of 500 ms or longer in the local engine log. The line begins with `Long frame` and includes wall time, play update, checkpoint and room setup durations, sector, room, wave and actor counts. The durations can overlap. A test injected synthetic timings to check the threshold, reset and focus handling. This does not establish a cause or a performance fix. The [earlier frame timings](Performance.md) are for 1.0.

## Two-wave Windows handoff

[Preserved 1.0 release](../dist/Wave2/Parallax%20Protocol.exe) · [Notices](../dist/Wave2/THIRD_PARTY.txt) · [1440p timings](Performance.md) · [Polish log](PolishLog.md)

The 154,135,888-byte executable has SHA-256 `F94F1572BB637993632F92E8A9B41B80A891E8184D637199781AF0B87FD7F4CD`. The shipped build embeds its data and the export recorded 75 Vulkan cache entries. The shader scanner attempted to parse four plain text font notices as resources. The [mounted package audit](../tools/audit_release.gd) loaded **414/414** files, including those four texts and 724.9 seconds of audio. The notices also accompany the EXE.

The isolated boot tried Vulkan. Windows rejected its presentation surface repeatedly, so the launch process restarted the same executable once on Direct3D 12. The first process and the restarted game both exited with code 0. The game reached the title and Optics on seed 384735 with 14 chambers and four live enemies, fired seven shots for 149 damage, played one radio cue through the test mixer and restored the checkpoint. The profile remained in memory. The Direct3D log contained the engine's pipeline cache warning and no runtime errors.

[Replays on this executable](../tools/release_playtest.py) also passed the first-session test (23/23), controls, dialogue and sound (131/131), Continuum (69/69) and the campaign (252/252). All four processes returned 0. Five additional exit checks covered the title, combat, pause, map and defeat. All five exited 0 with 42/42 checks passed, including 110 in-flight projectiles in each gameplay case. The seeded pilot completed 41 fights, 5 guardians, 614 eliminations, 132 reloads and a disk restore. The endless pilot survived 19 waves, encountered three guardians, restored once and reached 158 simultaneous projectiles. These deterministic pilots check the play loop. See the [balance study](Balance.md) for difficulty and progression.

The new cover index matched an exhaustive search in 105,000 pairs of shot and floor queries. Collision checks passed 305,333 assertions in 43 chambers, interactions passed 3,734 assertions and Continuum with Redline passed 148,518 assertions. The user ended the additional wave 2 visual checks early. Prior coverage is preserved below.

## Final menu review

The [populated menu review](MenuReview.md) covers 87 screen states across six window shapes and three interface scales. It includes native before and after comparisons, pointer and controller focus, full inventories, purchase and replacement outcomes, restores, captions and the visibility of the gun and reticle. The final matrix passed 173,016 menu checks and 6,102 HUD checks. The review also covers input isolation and the corrected win caption placement.

The follow-up passed **32/32 suites**. It included 21 legacy save fixtures, the 265-point mixer check, 36 session transitions, 20 Continuum waves and a 41-fight expedition. A separate 1280 × 720 pass without subtitles checked 2,991 mouse targets and 2,991 controller targets over 252 states. All 27,369 assertions passed.

## Combat checkpoint

[Windows x64 combat preview](../dist/CombatPreview/Parallax%20Protocol.exe) · [Notices](../dist/CombatPreview/THIRD_PARTY.txt)

132,816,848 bytes. SHA-256 `98C6FD70D7F3BF537AF11DDF83EA331AC2581ECB1D1A6B2C4FC4A94D91AA5083`. Both isolated boots entered Optics with four active threats, fired seven shots for 149 damage and verified restore and radio playback. The last process exit code was **0**. The package check loaded 350 of 350 resources.

This snapshot includes Lumi's persistent freeze cloud, Vega's longer rebound and dash deflection, Mica's counterfire and close-up visibility changes. A [volley test](../tests/power_views.gd) exercised all eight specialists in normal and reduced-motion, reduced-flash configurations. 31,569 checks across 3,680 frames and 104 captures included armor effects, cooldowns, first-person ammunition displays, crystal fragment size and projectile paths. The most washed-out sampled region went from 13.8% white pixels to 6.4% after limiting near-camera bullet size. This is a fixed-volley comparison of sampled central areas.

The [continuity test](../tests/continuity.gd) replayed identical inputs on both sides of a save boundary in 192 combinations of sector, specialist, encounter and mode. It compared 47,887 paired ticks, including 3,225 live projectiles in the initial snapshots, all 26 enemy types and 67 hazards. All 49,423 checks passed.

The follow-up run passed all 28 suites. A separate [rank test](../tests/ranks.gd) measured all 96 finding ranks and 30 charm ranks in combat, including 30,000 random trials. All 715 checks passed. Three more campaigns using the updated specialists cleared five sectors each, including an isolated checkpoint restore. Lumi and Vega took the same Overdrive routes as in the table below. Mica completed Redline on 603037 with 854 eliminations. These three replays passed 778 of 778 checks across 124,040 ticks.

### Exit and replay checks

In one editor test the process crashed during shutdown after a 19-wave Continuum loss. All 69 checks had finished. The native backtrace lacked symbols. A sound variation could change the random route chosen by that test. The pilot now controls that draw. The same 11,912 input ticks, defeat by The Choir and 158 peak projectiles then reproduced in the editor and three times using the combat preview EXE. All four repeats exited successfully. The cause of the one editor crash remains unconfirmed.

The packaged [expedition replay](../tests/flight.gd) finished all 41 fights on 129623 with 614 eliminations, 53 physical crossings and an exact mid-fight disk restore. It passed 252 of 252 checks and exited with code 0. [Window close tests](../tests/closing.gd) also closed the EXE from the title, live combat, pause, map and defeat. The arena cases had 110 projectiles at shutdown. The driver requested closure twice, then read the new save back to check for lost progress and duplicate results. All ten process launches exited with code 0 across standard and reduced settings. The five combinations had previously passed on the same build.

### Reference checks before the menu review

* The [weapon profiles](../tests/ratings.gd) cross-check 336 loadouts against the firing clock, damage multiplier, magazine and reload. The same test buys all 37 laboratory ranks, attempts to overspend and checks every bonus in the next run. It passed 2,876 checks.
* The [interaction suite](../tests/interactions.gd) now tests all 12 examples from the field guide using the advertised pair and a Lumen. Shattering needed a deep freeze. The guide now uses Cold Trap and Pulsar. All 3,734 checks passed.
* The HUD probe cycled all 12 weapons, three sizes, normal and focused aim, alternate bindings, radio subtitles and pickup prompts at six window sizes. All 6,102 checks passed. The nearest sampled solid weapon pixel stayed at least 37 scaled units from the reticle.

## Windows release candidate

[Windows x64 executable](../dist/ReleaseCandidate/Parallax%20Protocol.exe) · [Notices](../dist/ReleaseCandidate/THIRD_PARTY.txt)

132,813,552 bytes. SHA-256 `416CDCCE8868B2E6CA837CADF30B89E0C2D9DE97CC65178E5B00C7694A484AB7`. Godot exported the Windows icon, version resources, game scripts, models, textures, fonts and recordings into a single executable. The license file is a separate notice.

A separate [package audit](../tools/audit_release.gd) mounted the executable's embedded resources and checked each against the asset and script inventory. All 350 expected files were present and loadable. The audit decoded the textures, verified 105 recordings containing 724.9 seconds of audio, and checked that working files, tests, documentation and export folders were absent.

The packaged game launched to its own title, loaded an empty memory profile, deployed to Optics on seed 384735 and rendered four live enemies. The game fired seven shots, dealt 149 damage, started a station call, restored the encounter from a checkpoint and returned exit code **0**. Both screenshot writes succeeded. The test does not write to the user's save.

## What was exercised

All **26 suites passed** in the candidate regression run with migration and native testing enabled. This includes the menu interaction probe before the dedicated menu review. The audio checks use the same timed shutdown as the game, so the final playback streams have time to retire.

| Area | Evidence |
| --- | --- |
| Connected station floors | 5,000 sectors, 87,550 rooms, 4,783 loops and 4,311 shops. Shortest path to a guardian was 6–9 doors. |
| Arenas and movement | 2,152 generated rooms, 19,116 arrival positions and 3,495 accessible active fixtures. Additional movement test covered 479,712 contacts in 213 chambers with no excess sliding distance. |
| Optics | 13,338 traces across 1,152 rooms. Walkaround checked normal, guardian and endless chamber sizes, including head-on and elevated sight lines. |
| Handling, enemies and builds | 909 handling checks, 3,013 threat checks and 3,692 interaction checks, including rank, freeze, heat, overkill, charge sharing, Aegis and perfect reloads. See [balance results](Balance.md) for variability. |
| Loadout combinations | Tested all 960 specialist, weapon and pendant combinations in two firing tests and a live opening fight with damage protection. Seven findings per build covered all 630 unordered pairs and all 96 legal finding ranks. 91,380 checks passed. This tests that the effects can coexist and fire without invalid state. It cannot cover all possible seven-item combinations. |
| Offers and persistence | 154 shops and 180 double offers, forced replacement and cancellation, restore, retirement, recovery and 21 checkpoint fixtures generated by the three earlier station executables. |
| Live campaigns | The [pilot](../tests/flight.gd) finished with each of the eight specialists. Across all eight runs there were 334 fights, 40 guardian kills, 400 physical door crossings, eight mid-encounter disk restores and 5,926 eliminations. The checks passed 2,024 out of 2,024 times over 305,657 input ticks. Separate tests exercised death, retirement and retries. |
| After a clear | A controlled 61-wave test visited all six guardians, all six relay patterns and twelve supply stops. The controller test exercised saves inside waves and drafts, the guardian score, new arena cycles, loss and separate records. This coverage test forces enemy deaths to check transitions. A separate [survival replay](../tests/survival.gd) used player inputs to clear 40 waves and eight guardians on Protocol, with a mid-wave disk restore, 22,907 input frames and up to 182 live projectiles. Different pilots with a full lab went on to complete 79 waves on Overdrive and 17 on Meltdown before defeat. Both verified arena records and separation from expedition records. |
| Input and sound | 121 control and dialogue assertions, including slider drag, remapping, controller disconnect, settings persistence and captions. 265 mixer checks covered audio samples for all 39 effects, 57 voice lines, eight score tracks and station ambience. Included channel isolation, panning, mono, limiter, looping, ducking and shutdown. |
| Long session | In 48 deployment, quality change, save, resume and retirement cycles, each batch of 12 returned to 399 nodes, 0 orphan nodes, 398 shared materials and 966 cached meshes. |
| Rendering | Inspected native captures of sectors, guardian phases, status effects, pickups, recovery, suit variants, weapon actions, hands, loose charms, menus and arena waves. Pose tests ran 96 hero/weapon combinations. The reticle and weapon readout checks included tight and wide windows with aiming and weapon scale changes. |

### Rendered campaign replays

| Specialist | Route | Seed | Fights | Eliminations | Notes |
| --- | --- | ---: | ---: | ---: | --- |
| Ayla | Protocol | 129623 | 41 | 614 | Fresh lab |
| Ivo | Overdrive | 129623 | 41 | 709 | Same layout, seven medkits |
| Sora | Daily | 176597 | 42 | 678 | Daily rules removed all lab bonuses |
| PAX-9 | Protocol | 946104 | 42 | 665 | Used Carom through the last chamber |
| Lumi | Overdrive | 238516 | 42 | 715 | Changed weapons four times |
| Niko | Meltdown | 588732 | 42 | 831 | Used the starting weapon and sentry |
| Vega | Overdrive | 133410 | 41 | 763 | Used six medkits and 133 timed reloads |
| Mica | Redline | 588732 | 43 | 951 | Anomaly in every fight, no reserve life, Supergiant unlocked |

The pilot in the complete replays responds to enemy motion more quickly than a person and aims near weak points. Those runs check end-to-end playability. The separate campaign study includes slower decision intervals and imperfect play. Simulated input and the internal audio mixer cannot evaluate a physical controller, rumble, an individual speaker setup, perceived difficulty or whether a particular person enjoys a build. Audio output used the Dummy driver for repeatability. Combat and UI rendered natively. Godot reports that its D3D12 backend lacks pipeline-state caching. Initial shader work can create hitches. Some sandboxed headless logs also report an unavailable system root certificate store. The game requires no network services.

## Repeating the checks

Import the project as described in [the README](../README.md). Python 3.9 or newer and the standard library are enough for the runners. They use the local console editor in `.tools` or accept `--godot` followed by its path.

```powershell
python tools/verify.py
python tools/verify.py --migrate --native
python tools/release_playtest.py --build dist --driver vulkan --cases session controls transactions survival flight shutdown
python tools/sector_rewards.py
python tools/study.py sample
```

The migration option requires the Station, Lab and Field previews and the 1.0 and 1.1 games in `dist/Wave2` and `dist/Balance11`. The paired reward trial uses the 1.1 release and the current game. The native option includes audio analysis, a rendered campaign, populated menus and an arena traversal. It takes several minutes. Individual tests can be run with Godot's `--script res://tests/<name>.gd` option. Test scripts are excluded from the shipping executable.

[Display tests](../tools/display.py) run the native HUD and menu probes at six window shapes, from 850 × 485 to 2560 × 720. [Packaged replays](../tools/release_playtest.py) stage external Godot test control scripts in `.work`. These scripts supply test inputs and assertions. Gameplay, art, the renderer and sound all come from the single exported executable. The default checks include shutdown, Continuum and a five-sector expedition.

```powershell
python tools/display.py
python tools/release_playtest.py --build dist
```

To check a rebuild's embedded resources against a matching checkout, run the following from the project directory with the editor path used for export.

```powershell
$godot = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
$root = (Get-Location).Path
& $godot --headless --path . --log-file .work/package.log --main-pack "$root\dist\Parallax Protocol.exe" --script "$root\tools\audit_release.gd" -- $root
```

To check a packaged build again, use the built-in `--self-check` option after the argument separator. Run it from a writable location. It produces `check-title.png` and `check-game.png` next to the executable. If the startup log reports a restart, the Direct3D child writes `check-fallback.log` there. Wait for its combat result and exit as well.

```powershell
$exe = '.\dist\Parallax Protocol.exe'
$check = Start-Process -FilePath $exe -PassThru -Wait -WindowStyle Hidden -ArgumentList '--windowed --resolution 1280x720 --audio-driver Dummy --log-file .work/boot.log -- --self-check --audio-test'
$check.ExitCode
Get-Content .work/boot.log
```
