# Armor redesign brief (owner, pasted into chat 2026-11-29)

Reference picture: `reference_armor_collection.webp` (this folder). Audit and plan: `AUDIT.md` (this folder).

The brief, as pasted:

---

KINGDOM — REDESIGN EXISTING PLAYER ARMOR TO MATCH APPROVED REFERENCES

You are the lead character artist, 3D armor modeler, and technical character artist for KINGDOM.
Your task is to redesign and replace the existing player armor assets so they match the attached simplified armor reference image.

IMPORTANT: We are NOT creating new armor categories or inventing additional armor sets.
We are redesigning the four existing armor types: 1. Leather, 2. Chain, 3. Plate, 4. Wizard.

The attached reference image is the visual source of truth for the new designs.
The existing Godot project is the technical source of truth for implementation.

**1. AUDIT EXISTING ARMOR FIRST.** Before making changes: inspect the existing player character; all existing armor models; identify the current armor meshes, textures, materials and scenes; inspect the UAL1 skeleton and bone structure; inspect existing equipment slots; identify which assets are already integrated into the inventory and equipment systems; identify any existing armor that can be simplified rather than completely rebuilt. Create a list of existing assets that need redesign. Do not create duplicate armor systems or leave outdated armor versions active.

**2. NEW GLOBAL ART DIRECTION.** All four armor types must follow the attached reference. The previous armor designs were too elaborate. The new designs must be: simple; grounded; practical; chunky and readable; historically believable; easy to recognize at gameplay distance; made from fewer overlapping layers; made with fewer decorative elements; visually consistent with classic World of Warcraft and Warhammer Online-era MMORPGs. Use KINGDOM's hand-painted texture style. Use realistic human proportions and simple, readable geometry.
Avoid: excessive armor layers; excessive straps and buckles; decorative gold; unnecessary spikes; skulls and excessive ornaments; elaborate fantasy armor; overly complicated silhouettes; photorealistic PBR materials; literal pixel art.
The goal is practical medieval equipment, not elaborate fantasy costumes.

**3. REDESIGN THE FOUR EXISTING SETS**

A. LEATHER ARMOR. Match the reference image. Design: simple brown leather chest tunic; basic reinforced leather sections; minimal shoulder protection; simple leather gloves; basic leather trousers or leg protection; worn brown leather boots; a few practical belts or fastenings only where needed. Materials: dark brown leather; medium brown leather; muted cloth; worn stitching. Keep the silhouette simple and rugged. Do not add unnecessary overlapping armor plates or excessive straps.

B. CHAIN ARMOR. Match the reference image. Design: simple chainmail hauberk; clearly visible interlocking metal rings; simple chain coif or helmet; minimal additional plate armor; basic gloves; simple trousers; worn leather boots. The chainmail should be the defining visual feature. Do not cover the chainmail with excessive cloth, plates or decorative armor.

C. PLATE ARMOR. Match the reference image. Design: simple medieval steel breastplate; basic steel pauldrons; simple articulated arm protection; steel gauntlets; steel leg protection; greaves and sabatons; simple closed helmet. The armor should look like functional medieval plate armor. Use a few clearly defined steel components rather than dozens of overlapping pieces. Materials: muted steel; dark iron; subtle scratches; worn edges; minimal highlights. No excessive gold trim, decorative engravings or unnecessary ornamentation.

D. WIZARD OUTFIT. This set must be especially simple. Match the reference image exactly in spirit. Design: plain blue pointed wizard hat; simple blue cloth cloak; basic brown tunic underneath; simple brown trousers; ordinary leather boots; basic gloves if needed. COLOR RULE: NO GOLD WHATSOEVER. Do not use: gold trim; gold embroidery; gold buckles; gold jewelry; ornate symbols; decorative armor; elaborate magical decorations. The wizard should look like a simple medieval spellcaster wearing ordinary clothing and a blue cloak. Keep the hat recognizable and the cloak as the main visual feature.

**4. MODULAR EQUIPMENT.** All armor must remain independently equippable. Use the existing KINGDOM equipment slots: Head; Shoulders; Chest; Hands; Legs; Feet; Cloak / utility-compatible appearance. Preserve the established equipment rules: one ring slot; no belt equipment slot; cloak shares the utility slot; two weapon sets remain supported. Players must be able to mix pieces between armor types. Examples: leather chest with chain helmet; chainmail with plate shoulders; plate chest with leather gloves; wizard cloak with other compatible equipment. Do not turn entire armor sets into one inseparable mesh.

**5. CHARACTER MODEL AND TECHNICAL REQUIREMENTS.** Use the existing player character and UAL1 skeleton. Do not replace the player model. Inspect the actual skeleton hierarchy and bone names. Requirements: correct scale; correct pivots; correct bone weighting; clean geometry; proper attachment points; no floating pieces; no major body clipping; consistent material assignments; correct equipment visibility and swapping. Test the redesigned armor with: idle; walking; running; sprinting; dodging; rolling; attacking; blocking; hit reactions; death. Do not modify the skeleton or existing animation architecture just to accommodate poorly constructed armor.

**6. TEXTURES AND MATERIALS.** Use hand-painted textures consistent with KINGDOM. Keep textures relatively simple and readable. Leather: painted grain; stitching; wear on edges. Chain: clearly readable metal rings; muted steel; dark recesses. Plate: painted steel highlights; scratches; dents; dark joints. Wizard: plain blue fabric; subtle cloth folds; brown tunic; no gold. Avoid unnecessary texture noise and overly detailed surface patterns.

**7. MODEL ROUTING AND SUBAGENTS.** Use Opus for: reviewing the existing armor; design direction; technical architecture; comparing existing models with the reference; final quality review. Use Sonnet for: simplifying and rebuilding meshes; texture production; skinning; GLB exports; Godot integration; animation testing; bug fixing. Use native Claude Code subagents where available. Do not claim a model was delegated unless it actually was.

**8. IMPLEMENTATION WORKFLOW.** Phase 1: Audit all existing armor. Phase 2: Redesign one complete Leather set and validate its quality. Phase 3: Redesign Chain. Phase 4: Redesign Plate. Phase 5: Redesign Wizard. Phase 6: Integrate all modular pieces into the existing equipment system. Phase 7: Test mixed armor combinations and character animations. Do not move on to the next set until the previous set meets the visual and technical standard.

**9. DELIVERABLES.** Redesigned Leather set; redesigned Chain set; redesigned Plate set; redesigned Wizard outfit; individual modular armor pieces; updated textures and materials; GLB exports; Godot integration; front, back and three-quarter character previews; animation and clipping test results; asset manifest showing replaced and updated files. Remove or retire outdated versions from active equipment references without destructively deleting source assets.

**FINAL DESIGN RULE.** The attached reference image is the approved visual direction. All four armor types should be simple, recognizable, grounded medieval MMORPG equipment. Less layering. Less decoration. Less gold. Cleaner silhouettes. Do not embellish the designs beyond the reference. Make the actual 3D assets match the pictures.
