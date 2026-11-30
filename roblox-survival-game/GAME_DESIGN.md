# THE TITHE: Game Design Document (v0.3)

> v0.3: Aurelion is a run of four stages, not a city (see section 2b). v0.2 locked in the owner's decisions (see the "Decisions log" at the bottom). Technical and platform notes are in `RESEARCH.md`.

## 0. The pitch

You wake up as a worker in one of **12 poor Holds** that serve the future-rich capital of **Aurelion**. You work your Hold's job, earn money and try to climb. Every **20 minutes** the capital holds **the Calling**: a forced lottery that picks **2 boys and 2 girls from every Hold** to fight in **the Tithe**, a televised survival arena. Everyone else watches, sponsors and bets on the result. Survive, and you're a **Victor**, with fame, wealth and a way into Aurelion.

**Names:**
- **The Tithe**: the games themselves, and the name of the Roblox experience.
- **The Calling**: the selection ceremony.
- **Champions**: the people picked.
- **The Arena**: where the Tithe takes place. Each arena map has its own name.
- **Aurelion**: the capital.

### Same structure, our own world
We keep the full structure (12 poor regions, a rich capital, a forced lottery, training, ceremonies, rising lifts into an arena, sponsors, victors). We change everything you can *see and say* (names, lore, jobs, art, arena rules) and add systems of our own: climbing into the capital, Hold standings, Pacts between friends, Edicts that change every match, and the Uprising.

---

## 1. Art direction: dark dystopia

- **The Holds** are grim and industrial. Muted greys, browns and rust, with fog, smokestacks, flickering lamps, propaganda screens showing the capital, patched clothes, and rationing queues. Each Hold has one signature accent color, dulled (Ironvale = soot orange, Saltmere = sea-glass green, etc.).
- **Aurelion** is rich in a way that looks *wrong to us but fashionable to them*:
  - **Colors:** clashing acid lime + bubblegum magenta + iridescent oil-slick chrome + mustard, with neon gradients everywhere.
  - **Architecture:** melted, bulbous, organic towers; floating fountains; giant marble statues of citizens' own faces; gold-plated escalators to nowhere; a synthetic garden of glowing fake plants.
  - **Citizens (NPCs):** exaggerated fashion, like towering hair, face jewels, tinted skin and pets in tiny outfits.
  - **Feel:** glamorous, sweet, unsettling. Upbeat music in the capital, silence and wind in the Holds.
- **The Arena** is beautiful nature that has been engineered and is slightly *off* (too-perfect trees, hidden cameras in rocks, hexagon seams in the sky).
- **Seasonal reskins** (Christmas snow, Halloween fog, etc.) apply to the Holds and capital through a `Theme` config: swap lighting, materials and decorations without rebuilding the map.

---

## 2. Places (servers) structure

Roblox lets one game have several **places** (separate worlds), and players can be teleported between them. We use two:

| Place | What's in it | Server type |
|---|---|---|
| **The Realm** (start place) | All 12 Holds (each with its town centre, where its Calling happens) + the rail network | Normal public servers (~30 players) |
| **The Arena** | Aurelion's four stages (Training Facility, Styling Suite, Send-off Stadium, Launch Hall) + the arena map | **Reserved private server**, one per Tithe, created on demand |

**Why the Holds stay together in one place:** if each Hold were its own place, a quiet game would feel empty (two people in a Hold, alone), friends in different Holds couldn't meet, and the Calling couldn't happen everywhere at once. `StreamingEnabled` means a player only loads the area near them, so 12 spread-out Holds don't cost performance. Holds are placed far apart on the map and connected by rail, so they feel separated, which fits the lore. If performance ever needs it, individual Holds can later be split into their own places.

