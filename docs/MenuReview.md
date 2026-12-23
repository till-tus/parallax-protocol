# Final menu review · 24 December 2026

This review follows the combat build and precedes visual wave 1. The captures are unedited Godot viewport frames on the Windows Radeon renderer. The comparisons use a 1440 × 810 window at Standard scale, showing the same type of room, menu and selection on each side.

| View | Before | Revised | What to check |
| --- | --- | --- | --- |
| Launch bay | [Crew](captures/menus/garage-before.png) | [Crew](captures/menus/garage-after.png) | Check mark for the selected specialist, current weapon finish and an unobstructed caption. [Preview a locked finish](captures/menus/finish.png) without buying or equipping it. |
| Research lab | [Lab](captures/menus/lab-before.png) | [Lab](captures/menus/lab-after.png) | All eight current ranks and costs stay visible. A comparison below shows the next benefit and the balance or shortfall. |
| Supply | [Stock](captures/menus/sale-before.png) | [Stock](captures/menus/sale-after.png) | Healing and maximum health have different artwork. The hover panel previews the purchase. |
| Both weapon slots | [Trade](captures/menus/trade-before.png) | [Trade](captures/menus/trade-after.png) | The incoming weapon, both potential removals and remaining credits are visible together. [A ranked finding at 850 × 485](captures/menus/small.png) shows what will be lost on confirmation. |
| Full loadout | [Equipment](captures/menus/equipment-before.png) | [Equipment](captures/menus/equipment-after.png) | Both weapons, the charm and seven findings remain in place. [Inspect one effect](captures/menus/kit.png) in the space below them. |
| Field guide | [Reactions](captures/menus/reactions-before.png) | [Reactions](captures/menus/reactions-after.png) | Pick an interaction to see the two real effects and the resulting behavior. Other pages illustrate [reload timing](captures/menus/timing.png) and [sector tactics](captures/menus/chamber.png). |
| Sector map | [Route](captures/menus/map-before.png) | [Route](captures/menus/map-after.png) | Cleared rooms list [remaining pickups](captures/menus/loot.png), clinic and archive state or shop inventory. Enter new rooms through their doors. |
| Display | [Display](captures/menus/settings-before.png) | [Display](captures/menus/settings-after.png) | Selected setting help, the active scale and a sample of the actual graphics preset. |

The review covered both empty and full title menus, all eight specialists, five routes, seed entry, locked and unlocked milestones, progression, settings, binding capture, confirmation dialogs, credits, six guide tabs, combat and service maps, loadouts, each draft and shop state, pause, defeat, victory, arena and both records boards. [Equipment from a previous run](captures/menus/table.png) appears under the leaderboard. [View unlocks](captures/menus/field.png) opens the award shown at activation.

## Verification

The [native menu test](../tests/menu_matrix.gd) runs the production draw and input code with staged game data. It registers every selectable rectangle, follows directional routes and cycles with the controller shoulders and the keyboard. It checks all finding and charm ranks, every weapon and reaction, all 20 milestones, three graphics presets and two full eight-place leaderboards. A separate [measurement layer](../tests/probe_menu.gd) flags clipping, substantial type shrinkage, labels outside the safe area and intersecting text. The [subtitle check](../tests/probe_captions.gd) also compares the dialogue strip with live labels and controls.

An early large-scale win caption overlapped three buttons. It now sits on the portrait instead. Some test windows also picked up stray input during focus checks. The player keeps controller focus across stationary mouse events, and automated runs ignore desktop events. The [input replay](../tests/controls.gd) deliberately sends stationary and moving pointer events to exercise both behaviors, and checks cancelled resets. It passed 131 checks.

The [trade test](../tests/transactions.gd) passed 91 checks with seven actual disk reloads. It closed and resumed offers with both weapon slots and all seven finding slots full. Cancelling preserved the loadout, rank order, ammo and credits. Confirming charged exactly once. It also checked sold stock, shortfalls, medical purchases and the one paid refresh.

The final checks passed at 850 × 485, 1280 × 960, 1440 × 900, 1920 × 1080, 1920 × 810 and 2560 × 720, each at Compact, Standard and Large. This includes rerunning all three scales on the three smaller display configurations with isolated input. The first 1440 × 900 pass had logged two stray changes. The repeat passed.

* **173,016/173,016** menu checks covered 87 states at 18 size and scale combinations. The probe measured 1,433,160 label draws, 18,900 hover targets, 18,900 controller selections and 5,238 caption frames. No remaining overlaps, cut paragraphs, unreachable selections or out-of-bounds details were reported.
* **6,102/6,102** HUD checks covered all twelve weapons, aimed and normal views, three weapon sizes, alternate bindings, conversations and prompts. The nearest sampled solid weapon pixel stayed more than 37 scaled units from the reticle.
* The dedicated Standard gallery at 1440 × 810 produced 220 native frames and passed **9,832/9,832** checks. Extra reviews included the [4:3 inventory](captures/menus/narrow.png) and [32:9 launch bay](captures/menus/wide.png).

The layout probes exercise synthetic keyboard, mouse and controller events. They cannot establish how a physical gamepad feels, what a player can read at every viewing distance or how every future procedural room and build combination will look. Large interface scale is recommended for the smallest windows.
