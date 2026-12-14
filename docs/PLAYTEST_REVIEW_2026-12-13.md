# KINGDOM playtest review • 13 December 2026

This is a dated release assessment for the milestone in SPEC.md. PRIORITIES.md remains the project backlog. The goal is a group that can leave camp, finish the Gullet, return and keep its progress.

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
