# Owner direction: Keep lighting (2026-12-02, 23:30)

Owner's words: "keep lighting should be more realistic and not lighting up the entire place evenly. there should be torches and flame lit."

This overrides any flatter lighting plan in TREATMENT.md or the brief. Rework whatever lighting is already done to match it.

## The rule
Every bit of interior light must come from a source the player can see: a torch, brazier, hearth, candle, chandelier, or daylight through a window or arrow slit. Get rid of invisible fill lights that brighten whole rooms evenly. Ambient and environment light inside the Keep goes down to a low base, just enough that the darkest corners read as dark stone, not pure black.

## What it should look like
- Pools of warm flame light (orange-amber, around 1900-2700 K) with clear falloff, and real darkness between the pools. Corners, ceilings, and the far ends of halls fall into shadow.
- Flames flicker: small, cheap changes to light energy on the main sources, plus visible flame meshes or particles with glow. No static "bulb" look.
- Cool, grey-blue daylight comes in only through windows and slits as narrow shafts or patches. The warm-versus-cool contrast is the point.
- Soot stains above sconces and hearths, and warm reflections on nearby stone and metal, so the sources feel real.

## Per floor
- **Guardroom (24 m):** iron wall sconces with torches by the doors and stairs, one brazier where the guards sit. Functional and sparse.
- **Knights' Quarters (35 m):** a hearth as the main light, candles by the beds and tables. Dim and close.
- **Command Chambers (46 m):** candles and a candelabra on the map table, a hearth, window light across the floor. The table is the brightest spot.
- **Throne Hall (57 m):** the showpiece. Braziers flanking the throne, a big hearth, iron chandeliers with candles, tall window shafts. A dark nave with the throne picked out in light.
- **Roof walk (78 m):** outside light plus a beacon or brazier and a few wind-guttered torches by the stair heads.

## Keep it playable
- Doors, stairs, the routes between them, loot, and spots where enemies stand must still be readable. Place a torch there instead of brightening the room.
- No area the player has to cross may be pitch black.

## Keep it fast
- Only a few lights per view cast shadows (the hearth, the main braziers, the throne area). Small candles and torches cast none.
- Watch the light count per room. Great Hall frame rate must stay ≥ 58, and every highcrown_* check must still pass.

## Proof
Reshoot the interiors and update the before/after contact sheet. Add a few close views that show the pools and falloff. Have qa-engineer confirm two things: (1) every lit area has a visible source, and (2) no room is lit evenly from wall to wall.
