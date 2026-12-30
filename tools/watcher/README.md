# The Watcher's clothes
Made from the player's high-detail body data in F:/Kingdom-Martial-source, into F:/Kingdom-Watcher-source:
1. `hood_sim.py` drapes the hood and shoulder cape in Blender, `low.py` makes the game mesh (`-- hood 14000`).
2. `tex.py` makes the leather grain; `garments.py` makes everything else he wears (cloak, face wrap, belt, trophies, quiver).
3. `Godot --headless --path . --script res://tools/build_watcher.gd -- F:/Kingdom-Watcher-source` packs `assets/characters/hunter/`.
