# Tier 1 Mystic weapons

The Wickstaff uses the existing Lantern-Staff item and weapon IDs. The Blackthorn Rod is a one-handed blunt weapon. New Mystics equip the pair in order. Use X or D-pad right to switch sets. Saved inventories are left alone.

## Rebuild from the project root

Use Python with NumPy, SciPy and Pillow. Choose a scratch folder outside the project for the intermediate meshes and renders. Keep the existing inventory icons in place during import.

```powershell
$stage = "F:/Kingdom-Hedge"
python tools/hedge/carve.py $stage
godot --headless --path . --import
godot --headless --path . --script res://tools/hedge/build.gd -- $stage
godot --path . --windowed --resolution 780x1080 res://tools/hedge/plates.tscn -- $stage
```

The grip origin is the right palm, with +Y up the shaft. The shared texture packs grain, two normal components and roughness. Vertex alpha selects the material. Each scene has one mesh surface with generated LODs.

Use the transparent Wickstaff and rod renders for item_lantern_staff.png and item_blackthorn_rod.png in assets/equipment/InventoryIcons/Weapons. Update their pixel bounds in game/ui/shop_art.gd if the crop changed. Reimport and run the following check with a rendering device.

```powershell
godot --path . --windowed --resolution 780x1080 res://tools/hedge/check.tscn -- $stage
```
