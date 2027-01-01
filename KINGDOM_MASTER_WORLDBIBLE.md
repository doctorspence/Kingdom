# KINGDOM --- Master World & Game Design Bible

**Version:** 0.5 --- The World As Built, to January 1, 2027\
**Prepared:** November 25, 2026\
**Status:** Working document; proposed material is not approved canon\
**Project:** KINGDOM\
**Engine:** Godot 4.7.2 / GDScript\
**Repository:** `doctorspence/Kingdom`

------------------------------------------------------------------------

## Document purpose

This is the living master reference for KINGDOM's world, narrative,
factions, regions, cultures, progression, and the way those elements
become playable game content.

It is intended to sit alongside---not replace---the existing technical
and game-design documentation.

### Source-of-truth rules

-   GitHub remains the source of truth for implemented game behavior.
-   `SPEC.md` is the original owner brief and must not be edited.
-   `DESIGN.md` contains current design and technical targets.
-   `HANDOFF.md` describes implementation status at the time it was
    written.
-   Focused documents such as `CLASS_PLAN.md`, `GULLET_DESIGN.md`,
    `ZONES_DESIGN.md`, and `ZONE1_OVERHAUL.md` remain authoritative for
    their specific subjects until explicitly revised.
-   This document consolidates established context and records new
    proposals. It does not silently amend existing files or
    implementation.
-   Never treat a brainstorm, image, generated asset, or Claude
    implementation suggestion as canon without explicit approval.

### Canon status labels

  -----------------------------------------------------------------------
  Status                              Meaning
  ----------------------------------- -----------------------------------
  **ESTABLISHED --- REPOSITORY**      Explicitly present in the inspected
                                      project documentation or
                                      implementation.

  **ESTABLISHED --- PRIOR DESIGN**    Previously agreed as a working
                                      direction, but may not yet be
                                      committed to the repository.

  **PROPOSED**                        A developed direction for
                                      discussion; not approved canon.

  **IDEA, NOT DECIDED YET**           An exploratory possibility that
                                      must not be treated as fact.

  **NEEDS VERIFICATION**              Must be checked against current
                                      repository files or the actual
                                      Godot project.

  **RETIRED**                         Superseded concept retained only
                                      for historical reference.
  -----------------------------------------------------------------------

------------------------------------------------------------------------

# PART I --- PROJECT IDENTITY

## 1. What KINGDOM is

**ESTABLISHED --- REPOSITORY / PRIOR DESIGN**

KINGDOM is an original dark medieval fantasy cooperative PvE action RPG
for PC.

Core experience:

-   Host-and-play cooperative multiplayer for 1--10 players.
-   Third-person over-the-shoulder camera with lock-on.
-   Deliberate, dangerous real-time combat.
-   Souls-like dodge and combat timing combined with an RPG ability
    hotbar.
-   Exploration through dangerous regions and dungeons.
-   Boss encounters, equipment drops, character progression, and
    replayable content.
-   A bleak but heroic atmosphere, with occasional dark humor.
-   A world that begins grounded and low fantasy, then reveals
    increasingly strange and supernatural elements.

The game should create meaningful tension without turning ordinary play
into constant chores. Players should be able to gather friends, explore,
fight, make progress, and return to a persistent shared camp.

## 2. Creative principles

1.  The world should feel older than the player and larger than the
    immediate story.
2.  Political and human conflicts should be understandable before
    supernatural explanations appear.
3.  Magic should be rare, feared, consequential, and mysterious.
4.  Factions should have understandable motivations, internal
    contradictions, and competing interests.
5.  Locations should have histories and practical reasons to exist.
6.  Environmental storytelling should carry a substantial part of the
    narrative.
7.  Do not over-explain mysteries through long exposition or cutscenes.
8.  All names, symbols, characters, armor, locations, and assets must be
    original to KINGDOM.
9.  High-level inspiration from other games or historical periods is
    acceptable; copying distinctive protected designs is not.
10. Unapproved ideas must remain visibly labeled as proposals.

## 3. Visual identity

**ESTABLISHED --- REPOSITORY / PRIOR DESIGN**

The visual direction is stylized, detailed, grounded medieval fantasy:

-   Chunky, readable silhouettes.
-   Slightly exaggerated but believable proportions.
-   Detailed hand-painted MMORPG-style appearance, with readable
    material definition.
-   Washed-out earth tones and dark environments.
-   High Medieval foundations.
-   Grounded early equipment; more imposing and stylized equipment at
    higher progression.
-   Detail concentrated on characters, equipment, enemies, and nearby
    objects.
-   Original art and heraldry.

The user's more specific art preference is a classic hand-painted MMORPG
look with chunky geometry, painterly highlights and shadows, slightly
pixelated-looking texture detail, and moderate visual complexity. It
should not look photorealistic or like a glossy AI cinematic
illustration, and it should not become literal 2D pixel art.

Technical targets recorded in `DESIGN.md` include a player height around
1.85 m, separate equipment slots, and a rough geared-character target of
30,000--60,000 triangles. Verify actual current skeleton and import
conventions before building assets.

------------------------------------------------------------------------

# PART II --- WORLD FOUNDATION

## 4. Foundational direction

**PROPOSED --- DISCUSSION DIRECTION, NOT APPROVED CANON**

The current worldbuilding direction is:

  Question           Proposed direction
  ------------------ -------------------------------------------------
  World structure    Multiple independent kingdoms
  Magic              Rare, forbidden, and feared
  Tone               Bleak, brutal, and mysterious
  Central conflict   A struggle for control of a collapsing kingdom
  Player identity    A member or descendant of a fallen civilization

These are discussion choices, not approved canon. They must be tested
against established project material before being locked.

## 5. Proposed world premise

KINGDOM takes place in a medieval world of multiple independent human
kingdoms. Each has its own rulers, laws, military traditions, customs,
religious institutions, and historical grievances.

The kingdoms compete over land, resources, trade routes, strategic
strongholds, and political influence. Their borders have shifted through
war, succession disputes, treaties, marriages, betrayals, and the
collapse of ruling houses.

One kingdom is now entering a period of collapse. Its authority is
weakening, its territories are contested, and neighboring powers see
opportunities to expand their influence.

Within this struggle, two major factions---the White Knights and the
Dark Ages---represent powerful and opposing forces. Neither should be
reduced to a simple good-versus-evil choice.

Beneath the political conflict lies a much older history. Ruins,
shrines, buried structures, and strange materials suggest that the
current kingdoms inherited a world whose deepest past they do not
understand.

The player is a survivor connected to a fallen civilization. They live
in the present medieval world between the two major factions, without
automatically belonging to either.

**Central thematic proposition:** The kingdoms are fighting over who
will control the future, while the truth of the past remains buried.

## 6. Scale and geography

**PROPOSED**

Start with one principal continent or connected landmass containing
several independent kingdoms. Do not create multiple continents unless
the story or gameplay requires them.

Possible broad geographic zones---names and positions not decided:

-   Northern territories: colder regions, mountain strongholds, isolated
    settlements.
-   Central territories: fertile land, major roads, political centers,
    and contested holdings.
-   Western territories: forests, older settlements, and borderlands.
-   Eastern territories: remote ruins, religious sites, and dangerous
    frontiers.
-   Southern territories: warmer regions, ports, trade, and wealthy
    cities.

These are placeholders only. No official world map or kingdom borders
have been approved.

Each kingdom should eventually have: - A distinct political structure
and ruling authority. - A history and cultural identity. - Military
traditions and resources. - A relationship with religion and forbidden
magic. - Allies, rivals, and territorial disputes. - Architectural and
environmental characteristics. - A reason to care about the collapsing
kingdom.

