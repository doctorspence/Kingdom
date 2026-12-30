# The recorded running stride

**Not in use.** Owner, 2026-12-30, after the film: "the arms arent swinging enough, just use the old running animation".
`PlayerTuning.real_gait` switches it on.

`assets/characters/mannequin/gait.res` (library "gait": Jog, Run, Sprint) is an ordinary person jogging, from the
Carnegie Mellon motion capture library, fitted to our skeleton. Owner, 2026-12-30: "use regular humans running, not
runners, maybe with weapon and armor in hand". All three clips are the same man (16_35; 16_45 for the sprint).
Nobody in that library runs armed, so the weight and the carried weapon are added in `fit.py`.

What is his: how hips, back, legs and arms move together. What is ours (`CLIPS` and the numbers under it):
- `stride`, `down`: metres in a stride and how long a foot stays down. His own steps are for about 3 m/s; our run is
  6.3 and the sprint 8.6, so the step is lengthened as far as the leg reaches.
- `drop`, `bounce`, `lean`: carried lower, less spring, tipped forward.
- `ARM_SWING`, `ELBOW_OPEN`, `ARM_OUT`, `CARRY_OUT`: arms that hold something, clear of the body, the head and each other.

A foot that is down moves back exactly as fast as the ground, heel first and then rolling over the ball. Every clip
starts as the left foot lands (0) and the right one lands at 0.5; the clip's meta "down" has all four moments, read by
`CharacterModel.gait_phase()` and `gait_down()`.

To rebuild (needs numpy; Blender's own python has it). The recordings are in `F:/Kingdom-Gait-source/cmu`, or
https://github.com/una-dinosauria/cmu-mocap (`data/016/16_35.bvh`, `16_45.bvh`):
1. `Godot_console.exe --headless --path . --script res://tools/gait/build_gait.gd -- rest F:/x/rest.json`
2. `python tools/gait/fit.py F:/x/cmu F:/x/rest.json F:/x/gait.json`
3. `Godot_console.exe --headless --path . --script res://tools/gait/build_gait.gd -- save F:/x/gait.json`

`survey.py <folder>` compares recordings (speed, stride, time on the ground). Check: `gait_check`. Film: `visual_gait`
(add `old` for the clips before it). Switch: `PlayerTuning.real_gait`.
