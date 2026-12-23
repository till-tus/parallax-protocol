# Parallax Protocol • Balance notes for 1.0

The tables below describe the earlier game. See [Rewards and research in 1.1](Pacing.md) for the current economy, paired trials and campaign results.

Two experiments answer different questions. One measures how often the gear can run away with a fight given the opportunity to draft a late build. The other measures whether a particular pilot can actually get there. Both use the game's combat code. Neither estimates the win rate of the people who will play this game.

## How often does a build feel extraordinary?

**575 of 24,000 distinct simulated routes qualified, 2.40% or about one in 42.** A Wilson 95% interval for the sample proportion is 2.21–2.60%. This is conditional on reaching the entrance to The Singularity with a developed profile. Dying before the interesting combination comes together, taking extra rooms and deliberately hunting one weapon all change the experience.

### The two tests

An extraordinary loadout must do both jobs below with the same equipped gun, pendant and findings. Each starts from a full magazine, with no charge, kills or stored shots from another fight. Each has a separate **3.2 second** clock.

| Task | Required damage | Median DPS | 97.5th percentile DPS | Met the target |
| --- | ---: | ---: | ---: | ---: |
| Clear the entire group of eight different final-sector enemies | 1,628.64 | 885.1 | 11,633.1 | 82.1% |
| Take 34% of the final guardian's health at 10.4 m | 2,992.80 | 424.4 | 935.3 | 2.5% |

The guardian check is usually the harder one. The crowd check disqualifies pure single-target builds. The [range](../tests/gauntlet.gd) runs the actual firing, projectile, reload, movement, target state and reaction systems at 50 Hz. The pilot strafes and jumps, aims near weak points, allows 60 ms between targets and attempts perfect reloads. No active power, cover, apparatus, incoming damage or weapon swaps. Only actual damage up to the target is counted. Time stops on reaching the target, so a cascade that kills a whole group in one tick produces very high burst DPS. These numbers say little about sustained fire or how easy a gun is to handle.

Every weapon produced qualifying builds. Cyclotron and Kelvin contributed 146 and 134 respectively. Carom contributed five. The static, single-guardian test rewards sustained fire, and understates the value of crowd control, ricochet, projectile defense and safe range.

### How the gear was obtained

[Route generation](../tests/build_route.gd) uses the station's floor generator, rewards, rerolls, research limit, replacement rules, shops, purchases and guardian rewards. It follows the main route through four sectors and visits adjacent shops and archives. Earlier fights are assumed won. The budget adds eight kill credits per room plus two per sector already completed, normal room payouts and a 25% chance of a flawless-room bonus. There are no free purchases or attempts to find a better seed. It ignores weapon drops on the floor.

The main sample uses all eight specialists, the full pendant pool and 23 permanent ranks, including four in Amplifier. A seeded preference for each item combines with a modest preference for effects the current gear can use, existing investments and prototypes. A run can reroll or pass on an undesirable trade. The median build saw 17 finding selections, one prototype offer and 15 total ranks in its seven slots. Hero assignment and preference noise are deterministic per trial.

The sample uses positions 222000 through 245999 in the [seed permutation](../tests/builds.gd). The 10,000-route tuning set at positions 10000–19999 was separate. At one stage 309 tuning cases qualified. Reducing the copied volley to 70% power and the strength of the recurring resonance blast, along with specialist and charm adjustments, brought that to 267. The independent set yielded the result above. A repeat on the final defensive balance gave the same count. The interval quantifies finite sampling under the simulation assumptions. It does not account for model error, player preferences or correlations from the deterministic generator.

### How much the choices matter

These comparisons use the same first 3,000 positions from the measurement sample. They are sensitivity checks, excluded from the count of independent routes.

| Choices and progression | Passed both | Share |
| --- | ---: | ---: |
| General preferences, developed profile | 82 | 2.73% |
| Strong preference for offensive findings | 179 | 5.97% |
| Random card scores, same inventory and shop rules | 12 | 0.40% |
| General preferences, starting crew and no research | 21 | 0.70% |
| General preferences, all research | 114 | 3.80% |

### What makes the combinations work

A room's specialty influences the first card. A second draw may favor a rank the player already has, with a 29.2% draw chance rising to 41.5% when full. A remaining wildcard favors an unseen option from the available pool. Compatible effects have extra weight, repeated offers lose weight, and a few prototypes require a way to trigger them. The generator never schedules an exceptional run. [Draft logic](../game/draft.gd) chooses offers and [combat reactions](../game/reactions.gd) use actual physical state.

* Chilling makes an arc travel farther. Arc damage leaves targets charged. With a conductive link, follow-up hits spread to other live charges.
* A gravity well makes a chain reaction much more likely by moving enemies into the same blast radius. Detonating a deeply chilled target adds a spray of shards.
* A short magazine makes perfect reloads frequent. A stopped clock slows enemies, a toroid grants free ammo, and Niko's reload discharges electricity. The effects can coexist because each listens for the same reload event.
* A precise killing shot can refract through a cluster or pass its unused damage on. The next enemy has its own temperature, remaining health and nearby targets, so each encounter resolves differently.

