# Roblox Survival Arena Game: Research & Prep Brief

> **Update:** the game concept is now in `GAME_DESIGN.md` (Holds + capital + the Tithe). Sections 2–3 here are superseded; the technical and platform notes still apply.

The goal is a Roblox **"survival games"** experience: a last-one-standing arena match with a lobby, a timed start, a central loot cache, scavenging, a shrinking or hostile arena, and a single winner. The dystopian-televised-contest *genre* is fair game. The specific franchise is not. Everything below is written so we build an **original** game that fits a well-established genre (Minecraft "Survival Games", Roblox "Survival Games", Fortnite/PUBG battle royales). It is not a reskin.

---

## 1. Legal / originality guardrails (read first)

Game mechanics can't be copyrighted. Names, characters, story, logos, art, music and distinctive expression can. Trademarks also cover titles and branding, and Roblox moderation acts on IP complaints (DMCA takedowns can delete a game).

**Free to use (genre conventions):**
- A last-one-standing free-for-all with a large player count
- A countdown start on pedestals or launch pads around a central loot pile
- Scavenging, crafting, hunger/thirst and stamina
- Environmental hazards controlled by the "game master", plus a shrinking safe zone
- Supply drops, sponsors and spectators who can help players
- A lobby hub, a spectator mode after elimination, and seasons

**Do NOT use:**
- "Hunger Games", "Panem", "District 1–12", "Capitol", "Mockingjay", "Tribute(s)" used as a branded term, "Reaping", "Cornucopia", "Gamemaker"
- Character names (Katniss, Peeta, Snow, etc.), the mockingjay pin or bird logo, the three-finger salute, the four-note whistle
- Film visuals and costumes, recreated arena designs (the clock arena, for example), soundtrack, fonts and posters
- Marketing that says "Hunger Games but on Roblox". Pick our own keywords ("survival games", "battle royale", "arena").

Rule of thumb: if a fan would recognize the *franchise* (rather than the *genre*) from a screenshot or a term, change it.

---

## 2. Original concept options (pick one later)

| # | Working title | Premise | Our versions of the genre beats |
|---|---|---|---|
| A | **"The Trials of Aether"** | Sky-islands from a floating empire send "Champions" to a storm-wrapped island. | Pods descend from airships. The central cache is the "Spire". The shrinking zone is the "Tempest" storm wall. Sponsors are "Patrons". |
| B | **"Last Signal"** | A sci-fi reality show broadcast across a colony network. Contestants are "Contenders". | Drop pods. The central cache is "the Core". Hazards are drone strikes and sector lockdowns. Viewers vote on events. |
| C | **"Wildlands Rumble"** (younger, cartoony) | Animal clans compete for a golden acorn in an enchanted forest. | Logs are the launch pads. The central cache is a giant tree stump. Hazards are thorny vines closing in. Lighter tone, so a Minimal/Mild maturity label. |

Option C has the widest Roblox audience (younger players, Mild label). Options A and B fit a more "serious" tone at a Moderate label. Districts become **Factions/Houses**: picked in the lobby, cosmetic only, with team-color identity and faction leaderboards. This keeps the "you represent a group" feeling without copying.

---

## 3. Core match flow (state machine)

```
LOBBY / INTERMISSION (30–60s, min players check)
  → SELECTION (faction/kit pick, map vote)          ~15s
  → TELEPORT to pedestals, FROZEN countdown          10s  (leaving early = elimination/stun)
  → BLOODBATH phase at central cache                 ~0–2 min
  → SCAVENGE phase (chests across map, crafting)     ~2–8 min
  → EVENTS (game-master hazards, supply drops)        timed
  → SHRINK phase (zone closes in stages)             ~8–14 min
  → FINALE / DEATHMATCH (tiny arena, all revealed)   ~14+ min
  → VICTORY (winner podium, rewards, replay cam)     ~10s
  → CLEANUP (reset map, regenerate loot) → LOBBY
```

Eliminated players go to **spectator mode** (free cam + follow-cam) and can act as **Patrons**: they spend a spectator currency to send small gifts or vote on the next hazard. This keeps people in the server and is a key retention trick.

Target settings: 12–24 players per server (Roblox `MaxPlayers`), 10–15 minute matches, 0–2 minutes of downtime between rounds.

---

## 4. Systems to build (feature list)

**Must-have (MVP)**
1. **Round manager.** Server-authoritative state machine (above), with replicated state through attributes or a `RemoteEvent`.
2. **Lobby.** Spawn area, countdown UI, player-count gate, AFK detection.
3. **Pedestal start.** Freeze with an anchored HumanoidRootPart or WalkSpeed 0 until "GO". Stepping off early triggers a penalty.
4. **Loot system.** Chests with tiered loot tables (common/rare/epic) using weighted random rolls. The central cache gets the high tier. Chests refill once mid-match.
5. **Combat.** Melee (sword, axe, spear) and ranged (bow, throwables) as `Tool`s. Server-side hit validation, plus damage, armor and health.
6. **Survival meters.** Hunger (food drains slowly, and starving deals tick damage) and stamina for sprinting. Keep this light so it isn't tedious.
7. **Shrinking zone.** A cylinder or storm wall that shrinks in stages and damages players outside it every tick.
8. **Elimination & spectate.** Death leads to a kill feed, a "N remaining" counter, and spectator cam.
9. **Win condition.** One player left alive (or the highest damage dealt after a time cap), followed by a podium.
10. **Map reset.** Clone the map from `ServerStorage` each round, or regenerate chests.

