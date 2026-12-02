# INT3b Attribution — Vehicles, Weapons, Missiles, Flags

**Specialist:** INT3b · **Date:** 2026-12-02 · **Project:** Desert Storm, Godot 4.7.2
**Rule followed:** every asset below was downloaded from the source
named, its licence read on the source page (or in the zip's
`License.txt`) on 2026-12-02, and converted in Blender 4.0.2 where
noted. Nothing here is ripped from a commercial game. No branded
logos, no real manufacturer names, no trademarked silhouettes
(the 3DAssets.dev weapon designs are explicitly invented).

## Honest style note (read first)

Free CC0 vehicle/weapon models are **low-poly stylised, not
photoreal AAA**. No free pack changes that. The coherence path is:
one flat-colour low-poly family (Kenney + Quaternius + 3DAssets.dev
— same visual language) + real physics + destruction + gunsmith +
cinematic FX. The photorealism path is **Quixel Megascans PBR
materials** (INT2 owns the imports; INT3b reuses the same sets —
see §7). The decimated Mega weapons (ratios 0.04–0.07) are visibly
chunkier than their 30–70k-tri originals; the screenshots in
`screenshots/int3b_*.png` are the proof — judge them there.

## 1. Vehicles — integrated

| File (project) | Source model | Source / licence | Tris (orig → shipped) | Replaces |
|---|---|---|---|---|
| `assets/models/vehicles/kenney_suv.glb` (+ legacy `assets/models/vehicle_suv.glb`, same file) | Kenney Car Kit `suv.glb` | Kenney, CC0 — https://kenney.nl/assets/car-kit — `License.txt` in the zip read: "Creative Commons Zero, CC0 … You can use this content for personal, educational, and commercial purposes." Downloaded as `kenney_car-kit_3.1.zip` (4.8 MB) via the OpenGameArt mirror https://opengameart.org/sites/default/files/kenney_car-kit_3.1.zip (kenney.nl's own download button is JS/session-gated and returned `{"error":"forbidden"}` to curl) | 2,474 | `vehicle.gd` box-built SUV body |
| `kenney_sedan.glb` | Kenney Car Kit `sedan.glb` | Kenney, CC0 (same zip) | 2,032 | box-built sedan (forge body, had no model) |
| `kenney_truck.glb` | Kenney Car Kit `truck.glb` | Kenney, CC0 (same zip) | 2,082 | box-built truck (forge body, had no model) |
| `kenney_race.glb` | Kenney Car Kit `race.glb` | Kenney, CC0 (same zip) | 1,952 | box-built buggy (forge body, had no model) |
| `kenney_delivery.glb` | Kenney Car Kit `delivery.glb` | Kenney, CC0 (same zip) | 2,476 | spare truck variant |
| `kenney_debris_door.glb`, `kenney_debris_bumper.glb`, `kenney_debris_tire.glb`, `kenney_debris_drivetrain.glb` | Kenney Car Kit debris parts | Kenney, CC0 (same zip) | 68 / 116 / 288 / 412 | (new) destruction debris parts — the seam for INT2's fracture pipeline, see §5 |
| `vehicles/Textures/colormap.png` (+ `LICENSE-Kenney.txt`) | Kenney Car Kit shared colour map + licence | Kenney, CC0 (same zip) | — | (support file; exported GLBs embed the map, this copy is a spare) |
| `quaternius_pickup.glb` (+ legacy `assets/models/vehicle_pickup.glb`) | Quaternius Pickup Truck (Poly Pizza mirror) | Quaternius via Poly Pizza, CC0 — https://poly.pizza/m/qn4grQgHm8 — model page reads "Public Domain (CC0)". Direct Quaternius site is a Google Drive folder only (https://quaternius.com/packs/cars.html → Drive folder `1fKlbDry77iY8KlEoxzUxIAZQL_XhzWlA`, no direct file URL); the Poly Pizza GLB is the same model, licence verified on its page | 6,432 → 3,499 (Blender COLLAPSE decimate 0.544) | `vehicle.gd` box-built pickup body |
| `quaternius_truck.glb` | Quaternius Truck | Quaternius via Poly Pizza, CC0 — https://poly.pizza/m/cXw6oiFtZ8 | 7,474 → 3,799 (decimate 0.508) | spare truck variant |
| `quaternius_police.glb` | Quaternius Police Car | Quaternius via Poly Pizza, CC0 — https://poly.pizza/m/BwwnUrWGmV | 3,232 | spare police variant |
| `tank_mbt.glb` | 3DAssets.dev "Main Battle Tank" (id 23667) | 3DAssets.dev, CC0 1.0 — pack https://3dassets.dev/packs/armoured-column-and-field-camp (manifest https://3dassets.dev/api/v1/packs/armoured-column-and-field-camp, `licenseLabel: CC0 1.0 Universal`) | 2,040 | (new) drivable tank — `scripts/tank.gd` |
| `tank_light.glb` | 3DAssets.dev "Light Tank" (id 23673) | 3DAssets.dev, CC0 1.0 (same pack) | 1,412 | spare light tank |
| `missile_truck.glb` | 3DAssets.dev "Mobile Rocket Launcher" (id 23671) | 3DAssets.dev, CC0 1.0 (same pack) | 1,176 | (new) missile carrier |
| `supply_truck.glb` | 3DAssets.dev "Supply Truck" (id 23674) | 3DAssets.dev, CC0 1.0 (same pack) | 744 | spare supply truck |
| `armoured_car.glb` | 3DAssets.dev "Armoured Car" (id 23669) | 3DAssets.dev, CC0 1.0 (same pack) | 536 | spare armoured car |
| `helicopter.glb` | 3DAssets.dev "Heavy Lift Ramp Helicopter" (id 32805) | 3DAssets.dev, CC0 1.0 — https://3dassets.dev/assets/aircraft-fleet-and-airfield-heavy-lift-helicopter-b2f9f0bb | 41,076 → 7,991 (Blender COLLAPSE decimate 0.195) | `world.gd` box-built drop plane visual is UNCHANGED (plane is world.gd's, out of scope); the heli is the loot-drop / event carrier model, ready for the world hook |
| `flag_pole.glb` | 3DAssets.dev "Flag Pole" (id 23700) | 3DAssets.dev, CC0 1.0 (same armoured-column pack) | 298 | (new) flag poles — `scripts/flags.gd` |

