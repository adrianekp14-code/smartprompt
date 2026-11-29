# THE TITHE: Game Design Document (v0.1)

> Working title. Other options: *Crucible of the Holds*, *Aurelion*, *Twelve Holds*.
> This replaces the "plain battle royale" framing in `RESEARCH.md` (sections 2–3). The technical, platform and monetization notes there still apply.

## 0. The pitch

You wake up as a laborer in one of **12 poor Holds** that serve the rich capital city of **Aurelion**. You work a job specific to your Hold, earn money, trade and climb the social ladder. Every **30 minutes** the capital holds **the Tithe**: a lottery in every Hold that picks Champions to fight in **the Crucible**, a televised survival arena. Everyone else watches on giant screens, sponsors their Hold's Champion and bets on the outcome. Win, and you're a **Victor**: you get papers into the capital, fame, and a better life for your entire Hold.

It's two games in one:
1. **A social/role-play life sim** (jobs, economy, climbing from Hold laborer to capital citizen).
2. **A survival arena** (the battle royale part), which interrupts the life sim on a timer and gives every server a regular big moment everyone gathers for.

### What stays the same and what we change
The *structure* stays: poor regions, a rich capital, a lottery, champions, an arena, sponsors, victors. That structure is a premise, and premises aren't owned (Theseus and the Minotaur, *Battle Royale*, *The Running Man* and many others share it). Everything you can *see and say* is ours: names, lore, jobs, the arena rules, art and UI. We also add systems the books never had, like social mobility into the capital, player-run arena design, Hold standings and a live economy. Those systems are what make it play as its own game.

| Source-like idea | Our version |
|---|---|
| 12 districts + Capitol | **12 Holds + Aurelion**, each Hold with its own original industry, job minigame and arena perk |
| The Reaping, yearly | **The Tithe**, every 30 minutes (configurable), run in every server |
| Tributes | **Champions** (or "the Tithed") |
| Tesserae (extra entries for food) | **Debt Marks**: borrow from the capital bank, and each unpaid debt adds an entry |
| Fixed caste forever | **You can climb.** Laborer → Foreman → Overseer → Warden → Citizen of Aurelion |
| Gamemakers (NPC) | **Arena Architects**, real players who reached the top of the capital ladder and trigger hazards live |
| Victor's Village | **Victor's Terrace** in Aurelion: a personal house, plus a Mentor role for your old Hold |
| Arena death | Elimination by **"Recall"**: a beam pulls you out (keeps the Roblox maturity label Moderate at most; see section 11) |

---

## 1. Player journey (first session)