Not every kingdom must be playable in the initial game. Some can be
established through travelers, soldiers, refugees, trade goods, rumors,
documents, and regional stories.

## 7. The fallen civilization and player identity

**PROPOSED --- MAJOR OPEN FOUNDATION**

The player may be a descendant or surviving member of a civilization
that existed before the current kingdoms. Its homeland, institutions,
and shared identity were lost, fragmented, or destroyed.

Possible implications:

-   Descendants are scattered among the current kingdoms.
-   Some retain fragments of old customs, names, symbols, or oral
    history.
-   Others have no knowledge of their ancestry.
-   Modern political institutions may misunderstand, fear, exploit, or
    suppress evidence of the old civilization.
-   The player is not automatically a chosen hero or rightful ruler.
-   The player's connection to the past can be discovered gradually.

### Relationship to the Outcasts

**ESTABLISHED --- PRIOR DESIGN:** The Outcasts exist outside the control
of the White Knights and Dark Ages. They include people such as exiles,
mercenaries, survivors, and independent wanderers. They are not forced
to choose a permanent faction at character creation.

**PROPOSED RECONCILIATION:** The Outcasts are a social and political
category in the present world. Some may descend from the fallen
civilization, but not every Outcast must share that ancestry. The player
may be both an Outcast in the present and a descendant of the older
people.

This distinction preserves the existing social identity while allowing
deeper historical lore.

### Questions deliberately unresolved

-   Did the civilization collapse, vanish, get conquered, or get
    deliberately erased?
-   Was it one unified empire, a collection of city-states, or something
    else?
-   Are there surviving communities that know the truth?
-   Does the player know their ancestry at the beginning?
-   Is the player's ancestry common among Outcasts or unusual?
-   What relationship, if any, does the old civilization have to the
    shrines and blackstone?

All of these remain **IDEA, NOT DECIDED YET**.

## 8. Historical eras

**PROPOSED ORGANIZING FRAMEWORK**

Use eras to organize history before writing a detailed year-by-year
chronology.

  -----------------------------------------------------------------------
  Working era                         Purpose
  ----------------------------------- -----------------------------------
  The Forgotten Age                   The period of the old civilization;
                                      details unknown.

  The Age of Ruin                     The disappearance or collapse of
                                      the old order.

  The Age of Kingdoms                 Independent kingdoms form and
                                      establish territories.

  The Age of Faith                    Religious institutions gain
                                      political and military influence.

  The Age of Conflict                 Wars, succession disputes, and
                                      territorial struggles weaken
                                      kingdoms.

  The Age of Collapse                 The present period, in which one
                                      kingdom's authority is failing.
  -----------------------------------------------------------------------

These are working labels, not canon names. The order, duration, and
historical events need development.

------------------------------------------------------------------------

# PART III --- POLITICS AND FACTIONS

## 9. The collapsing kingdom

**PROPOSED --- CENTRAL POLITICAL CONFLICT**

The central game region belongs to a kingdom whose authority is
deteriorating. This gives the existing local conflict a larger political
context.

Potential causes to investigate---not decided:

-   A disputed succession or missing monarch.
-   A weak or incapacitated ruler.
-   Rival noble houses refusing central authority.
-   Military defeats and loss of border territories.
-   Religious institutions taking over civil responsibilities.
-   Economic strain, famine, taxation, or disrupted trade.
-   A concealed crisis involving forbidden magic.
-   Neighboring kingdoms supporting competing claimants.

Do not combine all possible causes by default. Choose a small number
that create a coherent political situation.

The initial game can focus on one region of this kingdom while other
kingdoms remain present in the wider world.

## 10. The White Knights

**ESTABLISHED --- PRIOR DESIGN**

The White Knights are a zealous religious military order.

Established traits: - Publicly claim to protect civilization, preserve
order, and suppress forbidden magic. - Use faith, righteousness,
discipline, and security to justify control. - Secretly study or
experiment with forbidden magic. - Their hypocrisy is central to their
identity: they condemn powers they privately exploit.

Visual identity: - Ivory/off-white armor and cloth. - Dark red religious
cross markings. - Tarnished gold accents. - Visible chainmail and
grounded High Medieval construction at lower ranks. - Increasingly
imposing silhouettes at higher ranks.

Working palette: - Ivory `#E5E0CE` - Templar red `#A52F35` - Tarnished
gold `#C3A45B`

**PROPOSED ROLE IN THE LARGER WORLD:** The White Knights are a major
power operating within or around the collapsing kingdom. Their authority
may extend beyond a normal military order into political control. Their
exact relationship to the crown, nobility, and neighboring kingdoms
remains to be established.

## 11. The Dark Ages

**ESTABLISHED --- PRIOR DESIGN**

The Dark Ages are a brutal faction associated with forbidden magic,
blood rituals, sacrifice, and supernatural power. They reject White
Knight restrictions but exploit people in their own way.

Working palette: - Dark iron `#292B30` - Blood wine `#542B32` - Occult
violet `#55445E` - Rotten green `#78806A`

**OPEN QUESTION:** "Dark Ages" may be an outsider's name rather than the
faction's chosen name. Its origins, self-identity, leadership, political
aims, and relationship to the collapsing kingdom need development. Keep
the current project name until an approved change is made.

## 12. The Outcasts

**ESTABLISHED --- PRIOR DESIGN**

The player exists outside the control of the White Knights and Dark Ages
and may interact with either without a forced permanent allegiance at
character creation.

**PROPOSED EXPANSION:** Outcasts are people excluded from, displaced by,
or unwilling to submit to the dominant political order. They can include
deserters, mercenaries, refugees, displaced families, independent
travelers, and descendants of the fallen civilization.

They should not automatically be a unified nation or formal army. Their
camp may become a place where these otherwise disconnected people build
a shared foothold.

## 13. Other kingdoms and organizations

**PROPOSED --- NOT YET DESIGNED**

Potential future categories: - Independent royal houses. - Border lords
and local nobles. - Mercenary companies. - Religious institutions
outside the White Knights. - Merchant guilds and trade interests. -
Village communities and local militias. - Criminal groups and raider
bands. - Scholars, antiquarians, and secret societies.

Do not create names, heraldry, or detailed histories until their purpose
in the political world is clear.

------------------------------------------------------------------------

# PART IV --- MAGIC, RELIGION, AND THE OLD WORLD

## 14. Magic

**PROPOSED FOUNDATION:** Magic is rare, forbidden, and feared.

Desired world effect: - Most ordinary people have never witnessed
undeniable magic. - Public institutions may condemn forbidden
practices. - Powerful groups may secretly use or investigate
supernatural forces. - Ancient places and objects may contain knowledge
no current institution understands. - Magic should have consequences and
should not feel like an everyday convenience. - The supernatural should
become more evident as players progress and explore deeper parts of the
world.

### Working thematic categories

These are not a finalized spell taxonomy:

  -----------------------------------------------------------------------
  Category                            Current concept
  ----------------------------------- -----------------------------------
  Forbidden magic                     Unnatural, unsettling, costly
                                      practices.

  Blood magic                         Sacrifice, life force, bodily
                                      corruption.

  Sacred power                        Power associated with religious
                                      devotion and institutions.

  Ancient magic                       Mysterious forces older than
                                      current faction doctrines.
  -----------------------------------------------------------------------

The existence, nature, and motives of gods or higher beings remain
unresolved.

## 15. Blackstone and the Gullet

**ESTABLISHED --- PROJECT MATERIAL; DETAILS NEED CURRENT REPOSITORY
VERIFICATION**

The Gullet is an existing quarry dungeon occupied by bandits, with Harl
the Delver as its boss. Existing design material associates Harl with
blackstone and a transformation or change caused by exposure.

