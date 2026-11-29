# The Tithe: Roblox project

Design: [`GAME_DESIGN.md`](GAME_DESIGN.md) (v0.2). Platform notes: [`RESEARCH.md`](RESEARCH.md).

This folder is a **Rojo** project. The code lives here, and Rojo syncs it live into Roblox Studio.

## 1. One-time setup (on your PC)

1. **Install Rojo 7.4.4.** Use one of these:
   - [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder (it reads `rokit.toml`), or
   - download `rojo` from the [Rojo releases page](https://github.com/rojo-rbx/rojo/releases/tag/v7.4.4) and put it on your PATH.
2. **Install the Rojo plugin in Studio.** Run `rojo plugin install`, or install "Rojo" from the Creator Store inside Studio.
3. *(Optional)* Install the **Rojo** extension and **Luau Language Server** (JohnnyMorganz) in VS Code.
4. Get the code:
   ```bash
   git clone https://github.com/adrianekp14-code/smartprompt.git
   ```
   ```bash
   cd smartprompt
   ```
   ```bash
   git checkout ccr-47a938ab-ip757y
   ```

## 2. Every session

```bash
cd smartprompt/roblox-survival-game
```
```bash
rojo serve
```

In Studio, open a new **Baseplate**. Delete the `Baseplate` part and the `SpawnLocation`. Then go to **Plugins → Rojo → Connect** (`localhost:34872`). Your scripts, Lighting and Workspace settings sync in, and every saved file updates Studio live.

Press **Play**:
- You start in the **Registry of Aurelion** intake room. Choose a name, boy/girl, skin, hair, face, headwear, work clothes and height, then press **REGISTER**.
- The server filters the name and assigns your Hold, then sends you to its square.
- The HUD shows the Calling countdown. In Studio the cycle is **4 minutes** instead of 20 so you can watch it run.
- Players are assigned to Holds at random (balanced). For now, every Hold except **Ironvale** is the shared placeholder kit.
- The first build of the map takes a few seconds when the server starts.

### Data saving in Studio
`Config.Data.StudioMode = "Mock"` (the default) uses an in-memory store, so you see character creation every play test. To test real saving, set it to `"Real"` and turn on **Game Settings → Security → Enable Studio Access to API Services**.

### Previewing the map without pressing Play
In the Studio **Command Bar** (View → Command Bar):
```lua
require(game.ServerScriptService.Server.World.RealmBuilder).Build({ only = "Ironvale" })
```
```lua
require(game.ServerScriptService.Server.World.RealmBuilder).Focus("Ironvale")
```
This builds `Workspace.Realm` in edit mode so you can fly around it. If you save the place with the Realm built, the server reuses it (when `Config.World.BuildVersion` matches) instead of rebuilding.

## 3. Layout

```
default.project.json      Rojo mapping + Lighting/Workspace/Players settings for the Realm place
src/shared/  -> ReplicatedStorage.Shared
  Config        every tunable number (Calling timings, slots, data, bots)
  Holds         the 12 Holds (name, numeral, industry, accent colour, perk, motto)
  Layout        where each Hold sits on the ring around Aurelion; spawn points
  Appearance    character creation options + validation
  Theme         material/colour palette (seasonal reskins swap this)
  Remotes       RemoteEvent/RemoteFunction registry
src/server/  -> ServerScriptService.Server
  Main.server   boot order
  Services/DataService       session-locked DataStore profiles (UpdateAsync lock, autosave, BindToClose)
  Services/CharacterService  registration, name filtering, Hold assignment, worker look, spawning, nameplates
  Services/HoldService       balanced random Hold assignment, friend's-Hold on invite
  Services/CallingService    the 20-minute Calling cycle (timer, phases, eligibility, entries, draw)
  Calling/Draw               pure draw rules: 2 boys + 2 girls, gender backups, fair cap, bots
  World/Build                construction helpers (parts, terrain, lights, signs, particles)
  World/Prefab               build-once / clone-many templates, recoloured per Hold (Role = Accent/Window/Sign)
  World/Arch                 the architecture kit: window, entrance, shopfront, balcony, roof kit ->
                             tenement, barracks, Hold Authority hall, street lamp, bench, roads, sidewalks
  World/Town                 the planned town centre every Hold shares (hall, square, tenements, avenue, barracks)
  World/HoldKit              shared Hold set pieces (Calling stage, pens, Pact Stone, Viewing screen, station...)
  World/Holds/Ironvale       Hold I, fully built
  World/Intake               the registry room for new players
  World/RealmBuilder         builds Workspace.Realm
src/client/  -> StarterPlayerScripts.Client
  Controllers/CreatorController   character creator UI + camera + assignment reveal
  Controllers/HudController       Hold badge, Calling countdown, announcements
  Controllers/AmbienceController  flickering lights, beacons, spinning wheels, searchlights, screens, Hold atmosphere tint
tests/Draw.spec.luau      draw-rule tests (run: luau tests/Draw.spec.luau)
tools/mapcheck/           runs the map builders outside Roblox; top-down PNG + 3D preview shots (render3d.py)
```

## 4. Rules we follow
- Server-authoritative: clients send intent only, and every remote is type-checked and rate-limited.
- `--!strict` Luau everywhere in `src/`.
- Mobile first: 44px+ touch targets, UI scales with the screen, StreamingEnabled, budgets on lights and particles.
- Original names only.

## 5. Checks you can run without Studio
```bash
luau tests/Draw.spec.luau
```
```bash
python3 tools/mapcheck/mapcheck.py --luau luau --hold Ironvale --out ironvale.png
```
```bash
python3 tools/mapcheck/mapcheck.py --luau luau --hold Ironvale --shots previews
```
The second command renders the camera shots in `tools/mapcheck/shots.py` (sun and shadows, lamps, fog) so builds can be judged without Studio. It's an approximation: signs and particles aren't drawn.

## 6. How the architecture works
Every Hold was "built from the same ministry plan", so buildings are **prefabs**: each archetype is built once as a template, and every placement is a clone. After cloning, parts tagged with a `Role` attribute are varied per copy:
- `Accent` takes the Hold's colour (doors, awnings, shutters)
- `Window` is lit or dark (seeded)
- `Sign` gets its text (shop names, block numbers)

Change `Arch.luau` once and every tenement in every Hold updates. The palette is `Arch.Palette`.
