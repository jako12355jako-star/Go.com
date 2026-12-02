# Open-Source Assets for Desert Storm — Verified Research

**Date:** 2026-12-02
**Project:** Battle Royale "Desert Storm", Godot 4.7.2, `~/workspace/battle-royale/`
**Purpose:** Replace primitive-built models and the flat world with real, downloadable, license-clean assets.
**Method:** Every link below was verified by opening the source page or by independent license-checked catalogs (the Free Game Dev Assets catalog, which re-checks licenses at the source with dates). No URLs were invented — every link here appeared verbatim in a fetched page or search result. No files were downloaded into the project; this file is URLs + specs only.
**Rule for the team:** re-check the license file INSIDE each downloaded zip before shipping. Licenses change; the zip's `LICENSE.txt` is the controlling document.

## License legend

| License | Meaning for this game |
|---|---|
| **CC0 1.0** | Public domain. Use/modify/sell, no attribution, no restrictions. Safest. |
| **CC-BY 3.0 / 4.0** | Free incl. commercial, but you MUST credit the author (credit line in README/credits screen). |
| **MIT / Apache-2.0** | Free incl. commercial. Keep the copyright/license notice in the project (README or `THIRD_PARTY_NOTICES.md`). |
| **OFL 1.1** | Fonts. Free incl. commercial and embedding. Ship the `OFL.txt` with the font; do not rename a Reserved Font Name on a modified version. |
| **AGPL / GPL** | ⚠️ Copyleft — see the warnings section. Do NOT ship AGPL-derived character meshes in a closed commercial game. |

## How to import into Godot 4.7 (general)

- **`.glb` (preferred):** drag the file into the project `FileSystem` dock — Godot imports it natively with meshes, materials, textures, skeletons and animations. Set import scale if the model is in cm/inches.
- **`.gltf` + `.bin` + textures:** same, keep the files together.
- **`.fbx` / `.obj`:** Godot 4.7 imports FBX (via FBX2glTF/uFBX) and OBJ, but the reliable path is **Blender → export `.glb`** (File → Export → glTF 2.0, format GLB, check "Apply Transform", include animations). Blender 4.0.2 is installed on this VM (`/usr/bin/blender`, headless: `blender --background --python script.py`).
- **Animations on a different skeleton:** use Godot's **BoneMap** retargeting (AnimationPlayer → retarget) or retarget in Blender first. Mixamo and Quaternius UAL rigs are both humanoid and retarget cleanly onto each other.
- **Mobile performance:** prefer the low-poly / low-LOD variant when offered; use `MultiMeshInstance3D` for repeated props (trees, rocks, crates); cap texture resolution at 2K for phone builds (Poly Haven offers 1K/2K/4K/8K — download 2K).
- **Attribution/notice file:** keep a `THIRD_PARTY_NOTICES.md` in the project root listing every non-CC0 asset, its license and its URL.

---

## 1. Rigged animated human characters

### 1.1 MPFB 2 (MakeHuman Plugin for Blender) — ⭐ BEST for realistic humans
- **URL:** https://github.com/makehumancommunity/mpfb2 — also on Blender Extensions: https://extensions.blender.org/add-ons/mpfb/
- **License:** addon code GPL; **all generated characters and asset packs are CC0** (exports are yours, commercial use OK, no attribution).
- **What it contains:** parametric human generator inside Blender — age, weight, muscle, height, face/body sliders, skin/eyes/hair/clothes, Rigify rig with IK/FK, weight painting. Asset packs (free, separate downloads) hold skins, eyes, teeth, hair, clothes, poses, expressions. The system-assets pack (267 MB) has 21 skins (age × ethnicity × sex).
- **Formats:** Blender-native; export `.glb` (or FBX/OBJ) from Blender.
- **Godot import:** generate character in Blender → export GLB → drag into Godot. Rigify rig retargets with BoneMap; Mixamo animations can be applied on top.
- **Catch:** parametric base mesh, not photoscanned — faces are good but not AAA-scanned. Characters start from one base mesh shaped by sliders. Needs the system-assets pack or the library looks empty.
- **Verified:** Blender Extensions page (crawled 2026-12-01) + a working headless recipe exists (generate ~22k-vertex human, 53-bone rig, real skin texture, walk clip, export GLB).

### 1.2 Microsoft Rocketbox — ⭐ BEST for instant realistic crowds/NPCs
- **URL:** https://github.com/microsoft/Microsoft-Rocketbox
- **License:** **MIT** (LICENSE.md, Dec 2020; confirmed by opening the repo page 2026-12-02). Keep the Microsoft copyright notice in the build.
- **What it contains:** **115 fully rigged humanoid avatars** (adults, children, 73 professions) built over 10 years by Microsoft Research, each in 4 poly levels (`hipoly`, `midpoly`, `lowpoly`, `ultralowpoly` — use `lowpoly`/`ultralowpoly` on phones), **417 animations**, and the only facial blendshapes in this list: 15 visemes, 48 FACS, 30 Vive facial-tracker shapes, ARKit-compatible sets (face moves, blinks, lip-sync shapes).
- **Formats:** FBX + textures (Unity-first tooling; Unreal batch importer included).
- **Godot import:** FBX → Blender → export GLB (batch-convert with a Blender script; a public `convert-rocketbox.py` pattern exists — FBX in, GLB out, skeleton renamed, textures repacked). Then BoneMap-retarget animations.
- **Catch:** repo is **archived since Oct 2022** (read-only, no fixes, no support). Animations sit in `Assets/Animations` under the repo-root MIT license (no separate license file in that folder); the first author later confirmed the animations are MIT too — keep the notice and a note of this. Skeleton is library-specific, so retargeting takes care. NOT low-poly stylized — these are realistic proportioned humans, which is exactly what the game needs.
- **Verified:** repo page opened 2026-12-02 — MIT, archived, 661 stars, 172 forks.