**PROPOSED WORLD-BIBLE ROLE:** Blackstone can serve as an early clue
that the current factions do not understand the deeper history of the
world.

Do not yet declare blackstone to be the source of all magic, the
substance of the fallen civilization, or the cause of the world's
collapse. Its origin and rules remain **IDEA, NOT DECIDED YET**.

## 16. Shrines and death

**ESTABLISHED --- GAME SYSTEM:** Shrines are part of the existing game's
checkpoint and return structure.

**PROPOSED LORE DIRECTION:** Their origins may connect to the fallen
civilization or to a supernatural force older than it.

Do not finalize this explanation until it is reconciled with existing
shrine implementation and story design. Preserve the mystery if
possible.

------------------------------------------------------------------------

# PART V --- REGIONS AND EXISTING GAME WORLD

## 17. Existing regions

*For how these regions look and connect in the current build (the open
world, terrain, maps and lighting as of December 7, 2026), see Part XI.*

The following names and concepts already appear in project material.
Their relationship to the proposed multi-kingdom setting should be
developed, not assumed.

### Tithelands

**ESTABLISHED --- REPOSITORY**

Countryside outside Highcrown. Existing design includes: - Crossroads
shrine and starting point. - Farms and a burned hamlet. - Old road north
toward Highcrown's gates. - White Knight checkpoints. - Eastern woods
with Dark Ages raiders and hound packs. - River and broken bridge. -
Ruined watchtower. - Western quarry and Gullet entrance. - Shrines at
Crossroads, Mill, Quarry, and partway through the Gullet.

The area is designed as a compact opening region. Do not redesign its
layout or gameplay without reviewing current files and implementation.

### Highcrown

**ESTABLISHED --- REPOSITORY**

A fortified castle city whose walls loom in the northern fog. The player
cannot enter initially.

Its exact political status in the wider multi-kingdom setting is
**PROPOSED / NEEDS DECISION**. A strong option is to make it a major
White Knights center within the collapsing kingdom, but that is not yet
approved.

### The Gullet

**ESTABLISHED --- REPOSITORY**

The first dungeon, located in an old quarry and occupied by bandits.
Existing areas include entrance yard, old tunnels, bandit camp, shrine
alcove, excavation, and deep chamber. Boss: Harl the Delver.

Consult `GULLET_DESIGN.md` and `GULLET_MAP.svg` before changing details.

### Greenwood

**ESTABLISHED --- PRIOR DESIGN**

An ancient, dark English woodland with grounded medieval English
character and a Sherwood / dark Arthurian atmosphere. It should be
beautiful from a distance and dangerous within, not a Scandinavian pine
forest, tropical jungle, generic spooky forest, or dead wasteland.

### Barrow Fells

**ESTABLISHED --- REPOSITORY PLAN**

A planned region in `ZONES_DESIGN.md`, associated with later
progression. Its deeper historical and cultural identity remains to be
developed.

## 18. Regional design template

Every region should receive a written brief before its map is designed.

Required fields: 1. Name and pronunciation. 2. Political owner or
controlling powers. 3. Historical summary. 4. Previous inhabitants. 5.
Terrain, climate, and ecology. 6. Settlements and population. 7. Roads,
rivers, trade, and resources. 8. Military presence and local conflict.
9. Factions and important NPCs. 10. Creatures and threats. 11. Ruins,
landmarks, and secrets. 12. Visual identity and architectural language.
13. Gameplay purpose and progression range. 14. Story revelations. 15.
Connections to other regions.

Only after the regional brief is coherent should the team produce a
regional map and then detailed local layouts.

------------------------------------------------------------------------

# PART VI --- CAMP, SETTLEMENT, AND RAID PROGRESSION

## 19. Current camp system

**ESTABLISHED --- REPOSITORY HANDOFF (November 22, 2026; VERIFY CURRENT
IMPLEMENTATION)**

The project already includes: - A shared camp claim. - Camp upgrades:
Palisade, Watchfires, Stores. - Night raids. - Camp strength and raid
rewards.

The handoff also identifies possible future camp work such as NPC/vendor
functionality, repairable palisades, more raid types, and map/camp-level
presentation. These should be checked against the current repository
before planning implementation.

## 20. Proposed camp fantasy

**PROPOSED --- DISCUSSION DIRECTION**

The player is surviving in a medieval world caught between two powerful
factions. The camp begins as a vulnerable refuge but can grow into a
substantial Outcast settlement.

The camp should not remain a tiny hidden camp forever. Its long-term
fantasy is to become a meaningful foothold: a home, a community, a
strategic position, and visible proof that the Outcasts can survive
without submitting to either faction.

The settlement grows in response to player progression and story events.
Its growth attracts attention, which creates increasingly dangerous
threats.

The camp is not intended to become a constant maintenance chore. Raids
should be occasional, telegraphed events rather than nightly
interruptions.

## 21. Why build a heavily fortified settlement?

A major settlement upgrade should have several tangible purposes:

1.  **Time buffer:** Defenses delay attackers and give players time to
    return, regroup, and take positions.
2.  **Holding capacity:** Walls, gates, towers, and defensive positions
    let a smaller group hold off a larger force for longer.
3.  **Fallback positions:** A breached outer perimeter should not mean
    immediate defeat; the settlement can have inner defensive positions.
4.  **Protection of people and supplies:** Stronger defenses reduce
    losses to residents, stores, and important facilities.
5.  **Strategic identity:** The camp becomes a recognized Outcast
    stronghold rather than a temporary hiding place.
6.  **Progression unlocks:** New tiers provide substantial functional
    and visual improvements.
7.  **World response:** A growing settlement becomes more visible and
    strategically important, attracting attention from the factions.

Fortification should buy time and create tactical choices, not make the
settlement invulnerable.

## 22. Proposed Rust-like tier progression

**PROPOSED --- NOT APPROVED OR IMPLEMENTED**

The user wants clearly differentiated tiers, with substantial jumps in
capability between tiers, similar to the feeling of progression in Rust.
KINGDOM should adapt the feeling of major tier upgrades without
automatically copying Rust's exact resource grind or building rules.

A possible structure:

  -----------------------------------------------------------------------
  Tier                    Working identity        Possible construction
                                                  and capability
  ----------------------- ----------------------- -----------------------
  I                       Hideout                 Bedrolls, fire, crude
                                                  barricades, minimal
                                                  stores.

  II                      Outpost                 Timber palisade,
                                                  watchfires, gate, basic
                                                  lookout, organized
                                                  stores.

  III                     Stronghold              Reinforced perimeter,
                                                  towers, defensive
                                                  platforms, improved
                                                  gates, dedicated
                                                  facilities.

  IV                      Bastion                 Major fortified
                                                  construction, layered
                                                  defenses, multiple
                                                  fallback positions,
                                                  advanced defensive
                                                  infrastructure.
  -----------------------------------------------------------------------

These are working names. Exact number of tiers, materials, requirements,
and appearance are not decided.

### Design requirement: upgrades must feel exponential

Each tier should be a meaningful qualitative leap, not a small numerical
increase.

Examples: - A crude barricade becomes a continuous palisade with a
defensible entrance. - A basic lookout becomes a proper elevated
watchtower with visibility over approaches. - A simple gate becomes a
reinforced gate with a protected fighting position. - A single perimeter
becomes layered defense with fallback positions. - A small refuge
becomes a settlement with dedicated areas and more residents.

Do not rely only on larger health bars or percentage bonuses. The player
should see, use, and feel the difference.

### Relationship between player and camp progression

The player's character progression and the camp's development should
reinforce one another:

-   Story exploration reveals new resources, allies, knowledge, and
    construction options.
