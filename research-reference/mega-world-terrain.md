# MEGA — World, Terrain, Sand, Rocks & Environment (R2)

**Game:** Desert Storm — Battle Royale, Godot 4.7.2, Android target (Redmi 13C-class phone)
**Researcher:** R2 (coordinator of R2-A…R2-E) · **Date:** 2026-12-02
**Scope:** terrain tech, sand/desert, rocks/mountains, water, vegetation, sky/lighting, and how Battlefield 6 / Call of Duty: Modern Warfare / GTA VI build open worlds — with free Godot 4.7 equivalents.
**Rule followed:** URLs + written specs only. **Nothing was downloaded into the project. No game files were edited.**

## 0. How this file was built — read the verification key first

Five specialist researchers worked in parallel; their full files (2,962 lines, 353 KB total) live in `~/workspace/battle-royale/research-reference/r2-sections/`:

| Section file | Researcher | Size | Contents |
|---|---|---|---|
| `terrain-tech.md` | R2-A | 455 lines, 74 KB | Terrain3D, heightmap tools, real DEM, erosion, terrain shaders, mobile tessellation |
| `sand-rocks.md` | R2-B | 800 lines, 67 KB | Poly Haven/ambientCG sand, palettes, dune science, ripples, footprints, rocks, cliffs, caves |
| `water-vegetation.md` | R2-C | 471 lines, 87 KB | Water shaders, buoyancy, wet sand, desert plants, wind sway, LOD/MultiMesh |
| `sky-lighting.md` | R2-D | 772 lines, 50 KB | Godot 4 sky, day/night, clouds, fog, ACES, desert light, BF6/CoD lighting |
| `aaa-openworld.md` | R2-E | 464 lines, 74 KB | BF6 / CoD MW / GTA VI world tech → free Godot equivalents table |

**Verification key (used in every section file):**
- ✅ **VERIFIED (opened)** — the page was opened in this session and the licence/download path was confirmed on the page itself.
- 🔍 **search-verified** — returned verbatim by the web-search tool with a matching content snippet, but the page was not opened (often because a batch of opens hit HTTP 429 rate limits). Treat as "the page exists in the search index with that URL and content" — **open it and re-check the licence before integrating**.
- ⚠️ **UNVERIFIED** — named but the exact URL could not be confirmed. Do not use until checked. Never presented as confirmed anywhere in this file.

**The coordinator's rule before integrating anything from this file:** re-open the link, read the repo's own `LICENSE` file, and confirm the Godot 4.7 + Android build exists. A search snippet is not proof of a licence.

**The one sentence that governs this whole file:** Desert Storm does not need an ocean, a forest, or an alpine mountain. It needs one large, cheap, readable desert — dunes that read as sand, wadis, rocky outcrops, mountains at the map edge, one oasis pool and a river strip, palms/bushes/cacti, a golden-hour sky — all running on a mid-range phone. Judge every entry below against that, not against "most realistic mountain".

---

## 1. MASTER TOP 10 — integrate first (ranked)

Synthesised from the five section lists. Every item is free (CC0/MIT/Apache-2.0/Godot built-in), no account required for the free tier. Do them in this order — each one is the foundation for the next.

