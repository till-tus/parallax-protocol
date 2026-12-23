# Parallax Protocol

This is the completion checklist for the orbital station game. It incorporates the setting change and every subsequent playtest request. A check means that part is in the game and has been verified. The authoritative build is the Windows x64 release linked in the README. Earlier previews are separate snapshots.

## Direction

- [x] Build an original native Windows first-person roguelite in Godot 4.5.1, with Forward+. The original previews ran on Direct3D 12. The two-wave release defaults to Vulkan and recovers on Direct3D 12 if Windows cannot present Vulkan frames. Deliver a playable build early and leave it intact during development.
- [x] Replace the playground theme, old name and cast. Use a bright cinematic science-fiction setting with animated feature-film proportions, orbital vistas, ivory ceramics, precision instruments, dark metal, brass fittings and luminous experiments. Keep the image reference as a guide to light, color and silhouette.
- [x] Give the expedition a purpose. The station is Meridian. A failed experiment has stranded its crew in overlapping versions of the same instant. Reconnect five containment circuits and collapse the artificial singularity to bring the crew back. Keep the story brief, in the launch bay, radio calls and debrief.
- [x] Record original voices for each specialist and the station. Play short selection lines, occasional contextual remarks and a few mission beats. Prevent overlap and repetition, duck the music and offer voice volume and optional subtitles. No compulsory cutscenes.

## Visual quality

- [x] Inspect the 3D assets in game at normal viewing distances. Refine unfinished silhouettes, bevels, joins, materials and surface detail across props, machinery, characters and weapons. Use close-ups to check seams and clipping, then verify the results in motion under sector lighting.
- [x] Rework the first-person hands and gloves. Check thumb placement, finger proportions, knuckle bends, wrist transitions and contact with each weapon. Inspect both hands through idle, firing, recoil, reload and swaps across all suit variants. Fix floating grips and fingers passing through geometry.

## A run

- [x] Begin fighting in the first chamber. Seal physical doors during combat. Clear every hostile, take rewards, choose an unlocked exit, discover the floor and backtrack or use the map to revisit cleared rooms.
- [x] Generate a connected floor of 14–21 rooms, with branches, optional loops, risky chambers, shops, infirmaries and archives. Keep guardians at least 6–9 doors away according to sector. No shortcuts through empty service rooms.
- [x] Visit Optics, then three of Electromagnetism, Thermodynamics, Gravity and Acoustics in varied order, then The Singularity. Include six themed, multi-phase guardians and an actual transfer after each nonfinal guardian.
- [x] Make experiments interactive. Shoot a prism to split light, a coil to conduct current, a hot or cold tank to change temperature, a mass core to draw in enemies, a tuning fork to disrupt them or a black hole to capture shots.
- [x] Fill out the chambers with unique working apparatus, changing room silhouettes and useful procedural cover. Vary layout, heights, sight lines, lighting, launch pads, furnishings and surrounding station geometry. Check collisions, access to the experiment, safe spawns and all exits.
- [x] Rework the Optics chamber’s rainbow beam. Align its origin, width and angle with the wall aperture. Give the light visible depth, a believable spread and a soft glow where it meets surfaces. Walk around it and check head-on, side and elevated views for gaps, flat edges or disappearing light across room sizes.
- [x] Build distinct encounter lineups by chamber, pressure and sector. Include crystalline optics, living ferrofluid, complementary hot and cold threats, gravitational movement, sound waves and singularity manifestations. Telegraph melee, snipers, rings and area attacks. Vary patterns within and across runs.
- [x] Polish movement, air control, aiming, dash, recoil, hit confirmation, quick weapon changes, reload timing, pickup, traversal, reward and boss transitions. Preserve one-button actions and automatic reload.
- [x] Push animation and effects in a spirited arcade direction. Give each weapon and enemy a recognizable motion and silhouette. Layer readable projectiles, impact sparks, trails, shatter debris, shockwaves, squash, recoil, recovery and boss reveals. Keep danger cues clear. Honor motion and flash controls.

## Specialists, weapons and builds