-   Bosses and major encounters can unlock important materials or access
    to new facilities.
-   Character equipment and abilities improve the player's ability to
    defend the settlement.
-   Camp upgrades improve the group's ability to survive a raid.
-   New raid tiers introduce tactics and enemy roles that require both
    personal and settlement progression.

Do not automatically increase raid difficulty simply because the player
has upgraded the camp. Use story milestones, world-state changes, and
deliberate raid escalation so the player is not punished for building.

## 23. Proposed raid escalation

**PROPOSED --- NOT APPROVED OR IMPLEMENTED**

Raids should be occasional and announced, with time for players to
return from an expedition and prepare. They should not happen every
night or punish players for being offline.

A possible escalation:

  -----------------------------------------------------------------------
  Stage                   Attacker type           Tactical challenge
  ----------------------- ----------------------- -----------------------
  Discovery               Bandits, scouts,        Small probing attack,
                          desperate looters       weak equipment.

  Pressure                Organized raiders and   Coordinated attempts to
                          patrols                 breach defenses.

  Retaliation             White Knight or Dark    Deliberate attack with
                          Ages troops             faction identity and
                                                  tactics.

  Assault                 Veterans, specialists,  Coordinated attack
                          siege tools             requiring strong
                                                  defenses.

  War                     Elite troops,           Major encounter tied to
                          commanders, possibly    story progression.
                          supernatural threats    
  -----------------------------------------------------------------------

The factions should attack differently.

**White Knights:** disciplined formations, shield walls, ranged support,
command structure, controlled advances, and siege tactics.

**Dark Ages:** aggressive assaults, ambushes, heavy melee threats, fire,
destructive tactics, and dangerous specialists.

These are enemy design directions, not finalized unit rosters.

### Raid warning and preparation

Potential sequence: 1. Scouts, travelers, or an NPC report enemy
activity. 2. The camp identifies or hints at the approaching faction and
threat. 3. Players have a reasonable opportunity to return and prepare.
4. The raid begins as a deliberate world event. 5. The camp enters a
recovery period after the attack.

Exact timing and warning mechanics need playtesting.

### Victory and defeat

Potential victory rewards: - Camp resources. - New upgrade options. -
Faction intelligence. - Special equipment or materials. - Reputation or
story recognition. - New NPCs or settlement services.

Potential defeat consequences: - Temporary loss of supplies. - Damage
requiring recovery. - Temporary reduction in camp strength. - Wounded or
unavailable residents. - A follow-up expedition to recover stolen
supplies.

**Important:** Avoid permanent destruction of major player-earned camp
progression. Defeat should matter without erasing hours of investment.

## 24. Camp changes the world

**PROPOSED**

As the settlement develops: - Refugees and survivors may arrive. -
Merchants and travelers may visit. - New NPCs and services may become
available. - Nearby roads and territory may become more contested. -
Faction patrols may increase. - New quests and story events may
emerge. - The settlement's architecture and population visibly change. -
Other groups may recognize the Outcasts as a growing force.

This creates a feedback loop:

**Explore and progress the story → acquire resources, allies, and
knowledge → develop the settlement → attract faction attention → face
more dangerous raids → earn the ability to develop further.**

The camp should be a meaningful part of the story and progression, not a
separate idle-management game.

## 25. Major open camp decision

**IDEA, NOT DECIDED YET**

Should the endgame camp become: - A large, heavily fortified Outcast
settlement capable of withstanding an army; or - A relatively small,
vulnerable woodland stronghold that survives through clever defenses and
a small group of capable people?

The recent discussion leans toward substantial, Rust-like tier
progression and a settlement that grows into a real stronghold, but the
final scale and fantasy remain unapproved.

------------------------------------------------------------------------

# PART VII --- STORY AND CHARACTER DESIGN

## 26. Storytelling principles

**ESTABLISHED --- PRIOR DESIGN**

-   Avoid long exposition-heavy cutscenes.
-   Prefer short, cryptic item descriptions and environmental clues.
-   Use a small number of memorable, mysterious NPCs.
-   Let bosses and locations reveal history indirectly.
-   Preserve uncertainty around ancient forces.
-   The player should discover the world rather than receive a lecture
    about it.

## 27. Character dossier template

Every major character should eventually have:

  Field             Description
  ----------------- -----------------------------------------------------------
  Name and titles   Full identity and known aliases
  Age and origin    Where they come from and when they lived
  Allegiance        Faction, kingdom, or independent status
  Role              Political, military, religious, civilian, or supernatural
  History           Important events that shaped them
  Motivation        What they want and why
  Personality       Strengths, flaws, habits, contradictions
  Relationships     Allies, rivals, family, enemies
  Secrets           What they hide or misunderstand
  Current status    Alive, dead, missing, unknown
  Story function    What their presence reveals or changes
  Visual identity   Silhouette, clothing, armor, symbols, materials

## 28. Existing proposed boss arc

**IDEA, NOT DECIDED YET --- VERIFY AGAINST CURRENT STORY DOCUMENTS**

An earlier proposed five-boss arc included: 1. The Hollow Knight --- a
White Knight enforcer involved in destroying a village accused of
forbidden magic. 2. The Blood Collector --- a Dark Ages ritualist who
harvests blood and life force. 3. The Forgotten Guardian --- an ancient
neutral guardian protecting ruins. 4. The Saint of Ash --- a revered
White Knight figure secretly experimenting with magic. 5. The Firstborn
--- an ancient being connected to the earliest magic.

These are not approved campaign canon. Names, order, details, and their
relationship to the wider world must be reviewed before use.

------------------------------------------------------------------------

# PART VIII --- WORLD DEVELOPMENT WORKFLOW

## 29. Build the world before the maps

The preferred development sequence is:

1.  Establish the world's fundamental premise and themes.
2.  Establish the ancient past and current political situation.
3.  Define the kingdoms, factions, and their relationships.
4.  Define religion, magic, and the supernatural rules.
5.  Build the master historical timeline.
6.  Develop regional identities and histories.
7.  Create regional briefs.
8.  Create regional maps.
9.  Design settlements, dungeons, and local layouts.
10. Produce environment art, buildings, props, characters, and quests.
11. Implement and validate in Godot.

A map should express the history, geography, economy, and politics of
its region. Do not create a settlement as a collection of attractive
buildings without understanding why it exists.

## 30. Regional brief template

Before creating a map, document: - Region name and pronunciation. -
Kingdom and political control. - Historical summary. - Previous
inhabitants. - Terrain, climate, and ecology. - Settlements and
population. - Roads, rivers, trade, and resources. - Military presence
and local conflict. - Factions and important NPCs. - Creatures and
threats. - Ruins, landmarks, and secrets. - Visual identity and
architecture. - Gameplay purpose and progression range. - Story
revelations. - Connections to neighboring regions.

## 31. Asset and environment workflow

-   Establish the location's history and function before asset
    production.
-   Create a visual brief and layout.
-   Establish scale against the player character and existing world.
-   Create original modular assets.
-   Distinguish concept images from actual 3D models and game-ready
    assets.
-   Inspect imported GLBs for scale, orientation, topology, materials,
    UVs, collision, and performance.
-   Use reusable Godot scenes and shared materials.
-   Do not claim an asset is complete until it has been imported and
    inspected.

------------------------------------------------------------------------

# PART IX --- OPEN QUESTIONS AND CANON CONTROL

## 32. Highest-priority open questions

1.  What exactly happened to the fallen civilization?
2.  Is the player a descendant, a surviving member, or part of a hidden
    community?
3.  How many kingdoms are relevant to the first major story arc?
4.  Why is the central kingdom collapsing?
5.  What is the relationship between Highcrown, the White Knights, and
    the crown?
