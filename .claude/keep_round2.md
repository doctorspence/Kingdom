# Keep, round 2 (2026-12-03). Owner's words: "keep improving it"

You were cut off at 03:05 during final QA, when the app closed. QA_FINAL.md is an empty stub. Do this round first, then run QA once on the result. Same rules as before: look only (no layout, route, encounter, loot or boss changes); keep_brief.md and keep_lighting_direction.md still apply; nothing committed or pushed; never run python; tests on port 31499 only, one at a time (31415 is the owner's live game). No owner available: decide and list your calls. Start specialists in the FOREGROUND and never end your turn before the final report is written.

Keep as is: the Throne Hall (k4) light shafts, throne braziers and dark nave. That is the standard the other floors must reach.

The notes below come from looking at the contact sheets in lighting_rework/, not from the code. Check each cause before changing it.

## Fix
1. Floors 1-3 went too dark. k1_from_gate, k1_from_postern, k2_bunks, k2_from_bridge_door, k2_from_stair_top and k3_stair_top are mostly pure black, with a few tiny lit spots. Keep the uneven light, but add more visible flames (torches on piers and along the routes, standing braziers, a properly burning hearth) and let their pools reach further, so walls, furniture, stairs and doors can be made out. Darkest corners should read as dark stone. Don't bring back invisible fill.
2. Places still lit evenly: spire_stair_inside and stair_k1_k2_mid are bright wall to wall, and spire_door is overexposed. Give them one or two torches with falloff.
3. Windows on k2 and k3 are flat white rectangles, and look nearly the same at night. Give them depth, frames, bars or leaded glass. By day, let soft light fall on the sill and floor; at night they should be dark blue or moonlit. The k4 stained glass also glows as strongly at night as at midday; dim it at night.
4. Fire should look like fire. The hearths read as flat orange panels and the chandeliers as unlit dots. Give hearths logs, embers and moving flames, torches a real flame shape, and chandelier candles small visible flames.
5. Stone and floors: the blocks on the stair parapets look oversized, smooth and blotchy. Fix the scale and add worn edges and soot near flames.
6. Furnishing: k1, k2 and k3 still read as big empty floors. Group furniture against walls and piers (weapon racks, barrels, benches, beds with chests, tapestries, shelves). Keep fight space, spawns and routes clear.
7. Outside (before_after_outside.jpg): from the ward the walls are hard to make out, and out_north_walk and out_east_postern got darker than before. Add wall torches or braziers at doors and the base, and make sure the new windows and stonework can be seen.

## Prove it
- Reshoot every viewpoint, day and night, at the same exposure as before. Rebuild the contact sheets, with before / round 1 / round 2 side by side for the inside views.
- Look at the sheets yourself and send back anything that is still mostly black, evenly lit or flat.
- Run all highcrown_* checks and castle_sight_check; Great Hall >= 58 FPS (last reading 62.6-66.8, so budget lights carefully), and measure k1-k3 too.
- qa-engineer fills in QA_FINAL.md, including: every light has a visible source, no room is evenly lit, and no route is pitch black.
- Update the outbox/handoff notes the brief asks for and end with a short plain-language report, including anything that failed or was skipped.
