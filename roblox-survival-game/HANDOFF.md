# HANDOFF: The Tithe (Roblox)

This is for the next Claude chat taking over this project. Read it first, then `GAME_DESIGN.md` (v0.3), `README.md` and `RESEARCH.md`.

- **Repo:** `adrianekp14-code/smartprompt`. The project lives in `roblox-survival-game/`.
- **Branch:** `ccr-47a938ab-ip757y`. All work so far is on this branch and has not been merged anywhere.
- **Studio:** I never had a live Roblox Studio connection. Everything was checked offline with a Roblox API mock and a home-made software renderer (see section 6). **Nothing has been run in real Studio yet.**
- **⚠️ = I'm not sure.** I've marked anything I'm unsure about this way.

---

## 1. The owner's standing rules (from the very first brief)

1. **The server decides everything.** Clients only send what they want to do. Every remote is type-checked and rate-limited.
2. **Use `--!strict` Luau** everywhere in `src/`.
3. **Mobile-friendly:** large touch targets, UI that scales, StreamingEnabled, and budgets on lights and particles.
4. **Original names only.** No Hunger Games names or terms: no "District", "Tribute", "Capitol", "Reaping", "Games" and so on. Our terms are:
   - Hold (the 12 poor regions)
   - Aurelion (the capital)
   - The Calling (the draw)
   - Champions (those drawn)
   - The Tithe (the games, and the game's name)
   - Victor (the winner)
   - Recall (elimination)
   - Pacts (friends who enter together)
   - The Uprising (the revolt event)
5. **Commit and push to the branch as you go.**
6. **Build order:** maps perfect first, then systems (see `GAME_DESIGN.md` section 11).

---

## 2. Decisions the owner made, and why

These come from the owner's chat messages. The v0.2 rows in the `GAME_DESIGN.md` decisions log were agreed with the owner before my session (⚠️ I only have the doc's word that each was the owner's choice).

| Decision | Why / owner's words |
|---|---|
| **Visible things get full effort; unseen detail gets none** | "you dont need to focus on anything but the actually capital... id rather you put full effort into the visible portions rather than something that wont be seen" |
| **The capital is not a city. It is four stages** in the Arena place: Training Facility → Styling Suite → Send-off Stadium → Launch Hall | Owner: Callings happen at each Hold's own centre, so nobody travels to a capital city. "the capital should just be maybe a couple of stages rather than a city" |
| **The Calling happens in each Hold's own town centre**, in front of its Hold Authority hall | Same message |
| **Training stage** is inside a facility | "a training stage where your inside a facility for training" |
| **Styling stage:** your alliance picks its outfits for the games together | Owner's description |
| **Send-off:** a stadium full of rich, wealthy bots cheering, because it's a show to them | Owner's description |
| **Launch:** each Champion stands on their own plate and is raised into the arena | Owner's description |
| **Alliances, not teams.** Only one winner | "it isnt actual teams, its more like alliances. so in the end theres only one winner, not everyone who was selected from the district" |
| **Repeatable structures** (prefabs), because a dystopia's buildings are all alike | "you can create structures that you can repeat and copy since its a dystopian world and structures are generally similar" |
| **Neat geometry:** no micro offsets, no messy fences | "the fences arent neat, but they are constant micro displacements and the same thing on the buildings" |
| **Real textures, not coloured baseplates.** Claude generates the texture pack; the owner uploads it | Owner picked "I make a texture pack (Recommended)" |
| **A big reusable asset library**: ~50 variants each of trees, bushes, plants, garbage, rocks, clutter, used everywhere | "i dont want you to work on detail again and again, instead you can reuse the things" |
| **Capital look must follow real-world references, not neon** | "its way too neon. search up reference images of everything to make it properly" |
| More dystopian Holds | "make the city more dystopian" |
| Order of capital work: Launch Hall + Stadium first, then Training + Styling | Owner approved each step |
| v0.2 (from the doc's decisions log): | |
| - Name: **The Tithe**; capital: **Aurelion**; spellings "Uprising" and "Aurelion" locked in | |
| - **2 boys + 2 girls per Hold**, with gender backups | |
| - **No opt-out.** Fleeing means a chase, then Deserter or Fugitive | |
| - **Bots** at launch for low player counts, phased out later | |
| - **Pacts** for friends | |
| - **20-minute Calling cycle**, with a Grand Tithe every 2 hours | ⚠️ The doc says the owner suggested ~30 minutes and 20 was a design choice. Confirm with the owner if it matters |
| - **5-minute Training** with Recruit and Veteran tracks; ceremonies about 1 minute each | |
| - **Two places:** Realm (all 12 Holds, one shared place) and Arena (one reserved server per Tithe, many at once) | |
| - **Uprising: approved** | |
| - Capital player jobs come later (NPCs at launch) | |

**The art direction in `GAME_DESIGN.md` section 1 is out of date.** It still describes the capital as "acid lime + bubblegum magenta + neon gradients". The owner rejected that ("way too neon"). The current direction is in section 4 below. Updating the doc is a to-do.

---

## 3. Things the owner rejected (don't bring them back)

- Hunger Games names or terms of any kind.
- A capital **city** that players walk around. It's four stages only.
- **Teams.** Hold-mates are not a team, and there is one Victor.
- **Neon and garish colour** in the capital: lime and magenta strips, glowing rings, glowing floor lines, chrome blobs, coloured neon light bars.
- **"Micro displacements":** thin overlay parts at near-identical offsets, z-fighting, fences that don't line up.
- **Plain coloured parts** with no texture ("colored baseplates").
- **Spending effort on detail nobody will see**, such as the interiors of distant buildings or a city skyline.
- **Rebuilding detail by hand each time.** Reuse the library and prefabs instead.

---

## 4. The owner's art and gameplay preferences (as I understand them)

**Art**
- **The Holds:** grim, industrial and dystopian. Muted greys, browns and rust, with fog, smokestacks, flickering lamps and propaganda screens. Each Hold has one dulled accent colour.
- **The capital stages:** rich, but grounded in real references. Only real light sources glow (bulbs, fluorescent tubes, lamp lenses, screens, flames), and only in white or warm tones. References in use:
  - **Send-off Stadium:** Rome's EUR district ("square Colosseum") and Berlin's Olympiastadion. Travertine (pale limestone), round arches, statues, floodlight masts, deep red and green seating, a brick-red track with white lines, bronze fire bowls.
  - **Styling Suite:** Art Deco hotel salons and dressing rooms (Claridge's, Waldorf Astoria). Emerald silk walls, brass ribs and sconces, black marble, a coffered plaster ceiling, crystal chandeliers, a velvet runway.
  - **Training Facility:** modern daylit athlete performance centres. Maple sports floor, oak panelling, painted court lines, wooden and brass signs, a glass roof.
  - **Launch Hall:** Cold War missile sites (Titan Missile Museum). Green-grey institutional paint, caged fluorescent work lights, cable trays, safety-yellow markings, raw concrete and steel.
- **The capital crowd** may still dress loud, but in jewel tones and pastels, not neon.
- **Neatness matters.** Use the fixed layer depths (section 5), whole-number grids, and parts that meet cleanly.
- **The owner wants a very detailed game, not a simple one,** with detail coming from reuse.
- The owner wanted real reference images used. I couldn't download any (section 8). ⚠️ The owner hasn't seen the de-neon result in Studio yet, only my offline renders, and hasn't commented on it.

**Gameplay** (from `GAME_DESIGN.md`; the owner hasn't changed these)
- A forced lottery every 20 minutes. Everyone not drawn still has things to do: watching, sponsoring, betting.
- Survival in the arena: the Vault, a closing Ash Storm, an AI Director, no guns. Elimination is a "Recall" (a beam of light, no blood) to keep the Moderate content rating.
- Progression into the capital; Hold standings; the Uprising.

---

## 5. What's built and how the code is organized

### Commits on the branch (oldest first)

| Commit | What it did |
|---|---|
| `31dd8e6` | Foundation: Rojo project, data, character creation, Hold assignment, Calling timer |
| `777ce05` | Ironvale (Hold I), the shared Hold kit, the Intake room |
| `359a25e` | Ironvale art pass: prefab architecture kit, shared town plan, 3D previews |
| `8cb13f3` | Neat geometry, custom texture pack, more dystopian town centre; capital becomes stages |
| `6ffeb96` | Texture pack images |
| `0ffd5f8` | Asset library: 300 variants |
| `3a70823` | Launch Hall, Send-off Stadium, Arena place, show flow |
| `c9eee54` | Training Facility and Styling Suite |
| `674e344` | De-neon pass on all capital stages |
| (latest) | This handoff file + preview contact sheet |

### Layout

`README.md` section 3 has the full file map. In short:

- **`default.project.json`:** the **Realm** place.
  - Maps `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, and `src/client` → `StarterPlayerScripts.Client`.
  - Also holds the Lighting, Workspace and Players settings.
- **`arena.project.json`:** the **Arena** place. It reuses the shared code, `src/server/World` and `Util`, and the client controllers and UI. On top of that it adds `src/arena` (server) and `src/arenaclient` (client).

**`src/shared`**
- `Config`: every tunable number.
  - `Data.StudioMode` is `"Mock"` by default.
  - The Calling runs a 4-minute cycle in Studio and 20 minutes live.
  - `Places.ArenaPlaceId = 0` (**must be set**).
  - `Arena` holds the show timings.
  - `World.BuildVersion = 7`.
- `Holds`: the 12 Holds (Ironvale, Saltmere, Thornwood, Goldfield, Emberforge, Loomhaven, Voltspring, Glasscliff, Hearthmoor, Cogsworth, Mossmarsh, Quarrystone), each with an accent colour, perk and motto.
- `Layout`, `Appearance`, `Theme`, `Outfits` (12 outfits + `AllianceColor`), `Remotes`.
- `TexturePack`, `TexturePackData` (generated; the average colour of each texture), `TextureIds` (**blank; the owner fills these in after uploading**).

**`src/server`**
- `Main.server` (boot order).
- `Services/`:
  - `DataService`: profiles locked to one server at a time via UpdateAsync, with autosave and BindToClose.
  - `CharacterService`
  - `HoldService`
  - `CallingService`
  - `TitheTeleport`
- `Calling/Draw`: pure draw rules (2 boys + 2 girls, gender backups, fair cap, bots).
- `Util/RateLimit`.
- `World/`:
  - `Build`: construction helpers. It tints part colours to match the texture pack.
  - `Prefab`: build once, then clone. Copies vary through `Role` attributes `Accent`, `Window` and `Sign`.
  - `Arch`: the architecture kit and palette. Its layer table uses fixed depths: GLASS 0.15, PILASTER 0.3, FRAME 0.45, SILL/BAND 0.6, CLAD 0.15, CORNICE 1.0, BANNER 0.9. **Keep using these depths so parts don't z-fight.** `Arch.Run(parent, "Barrier" | "Fence" | "Jersey", cf, count)` lays modular units end to end.
  - `Town`: the shared town-centre plan.
  - `HoldKit`.
  - `Holds/Ironvale`: the **only fully built Hold**. The other 11 use the shared placeholder kit.
  - `Intake`: the registration room.
  - `RealmBuilder`.
  - `Materials`: `Apply()` installs the texture pack as MaterialVariants. It must be run from the Studio command bar.
  - `Library` and `Assets/*`: Trees, Bushes, Plants, Rocks, Garbage, Clutter and Citizens, 50 of each. API: `Place`, `Variants`, `Scatter`, `Showcase`.
  - `Capital/`:
    - `CapitalKit`: palette plus material and fixture helpers (`travertine`, `brass`, `paint`, `workLight`, `sconce`, `pendant`, `spot`, etc.).
    - `LaunchHall`, `Stadium`, `TrainingFacility`, `StylingSuite`, `OutfitGear`.
    - `ArenaWorld` places the stages. Stadium at the origin. Training at (0,0,-700), Styling at (320,0,-700). Launch Hall under (0,0,1600) at y −80, with a stand-in arena surface above it.

**`src/arena`**
- `ArenaMain.server`.
- `Flow`: Training → Styling → ToStadium → Parade → Spotlight (with rating) → Descent → Launch Hall → Rise → Begin.
- `Training`: drills, assessment, rating, alliances, ready.
- `Styling`: alliance outfits.
- `Bodies`: positioning helpers.

**`src/arenaclient`**
- `StageController`: banners, name card, stage camera, cheering crowd, confetti.
- `PrepController`: training HUD, invites, rating, outfit picker.

**`src/client`**: `CreatorController`, `HudController`, `AmbienceController` (it spins anything tagged `Spinner`), `UI/Kit`.

**`tests/Draw.spec.luau`**: 21 tests, all passing.

**`tools/`**
- `mapcheck/`: Roblox mock, bundler, `render3d.py` renderer, shot lists.
- `textures/make_textures.py`: the texture generator.

**`textures/`**: 15 tileable texture sets (PNG). Committed.

**`docs/previews/capital_redo.png`**: a contact sheet of the latest offline renders of the capital stages.

### Gameplay status
- **Working (in the mock):** registration, Hold assignment, the Calling cycle and draw, the Arena show flow from Training to Begin, solo with 11 bot Champions.
- **Not built:**
  - The arena map "The Hollow": there's only a flat stand-in surface.
  - All Tithe gameplay: loot, combat, survival, storm, Recall, AI Director, Edicts.
  - Spectating, sponsors, jobs and the economy, Victors, return teleports, the Uprising.
  - Holds II–XII art, the rail network, Pacts UI, volunteering, fleeing.

---

## 6. How to get it into Roblox Studio

`README.md` sections 1, 2, 2b and 2d have the step-by-step version. Summary:

1. Install **Rojo 7.4.4** (`rokit install` reads `rokit.toml`) and the Rojo Studio plugin.
2. **Realm:**
   1. In `roblox-survival-game/`, run `rojo serve`.
   2. In Studio, open a new Baseplate and delete its Baseplate and SpawnLocation.
   3. Connect Rojo to `localhost:34872`, then press Play.
3. **Arena:**
   1. Publish the Realm, then add a second place called "Arena" in Game Settings → Places.
   2. Run `rojo serve arena.project.json --port 34873` and connect from the Arena place.
   3. Press Play to run the show solo with bots.
   4. Publish the Arena place, put its place id in `Config.Places.ArenaPlaceId`, then republish the Realm.
   5. Teleports only work in a published game.
4. **Textures:**
   1. Bulk Import `textures/*.png` (skip `contact_sheet.png`).
   2. Paste the asset IDs into `src/shared/TextureIds.luau`.
   3. Run `require(game.ServerScriptService.Server.World.Materials).Apply()` in the command bar.
   4. Rebuild, then **save the place**.
5. **Edit-mode previews** (command bar):
   - Realm: `require(game.ServerScriptService.Server.World.RealmBuilder).Build({ only = "Ironvale" })`
   - Arena: `require(game.ServerScriptService.Server.World.Capital.ArenaWorld).Build()`
   - Library gallery: `require(game.ServerScriptService.Server.World.Library).Showcase()`

**Offline tooling** (how I checked work without Studio):
- Binaries: the Luau CLI (`luau`), `luau-lsp`, `rojo` and Roblox's `globalTypes.d.luau`. These were in a temp scratchpad and are **not** in the repo; download them again from their GitHub releases.
- Type-check:

  ```bash
  rojo sourcemap arena.project.json -o arena.sourcemap.json
  ```

  ```bash
  luau-lsp analyze --sourcemap=arena.sourcemap.json --definitions=globalTypes.d.luau --no-strict-dm-types src/server/World src/arena src/arenaclient
  ```

  Use `default.project.json` the same way for the Realm code.
- Render:

  ```bash
  python3 tools/mapcheck/mapcheck.py --luau <luau> --world --textures --shots <dir>
  ```

  Swap `--world` for `--hold Ironvale` or `--gallery Tree`. It needs Pillow and takes about 5 minutes for `--world`.
- ⚠️ `--only-shot` seemed not to re-render `world_*` shots when I passed the full file name. Run the whole `--world` set instead.

---

## 7. What's been tested and what hasn't

**Tested (offline only)**
- `luau tests/Draw.spec.luau`: 21/21 pass.
- `luau-lsp` strict type-check: clean for the Arena code (`src/server/World`, `src/arena`, `src/arenaclient` with the Arena sourcemap) and the Realm code (all of `src` except `src/arena*`, with the Realm sourcemap) as of the latest commit. If you analyze `src/arena*` against the Realm sourcemap you'll see "Unknown require" errors; that's expected because those files aren't in the Realm place.
- All builders (Ironvale, the library, the four stages) run without errors in the mock, and I looked at the renders by eye.

**Not tested**
- **Anything in real Roblox Studio.** That includes:
  - lighting, shadows, Fire effects, SurfaceGuis, fonts and the texture pack in the real engine
  - performance and part counts on mobile
  - StreamingEnabled behaviour
  - real DataStore saving (`StudioMode = "Real"`)
  - name filtering (TextService)
  - `LoadCharacterWithHumanoidDescriptionAsync` and avatar look
  - remotes and rate limits with real clients
  - the client UIs on a phone
- **Teleports:** the Calling → reserved Arena server handoff (`TitheTeleport`, using `TeleportOptions.ReservedServerId` with a `ReservedServerAccessCode` fallback) and returning to the Realm (not built).
- **Multiplayer:** real alliances between players, more than one human in the show.
- **The mock is an approximation.** Seeded RNG, HSV and Vector2 are simplified, so exact layouts could differ slightly in Roblox. Signs and particles aren't drawn in the renders.

---

## 8. Known bugs, risks and loose ends

1. **`GAME_DESIGN.md` section 1 and the `README.md` header are stale.** Section 1 still says the capital is neon; the README still says design v0.2 and calls the Scout Report a "holo-table" (it's now a scale model under glass). Update them.
2. **The Ironvale/Realm art still uses the earlier style.** The de-neon pass only touched the capital stages, crowd and outfit colours, and one Realm screen colour. ⚠️ Check the Holds for leftover neon too.
3. **Outfits "Lime Spectacle" and "Magenta Storm"** kept their names but now use softer colours. The names no longer quite fit. Ask the owner.
4. **Fire bowls in the stadium** use Roblox `Fire`. It isn't visible in my renders, so check it looks right in Studio.
5. **Stadium statues** are Citizen models recoloured to marble, with the `Cheer` tag removed so they don't bob. ⚠️ If Citizens ever gain other tags or scripts, the statues inherit them.
6. **`CapitalKit.C` still contains the old acid colours** (lime, magenta, teal, violet) for older code. Don't use them in new capital work.
7. **The Launch Hall is quite dark** in renders. That's intended, but check it in Studio; the work lights may need more brightness.
8. **`Config.Places.ArenaPlaceId = 0`.** Teleports are skipped until it's set. `TextureIds.luau` is blank, so built-in materials are used until it's filled in.
9. **Text font:** `Enum.Font.Bodoni` stands in for a classical carved-letter look (Cinzel isn't an `Enum.Font`). ⚠️ The owner hasn't seen it.
10. **The Hollow doesn't exist yet.** The pods rise into a flat stand-in surface.
11. **Reference images:** I couldn't download any.
    - WebFetch couldn't resolve hosts, and curl was blocked by the proxy and then by the permission classifier, even after Wikimedia hosts were added to the environment allowlist.
    - The capital redesign relied on web search text and my knowledge of the named places.
    - If the next chat can fetch images, compare against real photos.

---

## 9. What's left to do (suggested order, following the owner's "maps first" priority)

1. **Owner test in Studio** of both places, then fix whatever looks wrong. Get the owner's verdict on the de-neon capital.
2. Update `GAME_DESIGN.md` section 1 and the decisions log (v0.4: "capital follows real references, no neon") and the README header.
3. **Build the arena, "The Hollow"** (`GAME_DESIGN.md` section 7). It's a ~600×600 bowl valley:
   - centre: the Vault with 48 lifts lining up with the Launch Hall pods
   - north: pine forest
   - east: river, waterfall and caves
   - south: ruins
   - west: meadow
   - rim: cliffs with a hidden camera eye

   Reuse the Library assets. ⚠️ The next build step was offered to the owner but not yet confirmed.
4. Tithe gameplay: loot, weapons and armour (no guns), hunger, thirst and stamina, crafting, Hold perks, the Ash Storm, Recall, bots, the AI Director, Edicts, Victor ceremony, and teleporting back to the Realm.
5. Holds II–XII, each with its own polished town centre using the shared kit, plus the rail network.
6. The rest of the Calling: Pacts UI, volunteering, fleeing chase, cutscenes.
7. Spectating and sponsoring across servers, jobs and economy, progression, the Uprising, seasonal themes.

---

## 10. Secrets

No passwords, API keys or tokens are used or stored in this project. The only IDs the owner will add are public Roblox asset IDs (`TextureIds.luau`) and the Arena place ID (`Config.luau`).