6.  What do the Dark Ages actually want politically?
7.  Is "Dark Ages" their own name or an outsider label?
8.  What is the origin and nature of blackstone?
9.  What are shrines, and why do they work?
10. How does the ancient past connect to the present political conflict?
11. What is the intended final scale of the Outcast settlement?
12. How many camp tiers should exist, and what are their defining
    capabilities?

## 33. Canon approval procedure

When a new idea is developed: 1. Record it as PROPOSED. 2. Check it
against existing project documentation. 3. Identify contradictions and
dependencies. 4. Revise until coherent. 5. Obtain explicit owner
approval. 6. Mark it ESTABLISHED and update the relevant index or
chapter. 7. Only then treat it as a binding implementation requirement.

Do not silently change existing lore or implementation. If a proposal
conflicts with an established document, record the conflict and ask for
a decision.

## 34. Current recommended next chapter

The next major worldbuilding chapter should be **The Fallen
Civilization**.

It should cover: - Its people and culture. - Its homeland and
settlements. - Its political and social structure. - Its relationship
with religion and magic. - Its achievements and limitations. - Its
collapse or disappearance. - What survives in the present. - How modern
kingdoms interpret or suppress its history. - The player's relationship
to it. - Whether it connects to shrines, blackstone, or other mysteries.

Do not decide the civilization's fate before exploring alternatives.

------------------------------------------------------------------------

# APPENDIX A --- EXISTING PROJECT REFERENCES

This document was prepared using the existing KINGDOM master context
handoff and the current worldbuilding discussion.

Relevant repository documents to re-open before implementation or canon
changes: - `README.md` - `SPEC.md` --- original owner brief; do not
edit. - `HANDOFF.md` - `DESIGN.md` - `PRIORITIES.md` - `TODO.md` -
`CLASS_PLAN.md` - `ART_NEEDS.md` - `ZONES_DESIGN.md` -
`GULLET_DESIGN.md` - `ZONE1_OVERHAUL.md`

The exact current repository state must be checked before
implementation. This document is a living design reference, not proof
that proposed features or lore have been implemented.

# APPENDIX B --- DOCUMENT CHANGE LOG

  -----------------------------------------------------------------------
  Version                 Date                    Change
  ----------------------- ----------------------- -----------------------
  0.5                     January 1, 2027         Adds Part XII: what
                                                  the world has gained
                                                  since December 7.

  0.4                     December 7, 2026        Adds Part XI: recent
                                                  world updates ranked
                                                  by size, new
                                                  topographic maps of
                                                  the realm and each
                                                  zone, and in-game
                                                  lighting screenshots.

  0.3                     December 6, 2026         Adds the owner-approved
                                                  minimum two-branch
                                                  sub-specialization
                                                  structure for all nine
                                                  main specializations.

  0.2                     November 25, 2026       Adds the initial class
                                                  hierarchy, progression
                                                  direction, and ability
                                                  design principles.

  0.1                     November 25, 2026       Initial world and game
                                                  design bible
                                                  foundation.
                                                  Consolidates
                                                  established project
                                                  context, proposed
                                                  multi-kingdom
                                                  direction,
                                                  fallen-civilization
                                                  player concept, magic
                                                  tone, faction
                                                  framework, and
                                                  camp/raid progression
                                                  discussion.

  -----------------------------------------------------------------------



------------------------------------------------------------------------

# PART X --- CHARACTER CLASSES, SPECIALIZATIONS, AND ADVANCEMENT

## 35. Class hierarchy

**PROPOSED --- CURRENT DESIGN DIRECTION; RECONCILE WITH CLASS_PLAN.md**

KINGDOM uses a branching class structure inspired by the feeling of
MapleStory-style job advancement. The player begins with one broad base
class, develops its shared identity, and then makes a meaningful
specialization choice that changes how the character plays.

The current discussion direction identifies three base classes:

| Base class | Core role | Specialization branches |
|---|---|---|
| DPS | Physical offense, pressure, and elimination | Warrior / Weaponmaster; Rogue / Assassin; Ranger / Marksman |
| Tank | Defense, protection, control, and space management | Guardian / Shieldbearer; Paladin; Warden / Spiritbinder |
| Mystic | Magic, healing, support, and supernatural control | Mage; Priest; Warlock |

The three base classes are the starting branches, not individual
specializations. A Mage, Priest, or Warlock is a specialization reached
through Mystic. There is no separate Fire Mage, Frost Mage, or Arcane
Mage specialization structure in this design.

The DPS and Tank specialization names above are carried forward from
the existing class-planning material as working names. Their final
display names and exact identities still need reconciliation with
`CLASS_PLAN.md`.

### Mystic specialization identities

- **Mage:** Learned and practiced magic: arcane principles, ancient
  knowledge, elemental forces, runes, enchantments, barriers, spatial
  manipulation, illusion, and transmutation. The Mage's identity is
  mastery through understanding and manipulating magical rules.
- **Priest:** Sacred or religiously sanctioned power expressed through
  healing, blessings, protection, cleansing, spiritual rites, and
  judgment. The existence and nature of gods or higher beings remain
  unresolved in the world lore; Priest abilities must not accidentally
  settle that question.
- **Warlock:** Forbidden practices and dangerous bargains: curses,
  blood rites, life-force manipulation, soul-related magic, rituals,
  and contact with entities beyond ordinary understanding. Power should
  carry an unsettling cost or consequence.

These are thematic and gameplay identities, not a finalized spell list.
They should fit the world's low-fantasy beginning and the gradual
revelation of supernatural forces.

## 36. Base-class abilities and the first specialization advancement

**PROPOSED --- CURRENT DISCUSSION DIRECTION**

The intended early progression has two distinct stages:

1. **Base-class development, before level 10:** The character learns
   three abilities shared by everyone who chose that base class. These
   abilities establish the class's common combat language and remain
   relevant regardless of which specialization is later selected.
2. **First advancement, around level 10:** The player chooses one of
   the three specializations available to their base class. This is a
   meaningful branch in character identity and progression.
3. **Specialization development, after the choice:** The player gains
   three abilities unique to the chosen specialization. These should
   introduce its signature mechanics and distinguish it from the other
   two branches.
4. **Higher specialization advancements:** Later progression may add
   further specialization-specific abilities and deepen the chosen
   playstyle rather than introducing another unrelated class choice.

The exact level of each ability unlock, the total number of later
advancements, and whether the level-10 choice is permanent are not
finalized here. The current `CLASS_PLAN.md` contains an earlier
progression schedule (primary abilities at levels 1/3/6 and subclass
abilities at 10/15/20) and earlier primary-class labels (Martial /
Vanguard / Mystic). The current discussion uses DPS / Tank / Mystic
and describes the three shared abilities as the pre-specialization
foundation. These differences must be reconciled in `CLASS_PLAN.md`
before implementation. Do not silently treat either schedule or set of
labels as implemented fact.

### Possible later advancement framework

**IDEA, NOT DECIDED YET**

A possible long-term structure is:

| Stage | Working milestone | Purpose |
|---|---:|---|
| Base class | Levels 1-9 | Learn the shared class identity and its three core abilities |
| First advancement | Around level 10 | Choose one of three specializations |
| Specialization foundation | After first advancement | Unlock the first three specialization abilities |
| Second advancement | Around level 20 | Add a deeper specialization mechanic or advanced ability |
| Third advancement | Around level 30 | Add a major signature ability or meaningful evolution |
| Later advancement | Around level 40+ | Further specialize or complete the class fantasy |

These level milestones are placeholders for discussion, not approved
requirements. The number and timing of advancement stages should be
decided alongside the game's level cap, campaign length, and expected
pace of progression.

