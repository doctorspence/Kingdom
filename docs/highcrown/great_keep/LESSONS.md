# What we learn while building the Great Keep (add lines at the end, never rewrite)

- lead: small things along the walls of a 22 m room vanish. Size first: structure and one great object, then furniture.
- lead: the old rooms put all their light at 2.5 m, so ceilings and the middle were black. Light the big shape itself.
- lead: a carved piece reads from its silhouette and deep cuts. Thin ridges (under 1 cm) on leaves came out as splinters; make forms fat and rounded, leave the fine stuff to the maps.
- lead: `geo` sets how fine the shape itself is, `res` how fine the maps are. Raise `geo` to 250-300 only for thin or pierced pieces.
- k4-hall r1: a vault becomes easy when every rib lies on ONE ball (height only from the distance to the middle): any pattern of ribs drawn on the plan then meets by itself, and with 8-fold symmetry the whole star is 1 rib + 1 web mesh drawn 8 times.
- k4-hall r1: painted cells need no pictures: stars, masonry lines and pearl borders drawn as formulas in the shader (UV in metres, UV2 = distance to the nearest rib) stay sharp at any distance. Light the vault from the chandelier's height with a paler lamp (1, .86, .70): K_CANDLE alone turns blue paint grey.
- k4-hall r1: repeat the ceiling's plan in the floor. The two answer each other and the room reads as one thought.
- k4-hall r2: under many 2200 K flames grey stone turns to gingerbread. Take half the colour out of the stone in its shader and tint it a little blue; then firelight gives the warmth.
- k4-hall r2: noise made in picture space stretches with the picture: on a tall narrow panel flakes became wood grain. Give `cloud(stretch=...)` the panel's real proportions.
- k4-hall r2: gold needs something to mirror. A reflection probe, METALLIC over 0.9 and dark hollows made the crown metal; before that it was yellow plaster.
- light: a room looks "one brown" mostly because every flame is the same deep orange. K_TORCH, K_BRAZIER and K_CANDLE are paler now; keep your own lamps to those three colours.
- light: d._k_flame draws one sheet that turns to the eye: under 0.24 m it is a candle, above that a rolling fire. d._k_log_fire(foot, basis, width, height, deep, energy, reach, shadow) is a whole hearth fire (coals, logs, flames, sparks, lamp); d._k_coals and d._k_sparks by themselves too.
- light: AreaLight3D costs 4 ms for two in this room; two plain omnis do the same job for nothing you can measure. A light projector only works with shadow_enabled: give it a shadow_caster_mask with nearly nothing on it.
- light: a ReflectionProbe with ambient_mode ENVIRONMENT and interior on fills the shadows with the room's own colours (gold low, blue by the glass): the cheapest bounce light there is.
- light: beams went from pretty to a fog bank within a factor of two. Darken the room first, then the beam needs half the strength.
