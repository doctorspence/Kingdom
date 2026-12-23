# KINGDOM content plan

*Written 2026-12-13 from the owner's request in chat: "Kingdom content farm, take over all platforms, multiple channels for different perspectives (an AI game-dev channel vs a normal channel that doesn't talk about AI), be efficient with language models." Nothing here has been posted. Every post goes out only after the owner says yes.*

## 1. The honest version of "content farm"

Platforms now push down mass-produced, look-alike uploads. YouTube removes monetisation for "inauthentic" (repetitive, templated) content, and TikTok and Instagram cut the reach of near-duplicate posts. So the plan is **one footage machine feeding a few channels with different angles**, not dozens of spam accounts. Each post has to stand on its own: a real moment from the game, cut for that platform.

What we already have, which most indie devs don't:
- **Free, unlimited footage.** Godot's movie writer records the live game frame-perfect (no lag, no OBS), and the camera can be scripted (`tests/visual_spots.gd`, the opening cinematic).
- **A finished 70-second cinematic with a narrator** (`docs/INTRO_CINEMATIC.md`).
- **A local narrator voice** (Kokoro, `F:\ai\kokoro\`): free, no per-use cost.
- **ffmpeg** on this PC for cutting, vertical crops and captions.
- **A real story:** a person with no coding experience directing a team of AI agents to build a 3D co-op soulslike. That is a strong hook on its own.

## 2. The channels (start with two, add the third later)

| | **A. KINGDOM (the game)** | **B. The dev channel** | **C. Lore (later)** |
|---|---|---|---|
| Angle | The world and the fights. Never mentions AI. | "I can't code. I'm building a soulslike with a team of 12 AI agents." | Narrated stories of the Tithelands, Highcrown, the Mire. |
| Who it's for | Soulslike and dark-fantasy players: future players and wishlists | Indie devs, AI-curious people, Godot users | Lore fans: the same people as A, later |
| Platforms | YouTube (Shorts + trailers), TikTok, Instagram Reels, X, Bluesky, Reddit, Steam page when ready | YouTube (long devlogs + Shorts), TikTok, X, LinkedIn, Reddit | Start as a playlist on channel A; split off only if it takes off |
| Name | Your existing accounts | New accounts (owner creates them) | none yet |
| Posts | Shorts/Reels/TikToks 4-5 a week, one long video a month | 2 shorts a week + one devlog every 2 weeks | 1 a week once there is enough canon |
| Example posts | "This knight guards the bridge all night" (idle life), a boss parry, the crypt-to-shoulder cinematic, before/after of the Greenwood, rain on Highcrown | "My AI art director rejected this sword 4 times", agent dashboard time-lapse, "what 12 AI agents built in a week", mistakes the AI made | "Who were the White Knights?", "Why the Mire swallowed the abbey" |

Why two first: one more account means more posting work for you. Channel A sells the game; channel B grows fastest right now and points viewers to A. Keep them apart so players who dislike AI never see it on A, and both stay honest: B openly says how the game is made, and A never pretends otherwise if asked.

**Discord** stays the hub both channels point to (the webhook already works). **itch.io** already has a page (`docs/ITCH_PAGE.md`); post devlogs there too. A **Steam page** ($100 one-off, wishlists are what count for launch) is the biggest single step, worth doing as soon as the game has a trailer: your call.

### Platform rules we follow
- AI labels: TikTok and YouTube ask you to label realistic AI-made media. Game footage and a fantasy narrator voice don't need a label, but the dev channel says plainly how things are made anyway. Use the platform's AI toggle whenever an AI voice or AI image is used in a way that could be mistaken for real.
- No re-posting the same clip unchanged across accounts in the same platform.
- Only canon goes in lore posts. Proposals in `WORLD_BIBLE.md` stay unannounced until approved (they could change).
- Never the word "gold": the currency is coins. No names, lore or assets from other games, even as jokes in titles.

## 3. Which model does what (cheapest that does the job)

| Job | Use | Why |
|---|---|---|
| Recording footage, cuts, vertical crops, thumbnails from frames | **No AI**: Godot movie writer + ffmpeg (`tools/content/`) | Free and exact |
| Narration, voice-over | **Kokoro locally** | Free, already set up |
| Subtitles burned into shorts | **Whisper locally** (faster-whisper, to install) | Free, accurate |
| Bulk work: tagging clips, titles x10, hashtags, cutting one devlog into 6 captions, sorting comments | **Claude Haiku** | Cheapest, fast, good enough |
| Captions and hooks per platform, posting calendar, replying drafts | **Claude Sonnet** | Good writing, mid cost |
| Long devlog scripts, monthly strategy review, lore posts checked against canon | **Claude Opus** (rarely) | Best judgement, use 2-4 times a month |
| Brainstorming with you on the go, thumbnails ideas | **ChatGPT** (you already use it; the bridge passes decisions here) | Already paid for |

**Astra:** I'm not sure which tool you mean. If it's Google's Project Astra (the live camera assistant), it isn't needed: nothing in this plan needs it. If you mean another tool by that name, tell me what it does and I'll say where it fits.

Other AI tools worth knowing, only if a need shows up: a video editor with auto-captions such as CapCut (free) for quick hand edits on your phone; a scheduler (Buffer, Metricool or Later) so a week of posts goes out by itself after you approve it.

## 4. The weekly machine

**Track every video on the board:** the Videos tab of the team dashboard (`tools/pipeline/`, 2026-12-23).

1. **Capture (Monday, automatic, no AI):** `tools/content/capture_clip.ps1` records clips from the live game: the cinematic, camera passes over new areas, enemies idling. Each comes out as a 16:9 video for YouTube and a 9:16 vertical one for Shorts/Reels/TikTok.
2. **What's new:** the git log and `HANDOFF.md` say what changed this week; that is the dev channel's story for free.
3. **Write (Haiku/Sonnet):** titles, hooks, captions and hashtags for each clip, per platform, into `content/queue/<week>.md`.
4. **You approve:** read the queue, cross out what you don't like. Nothing goes out without this.
5. **Post:** you post, or a scheduler does it from the approved list.
6. **Learn (monthly, Opus):** which posts did best, what to make more of.

What a week costs: footage and voice are free; text is a few cents with Haiku/Sonnet; one Opus review a month.

## 5. Order of work

1. **Now:** this plan + the clip recorder (done 2026-12-13).
2. Record a starter pack: the cinematic in both shapes, 5-10 short scenic passes (Greenwood, Highcrown rain, the outpost at night).
3. Install Whisper for subtitles; add a captions step to the recorder.
4. Combat clips: the movie writer needs scripted fights (a test scene where the player fights an enemy on a script); that's a small task for the gameplay side. **First version done 2026-12-17:** `tests/content_short.gd` stages a Knights-vs-bandits faction fight in the open world, films it from moving cameras, then the player runs in on an autopilot; `tools/content/make_short.ps1` records it (and the cinematic) straight in portrait 1080x1920; `tools/content/edit_short.ps1` cuts the first Short (`content/queue/2026-W51.md`).
5. Create channel B accounts (you, since account creation needs your sign-in), and set up a scheduler if you want one.
6. Steam page when a 60-90 s trailer exists.

## 6. Decisions waiting on you
- Two channels first (A and B), with lore as a playlist? Or a different split?
- Channel B's name and whether you show your face/voice or use the narrator voice.
- A scheduler (Buffer/Metricool) or posting by hand?
- When to make a Steam page.
