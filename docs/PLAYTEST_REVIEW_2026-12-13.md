# KINGDOM playtest review • 13 December 2026

This is a dated release assessment for the milestone in SPEC.md. PRIORITIES.md remains the project backlog. The goal is a group that can leave camp, finish the Gullet, return and keep its progress.

## Results through 14 December

We started at 312750e, after Tithelands round 6. A parallel session saved existing work in e1e059e and merged the cinematic work in 47650fb. This review covered the current checkout, including those changes. The world review compared SPEC, both bibles, DESIGN, the inbox, zone plans and recent QA records. The playable third region is the Sallow Mire. Keep the earlier Barrow Fells draft separate pending a canon decision. The hamlet fire, Hobb’s allegiance and the cause of corruption remain open.

| What we reproduced | Change and evidence |
| --- | --- |
| Leaving as a guest saved 0 of 456 coins and could write the host world. Disconnect could also leave an older balance of 11. | Preserve local character identity through teardown. The host retained 123 coins and the guest 456 after leave, disconnect and travel with rejoin. Only the host wrote the world. |
| In the full realm the first terrain appeared after the session tried to load and disappeared before the final save. | Load flags before building zones and save before removing them. Five failing assertions passed on rerun, including reopening one 37-coin pile. |
| Removing a character could orphan another with a similar filename. | Search existing saved names and backups before picking a slot. All 17 save checks passed. |
| A second death after reconnect could leave an older pile. Pending rolls outlived the world. | Release departed peer IDs and clear temporary loot on exit. Death and loot checks passed, including a simulated change of peer ID. |
| Three autosaves produced four map timers. Shrine labels promised party travel and delayed jumps skipped player checks. | One timer remained. Cross-zone travel, downed refusal and both map labels passed. |
| Eight watched nodes survived across three teardown cases. The shadow manager missed sibling zones and could affect portraits. | Zero survivors in the focused tests. Eight lighting assertions passed. A live night view had three shadow casters among 179 local lights. |
| Bright spots remained where daytime haze hid Highcrown. Planks and foundation moss protruded into space. | Distant markers now fade with dusk. Compared matched gameplay views and close-ups under the same inspection lamp. All 12 underside corners sit 0.6–6.6 mm into soil. Narrowest measured lane clearance was 2.611 m. |

### How to verify

Run `tests/run_save_checks.ps1` in Windows PowerShell with the Godot 4.7.2 console executable on PATH. It uses disposable profiles under build. Run `tests/run_net_check.ps1` separately. The network run produced 68 result lines across combat, revival, loot, raid, stealth and Surge. Three extra Surge runs passed with isolated targets. Run individual checks with `--headless --path . --script res://tests/run.gd -- movement_check`, substituting combat_check, stamina_check, death_check, loot_check, menu_check, gullet_check, zone_travel_check, realm_check, shadow_budget_check or realm_lifecycle_check. Avoid competing loads during timing checks.

### Remaining risks

- The 40,686-instance terrain scan includes birds, the distant castle and vegetation overhangs. Its terrain samples cannot establish whether a perch or wall supports a flagged object. Recheck bracken near the ravine and the bridge approach in person.
- One 1280×720 daylight road sample reported 48 FPS on a GTX 1080 Ti. Other tasks were active. Repeat the fixed-camera benchmark on an idle PC before drawing a performance conclusion. The recorded clip uses a fixed step.
- Some Gullet and render runs logged outstanding objects or resources at shutdown. Investigate with verbose logging and repeated entry and exit. The revised menu return check passed cleanly.
- The code and asset review covered system entry points, resource paths, tests and representative views. Dynamic assets, the experimental Witch-Hunter world, full balancing, audio and a complete three-friend internet run still need dedicated coverage.

## Development order

| Priority | Work | Evidence needed to move on |
| --- | --- | --- |
| P0 • Player progress | Reproduce guest saves on leave and disconnect with disposable characters. Protect the local character and host world. Check loot and death-pile ownership after rejoining. | Distinct host and guest levels survive the menu round trip. Guests never write the host world. One recoverable pile per fallen character. |
| P0 • Reliable builds | Isolate random enemy defences from the exact-damage Arcane Surge network check. Keep separate coverage for normal combat, cancellation and friendly fire. | Repeated runs with host and guest agree on both targets. Three-player combat and stealth also pass. |
| P1 • Long sessions | Stop extra exploration timers on autosave. Release detached scene trees on interrupted travel. Enforce the shadow budget in streamed zones without altering character previews. | Repeated saves retain one poller. Exiting during a load releases pending nodes. At most three eligible local lights cast shadows, excluding the sun and separate viewports. |
| P1 • Navigation | Show who travels at shrines. Validate the weir, hamlet lane, dungeon lighting, shortcut, death recovery and the return to camp. | In-realm solo travel matches the map. Capture actual play, walk the route with sound and verify a fresh party can find Harl. |
| P1 • Friends build | Test a fresh export with three friends, including a disconnect, rejoin and a host restart. | All players see the same boss outcome, retain their own equipment and can resume. Record hardware, performance and route friction. |
| P2 • Polish and packaging | Resolve rejected lane clearances, profile cache contention and unload stalls, verify the export manifest before excluding review media. | Clearance checks and cold concurrent launches pass. Compare the same cameras, hardware and settings before approving visual tradeoffs. |
| P3 • Expansion | Reconcile competing zone drafts and finish approved class, enemy-life and progression work in small playable slices. | Author signoff on unresolved canon and pacing. No new geography or balance changes in the stabilization pass. |

## 14 December · Highcrown and the surrounding zones

- Highcrown now has a ribbed chapel, stained glass, two candle wheels and an aisle ending before the crypt. Walked the aisle in Godot with creature spawning off for filming. The fortress check opens locks and tests geometry. It passed 14,073 floor probes, 45 routes and 60,208 flood positions.
- The Gullet camp has suspended cloth, timber spars and lamps. The camp probe recorded no blocked sightlines in CampCanvas. It still reports intersections in Scaffold0, StairDressing and CampDressing. Inspect those separately before moving props. The dust pass removes a duplicate particle layer.
- The Mire uses a single sheet of water inside the basin. Inspected the river and crossing before and after adding the rush beds. The Tithelands plant check no longer reports the prior bracken, bramble and fern overhangs. Inspect the ForestFelling candidate at (-133, 15.8, -34.8) and distant Highcrown flags before treating the audit as clean.
- Distant idle actors outside the camera skip pose evaluation. The headless sleep check passed. At 1280 × 720 on the GTX 1080 Ti the gate yard averaged 12.7 ms before and 11.1 ms after with 21 nearby actors. Single runs cannot isolate the cause. Exclude the Great Hall comparison because the player changed elevation during one run. Repeat with fixed health, actors and camera before making performance claims. Some capture runs reported resources still held at shutdown.