## Campaign difficulty

The [campaign pilot](../tests/balance.gd) plays each encounter at 50 Hz with real movement, misses, reloads, cooldowns, pickups, hazards, enemy attacks and lethal damage. Outside combat it goes directly to linked rooms on a boss route and checks adjacent services. It makes trips on foot for some health and weapon drops, uses visible experiments, weighs purchases and sometimes spends credits on rerolls. It does not model player exploration, fatigue or time spent reading a menu.

Permanent progress comes from kills, rooms, flawless rooms, guardians and a full clear. A new run snapshots eight research tracks. The 37 total ranks cost 1,360 data. First ranks are cheap, and later ranks compete with the one-use emergency revive. Each simulated career starts empty, buys according to a fixed priority per cost and rotates through the crew it has actually unlocked. Runs after the first win still count in the workload but cannot improve that career's first-clear time.

The first version of the challenge gave Aegis a free block in every room. In 20 careers, 15 had won by attempt 25. PAX-9 also recovered enough health to lead that group by a wide margin. Aegis now needs a perfect reload, PAX-9 recovers one point per ten kills, and later laboratory ranks take more investment. Max health remains a separate category of room reward and purchase.

### Same routes, different decisions

A stationary or slow-reacting pilot and a precision pilot face the same starting seeds and sectors in the comparison below. Each row has 64 player/route pairs. Early rows reuse 16 seeds with the four opening specialists. Developed rows reuse eight seeds with all eight specialists. All maximum-lab trials start with the whole charm pool. Redline disables the reserve life. Sharing seeds makes the paired comparisons more direct. Replays of the same layouts are correlated.

| Pilot | Profile | Route | Victories / 64 | Mean rooms cleared |
| --- | --- | --- | ---: | ---: |
| No defensive actions | Fresh | Protocol | 0 | 1.9 |
| Moderate | Fresh | Protocol | 1 | 15.5 |
| Precision | Fresh | Protocol | 33 | 36.1 |
| Moderate | Full lab | Protocol | 5 | 30.2 |
| Precision | Full lab | Protocol | 60 | 41.3 |
| Precision | Full lab | Overdrive | 35 | 37.2 |
| Precision | Full lab | Meltdown | 15 | 29.5 |
| Precision | Full lab | Redline on Overdrive | 23 | 30.7 |

The moderate pilot takes decisions on a 145 ms budget rounded up to simulation ticks. It aims at the body with about 0.034 radians of standard deviation on each axis, sometimes fails to dodge, experiments with the loadout and misses some reloads. The precision pilot has an 85 ms budget, roughly 0.012 radians of noise, chooses weak points, anticipates movement around cover and is more deliberate about upgrades. It needs no minimum number of prior attempts. The strongest builds do not remove the need to move or break dangerous lines of sight.

### Timing and the three unlockable kits

In an earlier tuning pass, a moderate pilot had won by attempt 25 in 19 of 48 careers, with a median first clear on attempt 27. The aggregate hid an issue. In 248 Lumi runs within those careers the pilot had no wins. Lumi still won seven times out of eight with a full lab and a precision pilot. The moderate pilot tends to cast as soon as a target is in sight, even when the most dangerous volley has yet to launch.

A separate comparison reused 72 routes with a full lab and a moderate pilot. The starting seed was 216413 with 731 between each subsequent seed. All accounts were eligible for all pendants. The controls were Ayla and Sora. Each combat change went through the same seed set.

| Specialist | Mean fights, before / after | Reached final sector, before / after | Clears, before / after |
| --- | ---: | ---: | ---: |
| Ayla | 29.4 / 29.4 | 27 / 27 | 4 / 4 |
| Sora | 30.0 / 30.0 | 27 / 27 | 8 / 8 |
| Lumi | 24.7 / 29.1 | 10 / 23 | 2 / 4 |
| Vega | 26.0 / 27.1 | 11 / 17 | 1 / 2 |
| Mica | 22.0 / 24.9 | 5 / 9 | 0 / 1 |

* Lumi's Deep Freeze now breaks incoming projectiles throughout the three-second cloud. Ground attacks, rings and collisions still hurt.
* Vega's departure and arrival shockwaves push exposed incoming shots away. Phase Return has a 0.9-second reflection window and a 9.6-second base cooldown. The ordinary dash cannot turn a bullet friendly.
* Mica's parallel rounds each cancel the first hostile shot they meet. An armed round has two gold rings. The rings disappear on contact. Mica starts with 100 HP and recharges Double Exposure in 11.6 seconds.

These are tuning observations on related seeds. One or two clears can move the results appreciably. The pilot does best with Sora's sustained protection. Vega benefits from waiting for a volley and Mica benefits from cycling weapons during combat, two techniques the moderate pilot rarely uses. The results are too sparse to claim the kits are equally strong.