- [x] Offer eight distinct playable specialists. Four start available, three open through gameplay milestones, and one opens after the first full clear. Each has a starter weapon, active power, passive trait, portrait, voice and first-person suit detail.
- [x] Allow carrying and switching two of twelve different modeled weapons. Offer weapons through drops, choices and purchases. Show ammunition on the actual weapon only. Keep health upgrades separate from equipment.
- [x] Remove the charm frame and all fixed racks from first-person view.
- [x] Model ten special charms. Only one dangles freely from a small eyelet. Offer a choice after the opening fight and opportunities to exchange or empower it after guardians. Show charm effects in the loadout.
- [x] Organize 36 findings into six themed research disciplines. Carry seven findings, rank them up, replace, reroll or salvage. Include six rare single-rank prototypes. Keep ordinary upgrades in menus and show a room's specialty before entry.
- [x] Make combinations result from real properties of shots, movement, fields and affected enemies. Examples include thermal shock, conduction through cold targets, explosive shattering, overkill transfer, charged connections, grouping for chain explosions, shot echoes and active reloads. Remove arbitrary matching-pair bonuses.
- [x] Use deterministic, partially weighted choices. Favor compatible effects and existing investments while preserving discovery and a wildcard. Keep rewards independent of visual randomness. Explain interactions and show discoverable gear in the field guide.

## Interface and audio

- [x] Remove permanent control lists. Keep an uncluttered HUD with health, portrait, map, threat feedback, important status and two ability icons with cooldown rings. Make the hotkeys optional and reflect current bindings.
- [x] Make all gameplay actions remappable for keyboard, mouse and controller. Handle conflicts, held inputs, prompts, device switching, cancel, defaults and persistence. Give controller players access to menus.
- [x] Provide master, music, all effects, weapon, enemy, voice, ambience and interface levels. Add dynamic range, stereo width, background mute, sample previews, score transitions, directional cues and clean shutdown. Use original Sound recordings.
- [x] Make launch, crew, reward, loadout, pause, map, field guide, unlocks, research, settings, records, victory and loss screens legible and coherent. Check different aspect ratios. Keep the gun, crosshair and cooldown indicators clear of prompts.
- [x] Preserve saves from the station preview, support pause, quit, restore and recovery, and keep repeated checkpoint loads from duplicating rewards or data. Keep seeded and daily modes.

## Challenge and progression

- [x] Provide eight persistent research tracks purchased with data earned in play. Give the player meaningful choices without a minimum attempt count. Support selectable higher difficulty.
- [x] Add discoverable milestones with visible unlock conditions, new characters, charm choices, cosmetics, records and post-clear goals. Unlock a harder optional expedition after the first full clear.
- [x] Unlock Continuum after the first full clear. Use a larger arena with relentless, escalating, patterned bullet-hell waves, bosses, upgrades, records, saves and further unlocks. No final wave.
- [x] Balance health, damage, enemy pressure, cooldowns, pickups, economy and research together. Run many seeded simulated campaigns at multiple skill levels. Aim for a challenging first victory around 25 attempts with some luck, with a much earlier skilled clear possible.
- [x] Make genuinely exceptional builds possible through ordinary random draws. Measure destructive power against repeatable combat scenarios and tune the tail toward roughly one exceptional build per 40 runs. Avoid a predetermined lucky seed schedule. Document what the test measures, sample size and uncertainty separately from player win rates.

## Balance and navigation follow-up · 1.1

- [x] Reduce credits, finding offers and weapon drops, including on an exhaustive first-sector route. Compare identical seeds against the previous Windows build.
- [x] Tie research to rooms and guardians. Aim for two affordable starter ranks on a typical first attempt and usually at most one purchase per later attempt. Check a multi-run career and the strength of late builds.
- [x] Delay permanent unlocks, show accurate progress and preserve already unlocked items when importing older profiles.
- [x] Expose a saved field-of-view control while keeping weapon scale independent. Use grey for discovered unfinished destinations and blue plus a checkmark for cleared ones.
- [x] Perform the requested one-time local reset of permanent progress and suspended play, including the recovery copy. Preserve gameplay, display, input and sound preferences.
- [x] Add a local diagnostic for rare gameplay frames of at least half a second. The reported stall remains unconfirmed.
- [x] Export the [Windows build](../dist/Balance11/Parallax%20Protocol.exe), check navigation, replay a full expedition and Continuum with isolated profiles, and publish [the results](Pacing.md).

## Two charms and specialist research · 1.2

