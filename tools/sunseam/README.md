# Wizard robe and felt hat

The chest, legs and head items use independent meshes in `assets/equipment/Armor/Sunseam`. The red and grey versions instance the same hat. The five rarities use the same plain cut, with the weave, dye and finish set per wearer. The lower robe has overlapping vents. The hem and free cord ends respond to strides and turns with damped springs that reset on teleport. The trousers follow the legs alone. The waist tucks under other coats. There is no shoulder mantle. The separate back-slot item is outside this set.

## Play in Wickweir

Double-click Play-Wizard.cmd to enter the Sallow Mire at Wickweir with the robe, hat and wooden staff equipped. This offline session starts at level 20 with saving disabled. In normal play, the same robe and hats use the regular equipment slots and existing item IDs.

## Preview

Run `tools/sunseam/inspect.tscn` in Godot 4.7.2. Drag to turn, scroll to zoom, use Up or Down to move the camera, H to toggle the hat, G to toggle the set, F1–F5 for rarity, 1–6 for lighting and Space for poses.

The following commands run from the project root. Use an absolute output directory.

```powershell
godot --windowed --resolution 850x1020 res://tools/sunseam/inspect.tscn -- all F:/Kingdom-Sunseam/Review
godot --windowed --resolution 960x1152 res://tools/sunseam/inspect.tscn -- brim F:/Kingdom-Sunseam/Profile
godot --windowed --resolution 512x512 res://tools/sunseam/inspect.tscn -- icons F:/Kingdom-Sunseam/Bag
godot --windowed --resolution 820x1000 res://tools/sunseam/check.tscn -- F:/Kingdom-Sunseam/Review
```

The last check equips the actual player, reloads inventory data in memory and compares the preview meshes and skins at each rarity. It disables saving for that process. The review baseline uses the HD Martial in his class outfit.

## Rebuild

The game needs only the packed scenes and textures. To rebuild, install numpy, scipy, opencv-python, pillow and embreex for Python 3.13. The original HD body measurements live under `F:/Kingdom-Martial-source` on the art workstation. No existing wizard asset is an input.

```powershell
$stage = "F:/Kingdom-Sunseam/rebuild"
New-Item -ItemType Directory -Force $stage
Copy-Item tools/sunseam/*.py $stage
python "$stage/top.py" F:/Kingdom-Martial-source "$stage/top.npz"
python "$stage/bottom.py"
python "$stage/hat.py"
python "$stage/weave.py"
python "$stage/pack.py" $stage
godot --headless --import
godot --headless --script res://tools/sunseam/build.gd -- $stage
```

Render the icons again after changing geometry. Copy the five PNGs from the bag output to the asset directory, then reimport. The two shared 2K texture sets carry albedo, tangent normal, and packed occlusion, roughness and metallic channels. The metal mask is black for cloth and leather. The mesh also carries ray-baked contact occlusion. The generator builds LODs on the unchanged UAL skeleton. The co-op player scene synchronizes the three cosmetic grades in `net_finish`, so peers should run the same build.