### First clear across 48 careers

**23 of 48 careers had cleared by attempt 25. The 24th cleared on attempt 26.** Nine remained without a victory at the end of 40 attempts. Each line in this table covers all 48 starting profiles, including the ones that never won. A career contributes to the cumulative count once. The means refer to the five attempts ending on that row and include replays after a victory.

| By attempt | At least one clear | Share and Wilson 95% interval | Starting ranks | Fights cleared | Data earned |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | 0 | 0% (0–7%) | 7.3 | 19.7 | 39.4 |
| 10 | 2 | 4% (1–14%) | 17.1 | 23.9 | 49.0 |
| 15 | 13 | 27% (17–41%) | 23.1 | 27.2 | 57.6 |
| 20 | 18 | 38% (25–52%) | 28.4 | 28.5 | 60.5 |
| 25 | 23 | 48% (34–62%) | 33.4 | 28.8 | 61.8 |
| 30 | 30 | 63% (48–75%) | 36.6 | 28.9 | 61.8 |
| 35 | 36 | 75% (61–85%) | 37.0 | 30.1 | 65.2 |
| 40 | 39 | 81% (68–90%) | 37.0 | 28.6 | 60.8 |

The moderate pilot played **1,920 distinct starting seeds** on Protocol, with 70 total victories, including repeat wins. The earliest win came on attempt 8 with Sora on 427072. That profile had 17 lab ranks. The pilot finished with Cyclotron, Bottled storm, Solar flare, Orbiter, Dewar, Isotope, Gravity lens, Half-life and Capacitor. The pilot triggered 48 experiments and finished without consuming the lab revive.

Early in a career the pilot had less health and could afford fewer mistakes. It took an average of 332 damage per run on attempts 1–5, 587 on attempts 21–25 and 597 on attempts 36–40. HP recovered from drops alone averaged 56, 95 and 88 respectively. Continuing farther means facing stronger opponents and finding more medical supplies. These totals exclude other means of healing. Shop purchases rose from 1.85 to 3.06 to 3.35 per attempt. This pilot often finished with credits to spare, as it only checks services adjacent to the direct route. Players who scout for the supply room have more spending opportunities.

There were no stalls or invalid travel attempts. The pilot defeated at least one, two, three and four guardians on 1,906, 1,720, 1,220 and 502 attempts respectively. Among those 502 arrivals in The Singularity, 13 builds passed both firing tests. Two of those went on to win. A powerful gun can still lose to a pattern or a mistimed dodge. The 502 surviving builds are a small, selected sample and are separate from the 24,000-route experiment.

Mica needs particular attention in human testing. This specialist entered the rotation only after a victory. The moderate pilot won none of 86 such replays, while the precision pilot won seven of eight full-lab runs with Mica and the separate Redline replay also cleared. The parallel shots reward firing back into a barrage. They protect a smaller area than Sora's field. Further tuning should account for human aim and deliberate swapping. There is no code that forces a defeat or victory on a particular attempt.

### Repeating the studies

Use a Godot 4.5.1 console editor and Python 3.9 or later. Run [the import step](../README.md) once. All five commands below use the original schedule in [the study runner](../tools/study.py). The sample is a quick installation check. The other four commands repeat the measurements. Reduce `--jobs` to leave more CPU time for the game.

```powershell
python tools/study.py sample --jobs 2
python tools/study.py builds --jobs 3
python tools/study.py specialists --jobs 4
python tools/study.py tiers --jobs 4
python tools/study.py careers --jobs 4
```

The runner uses the editor under `.tools` or accepts `--godot` with its path. It writes the results into `.work`. To inspect them without rerunning the simulations, use the commands below.

```powershell
python tools/results.py "local_career_*" --campaigns --full
python tools/results.py "local_build_*" --full
python tools/evidence.py
```

The last command checks the sample sizes and seed counts, then writes two CSV files to `.work/evidence`. The shipped copies are linked below.

* [Build cohorts](evidence/Builds.csv) gives results for the full holdout and splits it by sample block, hero, gun and pendant. These are different views of the same routes. The gun and pendant groups reflect a choice of gear.
* [Campaign attempts](evidence/Careers.csv) lists every attempt including defeats and later clears. `labs` is the permanent rank total at launch. `damage` and `heal` measure damage taken and HP recovered from drops, `activated` counts experiments, `spent` is the number of purchases, and `money` is unspent credits. `tier` is the rank of the equipped pendant and `findings` gives the effect IDs with their final ranks. `elapsed` is simulated combat time in whole seconds. `hp`, `salvage` and `refresh` give remaining health, weapon pickups and shop refreshes. In the `peak` column, −1 means the run never reached the final sector, 0 means the test ran and missed at least one target and 1 means it passed both. Equipment IDs match [the game catalog](../game/catalog.gd).
