# Parallax Protocol

[![Windows x64](https://img.shields.io/badge/Windows_x64-Download-1264a3)](https://github.com/till-tus/parallax-protocol/releases/latest)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf)](#build-from-source)
[![CC0 1.0](https://img.shields.io/badge/CC0-1.0-f9b64d)](#license)

A first-person roguelite for one player or two over LAN. Pick a specialist, grab two guns and fight your way through an observatory where the experiments are still running. Shoot a prism to split a beam, switch a magnet's polarity or turn an ice wall into a cloud of steam.

[**Watch the 20-second trailer**](https://raw.githubusercontent.com/till-tus/parallax-protocol/main/docs/trailer/parallax-protocol-web.mp4) · [Full HD trailer (1080p60)](https://raw.githubusercontent.com/till-tus/parallax-protocol/main/docs/trailer/parallax-protocol.mp4)

[**Download the Windows build**](https://github.com/till-tus/parallax-protocol/releases/latest) · [Build from source](#build-from-source) · [Controls](#default-controls) · [LAN co-op](#two-player-lan-co-op) · [Saves](#routes-and-saves)

<p align="center">
  <img src="docs/captures/wave2/volley.png" width="49%" alt="Dodging a volley in the Optics lab">
  <img src="docs/captures/wave2/singularity.png" width="49%" alt="Fighting beneath the black hole in The Singularity">
</p>

## Why I made this

This is a personal project first and foremost. I wanted a game I'd have fun playing myself, and I figured someone else might enjoy it too. I built the entire game with AI, including the code and all the original assets. That includes the models, animations, artwork, music, voices and sound effects. I used OpenAI ImageGen for the cover and portraits, and Sound for the audio.

I get it if you'd rather skip an unsigned executable from a stranger. Feel free to have an agent read through the source, review it yourself and [build your own copy](#build-from-source). You can also play straight from the Godot editor.

## Want to change something?

Issues are always welcome, and so are AI-assisted contributions. Please play the game first. I merge what I want, when I want, with no promise of a reply or a timeline. If you really want a change, **make it in your own fork** so you can play it on your schedule.

[Report a bug or suggest a feature](https://github.com/till-tus/parallax-protocol/issues/new/choose) · [Contributing](CONTRIBUTING.md) · [Report a security issue privately](SECURITY.md)

## Play on Windows

Download the executable under **Assets** on the [latest release](https://github.com/till-tus/parallax-protocol/releases/latest). Run it on a Windows PC with Vulkan or Direct3D 12 support. Vulkan is the default. If Windows repeatedly cannot present a Vulkan frame at launch, the game restarts once on Direct3D 12 before loading a profile. To choose Direct3D yourself, pass `--rendering-driver d3d12` on the command line. The native executable contains the game, assets and engine. Solo play is offline. LAN co-op needs two PCs on the same local network. Neither mode requires an account, installation or a separate editor. Share just the EXE or a ZIP containing it. Choose **Licenses** at the bottom right of the title screen to read the full notices. To update, close the game and replace the old EXE with the new one. Saves and settings stay in AppData. Run one copy per PC.

## First flight

1. Choose **Start run**, a specialist, **Protocol** and **Deploy**. Four crew members can fly immediately. Ayla has two dashes and can slow time. Sora can reflect a volley back into a crowd.
2. Keep moving. Jump over shock rings, dash through a volley and step behind cover when a sniper lines up. In rooms with instruments, shoot one to activate the sector's experiment. Destroy linked escorts when a guardian raises its shield.
3. Look for **grey** destinations to find unfinished rooms. **Blue with a checkmark** means cleared. The map, minimap and doors use the same colors. Walk up to a door and interact to travel, or return to a cleared chamber from the map. A guardian’s lift leads to the next sector.
4. Take a charm after the first fight and a second after the first guardian. You can draw any of five charms from your first expedition. Later guardians let you strengthen or replace a charm. Review the findings you would lose before choosing a slot. Cancel to keep both.
5. Look for the color, symbol and label on each finding. A single color needs that charm. Two colored diamonds need the exact pair. Silver **General** findings stay through a swap. You have seven finding slots shared by both guns. Most picks give two ranks from sector three, up to rank three. Biogel raises max health independently.
6. Each specialist can wield four different weapons and carry two at a time. At an **Arsenal**, pick one new gun or fit one of two upgrades to the indicated gun. A fitting travels with the gun, even when you drop it. Inspect the active and reserve weapons under **Loadout**.
7. Spend credits before the run ends. Each specialist keeps their own research data, even on a loss. Clearing three fights in one solo expedition earns that specialist a one-time eight-data grant. Beating the first guardian on that run earns enough in total to buy **Biosuit** and **Amplifier**. Later expeditions pay for cleared rooms and guardians.
8. The **Field guide** starts with the essentials. It records gear you actually take, pairs you form, sectors you visit and instruments you activate. **Unlocks** lists the goals for specialists, gold charm clasps, finishes and additional modes.

Each specialist has a distinct colored pattern around the screen while their ability is active. It fades as the effect ends. The number on the ability icon shows the cooldown until you can use it again.

Ayla recovers her first dash in 1.72 seconds and her second in 2.58 seconds before upgrades. Spend her last dash halfway through a recharge and the faster timer starts halfway full.

## Two-player LAN co-op

1. On both PCs, choose **LAN co-op**, select a specialist and open **LAN lobby**. The host chooses the expedition difficulty. Both PCs must have the same game version, shown in the lobby.
2. On one PC choose **Host**. On the other, type or paste the displayed local IPv4 address and choose **Join**. If several addresses appear, use the one for the shared network. The host uses TCP port 42761. If Windows asks, allow the game on your trusted private network.
3. Once the versions match, the lobby closes to further connections. The loading screen stays up until both PCs have prepared the first room. Neither PC needs an internet connection.

Your partner appears as their chosen specialist with their current weapon and attachments. Pilots block each other at close range. Strafe to slide past a teammate or jump high enough to clear them. Dashing into a stationary partner leaves them in place.

Each combat wave has one extra enemy and guardians start with an escort. Friendly fire is off. Your teammate's health and direction appear under the sector name. If one player goes down, the survivor can finish the room to bring them back at 25% health. If both go down, the run ends.

Both players choose their own charms and findings. Credits, shops and fittings are personal. Only one weapon can drop in a room, and only one player can take the weapon at an Arsenal. The other can choose a fitting or skip. After both players finish choosing, either player can take the team through a door or travel on the map. Opening the pause menu pauses the fight for both.

Each specialist earns **half research data**. Half points carry over to future LAN runs with that specialist. Completing the three-fight grant in co-op pays four data and leaves four for the first qualifying solo run. Co-op does not advance unlocks, guide discoveries, streaks or solo records. Leaving or losing the connection ends the session. Banked data and any suspended solo run are preserved. Daily, seeded, Redline and Continuum runs remain solo.

## Chambers and experiments

About 70% of combat and breach rooms use the familiar lab layouts. The remaining rooms split evenly between three designs. The floor plan stays fixed through every wave and return visit. Clear the enemies to open the doors as usual.

* **Transit bridge** has a wide span and cover on both banks. Ground dashes stop at the rails. Jump over them to ride the updraft back onto the deck.
* **Warehouse** has split storage racks, wide aisles and a clear route across the middle. Break a sniper's line of sight or circle around a pack.
* **Reactor** has a fixed central core with two instruments on opposite sides. Use the core as cover and the jump pads to move around it.

To try all three in the opening sector, choose **Set seed** and enter **140689**. From G07, go north to the bridge at F07, east to the warehouse at F08, then north to the reactor at E08.

Each sector opens in an equipped lab. Selected lab layouts, reactors and guardian rooms have experiments. Rooms have at most two instruments, including in Continuum. Bridges and warehouses leave the floor clear of instruments. In rooms without experiments, a second wave of five or more enemies loses one reinforcement. Enemy health and damage stay the same.

Step onto a launch pad when its upward arrow is lit. You can jump again in midair and still use every extra jump from your character and Airfoil.

| Sector | What to shoot |
| --- | --- |
| Optics | Hit the prism to fire a sustained beam. Move to a new angle and hit it again to turn the beam. |
| Electromagnetism | Hit a coil to attract enemies and incoming fire. Hit it again to reverse the field and push the shield outward. |
| Thermodynamics | Hit blue to raise an ice screen, then orange to turn the screen into damaging steam. |
| Gravity | Hit a core to lift nearby enemies. Fire again to slam them down early. |
| Acoustics | Hit the fork, then fire at enemies for two seconds. The fork replays your shots from its position. Hit the fork again for early playback. |
| The Singularity | Shoot into one portal to fire from its twin. Enemy shots that enter an active link turn back against them. |

Activating instruments in 20 different chambers earns Bottled storm mastery. At 40 chambers, Dr. Niko Sen becomes available. Existing progress counts toward both. A suspended expedition keeps its current sector's layout and instrument behavior until you take the lift. The next sector uses the new rules.

## Expedition balance

Most chambers are ordinary fights. Each sector has one finding on the main path and at most one more finding, sometimes paired in a late breach. The opening charm and guardian choices are separate. Archives reveal the whole sector map, including routes and services. They give no free gear or credits.

Salvage pays one credit per six regular enemies and one per elite. Room bonuses, starting grants and skip payouts are smaller. Shops retain their prices. Enemy damage increases by 14% in the opening sector, tapering to 5% in the last sector before rounding.

## Guardian attacks

Watch the cue under a guardian's health bar. Each guardian can use a signature attack while fighting, and the patterns grow more complex as the fight progresses. Later sectors shorten the gaps between attacks.

| Guardian | How to escape |
| --- | --- |
| The Iris | Step between the beams of the prism sweep, or jump as they fire. Watch for the crossbeam in later phases. |
| Magnetar | Charged rails pull you in alternating directions. Jump to break the pull before each discharge. |
| The Binary | Move out of the ice before the hot cells erupt. A hot experiment can thaw nearby ice. |
| Atlas | Run or dash out of each gravity column. The next one locks onto your new position. Jump the final shockwave. |
| The Choir | Jump the staggered rings and sidestep the volleys that fire as the rings reverse. |
| Event Horizon | Follow the green arrows through a moving gap or dash through the wall. The core erupts even if you are airborne. Watch for a second wall in later phases. |

## Weapon handling

The magazine is displayed on the weapon. Hold fire to keep shooting. Empty magazines reload automatically. Press reload again while the arc crosses the cyan segment to finish early and briefly boost damage. Missing the timing leaves a normal reload.

## Default controls

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move and look | WASD and mouse | Left and right sticks |
| Fire | Left mouse | RT |
| Specialist ability | Right mouse | RB |
| Steady aim | Ctrl | LT |
| Dash | Shift | LB |
| Jump | Space | A |
| Reload or time a reload | R | X |
| Interact, take a drop or use a door | E | B |
| Swap weapons | Q or mouse wheel | Y |
| Map and loadout | Tab | View |
| Inspect held weapon | Hold I | Hold right stick button |
| Pause or resume | Esc | Start |

Menus accept the mouse, arrow keys or WASD, Enter or Space to activate, Esc to return and Tab or Shift+Tab to cycle. On controller use the stick or D-pad, A to select and B to return. Shoulder buttons cycle targets. Highlight an item in the loadout, shop, guide or records to inspect it. Weapon trades, charm exchanges and finding replacements show what you would give up before you commit. **F1** opens the guide from the title, a room, pause or map. Use **F11** or **Alt+Enter** to toggle fullscreen.

Adjust **Field of view (FOV)** in **Settings → Gameplay** or **Settings → Display**, including while paused. Both sliders change the same setting. The default is 72° vertical, adjustable from 50° to 110° in one-degree steps. The setting shows the horizontal equivalent for your window. **Weapon scale** is independent.

For native 1440p on a 2560 × 1440 display, press **F11** and choose **Cinematic** with **Preset scale** in **Settings → Display**. Cinematic adds contact shadows and animated floor markings that show the direction of magnetic fields and changes in temperature. Cinematic and Balanced trace the paths of returning or guided shots. Initial shader compilation can take several seconds on a new graphics driver.

**HDR** is off by default. Choose **HDR auto** in **Settings → Display** to use it when the screen and Windows support it. The button reads **HDR active** when HDR output is running.

Use **FPS limit** to choose 30–360 FPS. Drag fully left for **Uncapped**, press Left or Right for single-frame steps, or confirm to cycle common limits. Vertical sync still applies. Turn it off when measuring uncapped performance. The separate background option limits rendering to 30 FPS when the game loses focus and restores your setting when you return.

On an older graphics card, try **Balanced** at 1920 × 1080 with a **60 FPS** limit. If fights dip below 60, change **Preset scale** to **FSR 85%**, then **FSR 70%** to reduce the room resolution while keeping the weapon display and HUD sharp. **Economy** also simplifies lighting. Existing profiles keep their quality and sync settings. Both players can choose different graphics options.

Close the game and run **Benchmark 1440p.cmd** beside the EXE. It runs one uncapped 2560 × 1440 Cinematic replay on Direct3D 12. **Benchmark 1440p.txt** lists average FPS, 5% lows and 1% lows for six local co-op fights and a separate solo fight on wave 34. Your profile stays untouched.

Use **Settings → Remap controls** for keyboard, mouse and controller actions. Assigning an occupied input swaps it when both actions support the new bindings. The wheel is a momentary input. Assigning a direction overrides its default swap. Esc, F1, F11 and Start stay reserved. You can swap the sticks in Gameplay, adjust sensitivity and motion, turn off the ability keys and experiment tips, or choose another reticle. Sound has separate voice, music, weapon, enemy, interface, ambience, all-effects and master levels. Display includes three interface sizes, weapon flash control and graphics quality.

## Routes and saves

* **Expedition** randomizes sectors, rooms, hazards and offers. **Set seed** repeats the layout. Click the seed when paused to copy its six digits. What you acquire can still influence future choices.
* **Daily circuit** changes on the local calendar date. It runs on Protocol with no lab bonuses and keeps a local daily best.
* A first victory opens another specialist, **Redline** and **Continuum**. Redline shuffles the start, mutates every fight and removes the reserve life. Continuum is an endless, larger arena with its own records. Interrupt a charging relay by activating an experiment. Wave three of each cycle offers a finding and an Arsenal choice. A guardian and a supply break close each five-wave cycle.
* In solo play, save from the pause menu with **Save & return to title**. **Continue** resumes the suspended run, paused if you were fighting. Closing the window saves an active run. **Retire run** ends it. There is one suspended expedition or arena per profile. Starting another requires confirmation.
* The first time you load an older profile, existing shared research and unspent data move together to the specialist in the suspended run, or the most recent specialist if no run is suspended. The selected specialist is the fallback. Other labs start fresh. Gear already earned in an older expedition stays usable until that expedition ends. Start a new run to use the new equipment rules throughout.
* On Windows the save folder is `%APPDATA%\Godot\app_userdata\Parallax Protocol\`. The current profile is `meridian.sav`. The game checks temporary and backup copies on recovery. It can import an older station preview's `parallax.sav` once without overwriting it. Older previews then use their own progression. Back up the entire folder with the game closed before moving PCs.

If a gameplay frame takes half a second or longer, the game records the timing, chamber and combat counts in the local `logs\godot.log` under the save folder. Look for `Long frame` after a hitch. Timing logs stay on the PC. LAN play exchanges the version, run setup, player inputs and periodic simulation checks with the other PC.

## Build from source

Clone this repository or extract the source ZIP from the release. Open [project.godot](project.godot) in the standard Windows x64 Godot **4.8** editor and use **Run Project**. Gameplay lives under [game](game), the procedural models, lighting and shaders under [world](world), and the HUD and menus under [ui](ui). Runtime art and audio are in [assets](assets). The project already contains the imported source media. The editing utilities that prepared raw recording takes are optional and are not part of the build.

The title screen and LAN co-op use the same eight skinned models. See the [crew authoring guide](tools/crew/README.md) to edit the models or inspect a pose.

Install the matching Windows release export template. Before each Windows export, bump `config/version` under `[application]` in `project.godot`. Use the same version with a fourth numeric component for `application/product_version` and `application/file_version` in `export_presets.cfg`. LAN peers check the project version when connecting. Run the following in PowerShell from the project root, pointing `$godot` at your downloaded console executable. This replaces the executable in `dist`.

```powershell
$godot = '.\.tools\Godot_v4.8-stable_win64_console.exe'
New-Item -ItemType Directory -Force -Path .work, dist | Out-Null
& $godot --path . --headless --import --log-file .work/import.log
& $godot --path . --headless --log-file .work/notices.log --script res://tools/licenses.gd
& $godot --path . --rendering-driver vulkan --audio-driver Dummy --log-file .work/export.log --export-release "Windows Desktop" "dist/Parallax Protocol.exe"
python tools/frametimes.py --make-kit
```

The optional final command places the standalone benchmark launcher beside the EXE. For a single 1440p replay with frame timings in `.work`, run `python tools/frametimes.py`.

The export command runs the shader baker with an active graphics device. The shipped project still selects Vulkan at launch. The [Windows preset](export_presets.cfg) embeds the pack, uses the [project icon](assets/icon.svg) and excludes tests, authoring tools, builds and documentation. See [Godot's Windows icon instructions](https://docs.godotengine.org/en/4.8/tutorials/export/changing_application_icon_for_windows.html) for the export settings. The local build is unsigned.

### LAN verification

The headless tests cover movement transitions, body contact, co-op rules and an entire LAN session. The session test uses loopback sockets and temporary profiles. Close any other lobby on this PC before running it.

```powershell
& $godot --path . --headless --audio-driver Dummy --script res://tests/crew_motion.gd
& $godot --path . --headless --audio-driver Dummy --script res://tests/pilot_contact.gd
& $godot --path . --headless --audio-driver Dummy --script res://tests/coop.gd
& $godot --path . --headless --audio-driver Dummy --script res://tests/lan_session.gd
```

## Development notes

[Graphics and frame times](docs/Graphics.md) · [Weapons and charms](docs/Pairings.md) · [Economy](docs/Pacing.md) · [Test reports](docs/Verification.md) · [Performance](docs/Performance.md) · [Visual polish](docs/PolishLog.md)

## License

I dedicate everything I own in this project, including the code, documentation and original game assets, to the public domain under [CC0 1.0 Universal](LICENSE). Use it, change it, share it or sell it. No credit required.

Third-party material keeps its own terms. Godot Engine is MIT licensed. Barlow Condensed, IBM Plex Mono, Orbitron and Space Grotesk are distributed under their [SIL Open Font Licenses](assets/fonts). See the [third-party notices](assets/notices.txt) or choose **Licenses** on the title screen.