**The trip:**
1. The Calling happens in the Realm server.
2. The Champions are teleported together into a new Arena server. We save their original server's ID first.
3. Training → Styling → the Send-off → the Launch Hall → the Tithe → Victor ceremony all happen there.
4. Everyone is teleported **back to their original Realm server**. If that server is full or has closed, they go to the server with the most of their friends, or a fresh one. Progress is always saved either way.
   - We also set Roblox's *Server Fill* setting to keep a few spare slots per server, so returns usually succeed.

**Many Tithes at once:** every Calling makes a new Arena server, so a big game can have dozens of Tithes running at the same time. A Realm server can start its next Calling while its last Tithe is still finishing.

**Spectating from the Realm:** the Arena server sends live updates (who's left, eliminations, a top-down map with player dots, sponsor drops, highlight cards) to the Realm screens. Players who want to see more can press **"Watch in person"** to teleport into the Arena server as an audience member in the sky-stands (no gameplay effect), and they return the same way.

### 2b. Aurelion: four stages, not a city (v0.3)

Nobody travels to a capital city. Each Hold's Calling happens in its own town centre (in front of its Hold Authority hall). Aurelion is only ever seen as a run of four staged spaces, all in the Arena place:

1. **The Training Facility.** An indoor complex of halls and stations (blades, bows, traps, survival, climbing, sparring ring, assessment chamber). Section 6 still applies.
2. **The Styling Suite.** A glossy dressing hall. Champions who have formed an alliance choose their outfits for the Tithe together (cosmetic, with an alliance colour/emblem). Solo Champions choose alone.
3. **The Send-off.** A stadium packed with rich, garish Aurelian bots cheering and jeering. It's a show to them. Champions parade on a moving platform, take a bow in the spotlight, and their Rating is revealed. Realm spectators see it live.
4. **The Launch Hall.** A dark concrete chamber under the arena. Each Champion stands on their own steel plate in a glass tube, and the plates rise together into the arena for the countdown.

**Alliances, not teams.** Champions can ally (Pacts start allied), but there is only ever **one Victor**. Being drawn with others from your Hold doesn't make you a team, and alliances still break at 4 left.

---

## 3. Scaling: small player counts first, then growing

The game must be fun with **5 players online** and with **5,000**.

| Online players | How it works |
|---|---|
| **Very few (1–20 total)** | Each Realm server runs its own Calling. Empty slots are filled with **bots** (AI Champions with names, Holds and personalities). NPC townsfolk make the Holds feel alive. The arena shrinks to a smaller section when there are fewer Champions. |
| **Medium** | **Pooled Calling:** draws pull from *all* Realm servers at once, so one Tithe mixes real players from several servers. Bots only fill what's left. |
| **Large** | Many Tithes run in parallel with all real players. Bots are disabled except to cover disconnects. |

**Arena size:** the full Tithe = 12 Holds × 4 = **48 Champions**. Minimum Tithe = **12 Champions** (bots top it up).

**Fair-draw cap:** never draw more than ~50% of a Hold's real eligible players in one Calling. So with 3 people in a Hold, at most 2 are drawn. Some players are always left to watch, and nobody gets drawn every single time.

**Bots (we start with them and phase them out as player numbers grow):**
- They behave believably: they loot, hide, fight, form alliances and betray. They have 3 skill levels.
- They're marked subtly (a different nameplate color) so players aren't fooled.
- `Config.BotFill` can be turned down globally as the game grows.

---

## 4. The Calling (selection)

**Forced. No opting out.**

### Slots: 2 boys + 2 girls per Hold
If a Hold doesn't have enough of one gender, slots are filled in this order:
1. The other gender from the **same Hold**
2. The same gender from **another Hold with extra eligible players** (they're "Called on behalf of" the short Hold)
3. A **bot**
4. The slot stays empty, if the fair-draw cap (section 3) would otherwise be broken.

### Who's eligible
Everyone, except:
- Players in their first **10 minutes** (new-player grace)
- Champions just back from a Tithe (they sit out **1 Calling** to recover)
- Victors and Citizens of Aurelion (exempt, but they may volunteer)

### Odds (entries)
| Factor | Effect |
|---|---|
| Base | 1 entry |
| Each Calling you weren't drawn in | +1 (max +5), so everyone gets their turn |
| Unpaid **Debt Marks** (capital loans) | +2 each |
| **Watchlist** (curfew breaking, past fleeing) | +3 |
| **Exemption Seal** (earned, single use) | Skip one Calling |
| Higher rank (Overseer+) | −50% |

### Pacts: playing with friends
Two players (friends or anyone) can form a **Pact** at a Pact Stone in any Hold square. It lasts until broken.
- **Pact Volunteer:** if your Pact partner is drawn, you get a priority option to **volunteer** for a slot of your gender in *your own* Hold. You replace whoever was drawn there, and they're relieved. Normal volunteers can also do this, but Pact partners go first.
- **Bound Fate (Pact Charm):** spend a Pact Charm (earned from jobs or daily quests) before the Calling. If either of you is drawn, the other's entries are **tripled** for their Hold's remaining slots. It isn't a guarantee, but it's a strong pull.
- **In the arena:** Pact partners start on **neighboring lifts** and can see each other on the map. Partners from different Holds can form an alliance from the start. Alliances still break at 4 Champions left, which is the big drama moment for friends.
- **Shared Hold on joining:** joining the game for the first time through a friend's invite offers "Join your friend's Hold" instead of a random Hold.

### The ceremony (~60s, all Holds at once)
1. Bells ring 60s before. Everyone is pulled toward their Hold square (a waypoint appears, and attending gives a small bonus).
2. The Herald (NPC) on a hologram stage draws boys then girls. The camera flips name cards with a spotlight, and each name is announced server-wide.
3. **Volunteer window (10s)** after all names are shown.
4. Champions are walked onto the train and teleported to the Arena server.

### Fleeing (the penalty is death)
If a drawn Champion runs from the square during the ceremony:
1. **Chase cutscene.** Sirens sound and capital **Enforcer drones** and NPC Enforcers chase them for up to 20 seconds. The runner can actually run, and other players can watch.
2. **Caught** (almost always): a cutscene of Enforcers dragging them back. They still go to the Tithe, but with the **Deserter** status: they start with nothing (no starting items), can't receive sponsor gifts for the first 3 minutes, and a "Deserter" tag is shown to everyone.
3. **Not caught in time:** the capital's drones **Recall** them. This is the game's death: a beam of light, then gold particles. They lose all carried Marks, their slot goes to the next draw, and they get **Fugitive** status (+3 entries for the next 3 Callings, Enforcers stop them at checkpoints).
4. **Leaving the game to dodge** counts as fleeing. They get Fugitive status the next time they join.

---

## 5. Timing: the 20-minute cycle

A **Calling every 20 minutes** in each Realm server. Why 20:
- Most Roblox play sessions are 20–40 minutes, so everyone sees at least one Calling per session.
- One Tithe pipeline takes about 18–22 minutes, so a Champion is back home just as the next Calling begins. That's a steady rhythm without back-to-back fatigue.
- Players who just competed are exempt from the next Calling, so they get a full cycle of life-sim time before they can be drawn again.

### One Tithe, from Calling to return (~20 min)
| Step | Time | Notes |
|---|---|---|
| The Calling | 1:00 | In the Realm |
| Teleport + arrival at the Training Center | 0:30 | |
| **Training** | **5:00** | See section 6. If every Champion presses "Ready", it skips ahead |
| **Showcase** | 1:00 | Champions on stage with outfit + pose. Realm spectators cheer (gives starting Favor). Then a brief Rating reveal |
| **The Lifts** | 0:30 | Champions rise on lifts from beneath the arena into the daylight, then a 10s countdown (stepping off early = Recalled) |
| **The Tithe (arena)** | 8–12:00 | Phases in section 7 |
| **Victor ceremony** | 0:45 | The Victor is crowned in the Arena and shown on every Realm screen |
| Teleport home | 0:30 | |

Ceremonies total only about 3 minutes across the whole pipeline. That's enough to feel the structure without making players wait.

### Variety so it never feels the same
- **Edicts:** each Tithe rolls one rule modifier, announced at the Calling. Examples: *Night Tithe*, *No Ranged Weapons*, *Double Sponsors*, *Feast at Dawn* (a big loot event early), *Bloodless Start* (no weapons in the Vault), *Fog*, *Low Gravity*, *Bounty* (the top eliminator is marked on the map).
- **The Grand Tithe:** every 2 hours (on the clock) the Calling is a *Grand Tithe*. It has a bigger reward, a special Edict, Victors may volunteer, and every Hold has an extra slot.
- **Arena maps:** we launch with **one** polished arena. More come one at a time, each with a different biome and gimmick.

---

## 6. Training (5 minutes, meaningful for new *and* veteran players)

The problem: new players need to learn, but veterans get bored. The fix is two tracks, with something that matters *every* time.

**First-time Champions → Recruit track** (guided, automatic for your first 2 Tithes)
1. Movement & sprint/stamina (30s)
2. Melee basics on dummies (60s)
3. Bow basics (60s)
4. Survival: eat, drink, craft a bandage (60s)
5. Short sparring round with a training bot (remaining time)

**Returning Champions → Veteran track** (free choice between stations)
- **Scout Report:** a briefing on *this* Tithe's Edict and the arena's hot zones. It changes every match, so it's worth visiting.
- **Station Challenges:** each station (blades, bows, traps, survival, climbing) has a timed challenge. Your best one gives a **Starting Edge** item for the arena (one per Champion, e.g. a few arrows, a bandage, a rope). This is the main reason veterans still train.
- **Sparring Ring:** non-lethal duels against other Champions. You can size up your enemies, but that also shows them your skills.
- **Private Assessment:** a 30s solo test in front of the capital judges that sets your **Rating (1–12)**, shown publicly at the Showcase. A high rating means more sponsor interest, but you're also a bigger target.

---

## 7. The Tithe (arena gameplay)

**Start:** 48 (or fewer) Champions rise on **lifts** in a ring around the **Vault** (the central loot structure). Then a 10s countdown and a gong.

**Phases:**
1. **The Rush (0–1:30):** the best loot is at the Vault. Fight for it or run.
2. **The Hunt (1:30–5:00):** scavenge caches, craft, ambush, form alliances.
3. **Capital Events (from 2:00):** the **AI Director** (the capital's game masters) triggers hazards and supply drops based on how much "drama" is happening. If nobody's fought in a while, it pushes players together.
4. **The Closing (5:00+):** an **Ash Storm** wall closes in stages.
5. **The Last Stand (≤3 left or 10:00):** the arena shrinks to the Vault ring.

**Win:** the last Champion standing. If the timer runs out: the most health %, then the most eliminations.

**Systems:**
- **Weapons:** knife, sword, spear (throwable), axe, mace, bow with arrow types, sling, trident, traps. No guns.
- **Armor:** cloth, leather, iron, Aurelian (rare).
- **Hunger, thirst, stamina** (arena only, fast). Water sources, forage, campfires (the smoke reveals you).
- **Crafting:** spear, bandage, tonic, traps.
- **Hold perks** (one per Hold, small; see the Holds table in section 8).
- **Alliances:** requests in the arena, and they dissolve automatically at 4 left. Pacts start allied.
- **Sponsor gifts** from spectators arrive by drone parachute, and other Champions can intercept them.
- **Elimination = Recall:** a 5s "falter", then a beam of light and gold particles. A chime plays and the portrait greys out in the sky. No blood or bodies, which keeps the Roblox content label at Moderate.

**Eliminated or not drawn? You're still playing** (see section 9).

### Arena #1 (launch map): "The Hollow"
One perfect map first. A ~600×600 stud bowl valley:
- **Center:** the Vault, a ring of stone pillars around a sunken loot pit, with 48 lifts in a ring.
- **North:** a dense pine forest with fallen-log bridges (stealth, bows).
- **East:** a river and waterfall with caves behind it (the main water source, chokepoints).
- **South:** abandoned ruins from an older Tithe, the best mid-tier loot, vertical climbing.
- **West:** open grass meadow with tall reeds (risky to cross, forage-rich).
- **Edge:** cliff walls with a hidden camera "eye" in the rocks (lore flavor). The Ash Storm rolls in from the rim.

Later maps (one at a time, after launch): frozen lake, sunken city, desert glass flats, clockwork island, fungal caverns.

---

## 8. The Holds & daily life

| Hold | Industry | Job minigame | Champion perk |
|---|---|---|---|
| **Ironvale** | Mines | Timing-click mining, deeper = rarer + cave-in risk | +15% max health |
| **Saltmere** | Fishing | Reel-tension fishing | Fast swim, starts with a net |
| **Thornwood** | Lumber | Chop + direct the fall | Quick barricade |
| **Goldfield** | Grain | Plant/harvest cycle | Hunger drains slower |
| **Emberforge** | Smithing | Forge rhythm game | Repairs gear, sees rarity |
| **Loomhaven** | Textiles | Pattern weaving | Crafts cloak + bandages |
| **Voltspring** | Power | Wire puzzles, tower repair | Shock traps |
| **Glasscliff** | Glass/optics | Glassblowing shapes | Spyglass, marks nearest enemy |
| **Hearthmoor** | Livestock | Herding | Tames one arena creature |
| **Cogsworth** | Machines | Assembly line | Opens locked crates |
| **Mossmarsh** | Medicine | Herb mixing | Healing tonics, poison |
| **Quarrystone** | Stone | Block cutting + crane stacking | Builds walls, climbs faster |

**Daily life:**
- **Marks** (currency) and job levels from jobs
- **Hold Quotas** shared by everyone in the Hold
- **Rations** that depend on the Hold's Standing
- Trade between Holds by rail
- Upgradeable bunkhouses
- A night **curfew** enforced by NPC Enforcers (rare night-only resources make it worth the risk)

**Progression:** Laborer → Foreman → Overseer → Hold Warden → **Citizen of Aurelion**. You can't spawn in Aurelion. You get in by:
- **Winning the Tithe** (instant)
- **Earning Citizenship Papers** (slow grind)
- **Being smuggled in** (risky, temporary)

**Capital player jobs** (Herald, Arena Architect, Patron, Enforcer) come **later**. At launch they're NPCs, and the AI Director runs the arena.

**Victors:** a home on Victor's Terrace in Aurelion, a statue in their Hold, Mentor discounts on sponsor gifts for their Hold, and they may volunteer for Grand Tithes.

---

## 9. Fun when you're NOT drawn

This matters most, because most players are watching in any given Tithe.
1. **The Viewing:** big screens in every Hold square show the live map, eliminations and highlight cards. Players can **cheer** (Favor) and **sponsor** gifts with Marks, with a discount for your own Hold.
2. **Predictions:** pick a winner (earned Marks only), with live odds on the capital board. Payout depends on the odds.
3. **Hold pride:** your Hold's Champions winning gives **everyone** in the Hold rations, cosmetics and Standing. You care even when you're not in it.
4. **Tithe Hour bonus:** jobs pay +25% while a Tithe is running, so it's a good time to grind.
5. **The Pit:** each Hold has a sparring pit (non-lethal duels) to practise for when you *are* drawn. Wins raise a "Pit Rank" shown on your nameplate.
6. **Watch in person:** teleport to the arena sky-stands, then come back.
7. **Pact friends:** watch and sponsor your friend first, or volunteer to join them next time.
8. **Night activities:** curfew sneaking, smuggling runs and rare resources (with risk).

---

## 10. The Uprising (approved)

A server-wide event that happens occasionally and breaks the routine.

- **How it builds:** an **Unrest meter** in each Realm server rises when Holds miss quotas, players break curfew, smugglers succeed, people flee the Calling, or a low-ranked Hold wins the Tithe (hope spreads). It's shown subtly: graffiti appears, posters get torn, NPCs whisper.
- **When it hits 100%** (at most once every ~2 hours): sirens sound and every Hold rises against Aurelion. For 8 minutes everyone in the server (not just Champions) storms the capital. The goal is to capture **3 gates/plazas** while NPC Enforcers and drones defend. You fight with improvised Hold gear: Ironvale pickaxes, Voltspring shock rods, Saltmere nets. It's **non-lethal**: you're stunned and respawn at your Hold.
- **The Holds win:** the next Calling is **cancelled**, everyone gets a big payout and a Rebel badge, and the capital shops are 50% off for an hour (looted). Graffiti stays on Aurelion's walls until the next reset.
- **Aurelion wins:** the next Calling is a *Punishment Calling* with an extra slot per Hold, and unrest resets.
- **Why it's good for the game:**
  - It's the one time *everyone* plays together, including players who are never drawn.
  - It turns the routine into a story.
  - It's great for YouTube/TikTok moments.
  - It works with only a few players, because the Enforcers are NPCs.

---

## 11. Build order (owner's priority: perfect maps first)

1. **Foundation code:** data saving, character creation (name, boy/girl, look), random Hold assignment, config, the two-place teleport system.
2. **The Realm map, polished:**
   - **2a. The 12 Holds,** one at a time, each with a square, a Calling stage, workplaces, bunkhouses and its own look. These are built with code-driven construction so they can be tweaked and re-themed.
   - **2b. The rail network** between Holds. (No Aurelion city: see section 2b.)
3. **The Calling:** timer, draw rules, gender backups, Pacts, volunteering, fleeing chase, cutscenes.
4. **Arena place:** the four Aurelion stages (Training Facility, Styling Suite, Send-off Stadium with bot crowd, Launch Hall with rising plates) and **The Hollow** (polished).
5. **Tithe gameplay:** loot, combat, survival, storm, Recall, bots, AI Director, Edicts.
6. **Spectating & sponsoring** across servers.
7. **Jobs & economy** (12 minigames), progression, Victors.
8. **Uprising** (if approved), seasonal themes, more arena maps, capital player jobs.

---

## Decisions log
| Topic | Decision |
|---|---|
| Game name / name for the games | **The Tithe** |
| Capital | **Aurelion** |
| Champions per Hold | **2 boys + 2 girls**, with backups (section 4) |
| Bots | Use at launch for small player counts, phase out as the game grows |
| Friends | Pacts: priority volunteering, Bound Fate charm, neighboring lifts |
| Opt-out | **None.** Forced draw. Fleeing = chase → Deserter, or Recalled + Fugitive |
| Interval | **20 min** Calling (with the Grand Tithe every 2 h) *(chosen by design; the owner suggested ~30)* |
| Training | **5 min**, Recruit + Veteran tracks |
| Ceremonies | ~1 min each, ~3 min total |
| Arena | Separate reserved-server place. Many Tithes can run at once. Lifts start. One polished map first |
| Holds + capital | One shared place, kept the same except for seasonal themes |
| Art | Dark dystopia. Capital = garish future-rich |
| Capital player jobs | Later (NPCs at launch) |
| Uprising | **Yes**, approved |
| Capital (v0.3) | **Not a city.** Four stages in the Arena place: Training Facility → Styling Suite (alliances pick outfits) → Send-off Stadium (rich bot crowd) → Launch Hall (plates rise into the arena) |
| Where the Calling happens | In each Hold's own town centre, in front of its Hold Authority hall |
| Teams | **None.** Alliances only, one Victor |
| Visual priority | Full effort on what players actually see (town centres, the stages, the arena). Custom texture pack for every main material |