**Should-have**
- Supply drops (announced on the map, top-tier loot, everyone races to them)
- Game-master events: fog, wildfire, flood rising, lava, wild creatures, night with reduced vision, "feast" event at the center
- Crafting (sticks + stone → spear, bandage from cloth)
- Map voting between two or three arenas (forest, desert ruins, frozen tundra, island archipelago)
- Kill/assist tracking, damage indicators, minimap/compass
- Persistent stats: wins, kills, matches, levels/XP (DataStoreService)
- Leaderboards (OrderedDataStore, global and per faction)

**Nice-to-have / live ops**
- Cosmetics shop (skins, trails, emotes, pedestal and victory effects)
- Battle pass / seasons, daily quests
- Duos/teams mode, alliance system with betrayal, private servers
- Patron/spectator gifting economy
- Replay of the winning kill

---

## 5. Roblox technical architecture

**Recommended tooling:** Rojo + VS Code (or Studio's built-in Luau file sync once it ships; it was on the 2026 roadmap). Use Git for version control, strict-mode Luau typing (`--!strict`) and Wally for packages.

**Folder layout (Rojo project):**
```
src/
  ServerScriptService/
    Main.server.luau           -- boots services
    Services/
      RoundService.luau        -- state machine
      LootService.luau         -- chest spawning & loot tables
      CombatService.luau       -- damage, hit validation
      ZoneService.luau         -- shrinking storm
      EventService.luau        -- game-master hazards & supply drops
      DataService.luau         -- DataStore load/save (session locking)
      StatsService.luau        -- kills, wins, leaderboards
  ReplicatedStorage/
    Shared/
      Config.luau              -- timings, player counts, damage numbers
      LootTables.luau
      ItemDefinitions.luau
      Remotes.luau             -- RemoteEvent/Function registry
    Assets/ (Tools, VFX, sounds)
  StarterPlayer/StarterPlayerScripts/
    Controllers/
      UIController.luau        -- HUD, countdown, kill feed
      SpectateController.luau
      ZoneVisualController.luau
      InputController.luau     -- PC / mobile / console
  ServerStorage/
    Maps/ (Forest, Desert, ...)
```

**Key Roblox APIs/services:**
- `Players`, `RunService`, `ReplicatedStorage`, `ServerStorage`, `TweenService`, `Debris`, `CollectionService` (tag chests/hazards)
- `DataStoreService` (with `UpdateAsync` + session lock) for progress, or the community ProfileStore module
- `MemoryStoreService` + `TeleportService` (`ReserveServer`) for a separate lobby place → match place with matchmaking queues
- `MarketplaceService` (Game Passes, Developer Products, `ProcessReceipt` done correctly)
- `TextChatService`, `SocialService`, `BadgeService`, `AnalyticsService` (funnel and economy events)
- `Workspace:Raycast`, `Workspace:GetPartBoundsInRadius` for hit detection
- `StreamingEnabled` for large maps (this matters on mobile)

**Server authority / anti-exploit (non-negotiable):**
- The client never decides damage, loot or kills. It sends *intent* ("I swung", "I opened chest X"), and the server validates distance, cooldowns, line of sight and ownership.
- Rate-limit every RemoteEvent and type-check every argument.
- Do sanity checks on movement speed and teleport distances. Never trust client-side positions for critical logic.
- Keep loot tables and item stats server-side (ServerStorage). Only replicate what's needed.

**Performance:** target mobile (over 50% of Roblox players). Keep part counts low, use mesh parts and LOD, limit particles, pool projectiles, and avoid per-frame server loops (use `Heartbeat` with throttling).

**Two-place structure (scales well):**
1. **Lobby place:** shop, stats, queue, cosmetics, tutorial.
2. **Arena place:** reserved servers per match, teleported from the lobby in groups.

The MVP can start as a single place (lobby and arena in one server), which is what Roblox's own Battle Royale kit and tutorial do.

---

## 6. Platform rules that affect design

- **Content maturity questionnaire** (required to publish). Violence is rated on intensity (mild/moderate/strong) and frequency. Realistic injury or death, even once, pushes the label to Moderate or Strong. Strong violence is limited to verified 17+ users. Minimal/Mild labels reach the widest (younger) audience.
  - **Design implication:** use no blood, have players "poof" into particles or get "teleported out" on elimination, and use a stylized look. This keeps the label Mild or Moderate and the audience large. Avoid themes that read as children being killed. Framing it as a "game show", "trial" or "contest" with knockouts helps.
- Roblox Community Standards apply on top of the label, so excessive or realistic violence can be moderated regardless.
- Monetization rules: no paid random items unless you disclose the odds (loot box rules), and no pay-to-win that breaks fairness (allowed, but players punish it in reviews).

---

## 7. Monetization ideas (fair-play friendly)

- Cosmetic skins, weapon skins, kill effects, victory dances, pedestal effects
- A season/battle pass (cosmetic tiers, quests)
- VIP Game Pass: chat tag, a bonus XP multiplier, and private-server perks (a gameplay edge is not recommended)
- Spectator "Patron credits" as a Developer Product: gifts are small (bandage, apple), so they can't decide matches
- Private servers for friend groups and YouTubers (a big growth driver for this genre)

---

## 8. Lessons from successful games in the genre

- **Short downtime wins.** Players leave if they wait more than 60 seconds. Keep intermission short and make spectating fun.
- **The opening fight is the hook.** Reward risk at the center, but make sure there's a safe-scavenge strategy too.
- **Make maps readable.** Use landmarks, a compass and a few distinct biomes. Players should learn the map in 3–5 matches.
- **Comebacks and drama.** Supply drops, final-circle "feast" events and a dramatic announcer/voice create moments that clip well (good for TikTok and YouTube growth).
- **Mobile controls first.** Use big buttons, auto-aim assist for bows, and contextual "open chest" prompts (`ProximityPrompt`).
- **Social features.** Party up in the lobby, a teams mode, and spectating friends.
- **Make the first match feel good.** Bot fillers when the server is low, or a smaller first map, so new players don't sit in empty lobbies.

---

## 9. Build roadmap (proposed)

| Milestone | Contents | Est. effort |
|---|---|---|
| **M0 Setup** | Rojo project, folder structure, config, remotes, Git | 0.5 day |
| **M1 Graybox loop** | Lobby → pedestals → countdown → FFA → last alive wins → reset, on a blocky test map | 1–2 days |
| **M2 Loot & combat** | Chests, loot tables, 4–6 weapons, armor, health/hunger, server validation | 2–3 days |
| **M3 Zone & events** | Shrinking storm, supply drops, 2–3 hazards, deathmatch finale | 1–2 days |
| **M4 UI/UX** | HUD, kill feed, spectate, minimap, victory screen, mobile controls | 2 days |
| **M5 Persistence** | DataStore stats, levels, leaderboards, badges | 1 day |
| **M6 Art pass** | First real map, themed lobby, sounds, VFX, announcer | ongoing |
| **M7 Monetization & live ops** | Shop, cosmetics, pass, analytics | 2+ days |
| **M8 Publish** | Maturity questionnaire, thumbnails/icon, playtests, soft launch | 1 day |

What I can deliver from here: all the Luau code (as a Rojo project you sync into Studio), configs, UI built in code, and graybox map generation scripts. **You** will need Roblox Studio on your computer to sync, playtest and publish. 3D art and maps can start graybox from my scripts and be upgraded later with Toolbox or Creator Store assets, or with your own builds.

---

## 10. Decisions needed from you before we start building

1. **Theme/tone.** Pick option A, B, C (section 2) or your own idea, and the target audience age (this affects the maturity label).
2. **Player count per server** (12, 16 or 24) and match length.
3. **Solo only, or solo + duos/teams?**
4. **Combat style.** Melee + bows only (classic survival-games feel), or add guns?
5. **Hunger/thirst meters:** yes or no?
6. **Single place (simpler) or lobby + arena places (scales better)?**
7. **Workflow.** Can you install Rojo + VS Code, or do you want plain scripts to paste into Studio?
8. **Monetization:** day one, or later?

---

## Sources
- [Roblox Creator Docs: Battle Royale kit](https://create.roblox.com/docs/resources/battle-royale)
- [Roblox Education: Create a Battle Royale series](https://create.roblox.com/docs/education/battle-royale-series/landing)
- [Roblox Battle Royale tutorial: project setup](https://create.roblox.com/docs/education/battle-royale-series/project-setup)
- [Packt: Coding Roblox Games Made Easy, round system chapter](https://packtpub.com/en-eg/product/coding-roblox-games-made-easy-9781800561991/chapter/chapter-6-creating-a-battle-royale-game-8/section/setting-up-the-round-system-ch08lvl1sec38)
- [Roblox Creator Docs: Content Maturity](https://create.roblox.com/docs/production/promotion/content-maturity)
- [Roblox Creator Docs: Experience Guidelines](https://create.roblox.com/docs/production/promotion/experience-guidelines)
- [Roblox Help: Content Maturity Labels](https://en.help.roblox.com/hc/articles/8862768451604)
- [DevForum: Creator Roadmap 2026 Spring Update](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473)
- [DevForum: RDC26, What We Announced](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880)
