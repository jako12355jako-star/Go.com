# MEGA RESEARCH — Vehicles, Weapons & Destruction
## Desert Storm (Godot 4.7.2) — Researcher R3
**Date:** 2026-12-02 · **File:** `research-reference/mega-vehicles-weapons.md`
**Rule followed:** every URL below was returned by a search or opened directly on 2026-12-02. No URL was invented. Where a license could not be read on the primary page, the entry says so — re-check the license on the download page before shipping.

> **Reality check (read first).** Nearly every free/CC0 vehicle and weapon model is **low-poly stylised**, not photoreal AAA. No free pack will make a phone game look like Battlefield 6 or GTA VI pixel-for-pixel. The honest way to rival them with free tech is the combination: **one consistent stylised art style + the best open vehicle physics (GEVP / Dechode) + real destruction (Voronoi / Cell Fracture) + a deep Gunsmith + cinematic FX and polish**. A mixed bag of random models looks worse than a coherent low-poly set. Pick ONE style family (Quaternius + Kenney is the safest pair — same low-poly language, both CC0, both with GLB) and build everything else to match it.

> **Legal lines that never move.** Original designs only, no branded logos, no real manufacturer names on cars, no ripped assets from BF/CoD/GTA. Sketchfab "Free Standard" ≠ CC0 (see §7). "Free to download" ≠ free to ship commercially — check each page.

---

## 0. How to use this file

- **Godot 4.7 import:** drop `.glb` straight into the project — Godot imports glTF natively (materials, textures embedded). `.gltf` + `.bin` works too, keep the pair together. `.fbx`/`.obj` → convert first with Blender 4.0.2 (`blender --background --python` batch convert, or File → Import → Export glTF). Kenney GLBs keep colours in a separate `Textures/colormap.png` — copy it next to the models.
- **Scale check:** Kenney/Quaternius/KayKit are metre-scale, Y-up — matches Godot. Poly Pizza models vary wildly in scale/orientation — always re-scale in Blender before import.
- **Mobile budget:** a phone target wants vehicles ≈ 2–6k tris, weapons ≈ 1–3k tris in hand, destruction chunks capped (see §5). The "full-detail" versions of several packs below (50–65k tris per gun) are **not** phone-safe — use their low-poly LOD zips.
- **Attribution:** CC0 needs no credit, but keep a `CREDITS_ASSETS.md` anyway (provenance protects the project). CC-BY/CC-BY 3.0/4.0 **must** be credited — keep the author + link in the file.

---

## 1. VEHICLE MODELS — CC0 / free packs

### 1.1 The big three (start here — all CC0, all GLB-ready)

| Pack | Contents | License | Format | URL |
|---|---|---|---|---|
| **Quaternius — Ultimate Vehicles Pack** | Cars, trucks, vans, SUVs (finished models) | CC0 | GLB included | https://quaternius.com/packs/ultimatevehicles.html |
| **Quaternius — Cars Pack** | NormalCar1/2, SUV, Taxi, SportsCar (~3k tris each) | CC0 | FBX/OBJ/glTF (convert to GLB) | https://quaternius.com/packs/cars.html |
| **Kenney — Car Kit** | 45 assets: sedan, SUV, truck, van, ambulance, fire truck, garbage truck, delivery, karts, **plus vehicle debris parts** (bumper, door, drivetrain, tyre, axle, nut, bolt) — debris is gold for destruction | CC0 | FBX, GLB/glTF, OBJ, PNG | https://kenney.nl/assets/car-kit |
| **Kenney — Toy Car Kit / Racing Kit / Train Kit / Watercraft Kit / Tower Defense Kit** | Toy cars, racers, trains, boats, turrets | CC0 | GLB | via https://kenney.nl/assets/car-kit (related packs) |
| **KayKit — City Builder Bits** | 41 models: hatchback, sedan, station wagon, police car, taxi (~1.2k tris each), buildings, roads, street lights | CC0 | glTF, OBJ | https://www.tyrbo.ai/free-game-assets/kaykit-city-builder-bits |

**Catches:** Quaternius packs download from Google Drive — Drive sometimes answers "Quota exceeded"; retry later or take the same model from Quaternius's own uploads on Poly Pizza (poly.pizza/u/Quaternius) if that model's page says CC0. Kenney asks for a donation first — click "Continue without donating", it's free. Kenney GLB colours live in a separate `colormap.png`.

### 1.2 Tanks, military, aircraft, helicopters