### 1. Terrain3D (MIT) — the terrain backbone
- **URL:** https://github.com/TokisanGames/Terrain3D · Releases: https://github.com/TokisanGames/Terrain3D/releases · Docs: https://terrain3d.readthedocs.io/en/stable/docs/installation.html
- **Licence:** MIT (verified by opening the repo; `LICENSE.txt` in root). ~5,000 stars, latest v1.1.0-stable (2026-10-30, Godot 4.5–4.8+); **v1.0.2-stable (Godot 4.4–4.7) is the safe pin for 4.7.2** if v1.1.0 misbehaves. API changed 1.0→1.1 — read the upgrade note.
- **Why #1:** the only Godot 4 terrain system with clipmap LOD (up to 10 levels), 32-texture painting, instancing, heightmap import, and Compatibility-renderer support — MIT. Everything else in this file feeds into it.
- **First action (non-negotiable):** throwaway project, Godot 4.7.2, install v1.1.0, import a 1024 R16 test heightmap, export to the **Redmi 13C** (`max_regions` 128, Compatibility renderer, 1 region, 2–4 textures). If it fails, pin v1.0.2 and retest. **Do not build the real map until the phone test passes.** Android is "still a bit experimental" per the official Platforms doc (https://terrain3d.readthedocs.io/en/stable/docs/platforms.html): texture arrays may fail on some GPUs; use PNG/TGA not DDS; enable ETC2/ASTC VRAM compression.
- **Catch:** displacement (v1.1 mesh tessellation) costs ~15–45% — **displacement OFF on Android by default**. Godot 4.7 has NO hardware tessellation in spatial shaders at all.
- **Fallback if Terrain3D fails on the phone:** HTerrain (MIT per secondary sources, but GitHub sidebar shows NOASSERTION — read its `LICENSE.md` before shipping): https://github.com/Zylann/godot_heightmap_plugin — pure GDScript, no GDExtension binary risk, GLES3/Compatibility safe.

### 2. Poly Haven CC0 sand sets + ambientCG Ground 054 — the ground itself
- **URLs:** https://polyhaven.com/a/sand_01 · https://polyhaven.com/a/coast_sand_01 · https://polyhaven.com/a/aerial_beach_01 · https://ambientcg.com/view?id=Ground054
- **Licence:** CC0 1.0, all. Free, no account. Sand 01 (trampled, footprints) = hero playfield; Coast Sand 01 = clean dune sand; Aerial Beach 01 (ripples) = dune fields from the plane; Ground 054 (281k downloads) = blend layer.
- **Do:** download **1K–2K JPG only** (8K/16K zips are 100 MB–2 GB; a 2K JPG set is ~20–30 MB on disk, ~16 MB VRAM per map). One shared sand `StandardMaterial3D` (albedo + NormalGL + roughness); second detail normal at a different UV scale for detiling; tint with the Liwa palette (`#D9A86C` base, `#C98A2A` deep orange). **Bake displacement maps into the terrain heightmap offline — never at runtime on mobile.**
- **Godot import (verified):** Normal GL variant (OpenGL, +Y) — Godot expects OpenGL normals; the DX variant looks inverted. Roughness comes from the **green** channel. Normal scale ~0.5–1.0 on mobile (strong normals + low sun = shimmering on a phone GPU).

### 3. Heightmap Level Generator (MIT) + FastNoiseLite + erosion bake — the map itself
- **URLs:** https://github.com/m-w-marker/heightmap-level-generator · live: https://m-w-marker.github.io/heightmap-level-generator/ · FastNoiseLite: https://github.com/Auburn/FastNoiseLite (built into Godot) · erosion: https://github.com/SebLague/Hydraulic-Erosion (Lague, MIT, Unity C# — port the droplet loop) · https://github.com/weigert/SimpleErosion (cleanest port target, `world.h/.cpp`)
- **Why:** the generator exports 16-bit heightmap (.r16/PNG) + splatmap + road/town/water masks + layout JSON + .glb, with a desert biome — the fastest route to a playable desert heightmap with roads and towns already placed. The masks plug straight into Terrain3D painting. Then erode it offline (Lague/weighert droplet loop) so wadis appear. **Use 16-bit (R16) — 8-bit PNG terraces visibly on gentle desert slopes.**
- **Catch:** generator is WebGPU desktop-browser only, new project (11 stars), 1280 m max per map — tile/stitch for a larger map. Erosion is offline-only, never at runtime on the phone.

### 4. Quaternius Stylized Nature MegaKit (CC0) + Kenney Nature Kit (CC0) — rocks & scatter
- **URLs:** https://quaternius.com/packs/stylizednaturemegakit.html · https://kenney.nl/assets/nature-kit
- **Licence:** CC0 1.0, both. Free (Quaternius free tier; Kenney "Continue without donating").
- **Why:** rocks are the #1 scatter prop and the current game has none that look real. Quaternius gives 27 textured rocks (glTF, direct import) as hero/mid boulders; Kenney gives 330 tiny GLB props as MultiMesh scatter. **Pick one visual style — do not mix Quaternius flat-shaded rocks with Poly Haven photogrammetry in the same view.** Kenney ships miniature — rescale ×3–×6.
- **Next tier (hero realism):** Poly Haven Namaqualand rock scans (10 photogrammetry rocks) + Coast Rocks 05 (https://polyhaven.com/a/coast_rocks_05 — 🔍 verify slug on site) → Blender decimate pipeline (Voxel Remesh → Decimate → Smart UV → bake normal+AO to 1K), ≤5k tris hero / ≤500 scatter. Decimation is mandatory, not optional. Collection: https://www.cgchannel.com/2024/10/download-poly-havens-free-namaqualand-3d-scan-library/

### 5. Sky3D (MIT) — the day/night system
- **URL:** https://github.com/TokisanGames/Sky3D
- **Licence:** MIT. 974★, Godot 4.3+, works on **all three renderers** (Compatibility/Mobile/Forward+), pure GDScript, maintained.
- **Why:** one addon gives sun/moon/stars/moon-phases/fog/clouds/exposure — it replaces five separate systems. Set match presets (golden-hour hero) with slow drift; fix the pitch-black-night complaint with a night ambient floor.
- **With it:** built-in PhysicalSkyMaterial + ProceduralSkyMaterial + **ACES tonemap** + **baked LightmapGI** (the shipped-mobile GI — SDFGI/VoxelGI/SSAO/SSR/volumetric fog are Forward+-only and do NOT run on mobile; see §7). Docs: https://docs.godotengine.org/en/4.2/tutorials/3d/environment_and_post_processing.html

### 6. GodotLearning Free Stylized Water (CC0, Godot 4.7) — the oasis pool + river
- **URL:** https://godotlearning.com/shaders/stylized-water
- **Licence:** CC0. **VERIFIED (opened). Godot 4.7.**
- **Why:** the only water in this research that is (a) 4.7-native, (b) CC0, (c) cheap (one plane, depth-tint + foam, no refraction/compute/FFT), (d) fully explained so the team can recolour it for an oasis. Build a 12–20 m oasis pool plane (subdivisions ~0.5 m), shallow turquoise-green / deep dark teal, `depth_distance` 1.0–1.5 m, `wave_height` 0.03–0.06 m. Prove the foam band reads against a sloped sand bank before adding anything else.
- **Catch:** Forward+/Mobile only (no Compatibility); needs opaque sand under the water. Boujie Water Shader (MIT, https://github.com/Chrisknyfe/boujie_water_shader) is the ocean reference only — strip it down (disable refraction, Snell's window, far plane; keep depth fog + shore foam) or do not use it. REBOOT16 GPU shallow-water solver is desktop/Forward+-only — **do NOT use on mobile**.

### 7. Polyy.AI 3D Desert Plants Pack (CC0) + Kenney/KayKit scatter pair — the vegetation
- **URLs:** https://polyyai.itch.io/3d-desert-plants-pack · https://kenney.nl/assets/nature-kit · https://kaylousberg.itch.io/kaykit-forest
- **Licence:** CC0, all. **VERIFIED (opened).**
- **Why:** Polyy is the only desert-specific flora pack found — date/fan palms, cacti, mesquite/palo verde/ironwood, dead snag — with a **low-poly set (3,700–12,800 tris)**. Take the low-poly GLBs only (the 51k-tri full set is a trap); re-pivot to ground origin in Blender; date palm 6–9 m. Kenney (cacti/palms/bushes, ~166 tris, scale ×5) + KayKit (grass/bushes/rocks on one 1024→128 atlas, unshaded grass made for vertex shaders) = the cheap scatter layer: one material per layer, one MultiMesh per species, <10 draw calls for all scatter.
- **Catch:** Polyy origins are bbox-centre, normalised to 1 unit (rescale per species). KayKit is lush-green by default (recolour atlas to dusty olive/khaki). Neither has a true date palm — that is what Polyy is for.

### 8. VoronoiShatter (MIT) — destruction
- **Licence:** MIT (see `aaa-openworld.md` §7 for the verified repo link — re-open and confirm before integrating).
- **Why:** runtime Voronoi fracture for walls/crates/barrels — no Blender step for simple meshes. First choice over paid ShatterKit ($19.99 on itch.io — **do not buy without approval**). Alternative: Jummit Godot Destruction Plugin (MIT, pre-fractured swap + Blender Cell Fracture bridge) — see `aaa-openworld.md` §7.
- **Honest limit:** no free Godot solution does true structural collapse or voxel destruction on a phone (§10).

### 9. Chunked streamer + chunked MultiMesh + visibility-range HLOD (Godot built-in, $0)
- **Why:** this is how a big world fits on a phone — 100 m chunks, threaded `ResourceLoader`, velocity-wedge look-ahead, delta/persistent state per chunk; one MultiMesh per chunk per LOD (never one global MultiMesh — Godot issue #76436 — never one node per tree); one merged proxy per chunk + resident skyline/silhouette mesh. Auto mesh LOD (meshoptimizer, built-in) on for all glTF imports. Occlusion culling baked per town chunk; open dunes rely on distance culling instead. Texture pipeline: mipmaps on, VRAM Compressed + ASTC on Android, 1024² props / 2048² terrain cap.
- **Docs (VERIFIED, opened):** wind/LOD rules — https://docs.godotengine.org/en/4.2/tutorials/shaders/making_trees.html (canonical vertex-colour wind shader, 3 `sin()` calls, GPU-only, mobile-safe) and https://docs.godotengine.org/en/4.3/tutorials/3d/visibility_ranges.html (Fade Mode **Disabled** on mobile for every LOD switch).

### 10. ProtonScatter (MIT) + photogrammetry-lite — dress the world, kill the flat sand
- **ProtonScatter:** MIT scatter addon for Godot — dress terrain (rocks, shrubs, props) procedurally instead of hand-placing (see `aaa-openworld.md` §10 for the repo link).
- **Photogrammetry-lite (technique, no addon):** phone photos of real sand/rock/concrete → PBR textures; Poly Haven CC0 sand sets as the base. **No more flat-colour sand — ever.**

---

## 2. Terrain tech (full detail in `terrain-tech.md`)

### 2.1 Terrain3D — already covered in §1 item 1. Extra facts
- Features: terrains 64×64 m up to 65.5×65.5 km, non-contiguous/variable regions, up to 32 textures, up to 10 LOD levels, foliage instancing with up to 10 LODs + shadow impostor, sculpting, holes (for cave mouths), texture painting, detiling, painting colours and wetness.
- Upgrade rule (official docs): **close Godot, DELETE `addons/terrain_3d`, then copy in the new one — do not copy over the old folder.**
- What Terrain3D does NOT do: no built-in water system, no non-destructive layers; `get_intersection` (non-GPU) is slow — do not call it per-frame for gameplay height; use the heightmap data on the CPU side instead.
- **Do NOT use the Asset Library entry as the version source** — it is stale (v1.0.0 / Godot 4.3): http://godotassetlibrary.com/asset/1jH06F/terrain3d-gd-43. Use GitHub Releases.

### 2.2 Heightmap authoring tools (free tiers, with catches)
| Tool | Free tier | Export | Catch |
|---|---|---|---|
| Gaea Community | free, non-commercial | 1024² | Indie $99 one-time to ship |
| World Machine Basic | free, non-commercial | 1025² | paid for commercial |
| World Creator Community 2026.4 | free | **export-disabled — learn only** | do not plan a pipeline on it |
| Terragen Free | free, non-commercial / 30-day eval | 1025² | eval limits |
| Blender A.N.T. Landscape | free (GPL, bundled with Blender) | bake heightmap (no direct export) | bake via the GIMP/Blender workflow — tutorial: https://gamedevgary.itch.io/50-free-terrain-heightmaps/devlog/527985/how-to-create-heightmaps-for-unreal-engine-using-blender-and-gimp |
| Wilbur | freeware (Windows) | erosion pass | Windows-only, old, struggles >4000²; Incise Flow + Precipiton = the wadi carver. Tutorial: https://pmc.editing.wiki/doku.php?id=wilbur:erosion-tutorial |
| L3DT Standard | free, **no use restriction** | 2049² | best zero-cost designed-map tool |
| WorldPainter | GPL | Minecraft-only | **skip** for Godot |
| TerraForge3D | MIT, GPU+CPU, hydraulic+wind erosion | PNG/OBJ/glTF | the free Gaea alternative; texture-store licences must be checked per texture |

### 2.3 Real-world heightmap data (DEM)
- **Best first source: Copernicus GLO-30 via public AWS buckets** — 30 m, no account, commercial with attribution.
- SRTM / ASTER / ALOS: need a free NASA/JAXA account or OpenTopography key.
- USGS 3DEP: public domain, US-only, 1 m.
- Tangram Heightmapper: live/MIT/no-account, but **8-bit relative only**.
- terrain.party: **UNVERIFIED / presumed dead** — do not plan on it.
- OpenTopography: https://opentopography.org — see `terrain-tech.md` §3 for download paths.

### 2.4 Procedural generation + erosion (offline bake only)
- Built-in **FastNoiseLite** first (in Godot already). For dunes: ridged noise + domain warp; for mountains: FastNoiseLite ridged-mountain recipe (see `sand-rocks.md` §9).
- Erosion: port the droplet loop from Lague (https://github.com/SebLague/Hydraulic-Erosion) or weigert (https://github.com/weigert/SimpleErosion) to an offline bake (GDScript ≤512², or a small C++/C# CLI for 1024²+). **Never at runtime on the phone.**
- Dune fields: Werner cellular automaton — https://smallpond.ca/jim/sand/dunefieldMorphology/index.html and https://github.com/sjbmcg/maspalomas-dune-mobility — bake offline into a 16-bit heightmap: asymmetric sawtooth ridges, slip faces at **32°**, linear/seif fields for Rub' al Khali, 1–3 star-dune heroes. Runtime cost: zero generation, just rendering.

### 2.5 Terrain shaders (de-tiling — the #1 visual complaint)
- **acegiak Godot4TerrainShader (Apache-2.0):** https://github.com/acegiak/Godot4TerrainShader — Asset Library: https://godotengine.org/asset-library/asset/1514 — two layers (wall = triplanar rock, top = planar sand), stochastic sampling. Use on the fallback mesh (HTerrain / hand-rolled) and as the reference for the rock layer if Terrain3D's built-in material needs a custom desert look. Only 2 layers — extend or pair with Terrain3D's painter.
- Also: Triplanar Stochastic Terrain Shader — https://godotshaders.com/shader/triplanar-stochastic-terrain-shader/ (check its licence line before shipping) and 5-layer splatmap shader — https://godotshaders.com/shader/godot4-5-layer-splatmap-shader-for-terrain-or-something/
- **Try Terrain3D's own 32-texture material before writing a custom shader.**
- godot_fast_noise_2: reported crashing Godot 4.5.1 on enable — **do not adopt untested**.

---

## 3. Sand & desert (full detail in `sand-rocks.md`)

### 3.1 The sand sets (CC0)
- Poly Haven (verified against the official Poly Haven API in-session): Sand 01/02, Coast Sand 01/02/05, Coast Sand Rocks 02, Gravelly Sand (16K), Aerial Beach 01/03, Aerial Sand, Sandy Gravel 02, Dry Ground, Mud Cracked Dry. Download 1K–2K only.
- ambientCG (CC0): Ground 054 ✅ opened (281k downloads), 080, 093, 060, 112.
- TextureCan Sand Dunes Ground 0043; OpenGameArt 0 A.D. desert sands (**CC-BY-SA warning** — attribution + share-alike).
- textures.com: **flagged — account-locked + proprietary licence, not CC0**. Mixos, normalmap.ai (credit-gated).

### 3.2 Real desert colour — the palette fix
- Published hex palettes (media.io, Coolors — see `sand-rocks.md` §4) + a derived **Liwa palette** (deep-orange `#C98A2A` base, light sand `#D9A86C`) — synthesised, not pixel-sampled; sample from real photos before shipping.
- Photo references: 10 verified Pexels dune pages (see `sand-rocks.md` §3); **pre-2017 Unsplash photos are CC0, post-June-2017 Unsplash is NOT CC0** — reference-only either way. Copernicus/ESA Sentinel-2 Rub' al Khali imagery (CC BY-SA), NASA ASTER.
- **No verified Unsplash/Pexels page specifically for Rub' al Khali / Liwa / Dubai desert was found** — flagged gap; search the sites directly rather than using a guessed URL.

### 3.3 Dune science (so the terrain looks like a desert, not noise)
- Dune types: barchan, transverse, linear/seif, star, parabolic. **Rub' al Khali: linear/seif dominant, star dunes in the east.** Slip face **32°**, angle of repose **33.7°**.
- Dune fields bake offline with the Werner cellular automaton (§2.4) — asymmetric sawtooth ridges, not symmetric sine dunes.

### 3.4 Ripples & footprints — the two cheapest "this sand is real" signals
- **Ripples:** terrain shader blending two ripple normal layers at different scales/directions (Tripo3D Godot desert spec: https://www.tripo3d.ai/3d-prompts/physics-driven-desert-simulation-godot), fading on slip faces and beyond ~40 m. Paid REEBOO/Vefects packs flagged — do not buy.
- **Footprints:** pooled Godot `Decal` nodes — footprints are an explicit use-case in the official docs: https://docs.godotengine.org/en/4.0/tutorials/3d/using_decals.html — footprint texture painted from Sand 01, cap ~128 active. Later upgrade to the trail render-target technique: https://www.spritecook.ai/blog/2d-trail-render-texture-snow-grass-water
- **Do NOT buy** the $7.99–$34.99 footprint/sand packs until v1 ships and the terrain backend is frozen (Interactive Surface FX excludes Terrain3D).

### 3.5 Wet sand (see also §5)
- Darken albedo ×0.5, roughness 0.15–0.25 in a static shoreline band first; dynamic decal fade as deferrable polish. REBOOT16 verified behaviour: darkens on contact, dries ~45 s. **No verified standalone wet-sand tutorial was found** — stated honestly; build it in-house from the spec in `water-vegetation.md` §3.

---

## 4. Rocks, mountains, cliffs & caves (full detail in `sand-rocks.md`)

### 4.1 Rocks — three tiers, one style
1. **Scatter (CC0, instant):** Kenney Nature Kit (330 GLBs) + Quaternius MegaKit free tier (27 rocks). MultiMesh, one material.
2. **Hero (CC0, photogrammetry):** Poly Haven Namaqualand scans + Coast Rocks 05 → Blender decimate pipeline (§1 item 4). 4–6 meshes × scale/rotation/tint variation via MultiMesh.
3. **Do not mix styles in one view** — flat-shaded Quaternius and photogrammetry Poly Haven clash.
- Sketchfab / 3DAssets.dev / BlenderKit: per-asset licence warnings — check each asset's licence; Poly Pizza status unconfirmed.

### 4.2 Mountains & cliffs
- Build from the heightmap itself (ridged noise + erosion, §2.4) plus hero displaced rock meshes at the map edge — not stacked spheres/boxes.
- Blender sculpt pipeline (Blender Artists / Blender Magic sources in `sand-rocks.md` §8F): sculpt → Voxel Remesh → Decimate → Smart UV → bake normal+AO to 1K → export .glb.
- Terrain3D vs HTerrain for cliffs: Terrain3D holes + steep displacement; HTerrain fallback if Terrain3D fails on Android.

### 4.3 Caves — honest gap
- **Heightfields cannot do caves.** Architecture: separate mesh (rock shell) + interior, with a shadow-caster shell + ambient-lerp trigger to fix light leaks (Godot Forum fixes documented in `sand-rocks.md` §10).
- **No verified CC0 cave kit was found** — stated honestly. Build cave mouths from decimated rock scans + a dark interior mesh.

---

## 5. Water (full detail in `water-vegetation.md`)

- **The system:** one small, cheap, readable water system — a shallow oasis pool + a river/lake strip, depth-tinted, shore foam — plus a simple swim/float state. **Not** a GPU FFT ocean, not a shallow-water fluid solver.
- **Shader:** GodotLearning Stylized Water (CC0, Godot 4.7) — §1 item 6. Boujie Water (MIT) is the ocean reference only.
- **Swimming (player):** kinematic, not physics — Area3D + draft spring + 0.15 m hysteresis (documented: 157 splash flips/10 s problem if hysteresis is skipped — see `water-vegetation.md` §2.2). **Bounded Buoyancy (MIT, https://github.com/NPARKYN84/bounded-buoyancy) is for RigidBody3D props/boats only** — floating crates, a raft, river debris; repo is weeks old (created 2026-10-11, 1 star) — pin the version; native kernel is Windows/Linux only. Hydro (compile-from-source) rejected; 2D-only addons flagged irrelevant.
- **Paid/unreleased water:** OceanPro ($25), Water Wizard ($3.99), Swell (unreleased), Cool Water — flagged, do not buy.
- **Wet sand:** §3.5.

---

## 6. Vegetation (full detail in `water-vegetation.md`)

- **The system:** date palms + dry bushes + cacti + reeds, all low-poly, all MultiMesh-instanced, all wind-swayed by one vertex shader. **Do NOT import photoreal Poly Haven trees (150k–1M tris) except possibly one decimated hero.**
- **Packs:** Polyy Desert Plants (CC0, low-poly set — §1 item 7) + Kenney Nature Kit + KayKit Forest (CC0, one 1024→128 atlas, unshaded grass for wind shaders).
- **Wind sway:** official Godot "Making trees" docs shader — https://docs.godotengine.org/en/4.2/tutorials/shaders/making_trees.html — vertex-colour shader, 3 `sin()` calls, GPU-only, zero CPU, mobile-safe. Fronds red = sway, trunk black = still, `TRANSMISSION` for back-lit fronds. TreeIt tip paints sway in the **blue** channel — adjust the shader if TreeIt is used. Reported Godot 4.7.2 shader-editor crash (unverified report) — edit `.gdshader` externally if it reproduces.
- **LOD / MultiMesh budgets:** Visibility Ranges with Fade Mode **Disabled** on mobile — https://docs.godotengine.org/en/4.3/tutorials/3d/visibility_ranges.html — LOD bands 0–30 / 30–70 / 70–150 m + impostor. Chunked MultiMesh (one per chunk per LOD — Godot issue #76436 fix). Mobile-optimized foliage plugin (MIT, opened) — steal its unshaded/alpha-to-coverage/impostor rules, **don't integrate the unproven plugin**.
- **Honest note: no verified Redmi 13C benchmark exists.** Enforceable budget instead: **<10 vegetation draw calls, <150k tris on screen** — profile on-device, do not invent numbers.
- **Oasis design:** real references — Huacachina, Chebika/Tamaghza, Sossusvlei, Erg Chebbi (see `water-vegetation.md` §7). Unsplash/Pexels are NOT CC0 — reference-only; no Unsplash/Pexels/Poly Haven URLs were guessed.

---

## 7. Sky, lighting & cinematic look (full detail in `sky-lighting.md`)

### 7.1 The renderer truth table — the one fact that decides everything
Desert Storm ships on Android: **Mobile renderer (Vulkan)** is the target, Compatibility (OpenGL) as fallback.

| Feature | Compatibility | Mobile | Forward+ |
|---|---|---|---|
| SDFGI | ❌ | ❌ | ✔️ |
| VoxelGI | ❌ | ❌ | ✔️ |
| SSIL / SSAO / SSR | ❌ | ❌ | ✔️ |
| Volumetric fog + FogVolume | ❌ | ❌ | ✔️ |
| LightmapGI **rendering** | ✔️ (baked maps render) | ✔️ | ✔️ |
| ReflectionProbe | ✔️ (2/mesh) | ✔️ (8/mesh) | ✔️ (unlimited) |
| Glow, fog (non-volumetric), tonemap, LUT | ✔️ | ✔️ | ✔️ |

**Consequence: baked LightmapGI + ReflectionProbes is the shipped-mobile GI.** SDFGI/VoxelGI/SSAO/SSR/volumetric fog are desktop/trailer-only — use them for screenshots and grading reference, never as a mobile dependency.

### 7.2 The stack
1. **Sky3D (MIT)** — §1 item 5. Sun/moon/stars/moon-phases/fog/clouds/exposure on all three renderers.
2. **Built-in PhysicalSkyMaterial + ProceduralSkyMaterial + ACES tonemap + baked LightmapGI** — $0, works on every renderer. AgX's exact introduction version to confirm in the 4.7.2 editor.
3. **Clouds (mobile-safe only):** cheap FBM clouds in the sky shader (GDQuest stylized sky — https://github.com/gdquest-demos/godot-4-stylized-sky — verify its LICENSE file before shipping; Cloudy Sky 3D — https://godotshaders.com/shader/cloudy-sky-3d/; fake volumetric clouds — https://godotshaders.com/shader/aaa-fake-volumetric-clouds/) + billboard cloud cards. **Desktop-only, do NOT ship on mobile:** clayjohn volumetric clouds v2 (251★, ~20× faster than v1, but still compute), SunshineClouds2 (MIT, 644★, compositor-based), MMqd Nishita (MIT, stale 2023 + perf-heavy). Mahamaya Sky Shader (CC-BY 4.0, https://github.com/MahamayaGames-5/Mahamaya-Sky-Shader) — single-file day/night + raymarched half-res clouds, `clouds_samples = 8` low-end values — evaluate head-to-head against Sky3D+FBM on the actual phone; attribution required; new/unvetted (3★, 1 commit).
4. **Fog:** volumetric is Forward+-only; use non-volumetric exponential/depth fog + height fog. Cost reference: volume size 256 ≈ +1.5–2.7 ms at 1080p (Forward+ only — irrelevant on mobile, cited for scale).
5. **Colour grading:** built-in tonemaps (Linear/Reinhard/Filmic/ACES), LUT approach, glow, auto-exposure limits on mobile.
6. **Desert HDRIs:** Poly Haven CC0 desert HDRIs (Goegap et al.) as PanoramaSky + lighting reference — source listing: https://3d.shep.bot/assets/free-desert-hdris (CC0, up to 16K). Use a golden-hour desert HDRI as the menu/lobby sky and as the colour reference for the procedural sky presets. ⚠️ Direct Poly Haven "Goegap" page URL could not be opened (browser rate-limit) — search polyhaven.com instead.

### 7.3 Desert light — Kelvin table (Godot colour translations in `sky-lighting.md` §6)
- Horizon sun: ~2,000 K · Golden hour: 2,500–3,500 K · Midday: ~5,500 K · Blue hour: 10,000 K+.
- 8 free Unsplash/CC0 desert photos referenced (Wadi El Hitan, Wadi Rum, Merzouga, Dubai) — see `sky-lighting.md` §6.

### 7.4 BF6 / CoD MW lighting — what they do, what Godot has free
- **BF6 (Digital Foundry, PS5 review + console face-off):** ~1440p/60 fps on PS5, Series S 864–1008p/60 fps; no-RT decision; SSR + cubemaps; coarse GI with light leak; SSGI vs GTAO comparisons. GDC 2011 BF3 lighting slide decks on SlideShare (free); **GDC Vault video itself is paywalled — flagged.**
- **CoD MW (2019, Digital Foundry):** every light volumetric, voxel smoke/fog, neural light grid; MW4 DF feature.
- **Free Godot equivalents:** baked LightmapGI (their baked GI), ReflectionProbes (their cubemaps), glow/bloom + ACES (their grade), non-volumetric fog (their atmosphere, cheap version). There is no free equivalent of their real-time GI on a phone — that is a hardware fact, not a research gap.

---

## 8. How BF6 / CoD MW / GTA VI build open worlds — and the free Godot equivalents

Full detail, sources and the ~35-row mapping table: `aaa-openworld.md` (§1–§11). Condensed here — **rumours are labelled rumours; only confirmed facts are stated as facts.**

### 8.1 Battlefield 6 — Frostbite
- Released 10 October 2025 (PC, PS5, Xbox Series X|S); Battlefield Studios (DICE, Criterion, Motive, Ripple Effect); engine Frostbite; tone returns to BF3/4; nine maps at launch incl. Cairo, Brooklyn, Gibraltar, Tajikistan, New York; Operation Firestorm (BF3) rebuilt. Sources: https://en.wikipedia.org/wiki/Battlefield_6 · https://www.ea.com/games/battlefield/battlefield-6/features (search-verified, UNVERIFIED-BY-DIRECT-OPEN).
- **Tactical Destruction (EA's own article):** part-based, persistent debris, health-transition states, "not a moon landscape". Frostbite terrain papers: Andersson SIGGRAPH 2007 procedural splatting PDF; GDC BF3 terrain hierarchies + procedural virtual texture; GDC 2023 Terrain Procedural Framework. Combat Zones: >25 map variations.
- **Free Godot equivalents:** VoronoiShatter (MIT) + Jummit Destruction Plugin (MIT) for part-based destruction; Terrain3D texture painting for splatting; chunked streaming (§8.4).

### 8.2 Call of Duty: Modern Warfare (2019) — IW engine
- 5-year engine rebuild (Drobot); photogrammetry pipeline (>2 TB Arizona scans, laser scans, tiling close-up detail); Digital Foundry findings: 5× geometry, >8M-triangle crowd scene in real time, every light volumetric, spectral/thermal rendering; hybrid tile-based streaming.
- **Free Godot equivalents:** photogrammetry-lite (§1 item 10) — phone photos → PBR textures; Poly Haven CC0 scans as the base; baked LightmapGI + probes for the lighting; chunked MultiMesh for the crowds (at phone scale, not 8M triangles — see §10).

### 8.3 GTA VI — RAGE (confirmed only)
- **Confirmed:** Vice City / Leonida, Jason Duval + Lucia Caminos, **19 November 2026**, PS5 / Xbox Series X|S, **no PC announced**, 4 official trailers.
- **RAGE history via GTA V / RDR2 (public tech knowledge):** quad-tree cells, 2–3 s predictor, async threads, LOD → SLOD → resident silhouette, keyhole streaming.
- **RUMOURS — labelled as rumours, not facts:** "RAGE 9" is a fan name; "70% enterable buildings" is false (the patent contains no percentage); 600k animations / mesh-shader crowds / 1440p-30fps are unconfirmed speculation. Patents US20220092989A1 (adaptive streaming) and the interiors-generation patent are patent-inference, not VI confirmations.

### 8.4 The AAA technique → free Godot equivalent table (condensed)
Full ~35-row table with URLs and licences: `aaa-openworld.md` §10.

| AAA technique | Game(s) | Free Godot equivalent |
|---|---|---|
| Clipmap terrain + painted layers | BF6, GTA VI | Terrain3D (MIT) |
| Runtime fracture destruction | BF6 | VoronoiShatter (MIT) / Jummit plugin (MIT) |
| Chunked world streaming | GTA VI, CoD MW | Threaded ResourceLoader + 100 m chunks + velocity-wedge look-ahead (built-in) |
| HLOD / merged proxies | GTA VI, BF6 | Visibility-range HLOD (built-in) |
| Mesh LOD | all | Auto LOD, meshoptimizer (built-in) |
| Occlusion culling | all | Bake Occluders / occlusion culling (built-in, Embree) |
| GPU instancing | all | Chunked MultiMesh (built-in) |
| Texture streaming | CoD MW | Experimental `.stex` mip streaming — test on Mobile renderer first |
| Photogrammetry | CoD MW | Photogrammetry-lite + Poly Haven CC0 scans |
| Procedural scatter | BF6 | ProtonScatter (MIT) |

### 8.5 General streaming / LOD / culling sources (public, free to read)
- Sunset Overdrive GDC postmortem; UE5 World Partition + HLOD layers; keyhole + LOD-ladder articles; Godot docs for threaded `ResourceLoader`, auto mesh LOD, visibility-range HLOD, occlusion culling. Full URLs in `aaa-openworld.md` §§5–8 (search-verified, UNVERIFIED-BY-DIRECT-OPEN — re-open before citing in code).

---

## 9. Build order — the pipeline (do not skip steps)

1. **Phone test first (week 1):** Terrain3D v1.1.0 (fallback v1.0.2) in a throwaway project, 1024 R16 test heightmap, 1 region, 2–4 textures, `max_regions` 128, Compatibility renderer → export APK → run on the Redmi 13C. If textures go black/missing, reduce texture count and retest. **No real map until this passes.**
2. **Heightmap:** Heightmap Level Generator desert preset → .r16 + road/town/water masks → offline erosion bake (Lague/weighert) → wadis. Or Blender A.N.T. + Wilbur for hero dune/mountain stamps.
3. **Terrain import:** heightmap into Terrain3D; paint 4 layers (sand / rock / gravel / scrub) from the masks; holes for cave mouths.
4. **Sand:** Poly Haven sets (§1 item 2) as the shared sand material + detiling detail normal; Liwa palette tint.
5. **Rocks & scatter:** Quaternius + Kenney via ProtonScatter / chunked MultiMesh; hero photogrammetry rocks decimated in Blender.
6. **Dunes:** Werner bake for the dune field (offline, into the heightmap — §2.4); ripple shader + decal footprints (§3.4).
7. **Water:** GodotLearning stylized water oasis pool + river strip (§1 item 6); kinematic swim; Bounded Buoyancy for props only.
8. **Vegetation:** Polyy low-poly palms + Kenney/KayKit scatter (§1 item 7); one shared wind shader; visibility ranges; profile <10 draw calls / <150k tris on the phone.
9. **Sky & light:** Sky3D + Physical sky + ACES + baked LightmapGI + probes (§7); golden-hour hero preset; night ambient floor.
10. **Destruction:** VoronoiShatter on walls/crates/barrels (§1 item 8); screenshot proof at every step — if it still looks like boxes on a flat plane, the step failed.

---

## 10. Honest limits — what free tech cannot do on a phone

Read before promising BF6 / GTA VI parity. These are hardware/API facts, not research gaps:
- **No hardware ray tracing in Godot 4.7.** No kernel anti-cheat. No true structural collapse free.
- **No voxel destruction, no 75 km² map, no 8M-triangle crowds** on a mid-range phone.
- **No hardware tessellation** in Godot 4.7 spatial shaders; Terrain3D displacement costs 15–45% — off on mobile.
- **Volumetric lighting / volumetric fog / SDFGI / VoxelGI / SSAO / SSR are Forward+-only** — they do not run on the Mobile/Compatibility renderers.
- **Texture streaming (`.stex`) is experimental** — test on the Mobile renderer before depending on it.
- **Terrain3D on Android is "still a bit experimental"** (official docs) — verify on the Redmi 13C in week 1 (§9 step 1).
- **CC0 models are low-poly/stylised, not photoreal AAA** — the realism comes from the terrain, textures, lighting and grading, not from a single model.
- **No verified Redmi 13C benchmark exists** for any of these systems — every budget above is an enforceable target to profile on-device, not a measured number.

---

## 11. Paid / account-locked — do not buy, do not adopt silently

- **ShatterKit — $19.99 on itch.io** (runtime destruction suite). Most complete Godot destruction product found — but paid; VoronoiShatter (free) is the integrate-first choice.
- **GDC Vault videos** — mixed: older talks often free, newer ones members-only/paid. DF written articles partially paywalled (videos free to watch).
- **Gaea Indie $99** (to ship commercially; Community is free non-commercial). World Machine / World Creator / Terragen paid tiers — free tiers are non-commercial or export-disabled.
- **zyynx-hub day/night + cinematic packs ($14.99/$9.99, 2D-only)** — do not buy (flagged in `sky-lighting.md`).
- **OceanPro ($25), Water Wizard ($3.99)** — paid water; do not buy (free CC0 water exists).
- **Interactive Surface FX ($7.99)** — excludes Terrain3D; do not buy until v1 ships.
- **textures.com** — account-locked + proprietary licence, not CC0.
- **HTerrain licence** — GitHub sidebar NOASSERTION; read `LICENSE.md` in the checkout before shipping despite secondary MIT claims.
- **godotshaders.com shaders** — check the licence line on each shader page before shipping (not stated on the pages).
- **clayjohn volumetric clouds v2** — LICENSE.md exists, GitHub reports NOASSERTION; GDQuest sky licence — verify before shipping. **Mahamaya Sky Shader is CC-BY 4.0 — attribution required.**

---

## 12. Verification gaps — re-check before shipping

- **R2-E (aaa-openworld.md): all URLs search-verified, UNVERIFIED-BY-DIRECT-OPEN** — a batch of direct opens failed with HTTP 429 and were not retried. Re-open every link and re-check each licence file before integrating.
- **R2-A (terrain-tech.md): 15 URLs explicitly marked UNVERIFIED** (incl. terrain.party — presumed dead; TerraBrush — no repo verified; godot_voxel — not opened). Vendor pricing pages (World Creator / Gaea / World Machine / Terragen / L3DT store) were not opened — prices from secondary sources, re-check before spending.
- **R2-B (sand-rocks.md):** individual Poly Haven `/a/<slug>` pages and the ambientCG licence docs page were not re-opened (browser rate-limit at end of session) — assets confirmed via API + 3 corroborating sources, marked 🔍; **no verified Unsplash/Pexels page specifically for Rub' al Khali / Liwa / Dubai desert**; Terrain3D Godot 4.7 + Android binary availability unconfirmed (verify in §9 step 1); Poly Pizza status unconfirmed.
- **R2-C (water-vegetation.md):** 15 pages opened and confirmed live 2026-12-02 (verification log in §11); everything else marked UNVERIFIED — not opened. Poly Haven model URLs, Unsplash/Pexels search URLs and unopened Quaternius slugs were deliberately omitted rather than guessed. Quaternius Ultimate Stylized Nature — re-check `License.txt` in the zip. **No verified standalone wet-sand tutorial was found.**
- **R2-D (sky-lighting.md):** direct Poly Haven "Goegap" HDRI page URL (browser rate-limit — search polyhaven.com instead); standalone official sky-shader docs URL; rendered English "Using SDFGI" page URL; TCA repo contents (search-verified only); AgX's exact introduction version; clayjohn v2 licence text; GDQuest sky licence; godotshaders.com shader licences.
- **General:** no verified CC0 cave kit was found anywhere in this research — build caves from decimated rock scans + dark interior mesh (§4.3). No citable GDC Vault terrain link was verified (paywalled) — the Beyer thesis + Lague video are cited instead.

---

## 14. Addendum — dual platform: PC + mobile (added 2026-12-02)

The game is **not mobile-only**: the full design must work on PC as well as mobile. The limits in §10 apply to the **Android build** (Mobile/Compatibility renderer). On the **PC build** (Forward+ renderer, Windows + Linux), the following become viable and should be used at the Ultra/High tiers:

- **SDFGI / VoxelGI, SSAO/SSR, volumetric fog** — all Forward+-only, all usable on PC.
- **Terrain3D displacement/tessellation ON** (costs 15–45% — affordable on PC, off on mobile).
- **Volumetric clouds** (clayjohn v2, SunshineClouds2) and higher cloud quality — desktop tier.
- **High-res textures** (4K–8K terrain sets, Poly Haven 8K/16K zips), PCSS shadows, high draw distances, dense vegetation, TAA/FSR, 120/144 fps target, keyboard+mouse primary.
- **REBOOT16 GPU shallow-water solver** and Boujie Water with full refraction — desktop tier (do NOT use on mobile).
- One shared project with platform-detected quality tiers (Ultra/High/Medium/Low), auto-detect PC vs Android at startup with manual override. Mobile APK remains the first delivery for the phone test; the PC build is verified in the same pass.

## 13. Sources

This file is a synthesis. Every claim, URL and licence above is traceable to one of the five section files:

- `~/workspace/battle-royale/research-reference/r2-sections/terrain-tech.md` (R2-A)
- `~/workspace/battle-royale/research-reference/r2-sections/sand-rocks.md` (R2-B)
- `~/workspace/battle-royale/research-reference/r2-sections/water-vegetation.md` (R2-C)
- `~/workspace/battle-royale/research-reference/r2-sections/sky-lighting.md` (R2-D)
- `~/workspace/battle-royale/research-reference/r2-sections/aaa-openworld.md` (R2-E)

Companion mega files from the same programme (R1 characters/animation, R3 vehicles/weapons, R4 houses/interiors, R5 UI/audio, R6 engine/systems) live in `~/workspace/battle-royale/research-reference/` alongside this file.