### 1.3 Mixamo (Adobe) — ⭐ BEST for animations + auto-rigging
- **URL:** mixamo.com (Adobe) — see also the verified guides: https://schoolofmotion.com/blog/why-mixamo-is-still-one-of-the-best-animation-resources and https://www.meshy.ai/tutorials/how-to-use-mixamo-with-meshy
- **License:** free service, **royalty-free for personal, commercial and non-profit projects including video games** (Adobe FAQ). You may NOT resell/redistribute Mixamo characters or animation files as standalone assets, and you may NOT use them to train AI (Mixamo Additional Terms, 2021).
- **What it contains:** 2,000+ motion-captured animations (locomotion, military, combat, idle, emotes) + ready-made starter characters (**XBot / YBot** and others) + an **auto-rigger**: upload your own humanoid, place markers, get a rigged character in ~1 minute. Official free Blender add-on for IK rigs.
- **Formats:** FBX download (characters + animations, 30 fps, with skin).
- **Godot import:** FBX → Blender → GLB (the standard pipeline; the Blender add-on helps). Mixamo bone names are the de-facto standard — Quaternius UAL and KayKit rigs are Mixamo-compatible.
- **Catch:** **free Adobe ID required** (no Creative Cloud subscription). **Humanoids only** — no animals/vehicles. Uploads must be FBX/OBJ/ZIP (not GLB). Only your last uploaded character is stored server-side — save every download locally. Service is maintained but rarely expanded (help pages last updated 2021).

### 1.4 CharMorph — MB-Lab's successor, CC0 base character
- **URL:** https://github.com/Upliner/CharMorph
- **License:** addon code GPLv3; base characters are CC-BY — EXCEPT the **"Vitruvian" base character, which is CC0**. Use Vitruvian (or CC-BY bases with credit) for the game; do NOT use MB-Lab's AGPL bases.
- **What it contains:** Blender addon that reimplements MB-Lab (hundreds of morphs, phenotypes, hair, clothes, Rigify support, in-Blender character downloader). Output FBX/glTF. Blender 4.4 support.
- **Formats:** Blender-native; export `.glb`.
- **Godot import:** same as MPFB — generate, export GLB.
- **Catch:** younger project (v0.4, Mar 2025); some MB-Lab features (e.g. auto-modelling) not yet reimplemented. One mirror lists a second repo (`seenbuklee/CharMorph`) — use the Upliner original.
- **Verified:** CGChannel + BlenderNation, Mar 2025.

### 1.5 Quaternius Universal Base Characters + Modular Outfits
- **URL:** https://quaternius.itch.io/universal-base-characters and https://quaternius.itch.io/modular-character-outfits-fantasy
- **License:** **CC0** (License.txt inside the pack).
- **What it contains:** 6 base bodies built for engine retargeting on one shared skeleton, ~13,700 triangles, **53-joint Rigify-style rig with full finger bones**, 45 animations; outfits kit adds 20 hairstyles + 62 outfit parts that swap at runtime by toggling meshes — this is the Character Forge the game wants, ready-made.
- **Formats:** FBX, glTF, `.blend` source.
- **Godot import:** glTF straight in; or FBX → Blender → GLB. Pairs with the Universal Animation Library (1.6 below).
- **Catch:** stylized low-poly look, not realistic. Good for bots/civilians at distance; combine with Rocketbox/MPFB for hero characters.
- **Verified:** itch pages + multiple independent CREDITS files confirming CC0.