| Asset | Contents | License | Format | URL |
|---|---|---|---|---|
| **Quaternius — Animated Tanks Pack** | 4 rigged + animated low-poly tanks (Tank3 6,544 tris, Tank4 11,402 tris, 4 anim clips each) | CC0 | FBX/OBJ/Blend (convert to GLB) | http://gamingworld.uk/assets/quaternius-animatedtanks (mirror page; original at https://quaternius.com/) |
| **Quaternius — Public Transport Pack** | 12 vehicles incl. ambulance, school bus, train | CC0 | glTF | https://quaternius.com/ (pack index) |
| **Quaternius — Ultimate Spaceships / Modular Train / Ships / Turrets** | Spaceships, trains, ships, turrets | CC0 | glTF/FBX/OBJ | https://quaternius.com/ |
| **3DAssets.dev — Heavy Lift Ramp Helicopter** | Heavy-lift transport heli, rear ramp, 5-blade rotor, 17.86×5.26×25.49 m, self-contained GLB | CC0 | GLB (CDN) | https://3dassets.dev/assets/aircraft-fleet-and-airfield-heavy-lift-helicopter-b2f9f0bb |
| **Mint — Civilian Utility Helicopter** | Light utility heli, 2.1 MB GLB, 19,576 tris, realistic style | CC0 | GLB | https://mint.gg/free-3d-models/civilian-utility-helicopter |
| **PalmStudio — Voxel War Pack: Vehicles** | Airplane, jeep, motocross bike, 2 tanks, military truck; 3 texture variants each | Free for personal + commercial (no redistribution/resale of raw files); credit appreciated | OBJ/FBX/GLB | https://palmstudio.itch.io/voxel-war-pack-vehicles |
| **akuyzer — Cars, Police & Vehicles** | 24 models: sedans, vans, pickups, taxi, police, armoured vehicle, vintage cars, tank, plane, rocket | Free for personal + commercial (no resale/redistribution of raw files); **AI-generated (Tripo3D) then cleaned** — check each model | GLB + FBX, PBR textures | https://akuyzer.itch.io/vehicles-pack |
| **dziemo — Cartoon Tank** | Single cartoon tank, 411 kB zip | CC0 | (zip) | https://dziemo.itch.io/cartoon-tank |
| **Tank Foundry (Baziliq Games)** | 20 modular tanks (T-34-85, M4 Sherman, AMX-13, Tiger I, Maus, M1 Abrams, Leopard 2A6, …) — 20 hulls × 20 turrets × 20 guns = 8,000 combos; **4 vehicles + 12 modules FREE in the demo** (T-34-85, M24 Chaffee, Tiger I, KV-2) | Commercial Asset Licence 1.0 (free demo samples included; full pack paid) | GLB, .blend, JSON | https://baziliqgames.itch.io/tank-foundry-modular-tank-asset-pack |
| **Ka-52 Alligator (Sketchfab, rran81)** | Attack helicopter, coaxial rotors, PBR, glTF/GLB | ⚠️ **"Free Standard" — NOT CC0.** Free to download; commercial use needs a licence check on the page | glTF/GLB | https://sketchfab.com/3d-models/ka-52-alligator-russian-army-warno-mod-8e44eff6dd094cc69ff39d51ca05a313 |
| **Meshy / Rigmodels** | Huge catalogues of helicopters, jets, tanks | Mixed — **many require a free account to download; licences vary per model**; verify each | STL/OBJ/FBX/GLB | https://www.meshy.ai/tags/rotor · https://rigmodels.com/?searchkeyword=war |

**Motorcycles / buggies:** Kenney Car Kit has karts + a buggy family; Quaternius Cyberpunk Game Kit has a pickup + tank (see JadeRealms index). No good free CC0 standalone motorcycle pack was found — **gap**: build the bike by kitbashing Kenney kart wheels + a custom frame, or take the motocross bike from PalmStudio's Voxel War Pack.

### 1.3 Aggregators / mirrors (how to find more without re-searching)

- **Cinevva free vehicle library** (430 CC0 models, per-model GLB, vertex counts + dimensions listed): https://app.cinevva.com/game-assets/free-3d-vehicle-models
- **JadeRealms / 3DModelHub** (15,910 entries, filter by source/license, 3D preview): https://3dmodelhub.io/categories/vehicles/?source=huggingface&page=4
- **Robokade models guide** (licence table, Kenney/Quaternius/KayKit pack matrix, conversion notes): https://robokade.com/docs/models.html
- **Flockbay — free vehicle models** (685 models from 7 Kenney packs, all CC0): https://flockbay.com/assets/free-vehicle-3d-models/
- **Eclair Assets — Car Kit GLB Pack** (50 GLB, Kenney source, licence kept): https://eclair-assets.itch.io/car-kit-glb-pack-50-free-cc0-3d-models
- **Snida** (repacked GLBs with embedded textures, e.g. Kenney fire truck): https://www.snida.app/m/firetruck
- **NeonRoof free asset index** (100 packs, verified direct downloads): https://neonroof.com/software/game-assets
- **3DValley transport index** (503 CC0 transport models incl. Poly Haven + KayKit + Kenney): https://3dvalley.com/3d-models/transport

---

## 2. VEHICLE PHYSICS — Godot 4.7 (the handling is the game)

### 2.1 Use this one first — Godot Easy Vehicle Physics (GEVP)

- **Repo (verified opened 2026-12-02):** https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics — **MIT, 413 stars, 44 forks**, `addons/gevp`, Godot 4.2+.
- **Asset Library:** https://godotengine.org/asset-library/asset/2558 (v1.0.9, 2025-06-23, MIT, by DAShoe) · Mirror: https://gamingworld.uk/assets/h7-gh-godot-easy-vehicle-physics
- **What it is:** raycast rigid-body car controller, **all parameters in one script (`vehicle.gd`) with tooltips**. Steering assists, countersteer assists, traction control, ABS, stability assist, in-air assist, automatic gearbox, locking differentials, tyre-grip assists, **calculated suspension** (spring/damping rates computed from ratios + weight distribution — the hard part, done for you).
- **4 demo vehicles included:** `demo_arcade` (grippy, lots of assists), `demo_simcade` (near-real with assists), `demo_monster_truck` (few assists), `demo_drift` (easy drifting). **Map these to Desert Storm directly: buggy = arcade, SUV/pickup = simcade, monster truck = monster_truck, drift = handbrake-turn desert racer.**
- **Works with Godot + Jolt physics. Physics tick ≥120 Hz recommended.** Demo cars use Kenney Car Kit models.
- **Godot import:** copy `addons/gevp` into the project, enable plugin, instance a demo scene, swap the mesh for a Quaternius/Kenney GLB, retune the single script. Multi-passenger = add passenger `Node3D` seats as children; GEVP doesn't do seats — the game script parents passengers to seat markers.

### 2.2 The sim-grade ladder (when GEVP isn't enough)

