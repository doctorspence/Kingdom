# Character Select and World Entry: implementation prompt

Status: **step 1 built** (2026-12-06): roster, 3D hero in the hall, details/creator and a basic World section; steps 2-5 not built. Direction approved by the owner 2026-12-06.
- **Layout:** the owner's mockup from 2026-12-06 (roster on the left, the hero in the middle, character details and world on the right, Enter World centered at the bottom). Described in section 2.
- **Style:** the game's own Character/Inventory tab (`game/ui/character_screen.gd`): same backdrop, frames, gold, serif text, controller badges and footer. Not a new art style, and not the painted look of the mockup's background.
- Everything stays original: no names, art or layouts copied from other games. The mockup's lion banner is a placeholder; use KINGDOM's own heraldry.

This file is the brief to hand to Claude Opus (or the `technical-director`) to build it. It replaces the current debug-style `game/ui/main_menu.gd`.

---

## 0. The goal

Picking your character should feel like choosing your hero before an adventure: a torch-lit stone hall, your adventurer on a pedestal, the world you're about to enter on the right, all on one screen with no sub-menus. Opening the game should feel like the same game as pressing the Character tab in play.

## 1. What exists today (build on it, don't duplicate it)

| Piece | File | Reuse how |
|---|---|---|
| Current menu | `game/ui/main_menu.gd`, `main_menu.tscn` (the project's main scene) | Replace the UI; keep the logic: `_save_choice()`, `_on_host()`, `_on_join()`, the `--host` / `--join=` / `--class=` shortcuts, `Net.connection_failed` → status line |
| **The style to copy** | `game/ui/character_screen.gd` (`CharacterScreen`) | A fixed 1920×1080 `_stage` centered and scaled to the window; everything drawn in `_draw()` with `UiStyle`: tiled dark stone wall, two flickering torch glows + flames, vignette, `UiStyle.frame()` panels, gold `rule()` dividers, `diamond()` ends, `badge()` controller prompts, the footer strip (`_draw_footer`), the XP bar (`_draw_stats`), ability tiles. Copy these techniques; move the shared backdrop / footer / XP-bar / ability-tile drawing into `UiStyle` (or a small shared helper) so both screens use the same code rather than two copies |
| 3D character on a stone pedestal under an arch, torches, drag/stick to turn | `game/ui/character_preview.gd` (`CharacterPreview`) | The center hero, placed exactly as the inventory page places it (`PREVIEW` rect inside the center frame). It only has `show_player(player)`; add `show_look(class_id, body, color, inventory_dict)` that dresses the model from a save, no live `Player` needed |
| Saves | `game/core/save_system.gd` | `list_characters()` gives `{name, class, body, color, level, xp, talents, subclass, inventory, worlds, saved_at}`, newest first. Add `delete_character(name)` and `rename_character(old, new)` (same pattern as `delete_world`), and `list_worlds()` (same pattern as `list_characters`, reading `user://worlds`) |
| Classes | `game/classes/classes.gd`, `class_data.gd`, `data/classes/*.tres` | `Classes.ALL` (Martial, Vanguard, Mystic), `display_name`, `role`, `description`, `resource_label`, `passive_name/description`, `abilities[]` + `unlock_level`; `Classes.BODY_NAMES`, `Classes.LOOK_COLORS`. Ability icons: `game/ui/ability_icons.gd` (same tiles as the Character tab) |
| Networking | `game/net/net.gd` (autoload `Net`) | `player_name`, `character`, `world_name`, `host_game()`, `join_game(address)`, `local_addresses()`, `PORT`, `MAX_PLAYERS` (10), signal `connection_failed` |
| Settings | `SettingsPanel` | Settings in the footer opens it |

Rules from `CLAUDE.md` apply: the owner has no coding experience, ask before design changes not covered here, one step at a time, currency is **coins**, commit only your own files.

## 2. Layout (1920×1080 stage, like `CharacterScreen`)

Follows the owner's mockup:

```
┌──────────────────────────────────────────────────────────────────────────┐
│ ♛ KINGDOM            (stone hall, torches, banners: the backdrop)        │
│ ─◆─                                                                      │
│ ┌ Characters ──────┐                                 ┌──────────────────┐│
│ │▣ Aeldric      ✶ ││                                 │✶ Aeldric          ││
│ │  Level 24 Mystic ││            ╭──────╮             │ Level 24 Mystic   ││
│ │▣ Rennan       ⛨ ││            │ HERO │             │ XP ▓▓▓▓▓▓▓░ bar   ││
│ │  Level 16 Vang.  ││            │  3D  │             │ class description ││
│ │▣ Kael         ⚔ ││            │      │             │ ─ stat rows ─     ││
│ │  Level 12 Martial││            ╰──────╯             │ Abilities [][][]  ││
│ │ ✚ Create New     ││        ═══ pedestal ═══        │ ┌ World ────────┐ ││
│ │   Character      ││         ‹ LT  Rotate  RT ›      │ │‹ Tithelands 4/10›││
│ │                  ││                                 │ │ [Host World]   │ ││
│ │ (X) Delete (Y) Rename                              │ │ [Join World]   │ ││
│ └──────────────────┘                                 └──────────────────┘│
│ (B) Back   (Y) Settings        ╔═ (A) Enter World ═╗                     │
└──────────────────────────────────────────────────────────────────────────┘
```

- **Left frame "Characters":** one card per save: head-and-shoulders portrait, name (serif bold, large), "Level N Class" under it, class crest icon on the right. Selected card: bright gold double border + warm glow (like the selected tab's glow). Last card: "✚ Create New Character". Bottom of the frame: badge prompts for Delete and Rename.
- **Center:** no frame around the hero. The 3D hall shows through between the side frames; the pedestal sits on the floor line. "‹ LT Rotate RT ›" badge prompt under the pedestal.
- **Right frame:** top half is the character (crest, name, "Level N Class", XP bar exactly as `_draw_stats` draws it, class description in italic-feel dim ivory, a few stat rows with icons, ability tiles with names). Bottom half is a nested "World" section: a ‹ › picker (world name + "players/max" when known), then Host World and Join World buttons.
- **Footer:** Back and Settings badges on the left (same look as the `CharacterScreen` footer), and a large framed **Enter World** button in the middle: the dominant control, crest on top, A-badge, gold-bright text, slow glow pulse when ready, dim when not.
- Stats shown must be **real values the game has** (from a save: level, XP to next, class resource, armor/weapon damage if computable from the saved gear). Don't invent Health/Mana numbers that aren't in the save; if a value needs a live `Player`, leave it out or compute it the same way `CharacterStats` does.

### Create New Character: the customization screen (built 2026-12-27)

The owner asked for a screen of its own ("custom character custom screen for character creation"), in place of the plan further down. "Create New
Character" (or "Customize") opens `game/ui/character_creator.gd` over the same hall; the roster and world frames step aside and come back on "Continue".
- **Left, five pages** (Q E / LB RB): Class (class, body, what it does), Face, Hair, Marks, Clothes. Clothes shows only for a class look that has them
  (`STYLED` in its `hero_*.gd`; now the Martial, broad body): five garments that can be left off or changed and five dyes (`game/characters/looks/style_kit.gd`).
- **Middle:** the hero, whole / chest / face, without armor unless "Starting gear" is on.
- **Right:** ready-made looks with portraits (`game/ui/portrait_studio.gd`), the eight Martials first, then the face presets; under them the name.
- Saved as codes, `face` and `style`, in the save and over the network. Checks: `face_check`, `net_face_check`; pictures: `visual_face_menu`.

The first plan for this:

Choosing "Create New Character" keeps the left roster and the hero. The right frame's character half turns into the creator: name field, three class cards (each with its own crest/accent: Martial steel and crossed blades, Vanguard iron and shield, Mystic violet/arcane star), body (Broad/Slender), skin-tone swatches, then the chosen class's description, passive and starting abilities. Every change updates the hero immediately. The World section stays where it is. Enter World becomes "Create Character" until saved, then Enter World.

## 3. Scene structure

Match `CharacterScreen`'s approach, not PanelContainers: one `Control` with a 1920×1080 `_stage` scaled to fit, frames and text drawn in `_draw()`, and real `Control` nodes only where you need typing or focus (name `LineEdit`, join-address `LineEdit`, the hidden focus targets for gamepad navigation).

```
MainMenu (Control, full rect)                  main_menu.gd: state machine, input, wiring
├─ Backdrop (drawn: stone, torches, vignette, banners; shared with CharacterScreen)
├─ Hero (CharacterPreview, in the center rect, behind the frames)
├─ Stage (Control 1920×1080, scaled)            draws frames, roster, details, world, footer
│  ├─ NameEdit (LineEdit, create mode only, styled with UiStyle.theme())
│  └─ AddressEdit (LineEdit, Join only)
├─ ConfirmDialog (delete / rename: UiStyle.frame + two buttons)
└─ SettingsPanel (existing)
```

Keep drawing code split into functions per area (`_draw_roster`, `_draw_details`, `_draw_creator`, `_draw_world`, `_draw_footer`) and hit-testing in matching rect constants (`ROSTER`, `DETAILS`, `WORLD`, `ENTER`), the way `CharacterScreen` uses `LEFT`, `CENTER`, `RIGHT`, `FOOTER`. Portraits and class-card pictures are rendered once from the `CharacterPreview` rig into `ImageTexture`s and cached.

## 4. Interaction states

| State | Entered by | Left | Center | Right | Footer |
|---|---|---|---|---|---|
| **SELECT** (start, if saves exist) | launch; picking a card | chosen card gold | saved character in saved gear (`show_look`) | details (read-only) + World | Enter World ready if a world is chosen |
| **CREATE** (start, if no saves) | Create New Character | Create card gold | live preview of choices | creator + World | "Create Character" until saved |
| **HOST** / **JOIN** | Host World / Join World | — | — | World section: Host = pick or name a world, shows your IPs and port; Join = address field + recent addresses | Enter World = host / join |
| **CONNECTING** | Enter World | locked | hero stays | "Connecting to…" in the World section | "Entering…", Back cancels |
| **ERROR** | `Net.connection_failed`, port busy | — | — | message in `UiStyle.BAD` | normal |
| **DELETE / RENAME** | X / Y on a card | — | — | — | modal; Cancel focused. "Delete Aeldric, level 24 Mystic? This cannot be undone." |

Rules:
- The hero is **always** visible. Changing the character never resets the world choice, and the other way round.
- A saved character's class, body and color stay locked (today's rule). Ask before changing that.
- Names unique among saves; clashes shown inline.
- Last character and last world/mode are remembered between launches.
- Keep `--host`, `--join=`, `--class=` working.

## 5. Input (same conventions as `CharacterScreen`)

- Mouse: click cards and buttons, drag the hero to turn, wheel scrolls the roster.
- Gamepad/keyboard: D-pad/arrows move between roster cards and the right-hand controls; ‹ › on the World picker; LT/RT turn the hero; A = select / Enter World; X = Delete; Y = Rename (on a card) / Settings (in the footer, as in the mockup; pick one meaning per focus area and show it in the badges); B / Esc = Back (Create → Select, else quit confirm).
- Badges change with the input device, exactly as `CharacterScreen._pad_label` does.

## 6. Styling rules

- Use only `UiStyle` colors, fonts and drawing helpers. Panels `PANEL`, borders `GOLD_DARK`/`GOLD`, selection and highlights `GOLD_BRIGHT`, text `IVORY`/`IVORY_DIM`/`MUTED`, errors `BAD`.
- Frames: `UiStyle.frame()`. Section headers ("Characters", "World") in serif bold with a gold `rule()` under them, as the tab titles do.
- Selected card: the selected-tab treatment (glow texture behind + `GOLD_BRIGHT` border).
- Backdrop: the `CharacterScreen` wall + torches + vignette, optionally with two banners of KINGDOM heraldry and braziers to match the mockup's hall.
- Lighting of the 3D hero: as in `CharacterPreview` today (Throne Hall reference: uneven warm flame pools, dark corners).
- Motion: frames fade in on launch (≤0.4 s); switching characters crossfades the hero (≤0.3 s). Input is never blocked by animation.
- Real art still needed (log in `ART_NEEDS.md`): class crests, KINGDOM banner, a title logo with crown.

## 7. Order of work (one step at a time, the owner tests each)

1. **Shared look + roster + hero:** pull the backdrop / footer / XP-bar drawing into shared code; new menu with the left roster and the center hero; `show_look()`; picking a card updates the hero. A plain Enter World still uses today's host logic so the game runs.
2. **Right frame:** details (name, level, class, XP bar, description, real stats, abilities).
3. **Create, delete, rename** with confirm dialogs.
4. **World section:** `list_worlds()`, ‹ › picker, Host World / Join World, status, player count.
5. **Polish:** portraits, class crests, banners, transitions, sounds, full gamepad pass. *(Done early, owner asked 2026-12-10: the hero's idle flourishes, see `game/characters/idle_flourishes.gd`.)*
6. **Optional, ask first:** LAN discovery so friends' hosted games appear in Join.

Don't build: online accounts, internet server browsers, appearance options beyond body, face, hair and the Martial's clothes until the owner approves more.

## 8. Done when

- Launching the game shows this screen and it looks like the Character tab's family: same wall, torches, frames, gold and fonts.
- With no saves it opens in Create; with saves, on the last-played character.
- Picking a card changes the 3D hero (with gear) immediately; the world choice stays.
- Create, delete (with confirm) and rename work.
- Host and Join work as before, from mouse and from a gamepad alone; `--host` / `--join=` still work; `tests/` checks pass.
- `HANDOFF.md`, `TODO.md`, `PRIORITIES.md` updated; `qa-engineer` reviewed the change.
