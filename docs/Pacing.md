# Parallax Protocol 1.1 • Rewards and research

These measurements describe the last single-charm release. See [the project guide](../README.md) for the current game.

[Windows x64 game](../dist/Balance11/Parallax%20Protocol.exe) · [Test report](Verification.md) · [Previous balance study](Balance.md)

**There is room to keep building after Optics.** Across 512 complete first-sector sweeps, the new game averaged 4.13 filled slots out of seven. The previous build averaged 6.89. The test deliberately chose new findings and spent its credits on them.

## Finding a route

Grey doors and grey map nodes lead to unfinished rooms. Blue with a checkmark means cleared, including shops and other services. Special rooms keep their own icons. The route highlight is separate from the completion color. A cleared shop can still have items for sale.

The first fight still offers a dangling charm. The generator then distributes findings between the main route and side branches. The main route in the first sector has one finding choice, with a 28% chance of a second. A side route can add one more. A double offer uses two choices from the same allocation. A bounty pays credits. A large sector no longer gets a separate finding roll for each extra fight.

From sector two, the main route gets two choices. From sector three, the main route has a 58% chance of an extra choice and the side branches have a 46% chance of an extra one. Availability depends on having enough eligible rooms. Archives and shop purchases are separate. From sector three, ordinary expedition findings add two ranks per pick up to rank three. This lets a later find contribute immediately. Prototypes stay at one rank. Biogel, pendants and Continuum have separate rules.

Each sector can have one marked weapon cache. A weapon can also drop from the third elimination onward in a fight, at most once per room. With an open weapon slot, eligible standard enemies roll 1.6% and elites roll 8.5%. With a full pair, those rates are 0.45% and 4.5%. Fragments and guardian rooms never drop guns. The opening gun is no longer guaranteed.

## First-sector trial

| Mean per Optics route | Direct 1.0 | Direct 1.1 | All rooms 1.0 | All rooms 1.1 |
| --- | ---: | ---: | ---: | ---: |
| Fights including guardian | 7.50 | 7.50 | 13.39 | 13.39 |
| Eliminations | 74.43 | 74.43 | 161.62 | 161.62 |
| Credits earned before spending | 199.11 | 86.47 | 420.21 | 194.23 |
| Finding choices from combat | 2.50 | 1.27 | 7.49 | 2.27 |
| Findings bought | 0.56 | 0.16 | 2.00 | 1.32 |
| Weapons dropped on the floor | 2.67 | 0.73 | 5.21 | 1.38 |
| Marked weapon caches | 0.83 | 0.67 | 1.41 | 1.00 |
| Slots filled after guardian | 3.31 | 1.71 | 6.89 | 4.13 |
| Trials with all seven slots full | 8/512 | 0/512 | 469/512 | 0/512 |
| Research data on a fresh profile | 13.46 | 11.00 | 24.10 | 12.20 |

The opening room dropped a weapon on 47 of 512 layouts in 1.1. The fullest inventory on a complete sweep had six findings. The direct route peaked at four.

[The paired trial](../tests/sector_loot.gd) ran against the two exported Windows game packs, with the same 512 seeds and four starting specialists. It compared each route twice, once on the direct path with adjacent services and once with every fight. Each matched pair had identical fight and elimination counts and archive availability. The test resolves spawned formations immediately, omits extra guardian summons, assigns a 25% chance of a flawless fight, and picks up a second gun when possible. It visits the archive and shop before the guardian, favors new findings over upgrades and spends only on findings, including a paid restock when affordable. This isolates supply. Actual player survival and purchasing decisions vary.

[Summary](evidence/v1.1/Optics.csv) · [1.0 trials](evidence/v1.1/optics_before.csv) · [1.1 trials](evidence/v1.1/optics_after.csv)

## How currencies work