| System | What it adds over GEVP | License | URL |
|---|---|---|---|
| **Dechode — Godot Advanced Vehicle** | Pacejka + brush tyre models, RWD/FWD/AWD, tyre wear, fuel consumption (BSFC), LSD/open/locked diffs, manual clutch + gearbox, torque curves. **The sim reference GEVP is built on.** Needs physics FPS ≥120 (project uses 240). | MIT | https://github.com/Dechode/Godot-Advanced-Vehicle |
| **ketanp1204 — Godot_RaycastVehicle** | Full modular framework: engine/gearbox/differential/wheels/lights/doors as components, 180 Hz physics, signal-driven, Jolt + Debug Draw 3D. Best architecture reference for a multi-vehicle game. | (check repo LICENSE) | https://deepwiki.com/ketanp1204/Godot_RaycastVehicle/1-overview · wheels deep-dive: https://deepwiki.com/ketanp1204/Godot_RaycastVehicle/3.2-physics-and-wheel-system |
| **nani-raycast-wheel** | Minimal raycast tyre + suspension script (Godot 4.1.2), based on Dechode + gdsim tutorials | (check repo LICENSE) | https://github.com/tokyogeometry/nani-raycast-wheel/blob/HEAD/README.md |
| **gdsim / Driving Simulator Workshop** (lupine-vidya, itch.io) | The tutorial series Dechode credits; autocross + custom setups, suspension geometry, tyre flex | (check page) | Referenced from https://github.com/Dechode/Godot-Advanced-Vehicle and https://www.overtake.gg:443/threads/car-racing-sims-in-open-source-godot-engine.222014/ |
| **Built-in VehicleBody3D + VehicleWheel3D** | Zero-install fallback. **Godot docs themselves warn: "known issues, isn't designed to provide realistic 3D vehicle physics"** — use only for simple arcade cars, or as a placeholder while GEVP is integrated | Godot (MIT) | https://docs.godotengine.org/en/4.1/classes/class_vehiclewheel3d.html |
| **gd-agentic-skills — racing skill** | Expert blueprint: arcade vs sim tuning, drift (reduce friction + boost on exit), rubber-band AI, camera feel (FOV with speed), raycast suspension pattern | (repo licence) | https://github.com/23skdu/gd-agentic-skills/blob/HEAD/skills/godot-genre-racing/SKILL.md |

**Handling model for Desert Storm (recommended):** GEVP as the base controller (arcade/simcade presets per vehicle class) + Dechode's tyre/diff ideas ported as tuning tables + **damage model**: per-wheel health, body deformation *as a handling modifier* (bent axle = pull to one side, damaged wheel = wobble), engine smoke/fire/explosion stages. That is the GTA VI lesson in miniature (see §8): damage must change how the car drives, not just its HP bar.

### 2.3 Vehicle destruction stages (design spec, free to implement)

1. **Cosmetic:** dents (swap to a dented material / spawn dent decals), broken windows (Breakable Glass, §5), lost doors/bumpers — **Kenney Car Kit already ships debris parts (door, bumper, drivetrain, tyre) as separate models.**
2. **Degraded:** smoke (GPUParticles3D), engine misfire (GEVP engine_force scaled down), steering pull, one wheel wobble.
3. **Critical:** fire (particles + point light + damage-over-time to occupants), fuel leak decal.
4. **Destroyed:** explosion (flash light + shockwave ring + debris RigidBody3D chunks + smoke column), wreck stays as cover, wheels can detach as physics props.
5. **Multi-passenger:** driver + 3 seats; passengers can shoot from windows (GTA-style drive-by), exit with E, vehicle keeps rolling with handbrake if driver dies.

---

## 3. WEAPON MODELS — CC0 / free packs

### 3.1 The big three (start here)

| Pack | Contents | License | Format | URL |
|---|---|---|---|---|
| **Quaternius — Ultimate Guns Pack** | **40 models**, animated, textured: pistols, revolvers, SMGs, assault rifles, shotguns, sniper rifles (page shows 40 models; Poly Pizza bundle lists 25) | CC0 (per pack page + multiple independent attestations; re-check on download) | FBX, OBJ, Blend (**no GLB in the pack — convert in Blender**) | https://quaternius.com/packs/ultimategun.html · bundle mirror: https://poly.pizza/bundle/Ultimate-Guns-Pack-cpgUfI4t2F |
| **RETROFLESHED Arsenal — 128 FREE 3D Guns** | **128 guns, 16 classes × 8**: AK-47/AKM, AK-74M, HK416D, M4A1 SOPMOD, SCAR-L, snipers, LMGs, minigun, launchers, revolvers… **Articulated parts (slides, bolts, triggers, hammers, magazines as separate named parts), 3 LODs per gun (LOD0 3.2–9.4k tris — phone-safe at LOD1/2), attachment sockets, PBR textures, muzzle flashes + 97 real gun sounds (CC0 field recordings)**. v2.1 (30 Nov 2026) reworked 81 guns against real side photos. | "Free for commercial and personal games" on the page — **confirm the exact licence text on the download page before shipping** | glTF/GLB + FBX + .blend | https://retrofleshed.itch.io/arsenal-128-free-3d-guns |
| **3DAssets.dev — Mega Weapon Pack** | **173 GLB models, 156 MB**: 12 handguns, 8 SMGs/PDWs, 7 shotguns, 14 assault/battle rifles, 12 marksman/sniper/anti-materiel rifles, 6 machine guns, 6 launchers, 10 explosives/throwables, 20 melee, 4 thrown weapons, **30 attachments**, gun racks, gunsmith bench with vice, ammo cans/crates, modular armoury room shell. **All designs invented — no real make/model/manufacturer/calibre/trademarked silhouette.** Per-model CDN URLs; manifest JSON available. | CC0 | GLB (self-contained, textures embedded) | https://3dassets.dev/packs/mega-weapon-pack |
| **3dmodelscc0 — Free CC0 Guns & Explosives Pack** | 19 models: AK-47, M4A1, sniper rifle, shotgun, Grease Gun M3, Luger, Makarov, Suomi KP, flare gun, frag/flash/smoke/M24 grenades, **C4, claymore mine, anti-tank mine, Molotov, pipe bomb, nuclear bomb** | CC0 | (zip; community GLB conversion noted in comments — verify the format you download) | https://3dmodelscc0.itch.io/free-cc0-guns-explosives-pack |
| **Polyy.AI — 3D Low-Poly Guns Pack 1 + 2** | 25 + 25 guns: pistol, revolver, SMGs, wood-furniture AR, bullpup, pump + sawed-off shotgun, bolt sniper, belt-fed LMG, minigun, rocket launcher, grenade launcher, flamethrower, magnum, anti-materiel rifle, grenade launcher… **Two versions each: full (50–65k tris — NOT phone-safe) and low (6–11k tris)** | CC0 | GLB + PBR textures | https://polyyai.itch.io/3d-low-poly-guns-pack · https://polyyai.itch.io/3d-low-poly-guns-pack-2 |
| **juggypuggy — Low Poly PSX Weapons Pack** | 43 weapons + ammo, **one atlas, one material, ONE draw call**, 1,980 tris total: pistols, SMGs, rifles, shotguns, LMG, rocket launcher, melee, magazines, cartridges, belt, ammo tin. Real-world-scale (bolt rifle 1.23 m). Generic names, no trademarks. | CC0 | GLB (embedded texture), FBX, PNG atlas | https://juggypuggy.itch.io/low-poly-psx-weapons-pack |

