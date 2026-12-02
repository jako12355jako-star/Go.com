# Battle Royale — Desert Storm

**Original 3D battle royale** (Godot 4.7.2, GDScript only). Genre-inspired
only: **no PUBG / Free Fire names, maps, assets, or branding** — all
visuals are built from Godot primitives or this project's own generated
assets. One original map, **Dust Valley**. Launch goal: a polished,
playable, shareable first release in **December 2026** (v1.0), before 2027.

> **Legal boundary (read first).** Only public internet, open-source /
> public-domain / CC-licensed material, the Godot Asset Library, and
> this project's own generated / synthesised assets are used. No dark
> web / Tor / illegal networks. No sounds, characters, maps, or assets
> downloaded, extracted, or reused from PUBG, Free Fire, or any other
> commercial game. No pirated games, no asset ripping. A claim that a
> "Meta license" makes the project "free to do anything" is
> **unverified** — no license document was provided — and is **not**
> treated as authorisation to copy anything. If a real license document
> is ever provided, it must be verified separately before anything
> changes. Attribution is in [Assets](#assets) and `assets/ASSETS.md`.

## Quick start

**Requirements:** Godot **4.7.2-stable** (`~/godot/godot`), no other
downloads needed to run the game. Android export needs the Android SDK
at `~/android-sdk` (platform android-34), Java 17, Gradle 8.7, and the
4.7.2 export templates installed in the editor.

**Open the project:**

```bash
~/godot/godot --path ~/workspace/battle-royale
# or: open Godot, Import → ~/workspace/battle-royale/project.godot
```

Press **F5 / ▶** in the editor to run. Main scene: `scenes/main.tscn`.

**Verify from the terminal (what was actually run):**

```bash
~/godot/godot --headless --path ~/workspace/battle-royale --import
~/godot/godot --headless --path ~/workspace/battle-royale res://scenes/main.tscn --quit-after 90
~/godot/godot --headless --path ~/workspace/battle-royale res://scenes/world.tscn --quit-after 600
```

Last verified 2026-12-02: project imports with **no script errors**;
main scene and world scene both run headless with **exit 0, no script
errors**. (Only benign Godot headless-quit warnings about leaked
ObjectDB instances on forced exit — not a crash.)

**Export Android — DONE 2026-12-02 17:46 (Africa/Cairo 19:46), re-exported
after Phase 2 on 2026-12-02 18:01 UTC (20:01 Cairo):**
`builds/android/battle-royale.apk` (32 MB, `com.example.battleroyale`
v1.0, debug-signed, `apksigner verify` passes, md5
`c19aea3b99b1ff18c9990f5d26f3364d` — a fresh build containing all Phase 2
changes below). Blockers fixed during the first export: export
templates had stalled unzipping into /tmp (512 MB tmpfs, 100% full) —
re-extracted and installed in
`~/.local/share/godot/export_templates/4.7.2.stable/`; editor settings
had a wrong Android SDK path (`~/Android/Sdk`, did not exist) and an
empty Java SDK path — corrected to `~/android-sdk` and
`/usr/lib/jvm/java-17-openjdk-amd64`. Blocker during the Phase 2
re-export: the VM had been replaced and the apt-installed JDK was gone
(`java: command not found`, `/usr/lib/jvm` missing) — reinstalled per
`~/workspace/android-env/SETUP.md` (`apt install openjdk-17-jdk`,
17.0.21.1) and the export then succeeded. Reminder: the JDK does **not**
survive a VM replacement; reinstall it before the next export. Rebuild
with: `source ~/workspace/android-env.sh && ~/godot/godot --headless
--path ~/workspace/battle-royale --export-debug "Android"
~/workspace/battle-royale/builds/android/battle-royale.apk` (Phase 2
log: `~/tmp/godot-export-phase2.log`). Not yet installed/tested on a
phone. Linux preset exports to `builds/linux/battle-royale.x86_64`.
See `export_presets.cfg`.

## How to play (LAN via Wi-Fi hotspot)

1. **Host phone/PC:** turn on its Wi-Fi hotspot. Other phones join it.
2. Everyone installs the same APK and opens the game.
3. Host: **Create Room (Host LAN)** — the menu shows the host's local
   IP (e.g. `192.168.43.1`), port **7777**.
4. Others: type that IP (or tap a room in "Rooms found on this Wi-Fi",
   UDP discovery on port 7778) → **Join Room by IP**.
5. No hotspot / no friends around: **Play Solo vs Bots** (6 bots).

**Controls (keyboard + mouse):** WASD move · mouse look · Space jump
(also jump from the plane / deploy parachute) · Shift sprint ·
C crouch · left mouse shoot · right mouse aim (FOV zoom) · R reload ·
E interact / pick up / enter-exit vehicle · G grenade · Q drop weapon ·
1/2/3/4 switch weapon (rifle / pistol / shotgun / SMG / rocket) ·
T chat · Esc pause. **Touch:** movement joystick is a stub in phase 1
(see Planned); buttons are not yet on screen — desktop play is the
polished path for v1.0, mobile controls are Phase 2.

## Project layout

| Path | What it is |
|---|---|
| `project.godot` | Godot 4.7.2, `config_version=5`, 1280×720, stretch `canvas_items`, Forward+ with Mobile/Compatibility fallback, input actions, autoloads `Network`, `Progression`, `Sfx`, `NpcLearning` |
| `scripts/main.gd` + `scenes/main.tscn` | Main menu: Create/Join Room, Solo vs Bots, settings, map + character + team selection, local IP, LAN discovery list, progression display |
| `scripts/world.gd` + `scenes/world.tscn` | Match root: plane drop, shrinking zone, spawning, kill feed, HUD, minimap, winner + pause screens |
| `scripts/map.gd` + `scenes/map.tscn` | **Dust Valley**: ground, roads, river, ~60 trees, grass/dirt/swamp, 2 mountains, 12 enterable houses with loot inside, rocks, breakable crates/barrels, ~24 loot spawns, sun + sky + fog |
| `scripts/player.gd` + `scenes/player.tscn` | Third-person controller: move/sprint/crouch/jump, swimming, fall damage, aim, hitscan + tracers + bullet marks, armour, grenades, rockets, vehicles, teams, 3 character variants, progression stats, blood + damage numbers, death → spectator |
| `scripts/bot.gd` + `scenes/bot.tscn` | AI bots + adaptive NPC learning (see below) |
| `scripts/npc_learning.gd` | Local adaptive NPC profiles (`user://npc_profiles.cfg`) |
| `scripts/vehicle.gd` | Drivable car: driver + 3 passengers, health / smoke / explosion |
| `scripts/network.gd` | ENet LAN host/join (port 7777), UDP discovery (7778), max 16 players |
| `scripts/chat.gd` | In-game text chat (LAN RPC) + voice-message stub |
| `scripts/weapons.gd` | Rifle / pistol / shotgun / SMG / rocket stats + procedural shot sounds |
| `scripts/sfx.gd` | Central sound manager (WAV files → events, with fallback) |
| `scripts/progression.gd` | XP / levels / missions (`user://progress.cfg`) |
| `scripts/settings.gd` | Quality / sensitivity / volume (`user://settings.cfg`) |
| `scripts/pickup.gd`, `scripts/grenade.gd`, `scripts/breakable.gd`, `scripts/minimap.gd` | Loot pickups, throwable grenades, breakable cover, live minimap |
| `assets/` | Images, textures, particles, SFX (see below) |
| `export_presets.cfg` | Android debug + Linux presets |
| `research-addons.md` | Researched open-source Godot addons (Terrain3D, Boujie Water, Easy Vehicle Physics, GDQuest TPS, netfox, DynamicMinimap…) — **research only, none installed** |

## What works now (Phase 1 — implemented and import-checked)

- Menu, map selection (Dust Valley playable; map 2 locked), character
  selection (Falcon tall/slim, Viper medium, Titan heavy — different
  body, shirt/pants, skin), team selection (Solo / Team A / Team B,
  friendly fire off inside a team, team colours + name tags).
- Plane drop + parachute (canopy mesh, slow descent, steering, wind
  sound), then normal play. Fall damage on hard landings.
- Shrinking zone in phases (180 → 120 → 80 → 45 → 20 → 8 m), visible
  wall + next-zone ring, damage outside the zone, zone warning sound.
- Weapons: rifle, pistol, shotgun, SMG, rocket launcher (area
  explosion); pick up / drop (Q) / switch; ammo, reload, muzzle flash,
  recoil, tracers, bullet marks on walls, per-weapon gunshot sounds.
- Grenades (timed fuse, area damage, explosion + dust/smoke), blood
  particles, floating damage numbers, health 100 + shield/armour
  (absorbs half the damage), health/armour pickups.
- Vehicles: 3 drivable cars, driver + up to 3 passengers riding
  together, enter/exit with E, WASD driving, wheel spin, engine loop
  (pitch rises with speed), wheel dust, brake screech, crash sound,
  vehicle health → smoke → explosion, grenades damage vehicles.
- Destruction: crates (40 HP) and barrels (30 HP) break apart.
- Terrain: roads (with texture), river (swimmable — buoyancy, slower
  movement, splash sound), grass tufts, dirt patches, swamp (slow
  ground), 2 climbable mountains, ~60 trees, 12 enterable houses
  (floor, walls with real door gaps, roof, interior loot, door sound).
- Lighting/physics: directional sun with shadows, procedural sky,
  fog, ACES tonemapping, glow; quality Low/Medium/High (shadows,
  MSAA, viewport scale) saved in settings.
- HUD: health, shield, ammo, weapon, grenades, zone timer, match
  timer, alive count, player/team list (friends vs enemies), kill
  feed, crosshair, live minimap (zone, roads, river, player dots),
  winner screen, pause screen. Procedural animation: camera bob,
  gun sway, strafe lean, crouch dip (no copied animations).
- LAN multiplayer: ENet host/join, UDP room discovery, text chat,
  kill feed; solo vs bots (4–8 bots).
- Missions + progression: first kill, loot 5, survive 2 min, win a
  match, 3 kills in a match → XP/levels that raise damage, speed,
  jump, accuracy (less spread), stamina. Saved locally.
- Civilians: adult men and women (including elders) in the village —
  help / escort them for rewards, or harm / rob them for loot.
  **No children exist in the game** (user order 2026-12-02).
- NPC learning (phase-1 weights): see [NPC learning](#npc-learning).

## NPC learning

`scripts/npc_learning.gd` (autoload `NpcLearning`). **Local only, per
device, LAN only — nothing leaves the device.** After each match the
game records the real player's patterns in `user://npc_profiles.cfg`:

- **What is learned:** rush vs camp (distance covered per 30 s),
  hiding spots (positions where the player stood still ≥ 10 s, max 10
  remembered), snipe kills vs close kills (kill distance > / ≤ 60 m),
  player deaths and wins, matches played.
- **How bots adapt next match (behaviour weights, not a neural net):**
  player rushes → bots hold angles and wait; player snipes → bots
  flank and use cover; aim skill rises slowly with matches played
  (capped); aggression falls if the player keeps winning; bots retreat
  and call for help when health drops below a learned threshold; each
  bot gets a per-bot personality jitter and first checks a hiding spot
  the player used before.
- **Voice:** bots use **scripted synthetic callouts only** —
  "Enemy spotted!", "Reloading!", "Cover me!", "Need help!"
  (`assets/sfx/npc_*.wav`, machine TTS voice, no human recorded).
  Learning from a player's **live microphone audio is NOT implemented**
  and must never be done by secret recording. Only explicit in-game
  voice commands the player *chooses* to send, with clear consent,
  could ever feed NPC speech — that is Phase 3, consent-gated.
- **Planned next:** richer cover search (nearest real cover object
  instead of a perpendicular offset), squad-level bot coordination,
  per-player profiles in LAN rooms (currently one profile per device).

## Assets

Full inventory: `assets/ASSETS.md` (+ `assets/SFX_LIST.md` for sounds).
Images: `assets/images/logo.png` (generated logo) and
`assets/images/menu_background.png` (generated menu background) — both
loaded by the menu when present. Fonts in `assets/fonts/` are open
fonts from Google Fonts under the SIL Open Font License 1.1:
Rajdhani (Regular/Medium/SemiBold/Bold, Indian Type Foundry,
`OFL.txt`), Orbitron (Bold/Black, `OFL-Orbitron.txt`), and the
Arabic fallbacks Cairo, Tajawal, Almarai plus Chakra Petch
(`OFL-Cairo.txt`, `OFL-Tajawal.txt`, `OFL-Almarai.txt`,
`OFL-ChakraPetch.txt`), downloaded from
<https://fonts.googleapis.com> / <https://fonts.gstatic.com>. Textures: `assets/textures/dirt.png`,
`grass.png`, `road.png`, `water.png` — wired into ground / grass /
roads / river. Particles: `assets/particles/dust.png`,
`muzzle.png`, `smoke.png` — dust puffs use `dust.png` when present,
muzzle flash uses `muzzle.png`. Generated video is **reference /
montage only** — no video clips are embedded as in-game assets.

**SFX table** — central manager `scripts/sfx.gd` (event → file, with
alternate-filename aliases; missing file → procedural fallback or
silence, never a broken build). All files are synthesised (Python /
numpy + `wave`) except the NPC callouts, which are synthetic gTTS
machine voices. No recorded or copyrighted audio anywhere.

| Event | File | Trigger |
|---|---|---|
| Rifle / pistol / shotgun / SMG shot | `sfx/gunshot_rifle.wav` (+ `gun_rifle.wav`) / `gunshot_pistol.wav` / `gunshot_shotgun.wav` / `gunshot_smg.wav` | Player or bot fires that weapon |
| Rocket launch | `sfx/rocket_launch.wav` | Rocket fired |
| Explosion / bomb / grenade | `sfx/explosion.wav` | Grenade / rocket / car explodes |
| Water splash | `sfx/water_splash.wav` (+ `water.wav` ambience) | Swimming in the river |
| Wind / air | `sfx/wind_loop.wav` (+ `wind.wav`) | Parachute descent (loop) |
| Crash / accident | `sfx/crash.wav` | Hard vehicle collision |
| Car engine | `sfx/car_engine_loop.wav` (+ `car_engine.wav`) | Driving (loop, pitch follows speed) |
| Wheel roll / wheel dust | `sfx/wheel_roll.wav` / `sfx/wheels_dust.wav` | Driving; dust kicked up |
| Braking / stopping | `sfx/brake_screech.wav` (+ `braking.wav`) | Hard braking |
| Speed whoosh | `sfx/speed_whoosh.wav` | Fast movement (file present; wired as landing/speed cue) |
| Door / entering a house | `sfx/door_open.wav` (+ `door.wav`) | Walking up to a house |
| Footsteps walk / run | `sfx/footstep_walk.wav` / `sfx/footstep_run.wav` (+ `footsteps_run.wav`) | Moving on foot |
| Button press / UI click | `sfx/ui_click.wav` | Every menu button |
| Game start | `sfx/game_start.wav` | Match/world loads |
| Parachute open | `sfx/parachute_open.wav` (+ `parachute.wav`) | Deploying the parachute |
| Zone warning | `sfx/zone_warning.wav` | Zone starts shrinking |
| Teammate join / ping | `sfx/teammate_join.wav` / `sfx/teammate_ping.wav` | Player joins the room |
| Plane engine | `sfx/plane_engine_loop.wav` (+ `plane_engine.wav`) | Plane at match start (loop) |
| Reload | `sfx/reload.wav` | Reloading a weapon |
| Pickup | `sfx/pickup.wav` | Collecting loot |
| Landing dust | `sfx/landing_dust.wav` | Landing from a fall / parachute |
| NPC "Enemy spotted!" | `sfx/npc_enemy_spotted.wav` | Bot first sees a player |
| NPC "Reloading!" | `sfx/npc_reloading.wav` | Bot reloads after 10 shots |
| NPC "Cover me!" | `sfx/npc_cover_me.wav` | Bot retreats when hurt |
| NPC "Need help!" | `sfx/npc_need_help.wav` | Bot retreats at very low health |

Two overlapping SFX sets exist in `assets/sfx/` (one 22.05 kHz set
from `generate_sfx.py`, one 44.1 kHz set from the assets pass's
`build_sfx.py`) — both are procedural synthesis; the manager prefers
the primary filename and falls back to the alternate. See
`assets/sfx/README_SFX.md`.

## Release checklist — December v1.0

Honest status as of 2026-12-02. "Verified" means actually run/checked
here; "not yet tested" means implemented in code but not exercised
live. Nothing below is claimed beyond what was checked.

| # | Item | Status |
|---|---|---|
| 1 | Main menu loads, no crash on start | ✅ Verified — headless run, exit 0, no script errors |
| 2 | Map 1 (Dust Valley) loads, no crash | ✅ Verified — world scene headless 600 frames, exit 0 |
| 3 | Project imports clean in Godot 4.7.2 | ✅ Verified — `--import`, no script errors (one real error found and fixed: `Viewport.SCALING_3D_MODE_DISABLED` does not exist in 4.7) |
| 4 | Solo vs bots playable start-to-finish | ⬜ Not yet tested live — bots, zone, winner logic implemented; needs an interactive playthrough |
| 5 | LAN host/join works on a real hotspot | ⬜ Not yet tested — ENet host/join + discovery implemented; needs two real devices |
| 6 | Shooting / loot / zone work in a live match | ⬜ Not yet tested live — implemented and import-checked only |
| 7 | HUD complete (weapons, minimap, grenades, health, friends/enemies) | ✅ Implemented — minimap, kill feed, team list, winner/pause screens in code; Phase 2: HUD re-anchored, minimap corrected + dirt tracks, real touch controls implemented; visual check on a real screen still to do |
| 8 | SFX wired to events | ✅ Implemented — 33 events / 45 WAVs, all 44.1 kHz, wired via `sfx.gd` (Phase 2: 4 silent NPC callouts found and regenerated, 3 new events); files play through the manager in headless runs; **not** listening-tested on a device |
| 9 | Settings save and apply | ⬜ Implemented, not yet tested live — quality/sensitivity/volume save to `user://settings.cfg` |
| 10 | Android APK builds and installs | ✅ Builds — Phase 2 APK exported 2026-12-02 18:01 UTC, 32 MB, `apksigner verify` passes (md5 `c19aea3b99b1ff18c9990f5d26f3364d`); install on a phone ⬜ not yet tested |
| 11 | No crash on start (phone) | ⬜ Not yet tested on a phone |
| 12 | Performance acceptable on a mid-range phone | ⬜ Not yet tested — Low quality mode exists for this; needs a real-device frame-rate check |

**December priority (polish over breadth):** fix anything found in
items 4–6 and 10–12 first; do not add new systems until v1.0 is
playable and shareable.

## Done-now vs Phase 2 vs Phase 3

### Done now (Phase 1, implemented + import-checked)

Everything in [What works now](#what-works-now-implemented-and-import-checked),
including: Dust Valley, plane + parachute, zone, 5 weapons, grenades,
rockets, vehicles (multi-passenger + destruction), breakables,
swimming, fall damage, tracers, bullet marks, blood/damage numbers,
teams, 3 characters, minimap + HUD, LAN + bots, missions/progression,
NPC learning weights + scripted callouts, full SFX wiring, settings.

### Phase 2 (done 2026-12-02 — implemented + import/headless-checked by a
coordinator + 8 specialists in 3 batches; see below)

- **Terrain** (`scripts/map.gd`): trees 60 → 150, grass 120 → 240,
  +80 bushes (24 large with colliders), 16 cacti, ~44 boulders,
  12 dunes, 18 ring hills, 5 satellite peaks, 3 winding dirt tracks,
  28 ground patches, house variety (roofs/chimneys/windows/rugs).
  Fixed a real bug: mountain colliders floated ~7 m above the peaks.
  Terrain3D (MIT v1.1.0) deliberately **not** installed — a C++
  heightfield would break the flat-ground assumptions in
  `player.gd`/`vehicle.gd`/`bot.gd` and add Android export risk.
  Caveat: 2,217 nodes / 1,589 meshes — if the phone frame-rate test
  suffers, convert grass/trees to MultiMeshInstance3D.
- **Sounds** (`scripts/sfx.gd`, `assets/sfx/`): 33 events, 45 WAVs,
  all 44.1 kHz mono; 23 WAVs re-synthesised with more body, 2 new
  (`plane_jump.wav`, `bomb.wav`), 3 new events (`water_ambience`,
  `plane_jump`, `bomb`). **Fixed: the 4 NPC callout WAVs were valid
  files containing only digital silence** — regenerated with the same
  synthetic machine TTS. New generator `assets/sfx/improve_sfx.py`.
  All sounds synthesised/generated; no music, no copyrighted audio.
- **UI/HUD + touch controls** (`scripts/main.gd`, `scripts/minimap.gd`,
  new `scripts/touch_controls.gd`, `scenes/world.tscn`): two-column
  scrolling menu, Copy-IP button, de-duplicated room discovery,
  bot-count selector (4/6/8), "Show touch controls" setting, XP bar;
  HUD re-anchored at runtime (no renamed nodes); **real touch
  controls** — virtual joystick + FIRE/AIM/JUMP/RELOAD/GRENADE/USE/
  DUCK/RUN buttons + drag-to-look, injected via existing input
  actions (no `player.gd` change); minimap corrected (real river
  span, dirt tracks as polylines, house squares, directional arrow).
- **Characters** (`scripts/player.gd`, 1,164 lines): distinct
  Falcon/Viper/Titan builds (vests, packs, helmets/cap/headband,
  beard), `Rig` container, smoothed pose blends, limb pivots,
  crouch/landing dips, idle breathing, improved gun sway; fixed
  remote-player variants not applying (`world.gd` sets
  `variant_index` directly); `plane_jump` sound wired on parachute
  deploy.
- **Vehicles** (`scripts/vehicle.gd`): smoothed + speed-sensitive
  steering, accel/brake/coast model, wheels spin at true road speed,
  front-wheel steering pivots, body lean/roll/bob, crash damage
  scaling with speed, health-scaled smoke, bigger explosion,
  `wheel_roll`/`wheel_dust`/`speed` sounds wired; Easy Vehicle
  Physics deliberately **not** adopted (would break the
  CharacterBody3D enter/exit + passenger interfaces). A
  `crashed(strength)` signal is exposed for camera shake.
- **NPC/bots** (`scripts/bot.gd`): real cover search over a shared
  cache of houses/boulders/bushes/crates (far-side point validated
  by raycast), peek-and-shoot behaviour, probe-ahead + stuck
  detector + detour waypoints, sanitised destinations (bounds,
  houses, river/swamp). Learning untouched and local-only; scripted
  callouts only; no live-mic anything.
- **Weapons/combat** (`scripts/weapons.gd`, `scripts/player.gd`,
  1,505 lines): per-weapon recoil (recovering, replaces the old
  permanent +0.012 pitch drift), bloom/spread model, muzzle flash +
  OmniLight, per-weapon tracers, bullet marks capped at 24,
  surface-specific impacts, explosion FX (flash/light/fire/smoke/
  debris/shockwave ring), trauma-based screen shake, hit marker,
  richer blood/damage numbers; rocket impacts play `bomb`; vehicle
  crash shake connected for the local driver. Grenades still use
  `grenade.gd`'s smaller explosion (not upgraded).
- **Water/lighting** (`scripts/map.gd`): original animated river
  shader (scrolling water-texture layers, depth tint, bank foam,
  sun glints, ±0.02 m ripple; swim rect unchanged), late-afternoon
  look (sun −32°, warm colour, longer shadows, peach horizon,
  warmed fog + sun scatter, ACES exposure 1.05, bloom 0.15),
  `water_ambience` loop triggered by a river Area3D for the local
  player only. Boujie Water + Bounded Buoyancy deliberately **not**
  installed (ocean shader / RigidBody-only buoyancy don't fit the
  river-rectangle swim state).
- **APK re-exported** with all of the above (see Export Android
  above).

### Still Phase 2/3 (NOT done)

- **Map 2 "Ember Coast"** — locked button in the menu; build after
  v1.0 is stable.
- **Live voice + voice messages** — text chat works now; the chat
  panel has an honest "Phase 2" voice button. Live mic talk and
  recorded voice notes need a native audio recorder; NPCs learning
  from live mic audio is consent-gated only (see NPC learning).
- **Android performance pass** — real-device frame-rate test,
  texture/particle budgets for mid-range phones (node count is now
  2,217 — see terrain caveat above).
- **Grenade explosion upgrade** — rockets got the new FX/`bomb`
  treatment; `grenade.gd` / `world.explode_grenade` still use the
  smaller flash + dust/smoke.

### Phase 3 (later)

- Internet multiplayer (relay / matchmaking) — LAN only in Phase 1.
- 100-player matches, second map live, ranked progression.
- NPC squad coordination, per-player LAN profiles, consent-gated
  explicit voice commands feeding NPC speech.
- Full animation set (real animated character rigs, original assets).

## Known limits (honest)

- Bots steer directly (no navigation mesh); they can get stuck on
  houses/rocks. Cover use is a simple offset, not a cover search.
- LAN players' transforms sync through RPCs / authority, not a full
  prediction/rollback netcode layer — fine on one hotspot, not for
  internet play.
- Touch controls are **implemented in Phase 2** (joystick + buttons +
  drag-to-look, `scripts/touch_controls.gd`) but not yet tested on a
  real phone; desktop keyboard/mouse is the polished path for v1.0
  until the device test passes.
- Voice messages / live mic are **not** in this build (see Phase 2).
- The world scene's headless run shows benign Godot warnings about
  leaked ObjectDB instances on forced exit — no script errors, exit 0.
- Per-script `--check-only` reports autoload names (`Network`, `Sfx`,
  `NpcLearning`, `Progression`) as unknown — that is an artefact of
  checking one script in isolation; the full project import and the
  headless scene runs resolve them correctly.