## 37. Sub-specialization branching

**ESTABLISHED --- OWNER-APPROVED DESIGN DIRECTION; NOT YET IMPLEMENTED**

Each of the nine main specializations branches into at least two
sub-specializations. The player first chooses a base class, then one of
its three main specializations, and later chooses a sub-specialization
within that specialization. This creates a minimum of eighteen distinct
sub-specialization paths across the nine main specializations.

The following names and identities are the current approved working
direction. They establish the intended branches for future design work;
they do not mean the abilities, progression, UI, or systems have been
implemented. A third or fourth branch may be added later, but is not
required for the initial structure.

### DPS branches

| Main specialization | Sub-specialization | Intended gameplay identity |
|---|---|---|
| Warrior | **Weaponmaster** | Weapon combinations, technical combat, weapon mastery, and versatile weapon techniques. |
| Warrior | **Berserker** | Aggression, momentum, risk/reward, and relentless offensive pressure. |
| Rogue | **Assassin** | Precision, exploiting vulnerabilities, stealth, and executions. |
| Rogue | **Duelist** | Evasion, counterattacks, combos, and one-on-one combat mastery. |
| Ranger | **Marksman** | Precision ranged combat, weak points, and long-range attacks. |
| Ranger | **Trapper** | Traps, snares, tracking, and battlefield preparation. |

### Tank branches

| Main specialization | Sub-specialization | Intended gameplay identity |
|---|---|---|
| Guardian | **Shieldbearer** | Blocking, interception, and direct protection of allies. |
| Guardian | **Bulwark** | Holding ground, fortifications, and area denial. |
| Paladin | **Oathkeeper** | Protecting allies, defensive vows, and retaliation. |
| Paladin | **Judicator** | Punishing enemies, sacred judgment, and aggressive frontline combat. |
| Warden | **Spiritbinder** | Commanding spirits, spiritual abilities, and battlefield control. |
| Warden | **Beastwarden** | Animal companions, beast forms, and coordinated attacks. |

### Mystic branches

| Main specialization | Sub-specialization | Intended gameplay identity |
|---|---|---|
| Mage | **Spellweaver** | Manipulating magical energy, combining spells, and creating magical constructs. |
| Mage | **Runesmith** | Runes, magical inscriptions, prepared spells, and enchanted objects. |
| Priest | **Sanctifier** | Healing, cleansing, protection, and sanctuary. |
| Priest | **Inquisitor** | Judgment, suppression, and sacred offensive abilities. |
| Warlock | **Soulbinder** | Soul manipulation, life drain, and binding enemies. |
| Warlock | **Hexcaller** | Curses, afflictions, enemy manipulation, and spreading supernatural effects. |

### Branch design requirements

Sub-specializations must meaningfully change how their parent
specialization is played. They should not be cosmetic variants or
minor numerical upgrades.

Each branch should eventually have:
- A distinct combat identity and gameplay loop.
- At least one signature mechanic that changes player decisions.
- Abilities that develop and interact with that mechanic.
- Different strengths, weaknesses, and cooperative PvE applications.
- A distinct visual and equipment direction where appropriate.
- Further advancement opportunities that deepen its chosen identity.

For example, a Warrior who becomes a Berserker should develop a
different combat rhythm and decision-making process from a Warrior who
becomes a Weaponmaster. Both remain Warriors at the broader class
level, but their later gameplay should feel meaningfully different.

The exact level at which sub-specialization is selected, whether the
choice is permanent, and the number and timing of later advancements
remain undecided. Do not assume a fourth advancement or a single
late-game capstone system is finalized by this branching structure.

## 38. Ability design principles

**PROPOSED --- DESIGN REQUIREMENTS FOR FUTURE CLASS WORK**

Specializations must be different ways to play, not three collections
of generic attacks with different names or damage types.

Each specialization should have a recognizable gameplay loop and
mechanics that affect the player's decisions, positioning, timing,
resource use, enemy behavior, allies, or the environment.

Avoid relying on abilities that are only:
- A generic damage-over-time effect.
- A percentage damage increase.
- A stronger version of a basic attack.
- A routine attack with a different visual effect.
- A passive numerical bonus that does not change player decisions.

A specialization's first three abilities should work together as a
coherent introduction. A useful design pattern is:

1. **Signature mechanic:** Introduces the defining system or behavior
   that makes the specialization recognizable.
2. **Tactical mechanic:** Gives the player another way to approach
   encounters, positioning, defense, control, or team play.
3. **Defining interaction:** Creates a memorable combination or
   situation by interacting with the signature mechanic, enemies,
   allies, the environment, or another ability.

This is a design guide, not a mandatory formula for every branch.
Abilities should have clear tells, readable feedback, counterplay where
appropriate, and useful applications in cooperative PvE. PvP balance
should not be assumed to be a requirement unless the game direction
changes.

Design each specialization as a small, complementary combat system.
Do not design its abilities as isolated entries in a damage rotation.
Later advancements should deepen or transform that system instead of
simply increasing numbers.

## 39. Class, faction, and world-lore separation

**PROPOSED --- CONSISTENT WITH THE EXISTING FACTION FRAMEWORK**

A character's class determines how they fight and use their abilities.
Faction identity determines political, cultural, and social allegiance.
Neither should automatically dictate the other.

A Priest does not have to belong to the White Knights. A Warlock does
not have to belong to the Dark Ages. A Mage does not have to belong to
any particular institution. Outcasts may follow any class or
specialization.

Class progression should also respect the world's tone:
- Early abilities should be grounded in practical techniques, training,
  remedies, tools, or subtle supernatural effects where appropriate.
- Overt and powerful magic should become more visible as the player
  progresses and uncovers more of the world.
- Sacred, forbidden, and ancient magic should remain thematically
  distinct, even when their mechanics overlap.
- Class abilities must not prematurely resolve open questions about
  the gods, the fallen civilization, blackstone, or the origin of magic.

## 40. Class-system documentation and implementation dependencies

`CLASS_PLAN.md` remains the focused source document for class-specific
details until it is revised. Before implementation, reconcile:
- Base-class display names: current discussion DPS / Tank / Mystic
  versus the earlier Martial / Vanguard / Mystic labels.
- The primary ability unlock schedule and the specialization ability
  schedule.
- Priest versus the earlier Cleric / Healer naming.
- The final names and identities of all nine specializations.
- The number and timing of higher advancement stages.
- Whether specialization selection can ever be changed.
- Which abilities already exist in the repository and which are only
  design proposals.

The class system described in this chapter is a design direction. It
does not establish that any ability, advancement screen, quest, save
field, or class implementation is complete.


------------------------------------------------------------------------

# PART XI --- THE WORLD AS BUILT: RECENT UPDATES (DECEMBER 2026)

*Recorded December 7, 2026 from the running game on `main` (8b33bda).
This part describes what the build contains today. It does not make
anything canon: the status labels in Part IX still apply, and lore
questions stay open until the owner decides them.*

The updates are listed from the biggest change to the world down to
the smallest. Work that exists only on a side branch is listed at the
end.

