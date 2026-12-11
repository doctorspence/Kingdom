# Making the painted sheets (tier 1 and tier 2)

Works the same for tier 1 (`<class>_t1_reference.png` + `<class>_t1_prompt.txt`, save as `<class>_t1_sheet.png`) and tier 2, and for the Classic Mystic Robes (`classic_robes_reference.png` + `classic_robes_prompt.txt`, save as `classic_robes_sheet.png`).

For each class (Mystic, Mage, Warlock, Priest), start a new ChatGPT image chat and:

1. Attach **two images, in this order**:
   - `0_style_reference_outcast_sheet.webp` from this folder (sets the style, layout and body)
   - `<class>_t2_reference.png` from this folder (sets the design)
2. Paste the whole of `<class>_t2_prompt.txt`.
3. Save the result here as `<class>_t2_sheet.png`.

If a sheet drifts (gold on the Mage, a cross on the Priest, horns or skulls on the Warlock), reply with "Keep everything else; remove ...". Don't regenerate from scratch.
Once all four exist, ask Claude to review them against the drafts.