1. **Character creation (30s).** Pick your name (filtered), **boy or girl** (sets body/default outfit and the pronouns the Herald uses), skin tone/hair, or just use your Roblox avatar.
2. **The Assignment.** A wheel spins and you're placed in a **random Hold**. It stays your home Hold (saved), and you can move later (section 6).
3. **Wake-up cutscene.** You spawn in your Hold's bunkhouse. The Hold's foreman NPC gives you your **first job quest**.
4. **First 10 minutes are "Protected."** New players aren't put in the draw until they've played 10 minutes. You learn the loop first.
5. **First Tithe.** Bells ring and everyone gathers in the Hold square. You watch someone get picked (or it's you).
6. **The Crucible plays out on screens.** You sponsor your Hold's Champion and see the reward when they win.
7. **Hook:** "Your Hold climbed from 9th to 6th standing! Rations up 10%." You want to return.

---

## 2. The world

### Aurelion (the capital)
A gleaming city on a plateau above the Holds, connected by a **sky-rail** and a guarded **Grand Gate**. You **can't spawn here.** Only Citizens, Victors and pass-holders may enter. Inside:
- **The Grand Plaza**: a massive screen, the Herald's stage, the Showcase runway.
- **The Exchange**: a bank (loans, Debt Marks), the stock board for Hold standings, the luxury market (cosmetics).
- **The Architects' Hall**: the arena control room (section 8).
- **Victor's Terrace**: Victor homes, trophy halls.
- **The Training Atrium**: where Champions train before the Crucible.
- **The Warden Barracks**: the law-enforcement role (section 7).

### The 12 Holds
The Holds are set in a ring around the plateau and divided by walls, rail lines and checkpoints. Each Hold has:
- A **central square** (Tithe stage, screen, notice board, ration depot)
- **Workplaces** for its industry
- **Bunkhouses** (player homes, upgradeable)
- A **trade post** where it sells to other Holds and the capital

Holds are **not** ranked 1–12 by birth. They are ranked by **Standing**, which changes every Tithe based on Champion performance, quota completion and unrest (section 5).

| # | Hold | Industry / look | Job minigame | Raw goods it produces | Champion arena perk |
|---|---|---|---|---|---|
| 1 | **Ironvale** | Mountain mines, mine carts, lanterns | Timing-click ore mining. Rarer ore sits deeper and is riskier (cave-ins) | Ore, gems | **Hardy**: +15% max health |
| 2 | **Saltmere** | Grey coast, stilt huts, boats | Fishing reel tension minigame, deep-sea runs | Fish, salt, pearls | **Tidecaller**: fast swim, starts with a net (slow trap) |
| 3 | **Thornwood** | Giant forest, sawmills, treehouses | Chop and haul. Fell trees in the correct direction | Lumber, resin | **Woodsman**: axe start, builds a quick barricade |
| 4 | **Goldfield** | Endless wheat, windmills, silos | Plant/harvest cycle, a scarecrow-defense mini event | Grain, bread | **Forager**: hunger drains 40% slower, can spot edible plants |
| 5 | **Emberforge** | Volcanic smithies, lava channels | Forge rhythm game (heat, hammer, quench) | Tools, weapons, armor | **Smith**: repairs gear, sees item rarity glow |
| 6 | **Loomhaven** | Colorful canal town, dye vats | Pattern-matching weaving | Cloth, dyes, outfits | **Tailor**: crafts bandages and a camouflage cloak |
| 7 | **Voltspring** | Storm towers, dams, crackling coils | Wire-connect puzzle, storm-tower repair | Power cells | **Sparkwright**: shock traps, can disable an arena hazard for 10s |
| 8 | **Glasscliff** | Cliffside glassworks, lenses, lighthouses | Glassblowing shape match | Glass, lenses | **Spotter**: spyglass zoom, briefly marks the nearest enemy |
| 9 | **Hearthmoor** | Rolling pastures, barns, herding dogs | Herd animals into pens, milking | Meat, wool, leather | **Beastfriend**: tames one arena creature to fight for you |
| 10 | **Cogsworth** | Steampunk factories, conveyor belts | Assembly line, sorting gears | Machines, drones | **Tinker**: opens locked crates, hacks a sponsor drone |
| 11 | **Mossmarsh** | Swamp villages, herb gardens, bog lights | Herb identification and potion mixing | Medicine, poisons | **Apothecary**: crafts healing tonics and poison blades |
| 12 | **Quarrystone** | Cliff quarries, cranes, stone bridges | Block cutting, crane stacking | Stone, bricks | **Mason**: builds stone walls and climbs cliffs faster |

Perks are **small** (no Hold is a must-pick), and Champions can find gear that copies other perks in the arena.

---

## 3. Jobs & daily life (the life-sim loop)

**Jobs** are short (30–90s) minigames repeated for pay. Each Hold has **one main job** plus 1–2 side jobs (hauling, deliveries and repairs are shared by all Holds).

- **Marks (M)** are the main currency, earned from jobs.
- **Job XP** gives a job level (1–50). Higher levels mean better pay, rarer outputs and rank unlocks.
- **Hold Quota.** Each cycle the capital demands a quota (for example "Ironvale: 400 ore"). Everyone in the Hold contributes. Meeting it raises Standing, and missing it lowers rations and adds unrest.
- **Rations.** Hunger outside the arena is light. Eating keeps a work speed buff, and rations are handed out free at the depot based on Standing.
- **Trade.** Raw goods sell to the Trade Post (NPC price) or to other players at the **Rail Market**. Prices shift with supply. Emberforge needs Ironvale ore, Loomhaven needs Hearthmoor wool, and so on, so trade between Holds happens naturally.
- **Housing.** Upgrade your bunkhouse: cot → room → cottage → (capital) apartment → Victor manor. It's cosmetic and a storage space.
- **Curfew.** At night (in-game day = 12 min), the Hold streets have a curfew. Being out risks a Warden fine, but rare night-only resources spawn. This is player-driven tension.

---

## 4. THE TITHE (selection system)

### Cycle timing (default 30 min, `Config.TitheInterval`)
```
00:00 ─ Work phase (jobs, trade, roam)
24:00 ─ "The bells of Aurelion ring." 1-minute warning, square markers appear
25:00 ─ THE DRAWING (all Holds at once, about 60s)
26:00 ─ Champions transported → SHOWCASE (90s) → TRAINING & RATING (90s)
29:00 ─ THE CRUCIBLE begins (max 12 min, usually 6–10)
       Non-champions: watch, sponsor, predict, AND keep working (work phase restarts at 30:00)
~40:00 ─ VICTOR CEREMONY (server-wide), Standing update, rewards
```
The next draw comes ~30 min after the previous one, so there's always one Crucible per cycle.

### Who gets drawn
- Servers hold **~40–50 players**, which is a good Roblox server size for social games.
- Each Hold sends **1 Champion**, or **2 if the Hold has 4+ eligible players in the server** (max 24 Champions).
- **Gender:** default is **any gender** (two names from the same pool). A config switch `Config.OnePerGender` can draw one boy and one girl per Hold instead, if you prefer that.
- Empty Holds send **NPC Champions** (bots) so the arena is never tiny. Bots are minimum 8 Champions total.

### Entries (your odds)
| Factor | Effect |
|---|---|
| Base | 1 entry |
| Each previous Tithe survived without being drawn | +1 (max +5). Odds build up, so everyone gets a turn |
| **Debt Marks**: each unpaid capital loan | +2 entries |
| Being on the **Warden's Watchlist** (curfew breaking, smuggling) | +3 entries |
| **Exemption Seal** (earned from job level 25, quota MVP, or bought with Marks) | Skip the next Tithe, single use |
| Overseer rank+ | −50% entries |
| Citizen of Aurelion / Victor | **Exempt** (can still volunteer) |
| New player (<10 min), AFK, or opted-in to "Spectator Only" for that cycle | Not eligible (spectator-only costs your Hold a little Standing, so people don't abuse it) |

### The Drawing ceremony
- The **Herald** (NPC, or a player with the Herald role) steps up at every Hold's stage at once. An orb lottery spins and the name card flips.
- The camera cuts to the chosen player with a spotlight. Their name, Hold and Hold standing are shown server-wide.
- **Volunteer window (10s):** any eligible player in the same Hold can press **"I Volunteer"** to take their place. Volunteers get **+50% Laurels** if they win and a "Volunteer" title. Friends can save each other.
- Unwilling or disconnected Champions are swapped for the next draw automatically.

### Showcase & Training (pre-arena)
- **Showcase (90s):** Champions ride a float down Aurelion's Grand Plaza runway. They pick an outfit (Loomhaven-made outfits are cosmetic flex) and a pose/emote. Spectators **"Cheer"** (free, one per player), which gives starting **Favor**.
- **Training (90s):** an atrium with weapon racks and target dummies. A short **skills trial** (hit targets, a mini obstacle) gives a **Rating 1–10**. This is shown on screens and moves odds and sponsor interest.
- Rating + Cheers = **starting Favor**. Favor makes sponsor gifts cheaper for that Champion.

---

## 5. THE CRUCIBLE (arena)

### Format
- A separate arena zone on the **same server** (far below the map, or behind the "Crucible Dome"), so all players can watch live on screens and through a spectator cam. No teleport wait.
- **Map rotation** (the Architects vote or it's random): Shattered Forest, Sunken City, Frost Peaks, Glass Desert, Clockwork Ruins, Fungal Caverns.
- **Start:** Champions rise on **launch discs** in a ring around the **Vault** (the central loot structure). A 10s countdown follows. Stepping off early = stunned for 5s and shocked (non-lethal, but embarrassing).
- **Phases:**
  1. **The Rush** (0–1:30). The Vault holds the best loot. Run in or flee.
  2. **The Hunt** (1:30–5:00). Scavenge caches, craft, ambush.
  3. **Architect Events** (from 2:00). Hazards, supply drops.
  4. **The Closing** (5:00+). A wall of **Ash Storm** closes in stages.
  5. **The Last Stand** (≤3 left or 10:00). Arena shrinks to the Vault ring, final showdown.
- **Win:** the last Champion standing. If the timer runs out: the most health %, then the most eliminations.

### Combat & survival
- **Weapons:** knife, sword, spear (throwable), axe, mace, bow + arrow types (normal, fire, rope), sling, trident, throwing stars, traps. No guns: this keeps it a classic arena feel.
- **Armor:** cloth / leather / iron / Aurelian (rare).
- **Arena survival:** Hunger + Thirst (fast in arena), Stamina for sprint/climb. Water sources, forage, and cooking at campfires (smoke gives away your position).
- **Crafting:** stick + stone → spear, cloth → bandage, herbs → tonic, wire + cell → shock trap.
- **Alliances:** send an "Alliance" request. Allies see each other's location and can't damage each other. **At 4 Champions left all alliances dissolve automatically** (a betrayal moment).
- **Hold Perks** apply (section 2).

### Elimination (keeps the label at Moderate)
When downed, a Champion gets a 5s "falter" (allies can't revive, but it allows a last word or emote). Then **a beam of light Recalls them**: they dissolve into gold particles. No blood or bodies. A **"Recall chime"** plays server-wide and their portrait greys out in the sky. Recalled Champions return to their Hold with participation Marks and Laurels.

### Sponsors (spectator interaction)
Everyone watching can spend **Marks** on gifts for any Champion (their own Hold gets a 20% discount):
- Small gifts: water, bread, bandage, arrows
- Medium: tonic, armor piece, map ping of nearest cache
- Large (pooled by multiple players): rare weapon, fire-proof cloak

Gifts arrive by **drone parachute** after a 10s delay (it can be intercepted). Cost rises each gift so wealthy players can't dominate. **Victors from your Hold act as Mentors**: they send gifts at a discount and can send a one-line text "tip" pinned on the Champion's HUD.

### Predictions
Spectators can **predict** the winner with earned Marks only (never Robux-bought currency, to stay clear of gambling rules). Correct predictions pay out on the odds. Odds are shown on the capital board.

---

## 6. Progression: climbing to the capital

```
Laborer (spawn)  →  Foreman  →  Overseer  →  Warden of the Hold  →  CITIZEN OF AURELION  →  Capital roles
```

| Rank | Requirements (tunable) | Unlocks |
|---|---|---|
| **Laborer** | Start | Main job, bunk |
| **Foreman** | Job lvl 10, 2,000 M lifetime | Side jobs, room upgrade, can start Quota drives |
| **Overseer** | Job lvl 25, 3 quota MVPs | −50% Tithe entries, Rail Pass (visit other Holds), Exemption Seals cheaper |
| **Warden of the Hold** (1 per Hold per server: highest reputation, or elected by vote) | Overseer + highest Hold reputation | Sets the Hold's trade tax, gives out ration bonuses, "speaks" at the Tithe |
| **Citizen of Aurelion** | **Path A:** win the Crucible (instant Victor + Citizenship). **Path B:** buy Citizenship Papers (50,000 M + Overseer rank + clean record). **Path C:** smuggle in (risky quest, temporary) | Capital access, Tithe exempt, capital jobs, apartment |
| **Capital roles** | Citizen | See below |

**Capital jobs/roles (players fill them):**
- **Herald.** Hosts the Drawing and Victor ceremony on the big stage, with a mic and a script prompt. Players love this.
- **Arena Architect.** Picks the arena map and spends an **Event Budget** to trigger hazards live (section 8). Max 2 per server.
- **Patron.** A rich sponsor. Gets bulk gift discounts and runs "Patron sponsorship contracts" with Champions (pay out if they place top 3).
- **Warden (enforcer).** Patrols the Holds, fines curfew breakers and catches smugglers. Earns from fines. They're the "cops" in this cops-and-robbers layer.
- **Merchant.** Runs a capital stall and resells Hold goods at a markup.
- **Stylist.** Designs Showcase outfits for Champions (using Loomhaven cloth).

**Victors** live on Victor's Terrace and get a permanent title, a statue in their home Hold's square (the top 3 Victors per Hold), and the **Mentor** role. They can still **volunteer** for "All-Victor Crucibles" (a special event every few hours).

**Moving Holds:** an Overseer can buy a **Transfer Permit** to switch home Hold (with a cooldown). Players chase better-standing Holds, or loyal ones stay to lift theirs.

**Rank decay (optional):** Citizens with a lot of debt or Warden offences can be **Exiled** back to a Hold. This keeps the capital meaningful.

---

## 7. Hold Standing, unrest & the Uprising

### Hold Standing (server-level and global)
After each Tithe, every Hold gets points:
- Champion placement (win = big; top 3 = medium)
- Quota completion
- Total Marks earned that cycle
- Minus unrest

Rank 1–12 is shown on the Aurelion board. Higher Standing gives bigger ration drops, better trade prices and cosmetic upgrades to the Hold (banners, lights, a fountain). A **global weekly leaderboard** across all servers also crowns the "Hold of the Week", which gives a badge and a cosmetic for all its members. This creates loyalty: "I'm Saltmere for life."

### Unrest (server-wide meter)
It rises when Holds miss quotas, players break curfew, smugglers succeed, or a low-Standing Hold wins the Crucible (the underdog sparks hope). Wardens lower it by catching rule-breakers.

### The Uprising (event, when unrest hits 100%)
- A server-wide event: **the Holds vs Aurelion.**
- Hold players try to capture **3 capital gates** (capture points, using tools from their jobs as non-lethal "stun" gear). Capital Wardens and Citizens defend.
- **The Holds win:** the next Tithe is cancelled, every Hold player gets a large payout and a Rebel badge, and capital prices drop for an hour.
- **Aurelion wins:** the next Tithe draws +1 Champion per Hold, and Wardens get bonuses.
- It resets unrest. At most once every ~2 hours.

---

## 8. Arena Architects (player-run game masters)

Architects sit in the **Architects' Hall** with an overview camera and a control panel:
- **Budget:** 100 "Spark" per Crucible. Hazards cost Spark and have cooldowns. They can't target a single player until ≤6 remain (this prevents griefing).
- **Hazard catalog:** wildfire line, flash flood, fog bank, meteor shower (telegraphed circles), **creature packs** (our own: *Glassbacks*, *Bog Hounds*, *Ember Wasps*), earthquake (collapses a bridge), a night-fall blackout, a **Feast** (a giant table of loot at the Vault, which lures players together), and a gravity shift.
- **Rewards:** Architects are scored on "**Drama**": lead changes, close fights, how many spectators watched. High-drama Architects earn more and climb the Architect leaderboard.
- If there's no player Architect, an **AI Director** (server script) runs a balanced event schedule.

---

## 9. Social & extra modes

- **Parties/friends:** friends join the same server. You can't choose the same Hold unless one of you has a Transfer Permit (a reason to progress).
- **Private servers:** custom Tithe interval (5–60 min), Crucible-only mode, roleplay-only mode.
- **Special Crucibles (rotate every few hours):** *All-Victor Crucible*, *Duo Crucible* (2 per Hold fight as a team), *Blackout Crucible* (night, bows only), *Capital Exhibition* (Citizens volunteer for glory).
- **Seasons ("Eras"):** each Era adds an arena map, a hazard pack, Hold cosmetics and a lore chapter (the history of Aurelion told through notice boards).
- **Badges:** First Tithe, Volunteered, Victor, Recalled 10 Champions, Climbed to Citizen, Led an Uprising, Hold of the Week.

---

## 10. Economy & monetization

**Currencies**
- **Marks** (earned only, the main economy)
- **Laurels** (prestige from the arena; cosmetic unlocks and a Victor shop)
- **Robux** (cosmetics/passes only)

**Robux products (fair play)**
- Cosmetics: outfits, Showcase poses, Recall effects (your dissolve color), Hold-themed trails, bunkhouse furniture, sponsor drone skins
- **VIP Pass:** +20% Marks, a VIP chat tag, one free Exemption Seal per day *(consider removing this if it feels pay-to-avoid; decide later)*
- **Era Pass:** a season track of cosmetics and quests
- Private servers
- **Never sold:** weapons, stats, Tithe immunity at scale, or prediction currency.

---

## 11. Content & safety notes (for Roblox)

- **The Recall** system (light beam, particles, no bodies or blood) plus "stun, not kill" in the Uprising. Expected content label: **Moderate** (fighting weapons, no realistic death). Answer the maturity questionnaire honestly.
- Lore wording: Champions are "Recalled" and "exiled from the arena", not killed. The Herald's lines avoid gore.
- Herald/player-name text goes through `TextService:FilterStringAsync`, and the Herald mic uses Roblox voice/chat rules.
- The Warden role needs anti-griefing: a fine cap, a cooldown on the same target, and a report button.

---

## 12. Technical plan (changes vs `RESEARCH.md`)

**One place, one server, ~45 players.** The arena lives in the same server so everyone watches live. Use `StreamingEnabled` with streaming regions for Holds, the capital and the arena. Later the arena can move to a reserved server if performance needs it, with spectators watching through a "broadcast" of replicated positions.

**Services (server):**
```
CharacterService    -- creation, gender, appearance, Hold assignment
HoldService         -- 12 Holds, membership, Standing, quotas, rations
JobService          -- job minigame validation, payouts, job XP
EconomyService      -- Marks, Laurels, trade post prices, Rail Market, loans/Debt Marks
ProgressionService  -- ranks, citizenship, roles, permits, exile
TitheService        -- cycle clock, entries, drawing, volunteering, substitutes, bots
ShowcaseService     -- parade, cheers, training trial, rating, Favor
CrucibleService     -- arena round state machine, loot, zone, elimination/Recall, win
CombatService       -- weapons, hit validation, armor, statuses
SponsorService      -- gifts, drones, mentor tips, predictions
ArchitectService    -- hazard budget, catalog, AI director fallback
WardenService       -- curfew, fines, watchlist, smuggling
UnrestService       -- unrest meter, Uprising event
DataService         -- ProfileStore/DataStore persistence (session-locked)
LeaderboardService  -- global Hold of the Week, Victors, Architects (OrderedDataStore + MemoryStore)
```
**Client controllers:** HUD, job minigame UIs, Tithe cinematic camera, Showcase camera, spectator/broadcast cam, sponsor shop UI, Architect panel, map/compass, mobile controls.

**Saved per player:** name, gender, appearance, home Hold, rank, job levels, Marks, Laurels, debts, inventory, house, titles/badges, stats (Tithes drawn, wins, Recalls, volunteers), Watchlist strikes.

---

## 13. Build roadmap

| Phase | Deliverable | Playable result |
|---|---|---|
| **P1 Core loop** | Character creation, random Hold assignment, 12 graybox Holds + capital + arena, Tithe clock + Drawing + volunteering, basic Crucible (melee + bow, Vault loot, storm, Recall), spectator screens | You can play the whole 30-min cycle |
| **P2 Life sim** | 12 job minigames (simple versions first), Marks, Trade Post, rations, quotas, Hold Standing board | Reason to stay between Tithes |
| **P3 Arena depth** | Hold perks, crafting, hunger/thirst, alliances, sponsors + drones, Showcase + Training rating, predictions | The arena feels like the real thing |
| **P4 Progression** | Ranks, Citizenship (3 paths), capital access, Victor's Terrace, Mentors, Transfer Permits, saving | Long-term goals |
| **P5 Player roles** | Herald, Architect (+ AI Director), Warden, Patron, Merchant, Stylist | Player-driven drama |
| **P6 Events** | Unrest + Uprising, special Crucibles, global Hold of the Week | Server-wide moments |
| **P7 Polish & launch** | Art pass per Hold, sounds, Herald voice lines, monetization, badges, tutorial, maturity questionnaire | Publish |

---

## 14. Open questions for you

1. **Name:** "The Tithe", "Crucible of the Holds", "Aurelion", or your own?
2. **Champions per Hold:** 1, or 2 when there are enough players? Any gender, or one boy and one girl?
3. **Tithe interval:** 30 min default. Want 20 or 15 for faster action?
4. **Can people opt out of being drawn** (with a Standing penalty), or is it forced like the source?
5. **Art style:** stylized/cartoony (bigger audience) or darker and more realistic?
6. **Player roles:** should capital players (Architects, Wardens) be in from the start, or added after launch?
7. Is the **Uprising** event something you want, or should the capital always stay in charge?