## 41. Ranked summary

  -----------------------------------------------------------------------
  Rank    Update                                   Landed
  ------- ---------------------------------------- ----------------------
  1       One open world: the Tithelands,          Dec 1
          Highcrown and the Sallow Mire are walked
          without loading screens

  2       The Tithelands relief pass and the six   Dec 6
          opened overlooks: the valley's height
          range doubled

  3       Highcrown Keep look overhaul: flame-lit  Dec 3--4
          floors and the Throne Hall's
          stained-glass light shafts

  4       The Gullet look overhaul, rounds 1--3:   Dec 3--6
          firelit pools, the Halfway Shrine, the
          Excavation, water and damp

  5       The factions fight each other: White     Dec 6
          Knights against bandits and the Dark
          Ages; the Knights' road patrol; the
          bandits' breach in the outpost palisade

  6       The Tithelands village and outpost       Dec 1--5
          dressed: road ruts, walls, hedgerows,
          fields, cottages, crows, light pools,
          the outpost's camp and painted ground

  7       The opening: a rain-soaked camera flight Dec 1--7
          from the crypt's Hollow Templar to the
          player, with narration

  8       Characters and gear: rebuilt bandits and Dec 4--6
          hero bodies, 3D loot drops, the
          one-screen character select

  9       How the body moves: run by default,      Dec 1--6
          hold to sprint or walk, rung-by-rung
          ladders, hit reactions
  -----------------------------------------------------------------------

## 42. Topographic maps

New maps rendered from the game's own ground heights on December 7,
2026 (every zone sampled every 1 m in realm metres). Height tints run
from dark marsh green (low) through ochre and brown to pale stone
(high); hill shading is lit from the north-west; thin contours every
2 m, bold every 10 m. White labels are landmarks; gold labels are the
in-game shrines. North is up. The tool is
`tests/visual_world_topo.gd` (rerun it after any ground change).

**The realm, south to north:** the Tithelands, Highcrown above them,
and the Sallow Mire in its basin beyond the castle.

![Topographic map of the whole realm](docs/world_bible/maps/topo_realm.jpg)