- [x] Limit the active charm pool to five and allow two simultaneous pendants. Make all ten pairs mechanically distinct. Preserve a clear view of the weapon, ammunition and reticle.
- [x] Tie ordinary findings to one held charm, rarer findings to an exact pair, and neutral utility findings to neither. Show color and text for ownership and avoid suggesting effects an item cannot trigger.
- [x] Allow the player to choose which charm to replace. Preview all lost findings first, retain the other slot and neutral findings, and handle cancel, save, restore and re-entry safely.
- [x] Give each specialist a four-weapon pool. Enforce it on drops, arsenal rooms, shops and rerolls. Offer one weapon and two upgrades for carried weapons in an arsenal.
- [x] Isolate research purchases, data and starting benefits by specialist. Preserve existing progress once during migration. Keep unlocks, discoveries and career history on the profile.
- [x] Hide undiscovered items, research combinations, experiments, sectors and enemy details from the field guide. Keep basic play instructions available.
- [x] Validate gameplay, rewards, saves, menus and balance in [simulated careers and late builds](Pairings.md). Deliver a native Windows build without running performance benchmarks.

## Release gate

- [x] Exercise graph generation, room placement, enemy and player mechanics, reactions, offerings, profile migration, persistence, progression, settings, all specialists, a full campaign, death, victory and endless waves. Fix failures and repeat.
- [x] Inspect native GPU captures of the actual game, menus, gun and loose charm, all sectors, bosses and the endless arena. Verify sound playback paths and verify the exported executable using an isolated test profile.
- [x] Ship a new self-contained native build, original assets, editable project, accurate play and build instructions, credits, licenses and a concise test report. Retain the playable previews. Report the limits of automated testing honestly.

## Final menu review before the first polish wave

- [x] Once the work above is complete, walk through every menu with real content, including a full inventory and late-game unlocks. Fix crowded layouts, long text blocks, clipping and unclear selection states. Keep choices, costs, consequences and primary actions visible at a glance. Reveal secondary stats, explanations and examples on hover or keyboard/controller focus. Check that details stay on screen and leave the selected item visible at supported aspect ratios and UI scales.

## Recurring visual polish

After the final menu review passes, complete waves 1 and 2 consecutively. Each wave covers the full asset set. Stop polishing after wave 2 and complete the playable handoff below. Do not start wave 3 until the user explicitly asks to continue. No timer or automatic restart. Each subsequent continuation authorizes two more waves unless the user specifies otherwise. Use the log to preserve the count across sessions.

1. Review the previous log and refresh the asset inventory. Include new assets and variants. Cover hands and suits, weapons and charms, crew and portraits, enemies and guardians, every sector and the endless arena, architecture, props, experiments, lighting, effects, HUD and menus.
2. Pick a shared goal for the wave, such as stronger silhouettes or more convincing material detail. Inspect every group and improve the most visible weak spots across the game. Give overlooked groups priority. Defer deeper work on any one group until all groups have had a pass.
3. Check changes in game from player viewpoints and in motion. Preserve combat readability, accessibility settings and frame rate. Recheck affected menus with mouse and keyboard/controller focus.
4. Append a numbered, dated entry to [the polish log](PolishLog.md). Record coverage, changes, evidence and remaining issues. Mark a wave complete only when every group is accounted for. Resume incomplete waves before starting another.

### Performance after wave 2

- [x] Before the performance pass, benchmark Vulkan first, then Direct3D 12 on the same unoptimized game. Verify the actual driver, match resolution, settings, scenes and input, and account for first-use stalls separately.
- [x] After visual wave 2, profile and optimize the highest graphics setting on this machine at 2560×1440. Aim for 120 FPS with a minimum of 60 FPS. Compare the same camera paths and fights before and after the changes, including the busy endless arena. Report frame times, hitches and any exceptions honestly. Verify the fresh native release on Cinematic. This performance pass precedes the handoff and does not start a third visual wave.

The user limited optimization and delivery to 20 minutes. The [measured results](Performance.md) record the completed pass and the remaining shortfall against 120 FPS and the 60 FPS floor. No further polish wave has started.

### Playable handoff after every two waves

1. Export a fresh, self-contained Windows x64 build including both waves. Keep earlier playable builds intact. Launch the exported executable using an isolated profile, enter live combat and verify a clean exit. Fix and retest any launch or packaging failures before delivery.
2. Record the wave numbers, build path, test result and paused status in the log. Put a direct, absolute clickable link to the verified game executable at the top of the final reply. Summarize both waves, link the log and mention any remaining issues.
3. End the turn and wait for explicit user direction. If delivery is blocked, report the blocker and keep the pause in effect. Finish the handoff before any further wave.
