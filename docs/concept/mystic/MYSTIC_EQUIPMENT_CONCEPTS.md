# Mystic equipment: concept drafts (Mystic, Mage, Warlock, Priest)

*Concept-design pass, 2026-12-07. Nothing in the game was changed. Status: **draft for owner review**.*

**Files in this folder**
- `mystic_concept_board.html`: the visual board. Open it in a browser. It shows the front, back and three-quarter views, the piece-by-piece breakdown, palettes, two weapons per identity (front, ¾ and edge views plus a head detail for staves), a character-scale weapon comparison, tiers 1–3 and a side-by-side comparison sheet. Everything is drawn on the player's proportions (1.85 m, chunky, UAL1 pose).
- This document holds the written specs and the **image prompts** for the hand-painted presentation sheets (section 8).
- `.gdignore` keeps Godot from importing this folder.

**What I read first:** `WORLD_BIBLE.md` (the brief asked for `KINGDOM_MASTER_WORLDBIBLE.md`, which doesn't exist; `WORLD_BIBLE.md` is the world source of truth), `CLASS_PLAN.md`, `DESIGN.md` (§2 lore, §6 classes, §9.2 gear slots, §12.1 art direction), `docs/armor_redesign/BRIEF.md` and its reference image, and the Outcast sheets in `docs/concept/`.

**Constraints carried over from the project**
- Slots: Head, Shoulders, Chest, Hands, Legs, Feet, Utility (cloak). **No belt slot**, so belts, pouches and straps belong to the Chest piece. Every piece is separate and mixable with Leather, Chain, Plate and Wizard.
- Art rules from the armor redesign: few big readable layers, straps only where they do a job, no spikes or skulls, hand-painted, matte.
- Level structure: Mystic is levels 1–9, and the spec is chosen at level 10. So **Mystic tiers span levels 1–10** and **spec tiers span levels 10–30**. That matches DESIGN §12.1 ("armor gets louder with level"), but held to the newer, simpler armor standard.
- Light colour: **amber is the shrines' colour**, so Mystic light is pale blue-white (matching the blue Mana bar and Arcane Surge), Warlock light is faint violet and Priest light is candle-pale. **No green glow** (the green crypt light is unresolved lore).
- **Faction is not class.** Priest ≠ White Knight and Warlock ≠ Dark Ages. Neither set uses a faction emblem.

---

## 1. Shared Mystic visual language

| Rule | What it means |
|---|---|
| Every Mystic carries a light | Wick-lantern, lens, caged vessel or censer: small, pale and set in a physical housing. |
| Cloth below the knee | All four keep a garment past the knee, so a caster reads as one at range. Martial and Vanguard stop at the thigh. |
| Tools, not trinkets | Satchels, vials, books, scroll cases. Each spec specialises them: Mage ledgers and lenses, Warlock knives and bindings, Priest censers and relics. |
| Hand-made marks | Mystic **reading-marks** (a band of ticks) branch into the Mage's **measured ring**, the Warlock's **stitched sigil** and the Priest's **Open Circle**. They are stitched, etched or stamped, never floating glowing script. |
| Metal ladder | Mystic: iron and pewter. Mage: blued steel, no gold. Warlock: black iron and darkened silver. Priest: pewter, with muted gold used sparingly. |

**Silhouette families** (checked as black fills on the board, section 2):

| | Mystic | Mage | Warlock | Priest |
|---|---|---|---|---|
| Shape | Soft triangle | Tall rectangle | Leaning asymmetry | Broad bell |
| Reads from | Pointed hood, A-line split coat | High collar, squared shoulder plates, ring-headed staff | One heavy bound shoulder, forward hood, ragged hem | Wide round collar-cape, straight scapular, bell sleeves |

---

## 2. Mystic: base class (levels 1–10)

*Someone who has read the wrong books and survived it.* This set grows out of the Outcast look (same boots, same wool, more books) and is deliberately neutral: no blue robe, no bindings, no white.

**Palette:** undyed wool `#7D7260`, hood wool `#4A4238`, oiled leather `#6B4A33`, dark leather `#3F2C20`, linen `#CFC3A4`, pewter `#8D8F8A`, faded slate dye `#56677A`, wick-light `#BCD2E2`.

| Slot | Piece |
|---|---|
| Head | Deep wool hood with a soft point. The face stays readable. T3 adds a slate-blue rim. |
| Shoulders | Short scalloped capelet with a pewter clasp. Stitched leather shoulder caps from T2; pewter rims and reading-marks at T3. |
| Chest | Knee-to-shin wool coat split front and back for walking, a linen under-robe (T2+), a laced leather vest (T2+), a bandolier (vials from T2), and a belt with pouches, a chained book (T2) and a hip lantern (T3). |
| Hands | Fingerless leather gloves over linen forearm wraps; ink-stained fingers. |
| Legs | Plain wool trousers. |
| Feet | Tall soft riding boots, with one more strap per tier. |
| Utility | Travel half-cloak (T1), full cloak (T2), cloak with a slate band (T3). Scroll case slung across the back. |

| Tier | Name | Levels | Changes |
|---|---|---|---|
| T1 | Hedge-Reader | 1–4 | Second-hand wool, satchel, one vial, half-cloak, bedroll. Nothing matches. |
| T2 | Wayward Scholar | 5–7 | Leather caps, linen under-robe, laced vest, vial bandolier, chained book, slate hem band. |
| T3 | Lampbearer | 8–10 | Pewter-rimmed caps, ticked runes on cuffs and hem, a hip lantern burning blue. Ready to choose a path. |

**Weapons**
1. **Wickstaff** (two-hand staff, 1.75 m). An ash staff with an iron hook and a horn-paned lantern. This is the existing in-game lantern-staff, cleaned up. T2 adds an iron collar; T3 adds bone charms and a soft glow. *"The flame is blue. Don't ask what it's eating."*
2. **Blackthorn Rod** (one-hand focus, 0.6 m). A knobbly blackthorn rod with reading-marks and tied charms. It pairs with an off-hand book or an empty hand. *"Cut from a hedge nobody plants on purpose."*

---

## 3. Mage: specialization (levels 10+)

*Magic as a craft that can be measured, copied and taught.* A scholar-engineer, not a wizard: no pointed hat, no stars, no flowing sleeves. Geometry carries the identity: squares, ruled bands, rings and triangles. Blue continues from the Wizard set and Arcane Surge. **No gold**, matching the Wizard rule; steel replaces it. Barriers, space and illusion show through lenses and rings, so the staff head is an instrument.

**Palette:** indigo wool `#2F3A56`, sleeve blue `#3E4D70`, ink-black `#1D2029`, vellum `#D6C9A3`, cuir-bouilli `#4A3A30`, blued steel `#7B8592`, arcane blue accent `#8FB0D8`, focus stone `#3D5A86`.

| Slot | Piece |
|---|---|
| Head | Stiffened hood with a leather crown band. T2 adds a hinged reading-lens; T3 an etched steel brow plate. |
| Shoulders | Stacked square cuir-bouilli plates (1, 2 or 3 by tier) and a stiff high collar from T2. Steel edges at T3. |
| Chest | A long straight indigo coat with an ink hem band (ticks at T1, triangles from T2) over an ink under-robe. Ink stole with the measured-ring mark from T2, a leather waist cinch at T2, and a steel plackart at T3. A chained ledger hangs at the belt. |
| Hands | Full dark gloves; bracers etched with the ring (leather, then steel at T3). |
| Legs | Close dark trousers. |
| Feet | Tall boots with plain straps; steel greaves at T3. |
| Utility | T1: a ledger strapped to the back. T2: stiff half-cape. T3: full cape with the measured ring. |

| Tier | Name | Levels | Changes |
|---|---|---|---|
| T1 | Copyist | 10–15 | Dyed wool coat, one shoulder plate, small chained ledger, plain hood band. |
| T2 | Rune-Warden | 16–22 | Two plates, high collar, ink stole, triangle hem, lens on the hood, half-cape. |
| T3 | Archivist | 23–30 | Steel-edged plates, plackart and greaves, etched brow plate, full cape. The focus stone and staff lens glow faintly. |

**Weapons**
1. **Surveyor's Staff** (two-hand staff, 1.85 m). A dark-stained shaft with graduated iron bands. Its head is an iron ring with tick marks and a tilted inner ring, with a lens hanging in the centre. T2 adds a second ring; T3 a faint blue light. *"Measures everything twice. Forgives nothing."*
2. **Rune Rod** (one-hand focus, 0.55 m). A square-section iron rod with engraved rune bands; a three-pronged claw holds a dark blue focus stone. The off-hand partner is the chained ledger. *"Every notch is a sum. Some of them are still owed."*

---

## 4. Warlock: specialization (levels 10+)

*Power borrowed from something that keeps the receipt.* Grounded, not demonic: no horns, skulls or fire. The unease comes from stitching, nails, bandages and bindings. **Asymmetry is the identity**: one shoulder is wrapped, bound and later plated, so the figure reads as wrong at a glance. Red and violet stay as accents (thread, wax, lining, the eyes at T3). The set sits near the Dark Ages' rust and black iron without becoming their uniform.

**Palette:** blackened hide `#3A2C26` and shoulder hide `#5A4436`, soot wool `#34302D`, aged cloth `#4A4340`, grave linen `#9E9480`, bone `#C9BDA0`, black iron `#2A2A2E`, darkened silver `#77737A`, blood red `#6E1E22`, muted violet `#54405C`.

| Slot | Piece |
|---|---|
| Head | Hood pulled forward over a stitched face wrap, so only the eyes show. T3 adds a darkened silver circlet under the hood edge and faint violet eyes. |
| Shoulders | Asymmetric: one shoulder wrapped in hide and bound with red cord, which hangs over the hood edge. Bone toggles at T2; black-iron lames on that side only at T3. The other shoulder has only a strap. |
| Chest | A hide coat over one ragged layer (T1) or two (T2+). Red cords cross the chest at T2; a darkened silver plate with the stitched sigil at T3. Knife, bone tags, blood vials and (T3) a caged violet vessel at the belt. |
| Hands | Black gloves (iron studs from T2); forearms bandaged in grave linen and closed with red cross-stitches. |
| Legs | Dark trousers, mostly hidden. |
| Feet | Low boots with cloth-strip leg wraps; red stitches at T2 and iron bands at T3. |
| Utility | A tattered cloak, with the stitched sigil from T2 and a muted violet lining at T3. A wrapped bundle on the back at T1. |

| Tier | Name | Levels | Changes |
|---|---|---|---|
| T1 | Knot-Hexer | 10–15 | Hide wrap on one shoulder, bandaged arms, a knife at the belt. Looks like a hedge-witch who owes money. |
| T2 | Bloodletter | 16–22 | Cords across the chest, bone toggles, red-stitched face wrap, vials of something dark, the sigil on the cloak. |
| T3 | Soulbinder | 23–30 | Black-iron shoulder lames, silver chest plate, violet lining, caged vessel. Faint violet in the eyes and the post. |

**Weapons**
1. **Bleeding Knife** (one-hand dagger, 0.42 m). A recurved single-edge ritual knife in darkened silver with a blood groove, a bone grip bound with red thread, and a ring pommel with a wax-sealed tag. *"Cuts clean. Heals ugly."*
2. **Binding Post** (two-hand staff, 1.8 m). A twisted hawthorn staff with iron nails driven in and red cord bindings. An iron cage at the top holds a wrapped bundle, not a skull. *"Nail it down and it stays down. Mostly."*

**Alternates explored but not drawn:** a sickle-like curved blade (could replace the knife as a Martial-style melee option), and an iron censer-flail.

---

## 5. Priest: specialization (levels 10+)

*Sanctioned rites, whoever is listening.* The Priest heals, blesses, cleanses and, when asked, judges.

**Lore guardrails**
- **No proof of gods.** No deity figures, faces, wings, halos or beams from above. The **Open Circle** (a ring crossed by one upright line) can be read as a god, as the shrines or as nothing. Its meaning is a proposal, not canon.
- **Not a White Knight.** Unbleached linen instead of bleached white, oxblood instead of bright red, **no cross pattée**, very little metal.
- **Not a paladin or angel.** The armor sits under the cloth (brigandine) or is small (a gorget and round pauldrons at T3).
- **Healing by craft first** (bandages, prayer beads, censer), relics later. This matches CLASS_PLAN's Cleric note: early healing is herbs and remedies.

**Palette:** unbleached linen `#D8CDB2`, aged white wool `#E4DCCB`, quilted linen `#BFB398`, oxblood `#6B2326`, muted gold `#A68C52` (sparing), pewter `#8C8A82`, walnut leather `#4B3627`, candle-pale light `#EFE6CC`.

| Slot | Piece |
|---|---|
| Head | Linen coif under a soft round hood, with an oxblood edge at T2. T3 adds a low stiff cap with a muted-gold band and a small Open Circle. No mitre. |
| Shoulders | A round collar-cape in 1, 2 or 3 layers by tier, with an oxblood edge from T2. T3 adds a pewter gorget and small round pauldrons. |
| Chest | An aged-white robe over a linen robe, with an oxblood hem band (gold dots at T3). A long scapular carries the Open Circle (T2+, gold at T3). Rope girdle with knotted cord and prayer beads. Studded brigandine from T2. Censer at the hip (T2+); relic box and prayer strips at T3. |
| Hands | Leather gloves wrapped in linen; bell sleeves lined in oxblood, with oxblood cuffs from T2. |
| Legs | Plain brown hose, hidden under the robe. |
| Feet | Low walnut boots for pilgrim roads. |
| Utility | Linen half-cloak (T1), aged-white cloak with an oxblood band (T2), the Open Circle on the back (T3). |

| Tier | Name | Levels | Changes |
|---|---|---|---|
| T1 | Almoner | 10–15 | Linen robe, single collar-cape, rope girdle, prayer cord, bandage pouch. |
| T2 | Vigilant | 16–22 | Double cape with an oxblood edge, scapular with the Open Circle, brigandine, censer. |
| T3 | Censor | 23–30 | Pewter gorget and pauldrons, triple cape, gold-banded cap, relic box, prayer strips. Judgment, not wings. |

**Weapons**
1. **Reliquary Mace** (one-hand mace, 0.72 m). A pewter flanged mace with a small horn window in the collar holding a relic, and prayer strips hanging from it. Gold bands from T2. *"Holds a piece of somebody holy. Hits like the rest of them."*
2. **Vigil Hammer** (two-hand staff-hammer, 1.65 m). A long walnut staff with a blunt pewter hammerhead, a pierced censer hanging from a side hook, and an oxblood pennant with the Open Circle. It descends from the Mystic Wickstaff. *"Lit for the dying. Swung for the rest."*

---

## 6. Refinement notes (what changed after the first side-by-side)
- **Warlock:** in the first draft the bound shoulder matched the coat's colour and sat under the hood, so the silhouette read as a plain robe. It is now lighter hide, larger and raised, drawn over the hood edge on the character's right, with the staff in the other hand. The asymmetry now reads in black fill.
- **Mage:** the ring-headed staff was cropped at the top of the frame; the board's frame now fits it.
- **Still to judge on the painted sheets:** the Mystic and Priest silhouettes are both cloaked columns from the back. The Priest's round cape and bell sleeves separate them from the front. If they still blur at gameplay distance, shorten the Priest cloak to a shoulder-cape at T1–T2.

## 6b. Classic Mystic Robes (starter set, hat or hood) — added 2026-12-10

The simplest caster outfit, in the spirit of classic 2000s MMORPG wizard robes but our own design. It can be the Mystic's level 1 outfit (before Hedge-Reader), or the redesign of the existing Wizard armor type, which lacks a hat.

| Slot | Piece |
|---|---|
| Head (A) | Tall soft felt pointed hat, leaning slightly, wide floppy brim, plain leather band. |
| Head (B) | Deep wool hood with a linen rim. Same item family; the player picks either. |
| Chest | Hip-length robe top, linen V-neck, wide turned-back linen cuffs, cloth sash tied at the hip, one pouch. |
| Legs | Separate ankle-length robe skirt with a linen hem band. It mixes with other sets' tops. |
| Hands / Feet | Plain brown leather gloves; low brown shoes. |
| Weapon | Knotted Staff (1.75 m): carved knot head, iron collar, leather grip. The upgraded version sets a tiny pale-blue stone into the knot. |

**Dyes** (same meshes): Mystic blue `#30508C`/`#27416F`, undyed wool `#7D7260`/`#5C5446`, dusk grey `#4A4D55`/`#383A40`, all trimmed in linen `#CFC3A4`. **No gold, stars, moons or runes.** Reference and prompt: `refs/classic_robes_reference.png`, `refs/classic_robes_prompt.txt`.

## 7. Open questions for the owner
1. **The Open Circle** as the Priest mark: keep, or use something else? Its meaning should stay open.
2. **Blue wick-light** for the base Mystic (to keep amber for shrines): OK?
3. **Tier levels:** Mystic tiers at 1–4, 5–7 and 8–10, and spec tiers at 10–15, 16–22 and 23–30. Does that fit planned loot?
4. **Names** of tiers and weapons are placeholders.
5. **Wizard set overlap:** the existing blue Wizard outfit stays a generic armor type. The Mage set is a separate, more structured line. Should the Wizard set become the Mage's T0, or stay apart?

---

## 8. Image prompts for the painted presentation sheets

Use these with the same image tool and sheet style as `docs/concept/outcast_male_sheet.webp`. Attach that sheet and the matching board screenshot as references. Generate **one sheet per identity at tier 2 first**, review it, then make tiers 1 and 3 and the comparison sheet.

**Shared prefix (paste before each):**
> KINGDOM character equipment concept sheet, same layout and style as the attached Outcast sheet: dark charcoal background, thin aged-gold frame, "KINGDOM" title top-left in a Cinzel-like serif, muted ivory labels. Hand-painted classic MMORPG style (World of Warcraft / Warhammer Online era), painterly highlights and shadows, chunky readable silhouettes, believable medieval construction, visible stitching, straps and layered materials, muted earth tones with restrained accents. Same adult male body and face proportions as the attached sheet (1.85 m, slightly chunky). Layout: full-body FRONT, BACK and THREE-QUARTER views on the top row; along the bottom, a piece breakdown (head, shoulders, chest, gloves, legs, boots, cloak), material swatches and a colour palette strip; on the right, two weapons shown from several angles and a small character-scale weapon comparison. No glowing particles, no sci-fi, not photoreal, no glossy cinematic render, no text other than the labels.

**Mystic (T2, "Wayward Scholar"):**
> Title: "Player Equipment — Mystic (Tier 2)". A wandering scholar-caster. A deep pointed charcoal-brown wool hood. A short scalloped capelet with a pewter clasp and stitched leather shoulder caps. An undyed grey-brown wool coat to mid-shin, split front and back, over a linen under-robe, with a faded slate-blue hem band. A laced brown leather vest, a diagonal bandolier with three small vials, and a broad belt with pouches and a small book on a chain. Fingerless leather gloves over linen forearm wraps. Wool trousers and tall soft brown riding boots with two straps. A plain grey-brown travel cloak and a leather scroll case across the back. Weapons: (1) an ash lantern-staff with an iron hook holding a small horn-paned lantern with a pale blue-white flame; (2) a knobbly blackthorn rod with carved tick marks and tied bone charms. Palette #7D7260 #4A4238 #6B4A33 #3F2C20 #CFC3A4 #8D8F8A #56677A, light #BCD2E2. Not a wizard, not a priest, not a warlock.

**Mage (T2, "Rune-Warden"):**
> Title: "Player Equipment — Mage (Tier 2)". A disciplined scholar-engineer of magic, not a stereotypical wizard: no pointed hat, no stars, no gold. A stiffened indigo hood with a leather crown band and a small hinged reading lens over one eye. A stiff high collar. Two stacked square cuir-bouilli shoulder plates on each side, etched with a small ring-and-triangle mark. A long straight indigo wool coat to the ankle over an ink-black under-robe, with an ink hem band of small triangles. A narrow ink stole down the front with one ring-and-triangle emblem. A wide leather waist cinch, and a ledger book on a chain at the hip. Full dark leather gloves with etched leather bracers. Tall dark boots. A short stiff indigo half-cape. Weapons: (1) a tall dark staff with graduated iron bands and an iron ring head with tick marks, a tilted inner ring and a small hanging blue lens; (2) a short square-section iron rune rod with engraved bands and a claw holding a dark blue stone. Palette #2F3A56 #3E4D70 #1D2029 #D6C9A3 #4A3A30 #7B8592, accent #8FB0D8.

**Warlock (T2, "Bloodletter"):**
> Title: "Player Equipment — Warlock (Tier 2)". A grounded medieval occultist, not a demon and not a cartoon villain: no horns, no skulls, no fire. A strongly asymmetric silhouette: the right shoulder is wrapped in a heavy layered hide mantle bound with red cord and bone toggles, rising over the hood edge; the left shoulder carries only a strap. A soot-black hood pulled forward over a cloth face wrap with red stitching; only the eyes show. A blackened hide coat with a ragged hem over two ragged cloth layers. Red cords crossing the chest. Forearms bandaged in dirty linen closed with red cross-stitches; black gloves with small iron studs. A belt with a sheathed ritual knife, bone tags, a violet-sealed charm and two small vials of dark red liquid. Low boots with cloth leg wraps. A long tattered dark cloak with a stitched broken-circle sigil. Weapons: (1) a recurved darkened-silver ritual knife with a blood groove and a bone grip wrapped in red thread; (2) a twisted black hawthorn staff with iron nails driven into it, red cord bindings, and a small iron cage at the top holding a wrapped bundle. Palette #3A2C26 #5A4436 #34302D #4A4340 #9E9480 #C9BDA0 #2A2A2E #77737A, accents #6E1E22 #54405C used sparingly.

**Priest (T2, "Vigilant"):**
> Title: "Player Equipment — Priest (Tier 2)". A practical travelling priest and healer, not an angel, paladin or knight: no wings, no halos, no deity imagery, no cross. A linen coif under a soft round hood with an oxblood edge. A wide two-layer round collar-cape with an oxblood edge. An aged off-white wool robe to the ankle over unbleached linen, with an oxblood hem band and wide bell sleeves lined in oxblood. A long linen scapular down the front with an oxblood border and a simple emblem: a ring crossed by one vertical line. Studded brown leather brigandine visible under the scapular. An oxblood rope girdle with a knotted cord and bone prayer beads, a leather pouch, and a small pewter censer at the hip. Linen-wrapped leather gloves and low walnut boots. An aged-white cloak with an oxblood band. Weapons: (1) a pewter flanged mace with a small relic window in the collar and paper prayer strips; (2) a long walnut staff-hammer with a blunt pewter head, a hanging pierced censer and an oxblood pennant bearing the ring-and-line emblem. Palette #D8CDB2 #E4DCCB #BFB398 #6B2326 #8C8A82 #4B3627, muted gold #A68C52 only as small bands.

**Tier sheets:** take the identity prompt, swap the title to Tier 1 or Tier 3, and replace the piece list with that tier's row in the tables above. Add: *"show tiers 1, 2 and 3 side by side, front view, same character, as natural progression within one equipment tradition."*

**Comparison sheet:**
> Title: "Mystic Equipment Families". Four characters side by side, front view, same body, same lighting: Mystic (soft triangle silhouette, grey-brown wool, blue lantern), Mage (tall rectangle, indigo and steel, ring-headed staff), Warlock (leaning asymmetric, soot and hide, one bound shoulder), Priest (broad bell, off-white linen and oxblood, staff-hammer with censer). Below them, the same four as black silhouettes. Clearly distinct, but one shared hand-painted KINGDOM art direction.

## 9. Next steps
1. Owner review of the board and the questions in section 7.
2. Generate the four T2 painted sheets from section 8 and compare them against the board.
3. Then do tiers 1 and 3, and the comparison sheet.
4. Only after approval: add an armor-production brief for modelling (separate task; out of scope here).

## 6c. Classic Mystic Robes: built in game (2026-12-10)

The classic set is now real armor, built with the character kit (`assets/characters/hero/hero_armor.gd`, `build_mystic`). Pictures are in `ingame/`.

| Item id | Slot | Notes |
|---|---|---|
| `item_mystic_hat` | Head | Tall soft pointed hat with a leather band. The hair stays visible under it. |
| `item_mystic_hood` | Head | Deep blue hood with a linen rim and a short shoulder cape. It hides the hair. |
| `item_mystic_robe_top` | Chest | Hip-length blue robe, wide linen cuffs, linen V at the neck, brown sash and pouch. |
| `item_mystic_robe_skirt` | Legs | Waist-to-ankle robe skirt with a linen hem. |
| `item_mystic_gloves` | Hands | Plain brown leather. |
| `item_mystic_shoes` | Feet | Brown turned-down leather shoes. |
| `item_knotted_staff` | Two-handed | Plain staff with a knot head, iron collar, leather grip and iron foot. Level 1, 13 damage. |

- **Rebuild:** `Godot_console.exe --headless --path . --script res://tools/build_hero_armor.gd -- mystic`, then `tools/build_equipment.gd -- <ids>` and `tools/render_equipment_icons.gd -- <ids>`.
- **Pictures:** `tests/run.gd -- visual_armor_fit <tag> mystic_hat` (or `mystic_hood`).
- **Hair under hats:** a head piece listed in `hero_armor.gd KEEP_HAIR` is marked `keep_hair` when built. `eq_outcast.gd is_hidden` then leaves the hair showing.
- **Slender body:** the slender body wears the older Wizard / Leather pieces as stand-ins until it gets its own fit.
- **Not done yet:**
  - None of these items drop, sell or start on a character yet.
  - While running, the trailing boot comes out through the back of the robe skirt.

## 6d. The Mystic's base look: the monk robe (2026-12-10)

New Mystic characters (class id `class_lamplighter`) no longer wear the Outcast clothes as their base look. Instead they wear a plain 12th-century monk's robe:
- undyed brown wool, ankle length, with full sleeves to the wrist and a round neck
- a hemp rope tied at the left hip
- brown shoes
- no hood or hat

Pictures are in `ingame/base_*.png`.

- **Bare body under the robe:** skin torso and shoulders, bare legs, and short linen braies.
  - The robe hides as soon as chest or leg armor is worn, so armor covers the body instead of sitting over the robe.
  - The torso hides under chest armor, and the legs and braies hide under leg armor. The shoes hide under boots, and the hair hides under head armor (hats excepted).
- **Code:**
  - `assets/characters/hero/hero_mystic.gd` builds the look.
  - `Godot_console --headless --path . --script res://tools/build_hero.gd -- mystic` writes `hero_mystic.scn`. The first run needs an `--import` between two runs.
  - `eq_outcast.gd LOOKS` and `CLASS_LOOK` choose the look per class. `CharacterModel.set_outfit(on, female, look)` wears it.
- **Pictures:** `tests/run.gd -- visual_armor_fit <tag> monk` (also `monk_chest`, `monk_legs`, `monk_leather`, `monk_plate`).
- **Not done:**
  - The female body still wears the Outcast clothes as a Mystic.
  - While running, the boot of the trailing leg still comes out through the back of the robe (the blue robe skirt too).
- **Fixed 2026-12-15:**
  - The stripes on the bare chest were the robe's own soft shadow painted on the skin. Pieces in `hero_mystic.gd AO_GROUPS` now keep their shadows to themselves, and the chest has its own paint (`bare_torso` in `bandit_paint.gd`).
  - The bare body poked through the robe while running. It is now hidden until the robe is off (`hero_mystic.gd UNDER`).
  - Both robes follow the shins more at the back (`hero_armor.gd robe_weights`).
- **Motion pictures:** `tests/run.gd -- visual_armor_motion <tag> monk`. Some cells come out empty, with any armor set: a fault in the picture test, not the armor.