**The Tithelands.** After the relief pass the river runs between rock
cliffs, the two Knight's Gap hills frame the road to the outpost, and
Watchtower Crag stands as a ringed knoll east of the river. The quarry
(the Gullet's entrance) is cut into the west scarp.

![Topographic map of the Tithelands](docs/world_bible/maps/topo_tithelands.jpg)

**Highcrown.** The fortress is a stack of level terraces: the Siege
Lines and trenches in the south, the Gate Yard behind the Great Gate,
the Outer Bailey, and the Inner Castle with the Keep, Great Hall and
Chapel. The Crown Water's gorge runs down the east side. North of the
walls the ground slopes down toward the Mire.

![Topographic map of Highcrown](docs/world_bible/maps/topo_highcrown.jpg)

**The Sallow Mire.** A drowned, nearly flat basin with a slow river
across its north end, the sunken chapel beyond it, and the Postern
Stair climbing the castle's cliff in the south.

![Topographic map of the Sallow Mire](docs/world_bible/maps/topo_sallow_mire.jpg)

**The land in numbers, before and after.** From the terrain survey
(`tests/visual_world_terrain.gd survey`; full numbers in
`docs/world_bible/screenshots/terrain_stats_2026-12-07.txt`). "Flat"
means under 3 m of height change within a 40 m square.

  ---------------------------------------------------------------------------
  Zone            Ground height       Slope under 5°   Flat walkable   Relief
                                                       ground          over 20 m
  --------------- ------------------- ---------------- --------------- ------
  Tithelands,     2.8 to 32.7 m       41%              9%              1%
  Dec 6

  Tithelands,     2.8 to 64.5 m       15%              0%              30%
  Dec 7

  Highcrown,      4.3 to 50.8 m       74%              39%             15%
  Dec 6

  Highcrown,      4.3 to 50.8 m       60%              30%             16%
  Dec 7

  Sallow Mire,    −7.1 to 33.3 m      64%              82%             8%
  Dec 6

  Sallow Mire,    5.7 to 33.3 m       68%              89%             1%
  Dec 7
  ---------------------------------------------------------------------------

The Mire now sits about 20 m higher in the world than on December 6
(its zone origin moved from −7.5 m to 13 m), so its floor no longer
dips below the Tithelands' river.

## 43. The updates in detail

### 43.1 One open world (rank 1)

**BUILT --- REPOSITORY**

- The three zones now stream in and out as players walk: a zone loads
  in the background when anyone comes within 160 m of it and unloads
  once everyone is 260 m past it. Fast travel to an unloaded zone
  loads it first.
- **Outpost to keep as one place.** North out of the White Knights'
  village through a new timber gatehouse in the palisade, across
  cleared ground and straight up the road through the war camp to a
  new barbican (walled forecourt, gate and four small towers), then the
  ditch, drawbridge and Great Gate. The old moat and stand-in castle at
  the outpost are gone.
- **The Sallow Mire joins the world** as a drowned basin under
  Highcrown's north side. The Postern Stair is a ramp cut up the cliff
  from the stair foot to the castle's north postern. Where Highcrown's
  river gorge meets the Mire the border stays walled, so no one can go
  round the castle and up the stair before Aubrecht falls.

World meaning: the realm now reads as one continuous land, which makes
the route itself (village, outpost, war camp, castle, the Mire behind
it) part of the environmental storytelling.

![Night: the outpost's north gate, Knights on watch under the moon](docs/world_bible/screenshots/dec7/night_o02_outpost_street.jpg)

![Night: the road through the war camp to Highcrown, the castle's towers lit from behind by the moon](docs/world_bible/screenshots/dec7/night_h01_camp_to_castle.jpg)

### 43.2 The Tithelands relief pass and overlooks (rank 2)

**BUILT --- REPOSITORY. Follows the PROPOSED terrain plan in
`docs/world_bible/TERRAIN_IMPROVEMENT_PLAN.md` (step P1 and the relief
step).**

- The river runs between rock cliffs about 5 m high, which ramp down at
  the bridge, the ford and the mill weir. A towpath runs along the
  cliff top.
- The valley sides, the south ridge, the Knight's Gap hills, the crag's
  north face, the scarp and the East Woods ridge are all much higher:
  the zone's height range went from 3--33 m to 3--64 m. The quarry and
  the Gullet's door are unchanged.
- **Six overlooks opened** by keeping tall trees out of their view
  cones: the west scarp, the top of Watchtower Crag's tower, the
  Knight's Gap west hill (reached by a new goat path), the chapel
  ridge, the quarry rim and the top of the Postern Stair.

Before and after pictures are in `docs/world_bible/screenshots/relief/`
and `docs/world_bible/screenshots/p1/`.

![After the relief pass: the river between its cliffs, looking west](docs/world_bible/screenshots/relief/r01_river_cliffs_west_after.jpg)

![An opened overlook: the scarp top, the valley and the castle beyond](docs/world_bible/screenshots/p1/scarp_overlook_after.jpg)

### 43.3 Highcrown Keep: flame light and stained-glass shafts (rank 3)

**BUILT --- REPOSITORY. Owner feedback: the Throne Hall's lighting is
the reference for all other interiors.**

Every floor of the Keep is lit only by light a player can see:
sconces, standing torches, hearths, candles and windows, falling in
warm uneven pools with darkness between them. On the top floor, the
Throne Hall, cool daylight falls in dusty shafts from eight tall
stained-glass windows (ivory, gold and red, each with the Order's cross)
onto the floor on either side of the carpet, while braziers burn
beside the throne. The shafts fade with the time of day, thin in rain
and become faint moonlight at night.

World meaning: the hall stages the White Knights exactly as they wish
to be seen: holy light, the Order's cross in every window, the throne
in shadow at the end of a long red carpet.

![The Throne Hall: light shafts through the stained glass, braziers beside the throne](docs/world_bible/screenshots/dec7/keep_k4_from_south.jpg)

![The Throne Hall's east windows, the shafts slanting down past the chandeliers](docs/world_bible/screenshots/dec7/keep_k4_windows_east.jpg)

![The Keep's third floor: the shrine and map table in candle and torch light](docs/world_bible/screenshots/dec7/keep_k3_shrine.jpg)

![The Knights' Quarters: hearth and standing torches](docs/world_bible/screenshots/dec7/keep_pool_k2_hearth.jpg)

### 43.4 The Gullet look overhaul (rank 4)

**BUILT --- REPOSITORY. Look only: no route, encounter, loot or boss
changes.**

- **Approach and entrance:** Mill Lane through a felled wood to the
  quarry clearing, the quarry adit, the Entrance Yard in softer
  daylight.
- **Old Tunnels:** torch pools with dark rock between, weathered
  timber, iron brackets.
- **Bandit Camp:** several firelit pools instead of mostly black, seen
  from the raised walkway.
- **Halfway Shrine:** a lit alcove under a shaft of pale light with
  drifting dust; lanterns hang from the rock.
- **Excavation, water and damp:** the dig galleries, a stream that
  reads as shallow water over stones, soft waterfalls and damp walls.
- Only area 7 (the Deep Chamber, Harl the Delver's arena) has not yet
  had this pass.

![The Halfway Shrine: a shaft of pale light and drifting dust in the tunnel](docs/world_bible/screenshots/dec7/go_a5_2_shrine_alcove.jpg)

![The Bandit Camp from the walkway: one fire in the dark](docs/world_bible/screenshots/dec7/go_a4_5_walkway_overlook.jpg)

![The Excavation's falls: thin water curtains in lantern light](docs/world_bible/screenshots/dec7/go_a6_5_falls.jpg)

### 43.5 The factions fight each other (rank 5)

**BUILT --- REPOSITORY. Supports the ESTABLISHED faction war (Part III);
no new lore.**

- Calm White Knights and bandits or Dark Ages who see each other now
  fight while a player is nearby. These fights are slower than fights
  with players, so they last about a minute, and allies join in. A
  player who steps in or lands a blow takes over the fight. Loot always
  drops; experience goes only to players who hurt the enemy.
- **The Knights' road patrol:** three zealots walk the Tithe Road north
  to the outpost and wait for a player to come near. A pair of
  marauders lurks by the road to the south.
- **The outpost breach:** a 3.8 m gap in the village's palisade with
  snapped stakes and a pry bar. Five bandits use it: a pair creeps out
  across the war camp toward the keep and back, one pries at the
  stakes, and two crouched lookouts watch the village and the camp.

World meaning: players now see the war between the factions happening
around them, not only hear about it.

### 43.6 The Tithelands village and outpost dressed (rank 6)

**BUILT --- REPOSITORY**

Muddy road ruts that hold rain; a stone wayside shrine at the
crossroads; weathered field walls with repairs and fallen sections;
hedgerows and four fields; six different cottages; crows; cloth moving
in the wind; distant smoke and lights; warm light pools under lanterns
and candles. The White Knights Outpost has a new layout, camp props and
painted ground.

![Dusk on the village green: the oak's lantern, candles on the flagstones, fog closing in](docs/world_bible/screenshots/dec7/dusk_t01_green_north.jpg)

![Dusk at the outpost gate: braziers, banners and the Knights' barrier](docs/world_bible/screenshots/dec7/dusk_o02_outpost_street.jpg)

### 43.7 The opening (rank 7)

**BUILT --- REPOSITORY**

The game opens on black until the Hollow Templar stands awake in
Highcrown's crypt. The camera then flies back through the sewers, the
Great Hall, the gate, the siege camp, the village and the Tithelands to
the player's shoulder, in steady rain on already-soaked ground, with a
deep narrated voice-over timed to the 48-second route. The rain keeps
falling as play begins.

World meaning: the first thing a player sees is that something is
wrong beneath the White Knights' castle --- in line with the
ESTABLISHED idea that the Order secretly uses forbidden magic. What the
Templar is remains **OPEN**.

### 43.8 Characters and gear (rank 8)

**BUILT --- REPOSITORY**

- Rebuilt bandit bodies, clothes, textures and outfits; hero body
  options with face and body comparisons.
- Armor and loot overhaul: old armor items removed, enemy loot tables
  trimmed, dropped items shown as 3D models.
- Character select: a single screen in a torch-lit hall, with saved
  characters on the left, the chosen hero in 3D, and the creator and
  world options on the right.

### 43.9 How the body moves (rank 9)

**BUILT --- REPOSITORY**

Running is the default pace; hold Shift to sprint and Caps Lock to
walk (a calmer walk with a lower step). Ladders are climbed rung by
rung, with hands and feet on the rungs and a proper step on and off at
the top. Shield pushback, hit reactions on players and enemies alike,
a guard walk and a low roll.

## 44. In progress on side branches (not yet in `main`)

**NOT IN THE MAIN BUILD --- check the branch before relying on it.**

- Thunderstorms: heavy cloud, lightning and thunder in the rain
  (`claude/stream-zones`).
- The Crossroads Shrine, second version: stone housing with a slate
  gable, standing stones, a flagstone path and its own lantern light
  (`claude/crossroads-shrine-polish-b748fa`).
- The Gullet's area 7 (Harl's arena) look pass.

## 45. Notes for canon review

- Part V §17 says of Highcrown that "the player cannot enter
  initially". The current build lets players walk from the outpost
  through the war camp to the Great Gate. Whether entering the castle
  is gated by story is a design question for the owner; this part
  records only what the build allows.
- The Throne Hall's stained glass shows only the Order's cross and
  plain colors. Any story told in the windows (saints, founders, the
  Order's history) is **OPEN**.

------------------------------------------------------------------------

# PART XII --- THE WORLD AS BUILT SINCE DECEMBER 7 (TO JANUARY 1, 2027)

*Recorded January 1, 2027 from the project files. Like Part XI, this
says what the build contains and makes nothing canon. `WORLD_BIBLE.md`
holds the canon labels and open questions for each item.*

## 46. What changed in the world

- **Blackthorn Vale, zone 4 (Dec 20--28).** The witch hunters' valley,
  east of the Sallow Mire: a town ruled by fear, a real and hostile
  coven in the woods, an abbey held by the Witchfinder, and night for
  most of the day. Names are working names.
- **One land, no gaps (Dec 26--28).** The Vale joined the open world.
  The swamp now begins right behind Highcrown's back wall, so the
  Postern Stair and back slope in Part XI are gone.
- **Highcrown rebuilt inside and out (Dec 26--28).** Rough stone walls, a
  chained drawbridge, 12th-century rooms in the Great Hall, Noble Wing,
  Chapel and Commandery, and the Great Keep's new Throne Hall. The
  keep's other three floors still have their old look.
- **The Order's siege camp and the outpost's north gate rebuilt
  (Dec 27).**
- **Two dungeons in the Sallow Mire (Dec 29).** The Wickweir, held by
  Swamp Witches and the Coven Matriarch, and the Fort Beneath the Mire,
  where a peat cutter is held prisoner.
- **The Gullet's entrance and quarry rebuilt (Dec 29)**, and the
  Tithelands' ground and rocks repainted.
- **The Watcher (Dec 29--30).** A lone hunter who stalks players and
  steals the weapon of anyone he kills.
- **Enemies live with each other (Dec 27).** They gesture, find their
  dead, flank, lose their nerve and search together, without speech.
- **The Martial's four paths (Dec 27--28):** Knight, Warrior, Ranger and
  Assassin, each with a skill tree. See `CLASS_PLAN.md`.
- **The Soul Broker was removed (Dec 26).** Souls still drop, but
  nothing spends them now.

Part XI §44 is out of date on two points: the thunderstorms and the
second Crossroads Shrine were merged on December 30.

------------------------------------------------------------------------

**End of Working Draft 0.5**\
**Status: PROPOSED / WORKING DOCUMENT --- NOT APPROVED CANON**