Scale notes: Kenney cars ship at 2.5–2.7 m long, so `vehicle.gd`
scales them ×1.45–1.65 to ~4.2 m; Quaternius pickup is 5.18 m
(×0.85); the MBT is 9.77 m (×0.65 ≈ 6.35 m). All source models
are +Z-forward in glTF; Godot drives toward −Z, so every model
gets a 180° yaw in `vehicle.gd` (`MODEL_YAW = PI`, verified in
the showcase screenshots).

## 2. Weapons + missiles — integrated

All from the **3DAssets.dev Mega Weapon Pack** (173 GLBs),
CC0 1.0 — https://3dassets.dev/packs/mega-weapon-pack — manifest
https://3dassets.dev/api/v1/packs/mega-weapon-pack. Per-model
licence in the manifest: `{"slug":"cc0-1.0","name":"CC0 1.0
Universal","attributionRequired":false}`. **All designs are
invented** (manifest: "Original invented design: no real make,
model, manufacturer or marking is represented"). The manifest
also flags the models as AI-generated (`aiGenerated: true`,
`aiModel: claude-opus-5`) — recorded honestly; they are still
CC0 and licence-clean for this use. Originals are 13k–71k tris,
so every one was Blender-decimated to a phone budget; the
`Muzzle` empty was added at the manifest's muzzle-connector
coordinates, and the rigid node animation clips (magazine /
charge / bolt / slide) survive in the GLB but are **not yet
wired to gameplay** (no reload-animation hook exists).

| File | Source model (id) | Tris (orig → shipped) | Replaces |
|---|---|---|---|
| `assets/models/weapons/weapon_rifle.glb` (+ legacy `assets/models/weapon_rifle.glb`) | Standard Assault Rifle (33318) | 37,936 → 2,497 | primitive rifle |
| `weapon_pistol.glb` (+ legacy) | Service Pistol (33296) | 29,560 → 1,797 | primitive pistol |
| `weapon_shotgun.glb` (+ legacy) | Pump Shotgun (33311) | 37,080 → 2,518 | primitive shotgun |
| `weapon_smg.glb` (+ legacy) | Folding Stock SMG (33303) | 31,500 → 2,195 | primitive SMG |
| `weapon_rocket.glb` (+ legacy) | Shoulder Rocket Launcher (33349) | 51,880 → 2,806 | primitive rocket launcher |
| `weapon_sniper.glb` (+ legacy `assets/models/weapon_sniper.glb`, NEW) | Chassis Bolt Sniper (33335) | 71,328 → 3,002 | (new) sniper family — forge fallback was the rifle |
| `weapon_lmg.glb` (+ legacy `assets/models/weapon_lmg.glb`, NEW) | General Purpose Machine Gun (33343) | 47,548 → 2,994 | (new) LMG family — forge fallback was the rifle |
| `weapon_grenade.glb` | Fragmentation Grenade (33355) | 13,224 → 998 | (new) thrown-grenade model; `grenade.gd` still builds its own procedural grenade — wiring the GLB in is a follow-up (grenade.gd is outside INT3b's files) |

Missiles: `scripts/ballistics.gd` `Missile` — smoke trail,
raycast-hit detonation via `ExplosionFx` + `ExplosionForce`,
fired by the tank cannon (`tank.gd` `fire_cannon()`). Rocket
launcher uses the same path. No separate missile model file —
the warhead is a procedural cylinder (the rocket GLB is the
hand-held launcher).

## 3. GEVP decision — NOT installed (with evidence)

**Godot Easy Vehicle Physics**, MIT —
https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics — repo
cloned 2026-12-02, `LICENSE` read (MIT, © 2024 David Shoemaker,
portions © 2021 Dechode, © 2024 Baron Wittman), 1,076-line
`addons/gevp/scripts/vehicle.gd` read. **Decision: NOT
installed.** Evidence: its controller is `class Vehicle extends
RigidBody3D` with per-wheel `RayCast3D` nodes and a recommended
physics tick ≥ 120 Hz; Desert Storm's car is a `CharacterBody3D`
whose enter/exit + passenger-gluing + `take_damage` RPC
interfaces live in `player.gd` / `world.gd` — files outside
INT3b's scope. Swapping the base would break those interfaces.
Instead the GEVP tuning was **ported** into the arcade
controller (`scripts/vehicle.gd`): speed-sensitive steering
with high-speed decay, smoothed steering / countersteer,
accel taper near top speed, and damage-as-handling (hurt car
loses power, pulls to one side, wobbles). This is also the
**Chaos Vehicles equivalent** (UE5 mapping, §6). No GEVP code
was copied into the project, so no GEVP licence notice is
owed in the build; the repo is credited here.

## 4. Tank deliverable — DELIVERED

`scripts/tank.gd` (extends `vehicle.gd`): drivable, 3 seats
(driver + gunner + passenger), VehicleForge tank stats
(top 12, accel 7, turn 0.8, 400 HP), turret built at runtime
by reparenting the MBT's three `turret*` meshes under a
`TurretPivot` (idle sweep + `aim_turret(yaw)` API), cannon via
`fire_cannon()` → `Ballistics.spawn_missile` (damage 120,
radius 9, 2.5 s reload). **Honest gap:** no `player.gd` hook
exists to fire the cannon from driver input (`player.gd` is
outside INT3b's files) — `fire_cannon()` is the documented
integration point for the next pass.

## 5. RETROFLESHED decision — NOT USED (licence verified)

**RETROFLESHED Arsenal — 128 FREE 3D Guns**,
https://retrofleshed.itch.io/arsenal-128-free-3d-guns — page
fetched and read 2026-12-02. Licence text on the page:
"Free for commercial and personal projects: games, apps,
VR/AR, films and videos. No royalties and no credit needed (a
mention of RetroFleshed is always appreciated). You can change
the assets however you like" — with the limits: you may NOT
"sell the assets themselves as an asset pack, a model library
or an AI training dataset. The audio is CC0. Full terms in
LICENSE.txt." **So: permissive for games, but NOT CC0.**
Decision: **NOT USED, NOT SHIPPED.** Reasons: (1) the
download is 432 MB+ (GLB set ~1 GB total) behind itch.io's
pay-what-you-want flow, not fetchable from this VM; (2) the
Mega Weapon Pack (CC0, direct CDN, §2) already covers every
weapon family. If a later pass wants its articulated parts /
sockets, download it on a machine with itch access, read
`LICENSE.txt` inside the zip, and record it here first.

**Also NOT used (recorded so nobody re-tries them blind):**
- Polyy.AI Guns Packs 1+2 (CC0, https://polyyai.itch.io/3d-low-poly-guns-pack) — itch download flow, not fetched; Mega covers the need. Full-detail guns are 50–65k tris; only the LOW LOD zips would ever be phone-safe.
- 3dmodelscc0 Guns & Explosives Pack (CC0, itch) — not fetched; Mega grenade covers throwables.
- Sketchfab "Free Standard" incl. Ka-52 Alligator — licence NOT verified, **DO NOT SHIP** without a page check.
- Godot Destruction Core — **2D ONLY, DO NOT USE**.
- ShatterKit — **PAID $19.99, DO NOT USE**.
- Quaternius Animated Tanks (FBX/OBJ/Blend) — not used; the 3DAssets.dev MBT (§1) is a real tank GLB at 2,040 tris and needed no conversion beyond re-export.

## 6. UE5 / Unity techniques → Godot equivalents (INT3b slice)

Game stays in **Godot 4.7.2** — no port. UE5/Unity editors
cannot run on this VM and rebuilding the game is not feasible;
their newest *techniques* are adopted as Godot equivalents.

| AAA technique | Godot equivalent (INT3b) | Status / licence |
|---|---|---|
| UE5 **Chaos destruction** | VoronoiShatter (MIT) + Jummit godot-destruction-plugin (MIT) + Blender Cell Fracture (GPL tool, output meshes are ours) — pre-fractured swap system | INT2 owns the destruction engine. INT3b's seam: `vehicle.gd` `_explode()` calls `ExplosionForce.spawn_debris()`; that call is marked in-code as the place to swap in pre-fractured shards, and the Kenney debris parts (§1) are the first shard set. No Chaos code exists or was copied. |
| UE5 **Chaos Vehicles** | GEVP vehicle physics (MIT) | Evaluated, NOT installed — §3 (RigidBody3D vs CharacterBody3D interface break). Tuning ported instead. |
| Unity **VFX Graph** | GPUParticles3D + shader-driven effects | Trail stays CPUParticles3D (project's mobile-safe standard); detonation shockwave is a shader-driven expanding ring (`Ballistics.spawn_shockwave_ring()`, one draw call, procedural — the VFX Graph pattern). No Unity code. |
| UE5 Nanite / Lumen / TSR / VSM, Unity GPU Resident Drawer / APV | — | NOT INT3b's slice (PERF1/INT4 own them); documented in `docs/integrated-build-plan.md`. No proprietary code imported. |

## 7. Quixel Megascans — LICENCE CORRECTED 2026-12-02

**The user was right; the old "Unreal-only" claim is
withdrawn.** Verified fresh by web search on 2026-12-02
(multiple independent sources: venogame.com, twirl.tools,
evermotion.org, 3dart.it, whatvis.com): **the full Quixel
Megascans library (~23,000 photoscanned assets) is FREE on Fab
since 5 November 2026 under the Fab Standard License, usable in
ANY engine or tool including Godot — NOT Unreal-only.**
Fab Standard License summary (per the verification): usable
commercially or privately, with any compatible tool (not only
Unreal Engine), modifiable, shippable inside a commercial
project; **no standalone redistribution/resale of the assets
themselves**; Personal/Professional tiers at **$100k revenue
(last 12 months)**; AI training on Megascans/Megaplants now
allowed; 2025 buyers refunded to Epic Account Balance.
**Cautions that still apply:** tree packs + scenes are
Unreal-only; check EACH listing's licence text before release;
Fab downloads need an Epic Games account sign-in (no direct
curl download from this VM — INT2 owns the download step).
**Status in this pass:** INT2 has imported **no** Megascans
sets yet (verified: no megascans files in the project).
INT3b therefore imported **none** either — no duplication.
What INT3b did: a reuse hook in `vehicle.gd`
(`apply_megascans_materials()`, sets at
`res://assets/textures/megascans/<set>_{Color,NormalGL,Roughness}.jpg`)
and a wanted-set list in `weapons.gd`
(`MEGASCANS_WEAPON_MATS`). Wanted vehicle sets:
painted_metal_desert (bodies), rubber_tire (wheels),
olive_canvas (tank skirts/covers). Wanted weapon sets:
gunmetal_blued, polymer_black, walnut_wood, brass. When INT2's
sets land, one call applies them; until then the GLB flat
colours stand and the hook warns once. **MetaHuman note (INT1
owns):** from UE 5.6 MetaHuman characters/animation may be used
in any engine (official metahuman.com/license), free under $1M
revenue — not INT3b's files. **Unity Asset Store assets remain
Unity-only — NEVER import into Godot.**

## 8. Flags

`scripts/flags.gd` — pole model is the 3DAssets.dev Flag Pole
(CC0, §1); cloth is a procedural subdivided plane with a
vertex-shader wind wave + gust impulse (no bone chain — cheaper
on a phone). 8 default placements copied from `map.gd`
`HOUSE_SPOTS` / `VEHICLE_SPOTS` (house fronts, vehicle/race
start, centre POI). **Map hook for INT2:** call
`DesertFlags.spawn_all(parent)` when the map is built; do not
edit `map.gd` from this side. Flags react to explosions via
`DesertFlags.apply_gust(center, radius, strength)`.

## 9. Ballistics / penetration

`scripts/ballistics.gd` — implements the Ballistic Penetration
System idea (Godot Asset Library #4356, by Lakamfo, **MIT**)
as GDScript rules, NOT a vendored addon (the addon is a demo
scene whose scripts assume its own tree). Rules: rifle 40 /
sniper 90 / LMG 55 / SMG 25 / pistol 15 / shotgun 0 / rocket 0
(detonates); wood 0.3 m, concrete 0.3 m, metal 0.3 m, glass
0.02 m, dirt 0.5 m; damage falls off per layer, max 2
penetrations. The same table is mirrored in `weapons.gd`
(`PENETRATION_POWER`) for the shooting code to read.

## 10. Forge link (data-only files — NOT edited by INT3b)

- `vehicle_forge.gd` `MODEL_BASE` still lists sedan / truck /
  buggy / tank / plane as `""` (no model) with SUV fallbacks.
  **That is now stale:** sedan/truck/buggy/tank GLBs exist
  (`vehicle.gd` `VEHICLE_MODELS` is the live table). The forge
  owner should update `MODEL_BASE`/`MODEL_FALLBACK` to the
  `assets/models/vehicles/` paths; `apply_variant()` in
  `vehicle.gd` already consumes the forge dicts.
- `weapon_forge.gd` `MODEL_BASE` still lists sniper / lmg as
  `""` with rifle fallback. **Stale:** both GLBs now exist at
  `assets/models/weapon_sniper.glb`, `assets/models/weapon_lmg.glb`
  (and `assets/models/weapons/`). Forge owner update needed.
- `model_loader.gd` was NOT edited (out of scope). Its
  `VEHICLES`/`WEAPONS` tables still map suv/pickup and the 5
  original weapons — those legacy paths now hold the new
  models (§1–2), so `load_vehicle()` / `load_weapon()` return
  real models. New bodies (sedan, tank, …) are loaded by
  `vehicle.gd` directly; a `ModelLoader` table update is a
  follow-up for whoever owns that file.

## 11. Files changed / created by INT3b

- NEW `assets/models/vehicles/` (19 GLBs + `Textures/colormap.png` + `LICENSE-Kenney.txt`)
- NEW `assets/models/weapons/` (8 GLBs)
- OVERWRITTEN `assets/models/weapon_{rifle,pistol,shotgun,smg,rocket,sniper,lmg}.glb` (sniper/lmg new files) and `assets/models/vehicle_{suv,pickup}.glb` (identical copies of the new models, for the `ModelLoader` contract)
- NEW `scripts/ballistics.gd`, `scripts/flags.gd`, `scripts/tank.gd`
- EDITED `scripts/vehicle.gd` (driving/physics + tank sections only), `scripts/weapons.gd` (ballistics/penetration section + sniper/LMG entries)
- NEW `docs/attribution-int3.md` (this file)
- NEW `scenes/int3b_showcase.tscn` + `scripts/int3b_showcase.gd` (proof harness only, not part of the game)
- NOT edited: `player.gd`, `bot.gd`, `main.gd`, `world.gd`, `map.gd`, `model_loader.gd`, `project.godot`, any other `.tscn`, the forges, `grenade.gd`, `destruction.gd`.

## 12. What is NOT done (honest gaps)

- Tank cannon has no driver-input hook (`player.gd` owns shooting; `fire_cannon()` is the API for the next pass).
- `grenade.gd` still builds a procedural grenade; the new grenade GLB is not wired in.
- Weapon reload animations from the Mega GLBs are in the files but not played (no animation hook in `player.gd`).
- Helicopter has no flight path / loot-drop wiring (`world.gd` owns the plane; heli is the model for that hook).
- No Megascans textures are in the project yet (INT2 import pending; hook ready).
- No live phone test was run (none in this environment).
- The `performance-budget.md` licence table still says Megascans are "Free ONLY for Unreal projects" — stale line from before the correction; it belongs to PERF1/coordinator to fix, not INT3b's files.
