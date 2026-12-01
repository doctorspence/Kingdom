# AGENT DECISIONS

*Decisions that shape studio work. Game-design canon still lives in `DESIGN.md` and the area docs, and owner decisions from ChatGPT in `DESIGN_INBOX.md` (Filed). Log a decision here only when it was approved by the owner, or made inside an already-approved task's scope (say which). Proposals and ideas go in `AGENT_CONFLICTS.md` or a handoff, marked `proposal` or `idea, not decided yet`.*

Format:
```
### D-<number>: <title>
- **Date:** YYYY-MM-DD
- **Owner of the decision:** owner / Creative Director (within task <id>) / ...
- **Decision:** ...
- **Reasoning:** ...
- **Systems affected:** ...
- **Recorded in:** <project doc and section, if any>
```

---

### D-001: Set up a multi-agent studio for KINGDOM
- **Date:** 2026-11-27
- **Owner of the decision:** owner (brief pasted in chat)
- **Decision:** Ten Claude Code subagents (Creative Director, Game Designer, Technical Architect on Opus; Gameplay, Character & Animation, World & Level, UI/UX, Technical Artist, QA & Playtest, Integration & Build on Sonnet), coordinated through `AGENT_BOARD.md`, `AGENT_DECISIONS.md`, `AGENT_HANDOFFS.md`, `AGENT_CONFLICTS.md`, with rules in `AGENT_STUDIO.md`.
- **Reasoning:** One team with clear roles, file ownership and independent QA, so parallel sessions stop colliding and work gets checked before it reaches the owner.
- **Systems affected:** how work is done; no game systems.
- **Recorded in:** `AGENT_STUDIO.md`

### D-002: Autonomous development mode
- **Date:** 2026-11-27
- **Owner of the decision:** owner (brief pasted in chat, section 10)
- **Decision:** Once the owner assigns a task, the team carries it through to a tested result without asking at every step. It stops for: changes to established design or direction, progression or balance philosophy, removing features, major rewrites, deleting important assets/data, out-of-scope work, commits/pushes (unless authorised), spending money. Undecided design is proposed and marked `idea, not decided yet`.
- **Reasoning:** Owner wants minimal supervision with clear safety stops.
- **Systems affected:** all studio work.
- **Recorded in:** `AGENT_STUDIO.md` section 11

### D-003: Commits and pushes need the owner's say-so
- **Date:** 2026-11-27
- **Owner of the decision:** owner (brief: "Do not commit or push until the user reviews the setup"; section 10 approval list)
- **Decision:** Studio agents never commit or push on their own. `CLAUDE.md`'s "commit after changes" applies once the owner authorises commits for a piece of work. Integration prepares commit plans.
- **Reasoning:** Several sessions share this working tree; unreviewed commits would mix their work.
- **Systems affected:** git workflow.
- **Recorded in:** `AGENT_STUDIO.md` section 7

### D-004: Highcrown Keep redesign, the seven open questions settled
- **Date:** 2026-11-29
- **Owner of the decision:** Creative Director, on the owner's behalf (owner in chat: "keep going without asking, use other agents if you have a question"). Within the approved Highcrown legacy-dungeon redesign (`docs/highcrown/BRIEF.md`). The owner can overrule any item; each is easy to reverse.
- **Decision:** (1) Aldous Grey moves to the Throne Hall as the final boss, new flag `hc_aldous_throne_killed`; the Great Hall becomes the GreatHallMuster elite fight and its back door a by-hand shortcut from the forecourt side. (2) Throne Hall stays 22.4 x 22.4 m, floor kept clear (wall-side columns, dais 2 m deep or less). (3) Keep top lowered to 78 m (Spire Walk), spire about 108 m. (4) Build the North Ravine. (5) Sewer (R5) and West (R3) routes stay full alternate routes; they may skip Odo, the bailey and the Rule Wall, never the keep. (6) Cell-Block Gate shut at first, opened by the Gaoler's lever (sewer side) or by hand from the experiment side. (7) Lore for the Gaol, the Gaoler ("Brother Crake", suggestion), the Ritual Chamber, the Ossuary relic and the Censor's Papers, as written in the plan; shown through dressing and readable objects only.
- **Reasoning:** reuse existing bosses and code, keep the scope buildable, close the walk-round exploit, keep real alternate routes (the heart of a legacy dungeon) while every route still ends at the keep; lore stays inside existing canon (the Order uses what it condemns).
- **Systems affected:** Highcrown layout, bosses and flags, encounters, lock and lever (K11), dressing and readable objects, the skyline (E4).
- **Recorded in:** `docs/highcrown/MASTER_PLAN.md` section 11 (and sections 2, 3, 4, 6, 7, 10)

### D-005: Aldous Grey stays in the Great Hall (overrules D-004 item 1)
- **Date:** 2026-11-29
- **Owner of the decision:** owner (in chat, answering "move him to the throne room or keep him in the Great Hall?": "Keep him there")
- **Decision:** High Commander Aldous Grey remains the Great Hall boss. He does not move to the Throne Hall; no `hc_aldous_throne_killed` flag, no GreatHallMuster fight replacing him.
- **Reasoning:** owner's choice.
- **Systems affected:** Highcrown stage 9, the Great Hall's exits (the arena can currently be left mid-fight), the Great Hall back door (C28), the Throne Hall's contents and fog.
- **Recorded in:** this entry; the architect updates `docs/highcrown/MASTER_PLAN.md` and `STAGE_REVIEW.md`.

### D-006: Highcrown lore texts go neutral until the owner approves lore (overrules D-004 item 7)
- **Date:** 2026-11-30
- **Owner of the decision:** owner (in chat: "Neutral text for now"), after `WORLD_BIBLE.md` arrived saying crypt lore and the meaning of the green glow are not canon without owner approval.
- **Decision:** the Censor's Papers, the Gaoler's note and the Ossuary relic keep their places as items but carry neutral descriptions (unreadable papers, a page of tallies, a plain "Ossuary Casket"). The Gaoler has no name. The Creative Director's lore text stays in `docs/highcrown/MASTER_PLAN.md` section 11 item 7, marked as a proposal only.
- **Systems affected:** `data/items/materials/item_censors_papers.tres`, `item_gaolers_note.tres`, `item_ossuary_relic.tres`.