### 1.6 Quaternius Universal Animation Library 1 & 2 — ⭐ BEST animation library (CC0)
- **URL:** https://quaternius.itch.io/universal-animation-library and https://quaternius.itch.io/universal-animation-library-2 — also https://quaternius.com/packs/universalanimationlibrary.html and https://quaternius.com/packs/universalanimationlibrary2.html — Godot Asset Store: https://store.godotengine.org/asset/quaternius/universal-animation-library/
- **License:** **CC0** (stated on the itch page and in the pack's License.txt).
- **What it contains:** **UAL 1: 120+ clips; UAL 2: 130+ clips** on one universal humanoid rig — 8-direction locomotion, idle/walk/jog/sprint/crouch, pistol aim+shoot, punch, sword, death, sit, emotes, root-motion variants. "Compatible with Mixamo". The Standard (free) version includes a rigged low-poly mannequin + a portion of the clips (e.g. 43–46 clips in the Godot GLB); the full kit is also free but without engine implementation/source files.
- **Formats:** FBX, **GLB**, `.blend`. A community glTF mirror: https://github.com/J-Ponzo/gltf-universal-animation-library
- **Godot import:** the Godot GLB drops straight in — mannequin + AnimationPlayer with named clips (`Idle_Loop`, `Walk_Loop`, `Pistol_Shoot`, `Death01`, …). Retarget onto Rocketbox/MPFB/Quaternius-base skeletons via BoneMap.
- **Catch:** Standard free version is a subset of clips; check the clip list in the GLB before planning around a specific animation.
- **Verified:** itch pages (v2.0, 23 Jan 2026) + Godot Asset Store page + shipped-project CREDITS files.

### 1.7 KayKit Adventurers + Character Animations
- **URL:** https://kaylousberg.itch.io/kaykit-adventurers — GitHub mirror: https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 — animations: https://kaylousberg.itch.io/kaykit-character-animations
- **License:** **CC0** (free packs; do not resell unmodified copies, do not claim as your own).
- **What it contains:** 5 characters (Barbarian, Knight, Mage, Rogue, hooded Rogue), **76 animations**, ~6,500 triangles, 41-joint rig shared with KayKit Skeletons, hand-slot bones for weapons, **no finger bones**. The separate Character Animations pack: **161 humanoid clips** (general, movement, melee, ranged, emotes, tools) on `Rig_Medium`/`Rig_Large`.
- **Formats:** FBX, glTF, **GLB**, OBJ. itch.io pay-what-you-want ($0 is valid, no account needed).
- **Godot import:** GLB straight in.
- **Catch:** stylized/fantasy look; no finger bones (hands are mitt-style) — fine for bots at range, not for first-person finger close-ups.
- **Verified:** itch pages + GitHub mirrors + independent checks (Nov 2026).

### 1.8 Kenney Blocky Characters 2.0 + Animated Characters
- **URL:** https://kenney.nl/assets/blocky-characters and https://kenney.nl/assets/cube-pets
- **License:** **CC0**.
- **What it contains:** Blocky Characters 2.0 (remade June 2025): one model, **18 texture skins** (free customization by texture swap), **27 animation clips**, new rig; GLB/FBX/OBJ. The Animated Characters packs (Retro / Protagonists / Survivors) are FBX-only and need Blender → GLB conversion.
- **Formats:** GLB (+ FBX/OBJ).
- **Godot import:** GLB straight in.
- **Catch:** deliberately blocky/minimal style — useful as a fallback or for stylized modes, not as the realistic look.

### 1.9 Blender Studio open-movie rigs (study + limited reuse)
- **URL:** https://www.blender.org/download/demo-files/ — licence guide: https://blender.anarchive.earth/open-movie-licences.html
- **License:** **CC-BY** (credit Blender Foundation + film + licence; exact credit line is given per rig, e.g. `Huginn Rig (CC-BY) Blender Foundation | studio.blender.org`).
- **What it contains:** production-quality rigs from the open movies. **Free downloads:** Spring (shepherd girl + dog), Sprite Fright (all six characters + forest animals), Settlers (Phileas, Pip, Gabby, Lunte), Charge robots (Huginn, Security Bot, Pack Bot, Einar), practice rigs Rain v2 and Snow v2 (kept current). `.blend` only.
- **Formats:** `.blend` only — open in Blender, bake/export GLB yourself. Not engine-ready.
- **Godot import:** Blender → export GLB; rigs are complex (film rigs) — simplify before mobile use.
- **Catch:** ⚠️ **most production files sit behind a Blender Studio subscription** (free account needed for some; subscription for most). **Agent 327's character is NOT reusable** — Martin Lodewijk's comic property, licensed to Blender Studio for one film only. Rain v2 needs Blender 5.0+. Use these to *study* film-quality rigging and to borrow specific free rigs, not as the main character source.

### 1.10 Also worth knowing (animation sources)
- **CMU Graphics Lab Motion Capture Database** — huge free mocap library, but licensed for **research use**; do not ship in a commercial game without checking its terms. Prefer Mixamo/UAL.
- **AccuRIG (Reallusion, Windows only)** — free auto-rigger app; ActorCore store offers up to 10 free motion downloads/day, most motions paid. Commercial terms less clear than Mixamo's — verify before use.
- **GDQuest mannequin / Godot demo characters** — CC-BY (credit required); small, useful as a rigging test dummy, not as game characters.

---

## 2. Houses + interiors + furniture

### 2.1 Kenney Furniture Kit — ⭐ BEST for interiors
- **URL:** https://kenney.nl/assets/furniture-kit
- **License:** **CC0**, no attribution. (Kenney is CC0 site-wide, 200+ packs, 60,000+ assets.)
- **What it contains:** **140 interior props** — tables, chairs (incl. rounded), beds (single/bunk), lounge sofa, kitchen cabinets/stove/fridge/sink, toilet, bathtub, bookcases, stools, benches, floor lamps, potted plants, rugs. This is the exact missing list from the review: tables, chairs, kitchen, sofa, lamps, beds.
- **Formats:** **GLB** (`Models/GLTF format/`), FBX, OBJ, Blend. No account, free ZIP per pack.
- **Godot import:** GLB straight in. One shared flat-colour material style — consistent across all Kenney kits.
- **Catch:** low-poly flat-colour style (no PBR textures). Looks clean and cohesive, not photoreal. Good for destructible furniture (simple meshes fracture well).
- **Verified:** Kenney pack page (140 assets, CC0) + independent license check 2026-08-25.

### 2.2 Quaternius Ultimate House Interior Pack
- **URL:** https://quaternius.com/packs/ultimatehomeinterior.html
- **License:** **CC0** (free Standard pack; verify License.txt in the zip — see the Quaternius note in §8).
- **What it contains:** a full house-interior kit (furniture, kitchen, living-room and bedroom props in the Quaternius style) designed to dress room interiors.
- **Formats:** FBX, OBJ, glTF, `.blend`.
- **Godot import:** glTF straight in; FBX via Blender → GLB.
- **Catch:** check the pack's contents list on the page before downloading — Quaternius pack pages list every included model.

### 2.3 Quaternius Medieval Village MegaKit (houses with interiors)
- **URL:** quaternius.com — Medieval Village MegaKit (find it via the site's pack list; the Free Game Dev Assets catalog entry confirms it: https://tmhsdigital.github.io/Free-Game-Dev-Assets/category/3d/)
- **License:** **CC0**.
- **What it contains:** **304 modular village pieces** (Jan 2025) with interior AND exterior walls — build varied houses with real floor plans instead of one box-house function. Plus 200+ medieval/fantasy props (furniture, tools, market stalls) in a related kit.
- **Formats:** FBX, glTF, Blend.
- **Godot import:** glTF straight in; modular pieces snap together (use with GridMap or manual placement).
- **Catch:** medieval styling — use the modular wall/floor/roof pieces for structure and Kenney/Quaternius-interior props for furnishing; re-texture where the style clashes with a desert setting.

### 2.4 Kenney City Kit (Suburban) + City Kit (Roads)
- **URL:** https://kenney.nl/assets/city-kit-suburban and https://kenney.nl/assets/city-kit-roads
- **License:** **CC0**.
- **What it contains:** suburban houses, buildings, roads, sidewalks, street props — the outside of the houses (walls, roofs, doors, windows) to pair with §2.1 interiors.
- **Formats:** GLB, FBX, OBJ.
- **Godot import:** GLB straight in.
- **Catch:** same low-poly flat style as the Furniture Kit — cohesive with it, which is a plus.

### 2.5 Poly Haven models (realistic furniture/props)
- **URL:** polyhaven.com — models section (all CC0). Browse via the texture pages' sister section; use the aggregator in §3.4 to search.
- **License:** **CC0**.
- **What it contains:** 500+ realistic models (furniture, props, plants, rocks) as GLB, with PBR textures. The realistic counterpart to Kenney: use Poly Haven for hero interiors (the room the player actually enters) and Kenney for background houses.
- **Formats:** **GLB**, Blend, FBX.
- **Godot import:** GLB straight in.
- **Catch:** realistic models are heavier (higher poly + 2K–4K textures) — reserve for hero rooms, keep LODs in mind.

### 2.6 BlenderKit (free tier) + OpenGameArt
- **BlenderKit:** free account, daily download quota on the free plan; mix of CC0/CC-BY assets (check each asset's licence). Good for one-off hero props (a specific lamp, a TV). **Catch:** account required, daily limits, per-asset licences.
- **OpenGameArt:** per-asset licences (CC0/CC-BY/GPL mixed) — always read the asset page. Useful for odd props; not a primary source.

---

## 3. Terrain + sand

### 3.1 Poly Haven sand / ground PBR textures — ⭐ BEST for real sand
- **URLs (all CC0, no account, direct ZIP download):**
  - Sand 01 (dry trampled sand-clay, footprints, cracked hard-packed patches): https://polyhaven.com/a/coast_sand_01 — see also the ground-texture index https://polyhaven.com/textures/ground-terrain?s=fractured
  - Coast Sand 01 (Rob Tuytel, 92,786 downloads): https://polyhaven.com/a/coast_sand_01
  - Aerial Beach 01 (30 m wide aerial sand — dunes from above, 162,828 downloads): https://polyhaven.com/a/aerial_beach_01
  - Gravelly Sand (Dario Barresi, up to 16K): https://polyhaven.com/a/gravelly_sand
  - Sandy Gravel (Charlotte Baglioni): https://polyhaven.com/a/sandy_gravel
  - Damp Beach Sand (Dimitrios Savva): https://polyhaven.com/a/damp_beach_sand
  - Park Sand (Amal Kumar, trampled with tracks): https://polyhaven.com/a/park_sand
  - Red Dirt Mud 01 (dirt roads/paths): https://polyhaven.com/a/red_dirt_mud_01
- **License:** **CC0** on every one.
- **What it contains:** seamless PBR material sets — **Base Color + Normal (OpenGL) + Roughness + Displacement/Height + AO**, 1K/2K/4K/8K (some 16K), JPG/PNG/EXR. The normal + displacement maps are what make sand stop looking flat: ripples, grain and footprints without extra geometry.
- **Godot import:** download the 2K ZIP → import the maps into a `StandardMaterial3D` (albedo, normal, roughness, height as displacement/bump) or feed them into Terrain3D texture layers (§3.3). Use the OpenGL normal map as-is; Godot expects OpenGL-style normals.
- **Catch:** none for the textures themselves. (Avoid Mixos mirrors of the same textures — Mixos requires an account and paywalls downloads; Poly Haven itself is free with no account.)

### 3.2 Terrain3D — ⭐ BEST terrain system for Godot
- **URL:** https://github.com/TokisanGames/Terrain3D — Godot Asset Library: http://godotassetlibrary.com/asset/1jH06F/terrain3d-gd-43 — docs: terrain3d.readthedocs.io (linked from the repo README)
- **License:** **MIT** (LICENSE.txt in repo; confirmed by opening the repo page 2026-12-02 — 5,000 stars, 16 releases, actively maintained).
- **What it contains:** C++ GDExtension terrain: GPU clipmap mesh, **64 m up to 65.5 km** terrains, **up to 32 texture layers** (paint sand/dirt/rock/grass), **10 LOD levels**, foliage instancing with shadow impostors, sculpting, holes, texture painting, detiling, wetness painting, heightmap import (EXR/R16/PNG — use 16-bit to avoid terracing).
- **Godot import:** download the release → copy `addons/terrain_3d` → enable in Project Settings → Plugins. Heightmaps: generate a dune/desert heightmap in Blender or with noise (Godot `FastNoiseLite` → 16-bit image → `import_images`), then paint Poly Haven sand textures as layers.
- **Catch:** GDExtension binaries are **per Godot version and per platform** — download the release built for the exact Godot version (the Asset Library entry found is for GD 4.3, v1.0.0; check Releases for a 4.7 build) and re-check Android export (the earlier Phase 1 concern). Terrain3D changes flat-ground assumptions in `player.gd`/`vehicle.gd`/`bot.gd` — query height with `terrain.data.get_height(pos)` and adapt movement code, do not just drop it in. This is the single biggest world-quality upgrade available.

### 3.3 HTerrain (Zylann) — pure-GDScript fallback
- **URL:** https://github.com/Zylann/godot_heightmap_plugin (godot4 branch)
- **License:** **MIT**.
- **What it contains:** pure GDScript heightmap terrain with texture painting, grass/detail layers, LOW_POLY shader mode, no compiled binaries.
- **Godot import:** clone/copy the addon, enable plugin. Godot 4.1+.
- **Catch:** slower than Terrain3D at huge scale (no GPU clipmap), but zero native-binary risk on Android export — the safe choice if Terrain3D's Android build fights back.

### 3.4 3D Asset Server (aggregator) — search 26 sites at once
- **URL:** https://3d.shep.bot/assets/free-sand-textures (example: sand search) — API: `https://3d.shep.bot/v1/search?q=...&type=model&free=true&downloadable=true` (documented at https://3d.shep.bot/AGENTS.md)
- **License:** per asset (it returns the licence for each result — prefer `free=true` + CC0).
- **What it contains:** one search across Poly Haven, ambientCG, Kenney, BlenderKit, CGTrader, itch.io, Textures.com and more; returns models/materials/textures/HDRIs with licences, formats and direct downloads.
- **Catch:** it is an aggregator, not a source — the licence shown comes from the upstream site; still verify on the upstream page before shipping.

### 3.5 Rocks / mountains / nature kits
- **Kenney Nature Kit:** https://kenney.nl/assets/nature-kit — CC0, GLB — trees, rocks, bushes, cacti, terrain props.
- **Quaternius Stylized Nature MegaKit / Ultimate Nature / Ultimate Stylized Nature:** CC0, glTF — rocks, trees, mountains, vegetation (find via quaternius.com pack list / the catalog at https://tmhsdigital.github.io/Free-Game-Dev-Assets/category/3d/).
- **Poly Haven models:** CC0 realistic rocks (displaced scans) — use for hero boulders and mountain outcrops; heavier, so place sparingly.
- **Catch on all of these:** low-poly kits give stylized rocks; Poly Haven gives realistic scanned rocks. Do not mix both styles in one sightline — pick one rock style per area.

---

## 4. Vehicles

### 4.1 Quaternius Cars Pack — ⭐ BEST for traffic vehicles
- **URL:** https://quaternius.com/packs/cars.html
- **License:** **CC0** (License.txt in the pack; individual models also mirrored on Poly Pizza as CC0 — e.g. SUV, sedan, hatchback, taxi).
- **What it contains:** cars pack — NormalCar1 (sedan), NormalCar2 (hatchback), SUV, Taxi + more; original unbranded designs, no logos.
- **Formats:** FBX, OBJ, glTF (Google Drive download; if Drive says "quota exceeded", retry later or take the same model from Poly Pizza).
- **Godot import:** glTF straight in; FBX/OBJ via Blender → GLB.
- **Catch:** Google Drive downloads sometimes hit quota limits. Low-poly stylized — good for traffic/AI cars; hero player cars deserve the Kenney/Quaternius treatment plus custom materials.

### 4.2 Quaternius individual vehicles on Poly Pizza (single-model GLB)
- **URLs (all CC0, direct GLB download):**
  - Pickup truck: https://poly.pizza/m/qn4grQgHm8
  - Truck: https://poly.pizza/m/cXw6oiFtZ8
  - Police car: https://poly.pizza/m/BwwnUrWGmV
- **License:** **CC0** per model page (Poly Pizza shows the licence + author per model — always read the model page; the site is mixed CC0/CC-BY).
- **Formats:** **GLB** (primary download), also FBX/OBJ.
- **Godot import:** GLB straight in.
- **Catch:** Poly Pizza is a mixed-licence aggregator (CC0 + CC-BY 3.0) — read each model page before use; CC-BY models need a credit line.

### 4.3 Kenney Car Kit (+ Racing / Toy Car / Watercraft Kits)
- **URL:** https://kenney.nl/assets/car-kit
- **License:** **CC0**.
- **What it contains:** cars, trucks, vans, karts — sedans, pickups, vans in the Kenney flat style, all with matching wheels/parts.
- **Formats:** **GLB**, OBJ, FBX.
- **Godot import:** GLB straight in.
- **Catch:** stylized; no tanks in this kit — for tanks see Quaternius Animated Tanks (FBX/OBJ, convert) or build the tank from the Vehicle Forge on top of a Kenney truck chassis.

---

## 5. Weapons

### 5.1 Polyy.AI Low-Poly Guns Pack 1 & 2 — ⭐ BEST for guns
- **URLs:** https://polyyai.itch.io/3d-low-poly-guns-pack and https://polyyai.itch.io/3d-low-poly-guns-pack-2
- **License:** **CC0 1.0**.
- **What it contains:** **25 guns each (50 total)** as GLB with PBR textures, in TWO detail levels per gun: full (50k–65k tris) and low (6k–11k tris, hidden faces removed, JPEG maps — use the LOW version on phones). Pack 1: pistol, revolver, SMG, drum SMG, assault rifle, tactical carbine, bullpup, pump shotgun, sawed-off, bolt sniper, lever rifle, belt LMG, minigun, rocket launcher, grenade launcher, flamethrower, flare gun + more. Pack 2: magnum, suppressed pistol, machine pistol, bullpup PDW, service rifle, anti-materiel rifle, over-under shotgun, water-cooled MG, automatic grenade launcher, recoilless rifle + more. No repeats between packs.
- **Formats:** **GLB** (PBR textures embedded).
- **Godot import:** GLB straight in. Symmetric meshes; add a muzzle socket (empty Node3D) and a grip socket in Blender or in the Godot scene.
- **Catch:** low-poly stylized, not photoreal. The low versions are the right call for a phone game.

### 5.2 RETROFLESHED Arsenal — 128 free guns (verify licence before shipping)
- **URL:** https://retrofleshed.itch.io/arsenal-128-free-3d-guns
- **License:** ⚠️ **NOT confirmed as CC0.** The page says "Free for commercial and personal games"; the **97 gunshot audio clips are explicitly CC0** (Free Firearms SFX Library) but the models' licence is not stated as CC0 on the page I read — **read the itch.io page/license file before shipping any model**.
- **What it contains:** **128 guns** (16 classes × 8: modern pistols incl. Beretta 92FS, Glock 17, Desert Eagle; SMGs, shotguns, assault rifles, bullpups, battle rifles, snipers, machine guns, launchers, WWII), **articulated** (slides, bolts, triggers, hammers, magazines are separate named parts — perfect for reload animations), **3 LODs per gun** (LOD0 3.2k–9.4k tris), cheap convex colliders, **attachment sockets**, **44 real calibers + 40 mm grenades/rockets/warheads (PG-7V, AT4, Panzerfaust)**, 28 attachments, 12 muzzle-flash profiles. v2.1 (30 Nov 2026): 81 guns reworked against real side photos.
- **Formats:** glTF models + PBR textures (2048/1024/512/256 px downloads), single-file GLB per gun.
- **Godot import:** GLB straight in; sockets map directly onto the gunsmith/attachment system.
- **Catch:** downloads are large (256 px set 168 MB; 1024 px set 563 MB; GLB set ~1 GB total) — download only the classes needed. Licence check is mandatory (see above).

### 5.3 Polyy.AI melee packs (knives, swords) + AkaLabs tools
- **URLs:** Samurai (katana/wakizashi/tanto/naginata…): https://polyyai.itch.io/3d-samurai-weapons-pack — Pirate (sabre/cutlass/dagger/harpoon…): https://polyyai.itch.io/3d-pirate-weapons-pack — Steampunk: https://polyyai.itch.io/3d-steampunk-weapons-pack — AkaLabs Survival & Fantasy Tools (50 tools/weapons, **tested in Godot 4.7.2** per the page): https://akalabs.itch.io/survival-fantasy-tools-50
- **License:** **CC0** on all four.
- **What it contains:** 25/23/22 melee weapons per Polyy pack (full + low-poly versions); AkaLabs: 50 GLB (swords, daggers, spears, bows, axes, shields) with embedded PBR materials.
- **Formats:** **GLB**.
- **Godot import:** GLB straight in.
- **Catch:** stylized; the samurai/pirate packs are the right source for the knife/melee strike system (katana, tanto, dagger, crowbar equivalents).

### 5.4 3dmodelscc0 firearms + melee (itch.io)
- **URL:** itch.io account `3dmodelscc0` — listed in the Free Game Dev Assets catalog (https://tmhsdigital.github.io/Free-Game-Dev-Assets/category/3d/): "Nineteen firearms and explosives (AK-47, M4A1, grenades, mines, and similar)" + a separate melee-weapons zip, both CC0, GLB.
- **License:** **CC0**.
- **Formats:** **GLB**.
- **Godot import:** GLB straight in.
- **Catch:** I did not open the itch page directly in this pass — open the catalog entry / itch page and confirm the pack contents and licence before downloading.

---

## 6. Destruction systems (Godot)

### 6.1 VoronoiShatter — ⭐ BEST for runtime fracture (GDScript)
- **URL:** https://github.com/robertvaradan/voronoishatter
- **License:** **MIT** (LICENSE.md; confirmed by opening the repo 2026-12-02 — 91 stars, v0.2).
- **What it contains:** editor + runtime Voronoi fracture for Godot: drop a mesh in, generate fragments (seeded, capped solid interiors — not hollow shells), convert fragments to `RigidBody3D` with convex collision. Handles convex AND concave meshes, preserves outer materials/UVs.
- **Formats:** GDScript addon — copy `addons/voronoishatter` → enable plugin.
- **Godot import:** `VoronoiShatter` node in the editor → "Generate Fracture Meshes" → `VoronoiCollection` → "Create Rigid Bodies"; or `VoronoiWorker`/`VoronoiGenerator` from code (`create_from_mesh`).
- **Catch:** experimental — README warns it may crash on some configurations; save before generating. Meshes must be **manifold** (no loose/disconnected surfaces) or the fracture returns empty. The author's own advice: **pre-shatter in the editor**, don't fracture just-in-time at runtime (performance). Perfect for pre-fractured walls, furniture, TVs, crates.

### 6.2 Jummit godot-destruction-plugin — pre-broken swap system
- **URL:** https://github.com/Jummit/godot-destruction-plugin
- **License:** **MIT**.
- **What it contains:** pure GDScript: at destruction time it swaps an intact mesh for a pre-broken (segmented) version, turning each fragment into a rigid body. The simplest runtime half of a Blender→Godot destruction pipeline.
- **Godot import:** install from GitHub Releases (v7.2, 2024-06-23) — the Asset Library hosts the Godot 3 version; README badge reads Godot 4.2.
- **Catch:** it does NOT fracture meshes itself — you supply fragments (fracture in Blender with cell fracture, or with VoronoiShatter §6.1). "Only tested in very small scenes" per the README. Small and finished rather than abandoned, but verify against Godot 4.7.

### 6.3 Godot Voxel Destruction — voxel-based destruction
- **URL:** https://github.com/Terabase-Studios/Godot-Voxel-Destruction
- **License:** **MIT** (confirmed by opening the repo 2026-12-02 — 64 stars, 12 releases, active).
- **What it contains:** destructible objects from MagicaVoxel `.vox` files — custom importer, `MultiMeshInstance3D` rendering, debris modes, dithering, per-voxel health/damage tracking, multithreaded. `VoxelObject` + `VoxelDamager` (Area3D) with a `hit()` call.
- **Godot import:** AssetLib in-editor, or Releases ZIP → `addons/` → enable plugin.
- **Catch:** voxel aesthetic (blocky by design) — best for crates, barriers, voxel-style props, or as a stylized destruction layer; not a drop-in for realistic walls. Godot 4.1+.

### 6.4 Destructibles CSharp — runtime fracture for .NET projects
- **URL:** reporank page: http://reporank.net/en/repo/zachar3-destructibles-csharp.html — repo: `ZachAR3/Destructibles-CSharp`
- **License:** **MIT**.
- **What it contains:** C# addon for runtime mesh fracture, pre-baked shards, physics debris, partial cuts, destructible 3D objects; `Destroy`/`Hit` callable from GDScript.
- **Catch:** ⚠️ **C# / .NET only** — Desert Storm is GDScript, so this needs a .NET build of the project. Only consider if the project ever moves to .NET; otherwise use §6.1/§6.2.

### 6.5 NOT free — do not buy without approval
- **ShatterKit** (itch.io) — a complete runtime destruction suite for Godot 4 (seeded Voronoi, progressive damage, structural collapse, full VFX layer, pure GDScript, Godot 4.7+). It is a **paid product** ("use in unlimited commercial projects, no royalties" — paid licence, relicenses to MIT only if discontinued). Excellent, but paid — flag to the user for a purchase decision; do not treat as free.

### 6.6 Blender Cell Fracture (the other half of the pipeline)
- Blender's built-in **Cell Fracture** addon (ships with Blender, free) fractures a mesh into pieces in Blender; export both the intact and the fractured version and use §6.2 to swap at runtime. This is how the house/furniture destruction should be authored: fracture the Kenney/Quaternius furniture and house walls in Blender, import both versions.

---

## 7. Icons / fonts / UI

### 7.1 Fonts — Google Fonts, all OFL 1.1 (free, commercial, embeddable)
- **Rajdhani (headings / HUD):** https://fonts.google.com/specimen/Rajdhani — 300–700, condensed technical sans; Indian Type Foundry. Best for HUD labels, stats, dashboards.
- **Orbitron (display / logo):** https://fonts.google.com/specimen/Orbitron — 400–900, geometric sci-fi; Matt McInerney. Best for the logo, START button, titles. Reserved Font Name "Orbitron" — ship unmodified.
- **Chakra Petch (countdowns / tech labels):** https://fonts.google.com/specimen/Chakra+Petch — 300–700, Latin+Thai; Cadson Demak. Best for timers, flags, tech readouts.
- **Share Tech Mono (timers / tabular numbers):** https://fonts.google.com/specimen/Share+Tech+Mono — monospace, best for kill feed numbers and timers.
- **Inter (body text):** https://fonts.google.com/specimen/Inter — 100–900, best for paragraphs/settings text.
- **More OFL options on Google Fonts (same licence, no separate check needed):** Saira, Exo 2, Oxanium, Bebas Neue, Anton, Archivo Black, Michroma, Aldrich, Quantico, Russo One, Black Ops One.
- **License:** **SIL OFL 1.1** on all of the above. No in-game attribution required, but ship each font's `OFL.txt` with the font file (put them in `THIRD_PARTY_NOTICES.md`).
- **Formats:** TTF (download from Google Fonts; the variable-font TTF works in Godot — import the `.ttf` directly as a Font resource, or use the static weights).
- **Godot import:** drop the `.ttf` into `assets/fonts/` → use as the Theme's default font; scale sizes by screen height (% of height), not fixed px.
- **Catch:** none. This directly fixes the "no font in the project" finding.

### 7.2 game-icons.net — 4,180 game icons
- **URL:** https://game-icons.net — source repo: https://github.com/game-icons/icons — download pattern: `https://game-icons.net/icons/{fg}/{bg}/1x1/{author}/{icon-name}.svg` (e.g. white on transparent: `https://game-icons.net/icons/ffffff/transparent/1x1/lorc/crossed-swords.svg`); PNG 512×512 available at the same pattern with `.png`.
- **License:** **CC BY 3.0** — attribution REQUIRED: "Icons made by [author]. Available on https://game-icons.net". A few authors' icons are CC0 (shown per icon).
- **What it contains:** 4,000+ monochrome SVG game icons — weapons, shields, health, ammo, grenades, helmets, maps, skulls, chat, mic, cars, explosions — drawn as bold silhouettes that stay readable at small HUD sizes. Search by tag: `https://game-icons.net/tags/{tag}.html` or `https://game-icons.net/search.html?q={query}`.
- **Godot import:** SVG → convert to PNG (ImageMagick `convert` or Inkscape) at 256/512 px, or import SVG directly (Godot 4 imports SVG as a texture). Tint via `modulate` — monochrome icons take any colour.
- **Catch:** CC-BY, not CC0 — put the credit line in the credits screen/README. Authors include lorc, delapouite, sbed, skoll, willdabeast, carl-olsen.

### 7.3 Kenney UI / game-icons alternatives (CC0)
- **Kenney UI packs** (kenney.nl — CC0): button/icon/UX packs in the same flat style as the Kenney 3D kits; cohesive with §2.1/§4.3.
- **Material Symbols** (Google, Apache 2.0): https://fonts.google.com/icons — generic UI glyphs (settings, close, home, search) as an icon font; Apache 2.0, keep the notice.

---

## 8. Warnings — read before integrating

1. **MB-Lab — DO NOT USE for this game.** https://github.com/animate1978/MB-Lab is archived (July 2024) and, critically, characters generated with it are **AGPL-licensed derivatives** — AGPL would force the game itself open. Its successor CharMorph (§1.4) exists precisely to fix this (CC0 Vitruvian base). If any old instruction mentions MB-Lab, it is superseded.
2. **Quaternius licence nuance.** Free Standard packs state CC0 on their itch pages and ship a CC0 `License.txt` — that is what multiple independent checks confirm. One checker (DesignBlocs, Sep 2026) noted some newer Quaternius pages mention a "Quaternius Asset License" instead of CC0, and the paid "Source" files are a separate paid tier. Rule: **only download the free Standard packs, and read the `License.txt` inside the zip**; if a pack says QAL instead of CC0, stop and read the QAL before shipping.
3. **Mixamo terms.** Royalty-free for games, but you may not resell/redistribute Mixamo files standalone and may not use them to train AI. Ship them only embedded in the game.
4. **Rocketbox animations.** Root `LICENSE.md` is MIT; the animations folder has no separate licence file. The first author has publicly confirmed the animations are MIT too, but that is not a Microsoft statement — keep the MIT notice and a short note in `THIRD_PARTY_NOTICES.md`.
5. **RETROFLESHED Arsenal.** "Free for commercial games" on the page, but the models are not explicitly CC0 — verify the licence on the itch page before shipping.
6. **Blender Studio.** Most production files need a (free or paid) Blender Studio account; Agent 327's character is not reusable at all. Use the free rigs listed in §1.9 only.
7. **Sketchfab / Poly Pizza / OpenGameArt.** Mixed licences per model — always read the individual model page. Prefer the CC0 sources in this file.
8. **Style coherence.** These sources span realistic (Rocketbox, Poly Haven, MPFB) and stylized low-poly (Kenney, Quaternius, KayKit). Do NOT mix realistic humans with blocky furniture in the same shot. Recommended split: realistic heroes + Rocketbox/MPFB civilians + Poly Haven hero textures for the world; ONE low-poly kit (Kenney) for background props — or commit to one style per map area and say so in the README.

---

## 9. Meta-sources (catalogs that keep checking licences)

- **Free Game Dev Assets catalog:** https://github.com/TMHSDigital/Free-Game-Dev-Assets — curated, dated licence checks (e.g. Terrain3D verified 2026-08-24, Kenney Furniture Kit 2026-08-25, Rocketbox 2026-09-26). Browse: https://tmhsdigital.github.io/Free-Game-Dev-Assets/category/3d/
- **3D Asset Server (3d.shep.bot):** search 26 sites at once with licence + direct download — https://3d.shep.bot/assets/free-sand-textures
- **DesignBlocs free GLB sources:** https://designblocs.com/resources/free-glb-models (11 sources checked Sep 2026)
- **Robokade model guide:** https://robokade.com/docs/models.html (CC0-only rule, per-pack format tables)

---

## 10. INTEGRATE FIRST — the 10 assets that change the game most, in order

1. **Quaternius Universal Animation Library 1 + 2 (CC0)** — 250+ humanoid animations, Godot GLB, Mixamo-compatible. Kills the "no animation" problem in one download. https://quaternius.itch.io/universal-animation-library
2. **Microsoft Rocketbox (MIT)** — 115 realistic rigged humans + 417 animations + FACS faces. Kills the "cube characters" problem. https://github.com/microsoft/Microsoft-Rocketbox
3. **Terrain3D (MIT)** — real heightfield terrain up to 65 km, 32 texture layers, LOD. Kills the "flat plane world" problem. https://github.com/TokisanGames/Terrain3D
4. **Poly Haven sand PBR sets (CC0)** — Sand 01 / Coast Sand 01 / Aerial Beach 01 / Gravelly Sand with normal + displacement + roughness. Kills the "flat beige sand, wrong colours" problem. https://polyhaven.com/a/coast_sand_01
5. **MPFB 2 (CC0 exports)** — parametric realistic hero characters (player + named NPCs) with Rigify rigs. https://github.com/makehumancommunity/mpfb2
6. **Kenney Furniture Kit (CC0)** — 140 interior props, GLB. Kills the "empty houses" problem. https://kenney.nl/assets/furniture-kit
7. **VoronoiShatter (MIT)** — runtime/editor Voronoi fracture, GDScript. Kills the "nothing destructible" problem (pre-shatter walls/furniture/TVs in the editor). https://github.com/robertvaradan/voronoishatter
8. **Polyy.AI Guns Pack 1 + 2 (CC0)** — 50 guns, GLB, low-poly phone versions. Kills the "primitive weapons" problem. https://polyyai.itch.io/3d-low-poly-guns-pack
9. **Rajdhani + Orbitron fonts (OFL)** — real typography for menu + HUD. Kills the "default font, childish text" problem. https://fonts.google.com/specimen/Rajdhani
10. **Quaternius Universal Base Characters + Modular Outfits (CC0)** — 6 rigged bodies + 62 outfit parts + 20 hairstyles on one skeleton; the ready-made Character Forge. https://quaternius.itch.io/universal-base-characters

**Next after the 10:** Kenney City Kit Suburban (house exteriors) → Quaternius Cars Pack + Poly Pizza vehicles → Kenney Nature Kit (rocks/trees) → game-icons.net (HUD icons, CC-BY with credit) → Jummit destruction plugin (swap system to pair with VoronoiShatter) → CharMorph Vitruvian (extra hero bodies) → RETROFLESHED Arsenal (only after its licence is confirmed on the itch page).