**Credits expire with the run.** Four regular enemies pay one credit. Partial salvage carries across rooms and checkpoints. An elite pays two. An ordinary clear pays two credits in sectors one and two, three in sectors three and four, and four in the last sector. Add three for a flawless clear, eight for a salvage reward, sixteen for a bounty and fifteen for a guardian. Passing on an eligible reward pays ten. Each Grant research rank adds twelve starting credits. The shop still charges the same prices.

**Research data survives defeat.** Earn one data on the first cleared fight of an expedition and one more for each five fights cleared. Successive guardians pay an additional 1, 2, 4, 7 and 10. The first time a profile clears three fights within one expedition, it receives eight extra data. A shorter attempt leaves that grant available. Kills, flawless clears, repeated visits and reloading a checkpoint give no extra data. Continuum awards one data per two completed waves plus two per guardian.

| Expedition progress | With the one-time grant | Later run |
| --- | ---: | ---: |
| Five fights, no guardian | 10 | 2 |
| Seven fights, first guardian down | 11 | 3 |
| Seventeen fights, one guardian down | 13 | 5 |
| Twenty-four fights, three guardians down | 20 | 12 |
| Forty-two fights, all five guardians down | 41 | 33 |

Biosuit and Amplifier cost five and six data at rank one. Several other first ranks cost five. Later ranks cost more, up to 36 for the last Resuscitator rank. All 37 ranks together cost 510. Prices were rescaled along with the much smaller data awards so that advanced research stays attainable. There is no per-run cap on purchases.

## Permanent unlocks

| Specialist | Requirement |
| --- | --- |
| Lumi Bell | Defeat six guardians across expeditions |
| Dr. Niko Sen | Activate instruments in 70 chambers over your career |
| Vega Rhee | Defeat four guardians in one expedition |
| Mica | Complete an expedition |

Four specialists are available immediately. Repeated activations in one room only count once toward instrument milestones. Early charm goals now include 18 flawless chambers, 35 instrument chambers, four distinct guardians and 100 perfect reloads. Verdigris requires 500 kills, Opaline requires three victories over The Iris, and Copper requires two over Magnetar. The first victory still unlocks Redline and Continuum.

An upgrade from a previous build retains earned unlocks and credited data. Existing runs keep their generated sectors. The revised room distribution applies when a new sector is generated. Nothing in the update automatically resets a profile.
## Single-charm campaign benchmark

The [48 careers](evidence/v1.1/Careers.csv) cover 1,920 attempts on Protocol with the moderate pilot. The pilot rotates among available specialists, takes a direct route and invests in a weighted research priority after each attempt. In this version a single research tree serves all crew members. The [ledger check](../tools/pacing_report.py) verified every data payment and the continuity of purchases.

On the first attempt 46 of 48 profiles could afford two five-data ranks. Thirty-seven could buy Biosuit and Amplifier. The median purchase count was two on the first attempt and one thereafter. Of 1,872 subsequent runs, 770 bought no ranks, 862 bought one and 240 bought more than one. Median data with zero through five defeated guardians was 2, 4, 8, 13, 22 and 33. Twenty careers reached a first victory by attempt 25, half by 31, and 33 by attempt 40. These results describe the pilot and its choices.

The [24,000 simulated late builds](evidence/v1.1/Builds.csv) assume survival through four sectors and 23 research ranks. They use the [same two timed tasks as 1.0](Balance.md) and four sectors of real drafts. The model budgets ten ordinary eliminations per fight plus two per preceding sector, one elite on breaches, and no guardian farming or floor guns. Both tasks succeeded in 485 trials, 2.02% with a 95% Wilson interval of 1.85–2.21%. This figure is conditional on reaching the last sector.

The archived samples can be checked with `python tools/pacing_report.py docs/evidence/v1.1/Careers.csv`. Compare these two older releases with `python tools/sector_rewards.py --before "dist/Wave2/Parallax Protocol.exe" --after "dist/Balance11/Parallax Protocol.exe"`.