### 3.2 Single models & smaller packs (fill the gaps)

| Asset | Notes | License | URL |
|---|---|---|---|
| **OpenGameArt — low poly modern weapons (Casti_131)** | AUG A3, M16A4, 416, M4A1, SCAR-L, Barrett M107, AK-103, XM8, MP5, Glock 18, Beretta M9, M1911, Desert Eagle, G36C, AA-12, AK-47, M134, Browning M2 — one .blend, 332 kB | **CC-BY 3.0 (attribution required)** | https://opengameart.org/content/low-poly-modern-weapons |
| **OpenGameArt — CC0 3D Weapons collections** | Curated CC0 sets: Sten SMG, combat knife, low-poly shotgun, M16, Lee-Enfield, Benelli M1, double-barrel, RPG-7, Sticky-Bomb, etc. | CC0 (per item — check each) | https://opengameart.org/node/66747 · search: https://opengameart.org/art-search-advanced?keys=gun&field_art_type_tid%5B%5D=10&sort_by=score&sort_order=DESC&items_per_page=144 |
| **nisu / 3dmodelscc0 — M4A1 Assault Rifle** | The M4A1 used as the base of the "Steel Tide" composite build (see §3.3) | CC0 | https://opengameart.org/users/nisu |
| **Stein Games — Free Classic Weapons Pack** | AK-47, MP5, MAC-10, M14, M700, 1911, TEC-9, lever-action; 2048 px PBR; high-poly, no LODs (decimate for mobile) | CC0 | https://stein-indie.itch.io/classic-weapons-pack |
| **Sketchfab — M4A1 by bubas137** | 23.2k tris, 11.9k verts | **CC-BY (attribution required)** | https://sketchfab.com/3d-models/m4a1-5f4e5a4418c242ce8a8bcbfade27e8f8 |
| **Poly Pizza — search "AK47"** | AK-47, AKM, AWP-style sniper, Beretta 93r, FN P-90, revolvers, shotguns, RPG-7, kukri, sickle, cleaver… per-model licence | CC0 or CC-BY **per model — check each page** | https://poly.pizza/search/AK47 |
| **Kenney — Blaster Kit** | 20+ blasters, targets, bullets, crates, silencer, throwables, smoke (sci-fi side) | CC0 | via https://kenney.nl/assets/car-kit (related packs) |

### 3.3 Worked example — how another Godot project wired all of this

**Operation Steel Tide** (open-source, GitHub) built a full combat-model pipeline from exactly these sources and documented it: Quaternius Ultimate Guns (AK-74N, SCAR-L, M24, AXMC, AWM, VSS, MP5A5, M3A1, P226, M1911 as GLBs) + OpenGameArt M4A1 (nisu) + Quaternius attachments (suppressors, scopes, grips, stocks, bipods, gun lights, bayonets) + Blender-added mechanisms. Its `LICENSE.md` is a model attribution file — copy the pattern.
- https://github.com/aetherradar/operation-steel-tide/blob/HEAD/assets/models/LICENSE.md
- Credits pattern also in: https://github.com/7etsuo/riftbreaker/blob/HEAD/CREDITS_ASSETS.md

---

## 4. GUNSMITH, ATTACHMENTS & BALLISTICS

### 4.1 What CoD Modern Warfare does (the target to copy — mechanics, not art)

**MW (2019) Gunsmith** (the system Desert Storm's gunsmith is modelled on):
- 5 attachments per weapon, from 9 slots: **Muzzle, Laser, Optic, Stock, Underbarrel, Rear Grip, Barrel, Magazine, Perk**. ~60 attachments per primary weapon, ~30 per secondary. Every attachment has **pros (+) and cons (−)** — e.g. Suppressor: +++ sound suppression, − damage range, − bullet velocity, − ADS speed. Builds can change a weapon's class (AK-47 + drum mag + long barrel + heavy stock → RPD-like LMG).
- Sources: https://www.pcgamesn.com/call-of-duty-modern-warfare/gunsmith-best-attachments · https://progameguides.com/call-of-duty/modern-warfare-gunsmith-guide/ · https://iplaycod.com/tag/gunsmith/feed/

**MW4 (new) Gunsmith + Apex Attachments:**
- 10 attachment types: Optics, Lasers, Barrels, Muzzles, Underbarrels, Stocks, Rear Grips, Comb, Ammunition, Magazines. Max 5 equipped.
- **Unlock-once rule:** an attachment unlocked on any gun works on every weapon that takes it.
- **Apex Attachments (28):** one per weapon, does NOT take a slot, fundamentally changes behaviour (e.g. underbarrel dart launcher) but blocks some standard slots — a real build decision.
- 5 live stats: Damage, Range, Accuracy, Mobility, Handling.
- Sources: https://walkthroughs.net/call-of-duty-modern-warfare-4-gunsmith-and-apex-attachments-explained · https://mw4multiplayer.org/attachments/

**Desert Storm implementation (from these specs):** 10 slots; attachments are **3D parts on the gun model** (Mega Weapon Pack's 30 socketed attachments + RETROFLESHED's sockets); each attachment modifies the weapon's data row (damage/range/accuracy/mobility/handling) with visible +/-; unlock-once across weapons; a "Gunny"-style suggested-build button; per-weapon level unlocks.

### 4.2 Ballistics — free Godot systems

| System | What it does | License | URL |
|---|---|---|---|
| **Ballistic Penetration System** (Godot Asset Library, by Lakamfo, v1.0, 2025-12-13) | Raycast bullet penetration through materials: damage reduction by material thickness/hardness/penetration depth. Hitscan weapons. **This is the CoD wall-penetration mechanic, free.** | MIT | https://godotengine.org/asset-library/asset/4356 |
| **Ballistic Solutions** (Asset Library, GDScript + C#) | Interception times, impact positions, firing vectors incl. projectile + target velocity/acceleration — for rockets/grenades/leading moving targets. Note: set `default_linear_damp = 0` or projectiles lose speed. | (check asset page) | https://godotengine.org/asset-library/asset/3010 |
| **fps-shooter agent skill** | The numbers bible: TTK bands (tactical ~0.3 s, military 0.2–0.5 s, arena 0.8 s+), damage falloff (full to 20–30 m, floor 50–70% by 50–60 m rifles), headshot ×2–4, spread growth per shot + movement, **fixed learnable recoil patterns** (mostly up then sideways, reset after 0.3–0.5 s), ADS sensitivity scaling, lag-compensation window. | (repo licence) | https://funcoding.ai/en/skills/gamedev-skills/awesome-gamedev-agent-skills/fps-shooter/ |
| **gameidea — Building an FPS from Scratch in Godot** (11-part free series, Godot 4.4.1) | Data-driven weapon system, hitscan, **recoil + impact**, muzzle flash + impact VFX, HUD + dynamic crosshair, melee, interaction/pickup. Free + open source. | (page licence) | https://gameidea.org/2025/09/07/building-an-fps-from-scratch-in-godot-fps-series/ |
| **Godot forum — realistic gun physics** | Recoil via `apply_central_impulse`, joints for aiming, ballistics equations discussion | — | https://forum.godotengine.org/t/how-to-implement-realistic-physics-of-firing-a-gun/113459/5 |

**Weapon-feel checklist (from the sources above):** hitscan from camera + muzzle-to-aimpoint tracer (so cover in front of the gun blocks); per-weapon recoil pattern (learnable, not random); muzzle flash light + smoke puff; tracer + impact decal per surface (concrete/dirt/metal/wood/flesh); casing eject; ADS FOV + sensitivity scaling; reload with finger-level animation; bullet drop only for projectiles (rockets/grenades), hitscan stays flat; penetration via the Ballistic Penetration System.

---

## 5. DESTRUCTION — the BF6 differentiator, built from free parts

### 5.1 The AAA reference: Battlefield 6 "Tactical Destruction"

- **What BF6 does (2025, Frostbite):** systemic, persistent, controllable destruction — not scripted "Levolution" events. Piecewise destruction + debris, reworked health/damage pipeline, emitter-driven VFX/audio (surfaces embed emitters that fire the right effect), "war-torn, not lunar craters": ruins stay navigable, sightlines shift, rubble becomes cover. Floors collapse, facades fall, towers crumble, whole dwellings reduced to rubble. Debris/terrain-deformation/vehicle-dynamics/kinetic-damage/ragdoll all updated together.
- Sources: https://topgame.blog/news/battlefield-6-pushes-destruction-tech-with-frostbite-overhaul/ · https://medium.com/@dragonemag/rebuilding-the-battlefield-franchise-frostbite-mastery-and-the-multi-studio-revival-7f66270f5662 · Digital Foundry BF6 performance review transcript: https://youtubetotranscript.com/transcript?v=NNKCMEguaRQ
- **Old/buried reference (GDC 2011, still the clearest public destruction+lighting talk):** Kenny Magnusson (DICE), "Lighting You Up in Battlefield 3" — real-time radiosity in a destructible environment, destruction masking with volume distance fields, deferred rendering + HDR. Slides: https://www.slideshare.net/slideshow/lighting-you-up-in-battlefield-3/7210159

**Free Godot translation of "Tactical Destruction":** pre-fractured walls (Cell Fracture, §5.2) + health per wall segment + collapse rule (a wall with no support below falls) + rubble that stays as cover + debris budget (cap active RigidBody3D chunks, rest as static MultiMesh) + emitter-driven FX (each material triggers its own dust/smoke/sound). That is achievable on a phone. Full real-time procedural fracture of whole buildings is not — BF6 itself uses "prefixed destructible assets and modular deconstruction", not pure procedural demolition.

### 5.2 Fracture systems for Godot 4 (free)

| System | What it does | License / status | URL |
|---|---|---|---|
| **VoronoiShatter** ⭐ | Voronoi fracture of any mesh (convex + concave), editor node + GDScript/C# API, preserves materials + UVs, generates RigidBody3D fragments. Native GDScript. **The core 3D destruction tool.** ⚠️ Experimental — can crash the editor on some meshes; always save before generating; needs manifold meshes. | MIT (Asset Library v0.3, 2026-06-01) | https://godotengine.org/asset-library/asset/3918 · repo/docs: https://github.com/robertvaradan/voronoishatter · https://deepwiki.com/robertvaradan/voronoishatter |
| **Destructibles CSharp** | Plugin: shard mesh → Node of mesh instances + generated collision shapes, each shard its own rigid body. Shards generated in-game or pre-baked. **Designed to be used with Blender Cell Fracture.** Call `Destroy(explosionPower)` from GDScript. | CC0 (Asset Library) — ⚠️ **requires Godot Mono/.NET** | http://godotengine.org/asset-library/asset/1850 |
| **Breakable Glass Custom** | Procedural glass fracture: draw any window shape (CSGPolygon), shatter at runtime with a radial fracture pattern. `break_window(global_position)`. | (check asset page) | https://www.godotengine.org/asset-library/asset/4592 |
| **Blender Cell Fracture (bundled with Blender)** | Splits any mesh into Voronoi fragments, rigid-body ready, inner materials, custom fracture lines via Annotate tool. **The bake pipeline: fracture in Blender → export shards as GLB → swap intact/fragmented scenes in Godot.** Bake rigid-body sims to keyframes for fixed, cheap, deterministic collapse animations. | GPL (bundled with Blender; output meshes are yours) | Guide: https://blender.tekriss.com/destruction-in-blender-for-absolute-beginners/ · bake-to-glTF workflow: https://bersus.io/insights/creative-dev/how-to-fracture-3d-models-in-blender-and-export-to-three-js/ · catalogue: https://pluginlane.com/plugin/cell-fracture/ |
| **Godot Destruction Core (Lite)** | Deterministic 2D destruction: destructible cell terrain, structural collapse, chain reactions, fire spread. **⚠️ 2D ONLY — do NOT use for this 3D game.** Listed so nobody wastes time on it; its collapse/support-check *design* is still worth reading. | MIT (Lite, GitHub) / Pro €16 (itch) | https://github.com/openclawaimac/godot-destruction-core-lite · https://huginhelm.itch.io/godot-destruction-core |
| **ShatterKit** | Runtime destruction suite for Godot 4.7+: seeded Voronoi fracture, progressive damage (dust → dents → holes → shatter), structural collapse, 48 physics chunks + 2048-shard MultiMesh cosmetic pool, deterministic. **💰 PAID — $19.99 on itch.io.** Best-in-class reference for what the free stack should imitate; buy only if the team decides the budget is worth it. | Commercial (relicenses to MIT if discontinued) | https://indiedevwilliam.itch.io/shatterkit |
| **DestructibleArea3D proposal** | Godot engine proposal (2026-01-16): localised destruction + terrain deformation inside a defined area, only affected chunks recalculated. **Not implemented — a design reference, not a tool.** | — | https://github.com/godotengine/godot-proposals/issues/14021 |

### 5.3 Reference implementation to study (free, Godot 4.7)

**ATTRITION — free Tarkov-like extraction shooter, whole voxel city destructible.** "Every wall can be blown apart" — Godot 4.7, GDScript gameplay + C++ GDExtension for voxels/navigation/movement/poses, AI squads sharing intel over radio, real ballistics, field medicine, co-op + PvP. Early alpha, German text, but the **only public free Godot game proving city-scale destruction works** — study its approach (voxel city = destruction is trivially a voxel operation), don't copy its art/code.
- https://dev.to/attrition/i-built-a-free-tarkov-like-shooter-in-godot-4-and-the-whole-city-is-destructible-28ce

### 5.4 Destruction design for Desert Storm (build spec)

1. **Two-tier system:** (a) **Pre-fractured** (Cell Fracture in Blender → GLB shards): walls, furniture, TVs, crates, barrels, vehicles — swap intact → shards on destroy, shards are RigidBody3D with a budget cap. (b) **Runtime** (VoronoiShatter): small props and glass at runtime only.
2. **Structural rule (BF6-style):** every wall segment has support; destroy the supports → the floor/roof above collapses in sections; rubble remains as new cover and blocks the old doorway — the map evolves.
3. **Explosion force/falloff:** radial impulse ∝ 1/distance², with material resistance (concrete > wood > glass), chain reactions (barrel → wall → barrel), dust + smoke + shockwave ring + light flash + camera shake scaled by distance.
4. **Debris budget (phone):** max ~48 active physics chunks; the rest become static MultiMesh shards that fade after 20–30 s; never fracture a whole house at runtime — pre-bake it.
5. **What must break:** walls, doors, windows (glass), furniture (tables/chairs/sofas/beds), TVs (screen shatter + sparks), kitchen counters, crates, barrels, vehicles (staged), weapons on the ground (damaged/destroyed by blasts).

---

## 6. GRENADES, BOMBS & MINES — models + mechanics

### 6.1 Models (all free, verified)

| Item | Source / licence | URL |
|---|---|---|
| **Frag / Flashbang / Smoke / Incendiary grenades (Pichuliru, Poly Pizza)** | CC0, individual GLBs | Frag: https://poly.pizza/m/1aIZys4mhg · Flash: https://poly.pizza/m/fiJvXydZUg · Smoke: https://poly.pizza/m/GbhfKcTiF9 · Incendiary: https://poly.pizza/m/B7hY93Zqqk |
| **Molotov (CreativeTrio, Poly Pizza)** | CC0 | https://poly.pizza/m/jsmWZYqVlM |
| **Molotov Cocktail (AidenAtaei, Sketchfab)** | CC-BY 4.0 | via credits page https://mdf.lac.md/credits |
| **C4 + Claymore + Anti-tank mine + Pipe bomb + Nuclear bomb** | CC0, in the 3dmodelscc0 pack (§3.1) | https://3dmodelscc0.itch.io/free-cc0-guns-explosives-pack |
| **Claymore Mine (Charlie Tinley, Sketchfab)** | CC-BY 4.0 | sketchfab.com/3d-models/claymore-mine-0ab9698d82 (via https://mdf.lac.md/credits) |
| **Simple C4/Explosive (trashbinkr, Sketchfab)** | ⚠️ "Free Standard" — check page before commercial use | https://sketchfab.com/3d-models/simple-c4explosive-5bc79e1282404c34b23bd0fc0668f488 |
| **Ultimate Grenade Pack — 20 grenades/bombs** | 💰 **$7.99 on Fab** (C4, flashbang, smoke, Molotov, pirate bomb…) — paid, listed for completeness only | https://www.fab.com/bundles/a706c0ae-2580-4abf-a534-93b7f4313bb6 |
| **Mega Weapon Pack — 10 explosives/throwables** | CC0 (in the pack, §3.1) | https://3dassets.dev/packs/mega-weapon-pack |

### 6.2 Mechanics (from PUBG/CoD/CS2 references)

- **Frag:** ~5 s fuse, **cooking** (hold to shorten post-throw delay), overhand/underhand/roll throws, bounce off walls, damage falloff by distance + line-of-sight check.
- **Flashbang:** 2 s effect, white-out + ringing scaled by facing/distance; no damage.
- **Smoke:** 15–80 s cloud (CS2 smoke ~18 s; arena gas up to 80 s), blocks vision + AI line-of-sight, wind drift.
- **Molotov / Incendiary:** 15 s ground fire, area denial, spreads on wood, lights barrels.
- **C4:** remote detonator (clacker), 0.83 s delay after click, sticks to walls/vehicles, big structural damage.
- **Claymore:** 60° arc, 50 m range, tripwire/laser trigger, directional blast — place facing a doorway.
- **Mines:** proximity trigger, visible to planter/team, hidden to enemies until close, pressure-plate click audio cue.
- **Free VFX reference:** Unity's free VFX image sequences (Explosion02, Flame02, Cloud02 — CC0, Unity Labs Paris) are the standard flipbook source for grenade/molotov/smoke FX — search "Unity free VFX image sequences" and use as flipbook textures on GPUParticles3D.

---

## 7. EXPLOSION FX — the "BlastCore look" with free parts

There is **no free Godot equivalent of BlastCore** as a single addon. Build the same layered look from free parts:

| Layer | Free implementation |
|---|---|
| Flash | OmniLight3D, 0.1 s, energy 8→0 + emissive sphere that scales up and fades |
| Fireball | GPUParticles3D, 1 texture (radial gradient), orange→red→smoke colour ramp over lifetime |
| Smoke column | GPUParticles3D, soft smoke texture, rises + expands, 6–10 s lifetime, wind drift |
| Shockwave | Expanding torus/ring mesh with transparent shader, 0.4 s |
| Debris | 8–16 small RigidBody3D chunks (from the fractured object) + dust burst |
| Decal | Dark scorch decal on ground/walls, fades over 60 s |
| Sound | Layered: crack (high) + boom (low, distance-delayed) + rumble tail |
| Camera | Trauma-based shake ∝ 1/distance, FOV kick on big blasts |
| Light | Explosion lights must be **pooled** (max 2–3 active) on mobile |

---

## 8. HOW BF6 / CoD MW / GTA VI DO IT — and the free Godot equivalent

| AAA system | What it really is | Free Godot equivalent for Desert Storm |
|---|---|---|
| **BF6 Tactical Destruction** | Prefixed destructible assets + modular deconstruction, piecewise debris, persistent ruins-as-cover, emitter-driven VFX/audio | §5.4: pre-fractured walls + support/collapse rule + rubble-as-cover + material emitters |
| **BF6 Frostbite vehicles** | Full vehicle dynamics + kinetic damage feeding back into handling | GEVP (§2.1) + damage-as-handling-modifier (§2.3) |
| **CoD MW Gunsmith** | 5 attachments / 9–10 slots, pros/cons per part, stat bars, unlock-once, weapon levelling | §4.1: 10 slots + data-row modifiers + Mega Weapon Pack socketed parts |
| **CoD ballistics** | Hitscan + penetration by material, recoil patterns, ADS | Ballistic Penetration System + fps-shooter numbers (§4.2) |
| **GTA VI vehicles** | Handling between GTA IV weight and GTA V responsiveness; **body-panel deformation directly changes steering/power**; mud deforms under tyres; wheels come off | GEVP simcade preset + per-wheel damage + terrain-deformation decals (mud ruts as decal + grip modifier, not real mesh deformation on mobile) |
| **GTA VI world** | Landmass ≈ GTA IV+V+RDR2 combined; order of magnitude more interiors; every interior bespoke; strand hair on every NPC; RT global illumination + reflections; 30 fps deliberate trade for simulation | **Honest scope:** one large map + a second map, bespoke interiors for key buildings (not hundreds), baked lighting + SDFGI off on mobile, 30 fps lock on low-end as a *choice*, not a failure |
| **GTA VI NPCs** | Pedestrians with autonomy, seek shelter in shootouts; police dispatched from real stations, must visually identify suspects | Civilian system already in project: shelter-seeking + escort; police-style response = bot squads spawning from map stations with line-of-sight identification |

**Sources:** GTA VI Digital Foundry analysis — https://www.digitalfoundry.net/features/the-big-gta-6-podcast-why-this-game-looks-real-which-platforms-we-recommend-and-why-a-switch-2-version-feels-impossible · summary: http://vgtimes.com/gaming-news/175004-ray-tracing-realistic-physics-and-30-fps-digital-foundry-takes-a-technical-deep-dive-into-gta-6.html · engineering deep-dive: https://medium.com/@peeyushkmisra_79926/simulating-leonida-the-engineering-behind-gta-vis-physics-weather-saves-and-memory-budgets-90a24f315a90

---

## 9. DEEP / BURIED SOURCES (beyond the first search page)

- **OverTake racing-sims thread** (2021, still the best open-source Godot vehicle survey — Dechode, gdsim, jreo03/g-rcp, godot-raycast-vehicle): https://www.overtake.gg:443/threads/car-racing-sims-in-open-source-godot-engine.222014/
- **Planet Battlefield archive** (GameSpy-era, GDC 2011–2013 DICE talks, BF3/BF4 destruction coverage): https://planetbattlefield.gamespy.com/index450e.html?start_from=45&vo=86
- **MD FORCE credits page** — a real shipped game's full asset-credit table (grenades, claymore, C4, guns, VFX) with per-item licence + link; steal the *format*, not the assets: https://mdf.lac.md/credits
- **Free Game Dev Assets index** (tmhsdigital — licence-verified entries with dates, e.g. 3dmodelscc0 guns verified 2026-10-23): https://tmhsdigital.github.io/Free-Game-Dev-Assets/category/3d/
- **DesignBlocs — 22 checked free 3D sources** (licence/account/attribution per source, verified Sep 2026): https://designblocs.com/resources/free-3d-models
- **AssetHoard CC0 index** (Quaternius/Kenney/KayKit pack catalogue): https://assethoard.com/free-game-assets/cc0
- **FREE_3D_MODELS_GUIDE.md** (collisionpro repo — Poly Pizza / Sketchfab / Quaternius vehicle setup guide): https://github.com/kstephens0331/collisionpro/blob/HEAD/FREE_3D_MODELS_GUIDE.md
- **Godot Asset Library search** (live — re-check for new fracture/vehicle/ballistics addons at integration time): https://godotengine.org/asset-library/asset

---

## 10. INTEGRATE FIRST — ranked top 10

| # | Action | Why first | Source |
|---|---|---|---|
| 1 | **Godot Easy Vehicle Physics (GEVP)** — replace the current vehicle controller | Single biggest feel upgrade; one script, 4 presets, MIT, verified | https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics |
| 2 | **RETROFLESHED Arsenal (128 guns)** — replace all 5 primitive weapons | Articulated parts + sockets + LODs + real CC0 gun audio in one pack | https://retrofleshed.itch.io/arsenal-128-free-3d-guns |
| 3 | **Quaternius Ultimate Vehicles + Cars + Animated Tanks** — replace primitive cars | One coherent CC0 style; tanks included; GLB/FBX | https://quaternius.com/packs/ultimatevehicles.html · https://quaternius.com/packs/cars.html |
| 4 | **Kenney Car Kit** — traffic variety + **debris parts** for vehicle destruction | Debris parts are the cheapest destruction win in this whole file | https://kenney.nl/assets/car-kit |
| 5 | **VoronoiShatter + Blender Cell Fracture pipeline** — pre-fractured walls/furniture/TVs | The only free path to real destruction; bake in Blender, swap at runtime | https://godotengine.org/asset-library/asset/3918 · https://blender.tekriss.com/destruction-in-blender-for-absolute-beginners/ |
| 6 | **Ballistic Penetration System** — wall penetration by material | CoD's signature gun mechanic, free, MIT | https://godotengine.org/asset-library/asset/4356 |
| 7 | **Mega Weapon Pack (3DAssets.dev)** — gunsmith parts + armoury | 30 socketed attachments + gunsmith bench + invented designs (no trademark risk) | https://3dassets.dev/packs/mega-weapon-pack |
| 8 | **3dmodelscc0 Guns & Explosives Pack** — C4, claymore, mines, Molotov, grenades | The only CC0 pack with the full throwables set in one download | https://3dmodelscc0.itch.io/free-cc0-guns-explosives-pack |
| 9 | **Poly Pizza grenades (Pichuliru)** — frag/flash/smoke/incendiary/Molotov as individual GLBs | Drop-in throwables with matching first-person + thrown models | https://poly.pizza/m/1aIZys4mhg |
| 10 | **Dechode Advanced Vehicle (study + port tuning)** — tyre/diff/clutch model as tuning tables on top of GEVP | The sim depth that makes handling feel "GTA VI" instead of "arcade" | https://github.com/Dechode/Godot-Advanced-Vehicle |

**Do NOT integrate yet:** Godot Destruction Core (2D only), ShatterKit / Fab grenade pack / Army Pack (paid — decide budget first), Sketchfab "Free Standard" models (licence check first), Rigmodels/Meshy (account + per-model licence), Polyy.AI full-detail guns (50–65k tris — use the low LOD zips only).

---

## 11. Verification log

- **Opened and read directly:** GEVP GitHub repo (MIT confirmed, 413 stars, README + file tree), Quaternius Ultimate Guns page (40 models, FBX/OBJ/Blend, download + Patreon structure confirmed).
- **Confirmed via search-result text from the primary source:** Kenney Car Kit page (CC0, 45 assets, v3.1, 2026-04-02), Quaternius pack pages (CC0 per multiple independent attestations incl. two other projects' LICENSE files), Godot Asset Library entries (GEVP 2558, Ballistic Penetration 4356, Ballistic Solutions 3010, VoronoiShatter 3918, Destructibles CSharp 1850, Breakable Glass 4592), itch.io pages (RETROFLESHED, Polyy.AI, 3dmodelscc0, PalmStudio, Tank Foundry, ShatterKit $19.99), BF6/GTA VI Digital Foundry coverage.
- **Not verified / needs a check at integration time:** exact licence text on the RETROFLESHED page (says "free for commercial and personal games" — confirm CC0 vs custom grant); Quaternius Guns "40 models" vs Poly Pizza bundle "25 models" (different counts — the pack page says 40, the bundle lists 25; download and count); 3dmodelscc0 zip internal format (FBX/OBJ vs GLB — comments note a community GLB conversion); Meshopia Ka-52 CC0 claim (provenance unclear — do not use without verification); Tank Foundry free-demo licence scope.
- **Known gaps found (honest):** no good free CC0 standalone motorcycle pack; no free photoreal (non-stylised) vehicle/weapon packs — everything free is low-poly; no single free Godot addon equals BlastCore — the layered FX in §7 is the build path.
