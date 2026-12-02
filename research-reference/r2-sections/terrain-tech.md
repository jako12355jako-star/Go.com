# R2-A — TERRAIN TECH — Desert Storm (Godot 4.7.2)

Researcher: R2-A (Terrain Tech) · Date: 2026-12-02
Project: Battle Royale "Desert Storm", Godot 4.7.2, Android target (Redmi 13C-class phone), current map Dust Valley ~400 m / PLAY_RADIUS 180 m, flat-plane sand.
Scope: terrain system, heightmap authoring, real-world DEM, procedural generation + erosion, shaders (splatting / triplanar / de-tiling), tessellation/displacement on mobile, LOD + mobile performance.
Rule followed: every URL below was opened (browser.open) or returned verbatim by search on 2026-12-02. Anything not opened is marked **UNVERIFIED**. No file was downloaded into the project; URLs + written specs only. Nothing in this file edits a game file.

> Desert-first reading: Desert Storm does NOT need alpine erosion, snow, or dense forest terrain. It needs: (1) large flat-to-rolling desert with dunes that read as sand, not a flat colour plane; (2) wadis / dry riverbeds, rocky outcrops and mountains at the map edge; (3) roads, town pads and airstrip flattened areas that stay drivable; (4) cheap mobile rendering — few textures, strong de-tiling, distance blending, LOD. Judge every tool below against that, not against "most realistic mountain".

---

## 1. Terrain3D — the integrate-first terrain system (MIT)

### 1.1 Identity — VERIFIED by opening the repo
- Repo: https://github.com/TokisanGames/Terrain3D
- License: **MIT** — GitHub sidebar "MIT License (MIT)"; `LICENSE.txt` in repo root; README: "This addon has been released under the MIT License." Copyright (c) 2023–2026 Cory Petkovsek, Roope Palmroos, and Contributors (per the Free-Game-Dev-Assets catalogue entry that spot-checked `LICENSE.txt` on main, 2026-08-24).
- Authors: Cory Petkovsek (Tokisan Games), Roope Palmroos (Outobugi Games) + contributors (`AUTHORS.md`).
- Stars/forks at check: ~5,000 stars, 396 forks, 1,387 commits, created 2023-01-22. Active — latest release 2026-10-30 (see §1.2).
- What it is: C++ **GDExtension** clipmap terrain for Godot 4, callable from GDScript, C#, and any Godot language. Works with official Godot builds (no custom engine build).
- Features (README, verified): terrains 64×64 m up to 65.5×65.5 km (4,295 km²), non-contiguous/variable-sized regions; **up to 32 textures**; **up to 10 LOD levels** for terrain mesh; foliage instancing with up to 10 LODs + shadow impostor; sculpting, holes, texture painting, texture detiling, painting colours and wetness; imports heightmaps from HTerrain, Gaea, World Creator, World Machine, Unity, Unreal and any tool that exports a heightmap.
- Docs home: https://terrain3d.readthedocs.io/en/stable/ (linked from README: Introduction, Installation & Upgrade, tutorial videos, Getting Help, Discord via tokisan.com).
- Asset Library: listed as "Terrain3D (GD 4.3)", v1.0.0 — http://godotassetlibrary.com/asset/1jH06F/terrain3d-gd-43 — **that Asset Library entry is stale (1.0.0 / Godot 4.3). Do not use it as the version source; use GitHub Releases (§1.2).**

### 1.2 Versions — VERIFIED by opening Releases
- Releases page: https://github.com/TokisanGames/Terrain3D/releases
- **v1.1.0-stable (2026-10-30, latest at check): requires Godot 4.5–4.8+.** Headlines: C# bindings (generated), ocean mesh + example ocean shader, **texture-height vertex displacement + mesh tessellation** (PR #747, by Xtarsia), AO-packed normals, compressed colour-map option, Max Regions material limit, particle-grass example, contour/slope tools, instancer moved from MultiMeshInstance3D nodes to RenderingServer-only instances, 380+ updates. **API changed between 1.0 and 1.1 — read the "Changes to the API between 1.0 and 1.1" note before upgrading.**
- **v1.0.2-stable: requires Godot 4.4–4.7.** Maintenance release for Godot 4.6, redesigned asset dock, hotkey + Compatibility-renderer shader fixes. **This is the safe pinned version for Desert Storm on Godot 4.7.2 if v1.1.0 misbehaves.**
- v1.0.1: Godot 4.4+; v1.0.0-stable: Godot 4.3 & 4.4.
- Decision for 4.7.2: **try v1.1.0 first in a throwaway copy** (4.7 is inside its 4.5–4.8+ range), fall back to v1.0.2-stable if any GDExtension load error, shader error, or Android export error appears. Never mix versions: a Godot minor bump usually needs a matching Terrain3D release because GDExtension binaries are per-platform and per-Godot-version.
- Download path (verified in release notes): AssetLib tab inside Godot, OR download `Terrain3D_v1.1.0-stable.zip` / `Terrain3D_v1.0.2.zip` under Assets on the Releases page.

### 1.3 Install in Godot 4.7 — VERIFIED (official docs)
- Docs: https://terrain3d.readthedocs.io/en/stable/docs/installation.html
- From Asset Library: run Godot from console (to see errors) → new project → `AssetLib` tab → search `Terrain3D`, pick the TokisanGames entry for your Godot version → Download → Install into `addons` (+ `demo`, optional but recommended for troubleshooting) → `Project / Project Settings / Plugins` → enable `Terrain3D` → open `demo/Demo.tscn`, run with F6.
- From GitHub: download the release zip → copy `addons` (+ `demo`) folders into the project folder → enable plugin as above.
- In your own scene: copy `addons/terrain_3d` to the project → add a `Terrain3D` node → Inspector → `Data Directory` → pick an **empty directory** to store terrain data (one directory per terrain map; scenes can share a directory to share a map). Optionally save Material / Assets as `.tres` files (recommended; saving them in the data directory is fine).
- Upgrade rule (docs, verbatim in spirit): **close Godot, DELETE `addons/terrain_3d`, then copy in the new one — do not copy over the old folder**, or removed files survive. Upgrade path table: 1.0.2 → 1.1.0, 1.0.1 → 1.1.0, 1.0.0 → 1.0.1–1.1.0, 0.9.3 → 1.0.0–1.1.0. Data format changed at 0.9.3 (single `.res` → one file per region in a directory).
- Build from source (only if prebuilt binaries fail, e.g. macOS signing / iOS): needs `godot-cpp` submodule + SCons toolchain (`SConstruct` in repo root). Not needed on Windows/Linux/Android if the release zip loads.

### 1.4 Android / mobile — VERIFIED (official Platforms doc) — read this before promising parity
- Docs: https://terrain3d.readthedocs.io/en/stable/docs/platforms.html (Terrain3D 1.1.0 docs, opened 2026-12-02)
- **Android: "As of Terrain3D 0.9.1 and Godot 4.2, Android is reported to work. It is still a bit experimental."** That wording is still in the 1.1.0 docs. v1.1 improves mobile support (Max Regions), but mobile is not "fully supported" in the way Windows/Linux are.
- Android checklist from the docs:
  - In `Terrain3DMaterial`, set **`max_regions` to 64–256 (128 has the broadest reported coverage)** and keep the region count under that. (v1.1 adds an explicit Max Regions limit for this.)
  - Use textures Godot imports/converts such as **PNG or TGA, not DDS**.
  - Enable `Project Settings / Rendering / Textures / VRAM Compression / Import ETC2 ASTC`.
  - Release builds include binaries for **arm32 and arm64**.
  - **Catch: "Some mobile devices appear to not fully support texture arrays. Or perhaps they need more testing of different texture formats."** — i.e. the 32-texture array path can break on some GPUs. Test on the actual Redmi 13C early; if textures go black/missing, reduce texture count and test again. Related issues cited in docs: #668, #137, #197 (GitHub issue numbers, not opened individually).
- Renderers (same doc): Forward+ / Vulkan fully supported; Forward+ / D3D12 fully supported as of Godot 4.6; Metal (iOS/macOS, merged Godot 4.4-dev1) — "full Terrain3D support is not clear"; **Mobile / Forward Vulkan fully supported**; **Compatibility / OpenGL ES 3.0 fully supported since Terrain3D 1.0 and Godot 4.4**. For Desert Storm's Android export (Compatibility renderer is the usual mobile path on low-end phones), Compatibility support since 1.0 is the important line.
- iOS (for completeness, not the target): reported working since 0.9.1 / Godot 4.2 with the same `max_regions` + PNG/TGA + ETC2/ASTC rules; release iOS binaries are unsigned and may not work — build from source if needed.
- WebGL: very experimental.
- Performance notes (secondary sources, consistent with docs): Terrain3D 1.1 displacement costs **~15–45% performance depending on tessellation detail** (Creative Bloq / 80.lv reporting of Cory Petkovsek's preview; see §6). Keep displacement OFF or very low on mobile until profiled on-device.
- **Desert Storm implication:** Terrain3D is the right backbone, but treat Android as "verify on the Redmi 13C in week 1" — one small test terrain (1 region, 2–4 textures, max_regions 128, Compatibility renderer) exported to APK before building the whole map on it. Do not build Dust Valley v2 on desktop only and discover the texture-array failure at export time.

### 1.5 Heightmap import (Terrain3D)
- Imports: R16, EXR, PNG heightmaps (per Free-Game-Dev-Assets catalogue + docs). **Use 16-bit (R16) — 8-bit PNG terraces visibly on gentle desert slopes.** Gaea / World Machine / World Creator / HTerrain / Unity / Unreal heightmaps all import; see the docs "heightmaps" page linked from the README (URL not opened separately — navigate from https://terrain3d.readthedocs.io/en/stable/).
- Texture prep (secondary, fork mirror of the docs — treat as guidance, verify against the live docs): Terrain3D supports up to 32 texture sets (albedo + height + normal + roughness, channel-packed into 2 files). Best recommendation for mobile or desktop: pack with the project's channel packer, save as PNG, set Godot Import to `Mode: VRAM Compressed`, `Mipmaps Generate: On`, optionally `High Quality`, reimport each file. Source found: https://github.com/xorandom/terrain3d/blob/HEAD/doc/docs/texture_prep.md — **this is a fork mirror, not the official repo; the official text lives in the ReadTheDocs "Preparing Textures" page — confirm there before following it verbatim.**
- What Terrain3D does NOT do (open issues, per secondary coverage): no built-in water system and no non-destructive layers (long-running open issues); `get_intersection` (non-GPU) is slow — do not call it per-frame for gameplay queries; use the heightmap data on the CPU side for gameplay height instead.

### 1.6 Alternatives if Terrain3D fails on the target phone
| System | URL (verified) | License | Godot | Verdict for Desert Storm |
|---|---|---|---|---|
| **HTerrain** (Zylann) | https://github.com/Zylann/godot_heightmap_plugin | **MIT per secondary sources; GitHub sidebar shows "Other (NOASSERTION)" with a `LICENSE.md` in repo — READ `LICENSE.md` in the checkout before shipping** | Godot 4.6+ (master); 4.1+ historically; godot3 branch archived | Pure GDScript, no GDExtension binary risk, works on GLES3/Compatibility. Texture painting, colouring, holes, LOD, grass. **Best fallback if Terrain3D's GDExtension/texture-array path fails on the Redmi.** Author states: "not in active development… only bug fixes… should be stable." Demo: https://github.com/Zylann/godot_hterrain_demo (linked from README, not opened). Docs: linked from README as `hterrain-plugin.readthedocs.io`. Install: copy `addons/zylann.hterrain` → enable plugin → add `HTerrain` node → set data directory. Resolution limited to powers of two + 1 (e.g. 513). Shaders: `Classic4` / `Classic4Lite` splatmaps (4 textures). |
| **TerraBrush** | Mentioned in secondary roundups as free/open-source minimal heightmap editor for Godot 4.3 | Not verified — **UNVERIFIED**, no URL opened | Godot 4.3 | Do not adopt without verifying repo + license. Listed here only so the coordinator knows the name exists. |
| **godot_voxel** (Zylann) | Not opened in this pass | — | Godot 4 | Voxel terrain (diggable, caves, overhangs). Overkill for a heightmap desert BR; consider only if destructible terrain / caves become a requirement. **UNVERIFIED in this file.** |
| Hand-rolled `SurfaceTool`/`ArrayMesh` + `HeightMapShape3D` | Built into Godot (FastNoiseLite, see §4) | Godot built-in | 4.7 | Zero dependency, full control, but you re-implement LOD, painting, collision and instancing. Only as a last resort / for the small second map. |

---

## 2. Heightmap generation tools — what each exports, cost, free-tier limits

All prices as found 2026-12-02; vendors reprice — re-check the vendor order page before buying. **Flag: every "free" tier below except L3DT Standard, Wilbur, TerraForge3D, Blender A.N.T. and the Heightmap Level Generator is NON-COMMERCIAL or EXPORT-CAPPED. Desert Storm is a commercial-intent game — a non-commercial free tier cannot ship its output.**

### 2.1 Gaea (QuadSpinner) — best erosion quality for the money
- Site / order (verified via search, order page opened in results): https://quadspinner.com/order
- File formats doc (verified via search): https://docs.gaea.app/using/advanced-topics/technical-information/file-formats.html
- What it is: Windows, node-graph terrain design; 32-bit float internal precision; erosion, masks (slope, flow, rock, soil, snow, deposits) usable as Terrain3D splat/paint masks.
- Exports: **EXR (32-bit float — best for heightfields), TIFF (16/32-bit), PNG (8/16/32-bit), RAW (.raw / .r16 / .r32), Gaea RAW (.graw), OBJ / FBX meshes**, plus masks / colour maps / point clouds. For Terrain3D: **16-bit PNG or R16**; for maximum fidelity keep 32-bit EXR as the master and derive R16 from it.
- Cost / free tier — **PAID for commercial use**:
  - **Community: FREE, non-commercial / learning + evaluation only. Create/preview up to 4096×4096, EXPORT only up to 1024×1024.** That 1024 cap is enough for a prototype Dust Valley heightmap, NOT for a shipping 2–4 km map at good texel density.
  - Indie: **$99 one-time, perpetual**, 8192×8192 single build, revenue under $100,000.
  - Professional: **$199 one-time**, 16,384×16,384, tiled worlds to 262,144×262,144, revenue under $1,000,000.
  - Enterprise: **$299 one-time**, movable licence, revenue over $1,000,000.
  - No subscription; Gaea 2 purchase includes Gaea 3 as free upgrade (per vendor).
- Catch: Windows only. Node-locked (Indie/Pro). Using Gaea or its assets to train AI requires prior written consent (vendor licence note — irrelevant here, noted for completeness).
- Desert use: best-in-class hydraulic erosion for wadis + dune fields; export flow/wear masks to drive sand-vs-rock splatting in Terrain3D.

### 2.2 World Machine — industry-standard erosion, free tier is non-commercial
- Site (verified by opening): https://www.world-machine.com/
- What it is: node-graph ("devices", 100+), fractal → erosion → rivers/lakes, tiled builds larger than memory, macros. New "Dragontail Peak" release adds 3D VDM terrain (overhangs/cliffs/caves), rebuilt UI, native macOS + Linux (previously Windows-centric).
- Exports: **RAW, R16, EXR, TIFF, PNG, TER, OBJ** + flow/wear/talus masks (PNG), coverage/splat masks, PBR textures. Explicitly lists Godot among export targets (with Unity, Unreal, Blender).
- Cost / free tier — **PAID for commercial use**:
  - **Basic: FREE for personal, non-commercial work only, including erosion + water tools. Output capped at 1025×1025 px per asset.** (Vendor homepage + secondary pricing pages agree on 1025×1025 and non-commercial.)
  - Paid (secondary pricing pages, 2026 — vendor order page not opened, treat prices as **to re-check**): Indie ~$119/mo, Professional ~$299/mo, Studio Site ~$1,999/mo in one secondary source — these look like subscription figures that conflict with older perpetual pricing; **do not quote them as fact — open the vendor pricing page before budgeting.** What is certain from the vendor homepage: "Buy a license when you need commercial export, higher resolution, tiled builds, or every CPU core."
- Desert use: the erosion reference implementation; if the team already knows it, its river/wadi tools are the fastest way to believable dry valleys. Free tier is prototype-only for this project.

### 2.3 World Creator (BiteTheBytes) — ⚠️ free edition CANNOT export
- News / pricing (verified via search): https://www.cgchannel.com/2026/04/world-creator-2026-4-is-out-with-a-new-free-community-edition/ and https://specifiction.org/tools/world-creator/
- What it is: GPU real-time terrain generation, procedural + manual sculpting, erosion/sediment filters, built-in ray-trace preview; integration plugins for **Godot**, Blender, Cinema 4D, Houdini, Unity, Unreal. Imports real-world elevation (GeoTIFF, HGT, DTED, Esri ASCII Grid, VRT, XYZ — v2026.3+); MapTiler streaming for real-world data (requires a MapTiler subscription — account-locked, see flag below).
- Exports (paid editions): OBJ, FBX, glTF meshes; heightmaps, splatmaps, masks, flow maps, normals; **32-bit EXR** supported.
- Cost / free tier — **PAID for production use**:
  - **Community Edition (2026.4, new): FREE, feature-complete, but EXPORT-DISABLED — "essentially an unlimited trial". Non-commercial, project resolution capped 4096×4096, no export and no sync-export. You can learn it, you cannot ship anything from it.**
  - Paid (2026.4 pricing per CG Channel): Indie perpetual $99 (rental $49/yr, under $100k/yr); Professional $199 ($99/yr, under $200k/yr); Studio $399 ($199/yr, under $1M/yr); Enterprise $1,499 ($799/yr). Older 2026.3 pricing was Indie $99 / Pro $199 / Studio $399 / Enterprise $1,499 with different rentals — prices move; re-check vendor site. (Vendor site itself — world-creator.com — **not opened in this pass; price figures above are from CG Channel + Specifiction, both secondary. Mark vendor confirmation as TO-DO.**)
  - World Creator 4 (early access, Nov 2026): simplified to two tiers — Individual perpetual $149 ($99/yr, under $200k), Studio $899 ($539/seat/yr); node editor, planetary landscapes. Source: https://www.cgchannel.com/2026/11/bitethebytes-unveils-world-creator-4/
- **Flag — ACCOUNT-LOCKED / EXPORT-LOCKED:** Community Edition requires joining the community (email + captcha registration) to download, and still cannot export. MapTiler real-world streaming needs a paid MapTiler subscription. Do not plan a pipeline around World Creator unless a paid licence is budgeted.

### 2.4 Terragen (Planetside Software) — VFX-grade, free tier is non-commercial + render-capped
- Pricing/exports (verified via search): https://specifiction.org/tools/terragen/ and https://80.lv/articles/terragen-4-available
- What it is: procedural + heightfield terrain, physically-based atmosphere/light, ecosystem instancing, real-world DEM import (PNG, 16-bit TIFF, TER, RAW, GeoTIFF).
- Exports: heightfields to **TER, EXR (32-bit float, absolute height in metres), TIFF (16-bit), RAW (16-bit)**; meshes via Micro Exporter (OBJ/LWO/TGO); rendered images EXR/TIFF/PNG.
- Cost / free tier — **PAID for commercial use**:
  - **Terragen 4 Free: free, non-commercial use OR 30-day commercial evaluation. Still renders capped 1280×900, detail 0.6, antialiasing 6, max 3 rendered populations, no animation renders. Heightfield export capped at 1025×1025 vertices/pixels (free edition).**
  - Professional: from ~$10/mo (Indie 50) / $16/mo (Indie 100) / $27–$42/mo (Small/Mid Co) per secondary pricing pages — **re-check vendor pricing; figures vary by source.**
- Desert use: unmatched sky/atmosphere reference renders for lighting the Godot sky; as a heightmap source it is overkill vs Gaea/World Machine and its free export cap (1025) is the same wall. Useful for cinematic reference, not as the primary heightmap pipeline.

### 2.5 Blender A.N.T. Landscape — FREE, bundled, GPL — the zero-cost workhorse
- Manual (verified via search): https://docs.blender.org/manual/pt/3.3/addons/add_mesh/ant_landscape.html (Portuguese mirror returned by search; English manual is the same page under `/en/latest/addons/add_mesh/ant_landscape.html` — **that English URL was not opened, mark UNVERIFIED, navigate from docs.blender.org**)
- Tutorial (heightmap workflow, verified via search): https://gamedevgary.itch.io/50-free-terrain-heightmaps/devlog/527985/how-to-create-heightmaps-for-unreal-engine-using-blender-and-gimp
- What it is: **bundled with Blender, free, GPL** (author Jimmy Hazevoet). Add Mesh → A.N.T. Landscape. Noise types, strata, falloff, built-in **Landscape Eroder**, Weight from Slope, Mesh Displace.
- Exports: **no direct heightmap export button** — it makes a displaced mesh. Workflow: (a) export the mesh as OBJ/FBX/glTF and use it directly, or decimate + import to Godot; or (b) bake height to texture: assign a material that outputs Z height (Texture Coordinate → Separate XYZ → Math → Material Output / Emission), render top-down orthographically, save 16-bit PNG — the GameDevGary tutorial walks through exactly this. Or (c) use the community fork below.
- Fork — **TXA Landscape (TeXtured A.N.T.)**: produces heightmap + normal map + texture masks directly, with "Bake to PBR" export. GitHub: https://github.com/nerk987/txa_ant (found in Blender Artists thread https://blenderartists.org/t/texture-based-version-of-a-n-t/1199839 — thread opened via search, repo URL from the thread text; **repo itself not opened — mark repo contents UNVERIFIED, open before use**). Versions for Blender 2.81–4.0+.
- Catch: no hydraulic erosion as strong as Gaea/World Machine; meshes are dense grids (subdivision count = cost) — decimate before Godot; no tiling/LOD system of its own.
- Desert use: **fastest free way to a first dune-field mesh/heightmap today** (Blender is already installed for this project). Good for dunes + rocky outcrops; pair with Wilbur (§2.7) for erosion.

### 2.6 WorldPainter — FREE (GPL-3.0), but Minecraft-only
- Roundup (verified via search): https://www.thegeeksclub.com/platforms/worldpainter/
- What it is: free, open-source (GPL-3.0), Java 17+, Windows/macOS/Linux. Paint-program sculpting: raise/lower/smooth, erosion tools, paint materials/trees/snow/ice, import heightmaps/images, overlay images.
- Exports: **directly to Minecraft Java Edition worlds** (saves folder) + merge into existing saves. It imports heightmaps but its export is a Minecraft world, not a generic heightmap/mesh for Godot.
- Verdict: **NOT usable as a Godot heightmap pipeline** (no generic heightmap/mesh export path found). Listed because the brief named it — do not spend time on it for Desert Storm. Official site `worldpainter.net` — **not opened, UNVERIFIED**.

### 2.7 Wilbur — FREEWARE, old, buried — the secret-weapon erosion pass
- Erosion tutorial (verified via search): https://pmc.editing.wiki/doku.php?id=wilbur:erosion-tutorial
- Mirror (from community link roundup, not opened): http://opcenter.de/pub/misc/jslayton_wilbur_mirror/ — **UNVERIFIED, open before downloading**; original site (ridgenet.net/~jslayton) is down per community reports, hence the mirror + archive.org copies.
- What it is: freeware (free to use) Windows heightmap editor by Joe Slayton (also author of Fractal Terrains). Tiny (~1 MB installer), very fast. Filters: **Fill Basins, Incise Flow, Precipiton erosion** (unique — pulls terrain down along flow paths, different look from incise flow), fluvial erosion, fractal/percentage noise, blur/sharpen, span/remap, slope/azimuth maps, 3D preview, tessellation tool.
- Formats: imports BMP/JPG/PNG (grey or colour), MDR, Matlab MAT, Terragen, DTED/SRTM, BIN; exports MDR, DTED, PCX textures, images.
- Catch: **Windows only, 32/64-bit, not updated in years, struggles above ~4000×4000 px** (64-bit build does better); UI is dated; no modern GPU acceleration. The classic recipe (PMC wiki): Fractal Noise (ridged multifractal, 7 octaves) → Fill Basins → Span → Percentage Noise (~3–5%) → Fill Basins → Incise Flow / Fluvial Erosion.
- Desert use: **best free erosion pass for a heightmap made anywhere else** — generate dunes in Blender A.N.T. or the Heightmap Level Generator (§4), run Wilbur Incise Flow + Precipiton to carve wadis, export 16-bit PNG/TIFF. Costs nothing and needs no account. Keep a Windows VM / Wine path or a teammate's Windows box for it (it is Windows-only).

### 2.8 L3DT (Large 3D Terrain) — FREE Standard Edition, genuinely commercial-usable
- Roundup (verified via search): https://www.thegeeksclub.com/platforms/l3dt/
- Official site (from roundup text): https://www.bundysoft.com/L3DT/ — **site text quoted in search; open before downloading.**
- What it is: Windows procedural terrain + heightfield editor (design map: altitude, roughness, lakes, climate, erosion, terraces, cliffs, volcanoes), texture/alpha/light-map generation with shadows + bump, water simulation, 3D preview, plugin + Python/ZeoScript scripting.
- Exports: BMP, JPG, PNG, TGA, DDS, RAW, OBJ, COLLADA/DAE, Terragen TER, VTP BT, HFZ; GeoTIFF import.
- Cost: **Standard Edition FREE, no restriction on use (per OGRE wiki + roundups), heightfield + texture maps capped at 2049×2049 px.** Professional Indie $34.95 one-time / Commercial $149.95 one-time (disk-paged heightfields to 131,072×131,072, textures to 4M×4M, 2 years upgrades) — **but the Bundysoft store was reported "closed for maintenance" in 2026 roundups; Professional purchase may not be possible right now — verify on the site.** 90-day Professional trial exists.
- Catch: Windows only (Linux via Wine, "recommended for testing, bugs may occur"); macOS unsupported; old codebase, small community.
- Desert use: **the only free tool here whose free tier is not non-commercial and whose cap (2049) fits a 2 km map at ~1 m/texel.** Strong second choice behind Gaea Indie if budget is zero. Its design-map workflow (paint altitude/roughness/climate, then generate) suits a designed BR map (towns, roads, racetrack flats) better than pure noise.

### 2.9 Summary table — heightmap tools
| Tool | Cost for Desert Storm (commercial) | Free-tier export cap | Exports for Terrain3D | Account? | Verdict |
|---|---|---|---|---|---|
| Gaea Community | FREE only if non-commercial — **cannot ship** | 1024×1024 | EXR 32-bit, TIFF, PNG 16-bit, R16/R32, OBJ/FBX | Download account (vendor) | Prototype free; **Indie $99 one-time is the buy** |
| World Machine Basic | FREE only if non-commercial — **cannot ship** | 1025×1025 | R16, EXR, RAW, TIFF, PNG, TER, OBJ | No activation for Basic | Prototype free; paid licence needed to ship |
| World Creator Community | FREE, **export-disabled** | No export at all | — (paid: EXR 32-bit, OBJ/FBX/glTF) | Email + captcha to download | Learn only; do not plan around it |
| Terragen Free | FREE only if non-commercial / 30-day eval | 1025×1025 heightfield; renders 1280×900 | TER, EXR 32-bit, TIFF 16-bit, RAW 16-bit | Vendor download | Reference renders; not primary pipeline |
| Blender A.N.T. | **FREE (GPL, bundled)** | None | Mesh OBJ/FBX/glTF; heightmap via bake (tutorial) | None | **Use now, zero cost** |
| TXA Landscape | Free (fork of A.N.T.) | None | Heightmap + normal + masks, Bake to PBR | None | Verify repo, then use for heightmap export |
| Wilbur | **FREEWARE** | None stated | MDR, DTED, PNG/TIFF images | None | **Use now for erosion pass** |
| L3DT Standard | **FREE, no use restriction** | 2049×2049 | PNG, RAW, OBJ, DAE, TER, BT | None | **Best zero-cost designed-map tool** |
| WorldPainter | FREE (GPL-3.0) | — | Minecraft worlds only | None | **Not usable for Godot — skip** |

---

## 3. Real-world heightmap data — for reference terrain, not for the fictional map

Desert Storm's map is fictional (Dust Valley / Ember Coast). Real DEM is useful for: (a) reference dune/mountain shapes to copy as stamps, (b) a real desert edge (e.g. UAE / Empty Quarter dunes) as a heightmap base to re-sculpt, (c) testing the pipeline with real data. **Do not ship a 1:1 copy of a real populated place** — use it as a base/stamp, then fictionalise (flatten town pads, add roads/racetrack).

### 3.1 Copernicus DEM GLO-30 — best first download (no account)
- Registry (verified via search): https://registry.opendata.aws/copernicus-dem/ ; AWS listing: https://aws.amazon.com/marketplace/pp/prodview-yl3hc4awgb5pu ; guide: https://terra-lab.ai/blog/free-dem-download-qgis
- What: 30 m Digital Surface Model (DSM — includes buildings/vegetation), TanDEM-X radar 2011–2015, global.
- Resolution/coverage: **30 m (GLO-30), 90 m (GLO-90)**; worldwide; 1°×1° Cloud-Optimised GeoTIFF tiles (3600×3600 px).
- License: **free, commercial use included, with credit to DLR + Airbus / "© ESA — produced from Copernicus data"** (Copernicus licence, not public domain).
- Download path (no account): public AWS buckets, no sign-in, no key:
  - `aws s3 ls --no-sign-request s3://copernicus-dem-30m/` (ARN `arn:aws:s3:::copernicus-dem-30m`, region eu-central-1); GLO-90: `s3://copernicus-dem-90m`.
  - Direct HTTPS per tile, e.g. `https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N42_00_E000_00_DEM/Copernicus_DSM_COG_10_N42_00_E000_00_DEM.tif` (tile named by its SW corner; pattern verified in the terra-lab guide — substitute your lat/lon).
  - Also via Planetary Computer STAC (`cop-dem-glo-30`) and OpenTopography STAC, no account.
- Catches: DSM not bare-earth (dunes are bare so this matters little in desert; towns/vegetation will appear as bumps — flatten in Wilbur/Gaea); a small list of countries' tiles is not released in GLO-30 Public; no tiles over open ocean.
- Godot path: download GeoTIFF → QGIS/GDAL (`gdal_translate -of PNG -ot UInt16`) → 16-bit PNG / R16 → Terrain3D import. QGIS is free (GPL) — not opened in this pass, standard tool.

### 3.2 SRTM 1 arc-second (NASA/USGS) — the classic 30 m baseline
- Portal: NASA Earthdata Search — `search.earthdata.nasa.gov` (domain cited in multiple guides; **full search URL not opened — navigate from earthdata.nasa.gov**); USGS EarthExplorer — `earthexplorer.usgs.gov` (same note).
- What: Shuttle Radar Topography Mission, flown Feb 2000; 1 arc-second (~30 m), 60°N–56°S; DSM (radar surface).
- License: **open, no restriction; cite DOI 10.5067/MEASURES/SRTM/SRTMGL1.003** (NASA/USGS data).
- Download path: NASA Earthdata (free NASA account — **account-locked, free**), or USGS EarthExplorer (free account), or OpenTopography (free API key, §3.5). Formats: HGT in zip, GeoTIFF. 3 arc-second (90 m) void-filled CGIAR-CSI product also exists — its licence could not be verified by one 2026 survey, read its terms before redistributing.
- Catches: voids (holes) on steep slopes and in deserts; NASADEM (reprocessed SRTM, §3.3) fills most voids — prefer NASADEM or Copernicus over raw SRTM for desert.

### 3.3 NASADEM — SRTM reprocessed (prefer over SRTM)
- Same portals as SRTM (Earthdata Search / OpenTopography). Via Microsoft Planetary Computer STAC — **no account** (per 2026 comparisons).
- What: SRTM reprocessed with void-filling + improvements; 30 m, 60°N–56°S; US-government work.
- License: US government work (public-domain-like); cite NASADEM.
- Verdict: if you want SRTM-lineage data, take NASADEM, not raw SRTM.

### 3.4 ASTER GDEM v3 (NASA/METI) — widest latitude, noisiest
- Announcement (verified via search): https://www.earthdata.nasa.gov/news/nasa-meti-release-aster-global-dem-version-3
- Direct pool (from OSM wiki, via search): https://e4ftl01.cr.usgs.gov/ASTT/ASTGTM.003/ ; Earthdata Search query: https://search.earthdata.nasa.gov/search?q=ASTGTM (both from search results — **pool URL not opened, verify it responds before scripting against it**)
- What: optical stereo, 2000–2013; **30 m, 83°N–83°S (99% of land — furthest north/south of any free 30 m DEM)**; 22,912 1°×1° GeoTIFF tiles; DOI 10.5067/ASTER/ASTGTM.003.
- License: **free, no restrictions on reuse/redistribution** (v3 removed redistribution requirements; LP DAAC asks for citation).
- Download path: **free NASA Earthdata login required (account-locked, free)**; also via USGS EarthExplorer and AppEEARS (subset/reproject/mosaic service).
- Catches: more gaps/noise/artifacts than SRTM in cloudy areas; vertical accuracy ~20 m @ 95%, horizontal ~30 m. For desert (cloud-free) it is cleaner than its reputation, but Copernicus GLO-30 is still the better first pick.

### 3.5 OpenTopography — one portal for nearly every global DEM + LiDAR
- Portal (verified by opening): https://opentopography.org/
- What: portal + API + QGIS plugin serving Copernicus, SRTM, NASADEM, ALOS AW3D30, EU DTM (bare-earth, CC BY 4.0), USGS 3DEP LiDAR, plus point clouds. Raster STAC catalogue (Sep 2026) for programmatic search; Point Elevation API (Aug 2026).
- License: per-dataset (see each dataset's page); portal access itself is free.
- Download path: **free account + free API key required (account-locked, free)**. With the key: clip any area (not whole tiles), download GeoTIFF. QGIS "OpenTopography DEM Downloader" plugin uses the same key.
- Verdict: best single account to hold — one key unlocks the global DEMs + LiDAR where available. Get the key now; it costs nothing.

### 3.6 USGS EarthExplorer / 3DEP — best data, US only
- Portal: `earthexplorer.usgs.gov` (cited in every DEM guide; **not opened in this pass**); The National Map Downloader / TNM Access API (same note).
- What: **USGS 3DEP — 1 m bare-earth (DTM) where LiDAR was flown; 1/3 arc-second (~10 m) seamless for the lower 48 + Hawaii/Puerto Rico/parts of Alaska.**
- License: **public domain**.
- Download path: **no account** for 3DEP via TNM Access API / National Map Downloader (tiles are COGs, 10 MB–285 MB per 10 km tile). EarthExplorer itself wants a free account for some datasets (SRTM/ASTER via EarthExplorer = free account).
- Verdict: irrelevant for a UAE-desert map except as a test dataset (1 m dunes do not exist in the US desert SW at this quality — actually they do: US desert LiDAR is excellent reference for dune shapes). Use for reference/testing, not for the shipped map geography.

### 3.7 Tangram Heightmapper — fastest free heightmap image, 8-bit only
- Tool (verified by opening): https://tangrams.github.io/heightmapper/
- Repo (from secondary source): https://github.com/tangrams/heightmapper — **repo not opened; tool page itself was opened and is live.**
- What: browser map; pan/zoom anywhere; auto-exposes so highest visible elevation = white, lowest = black; Export opens the view as an image → Save As PNG. Render Multiplier 1–8 stitches a higher-resolution PNG. **Free, open source (MIT), no account.**
- Data: Mapzen global terrain tiles (resolution varies by region; ~30–60 m/px outside the US in older reports).
- License: tool MIT; underlying elevation data is Mapzen/Terrarium tiles crediting USGS (3DEP, SRTM, GMTED2010) + NOAA (ETOPO1).
- Catches (critical): **the export is the rendered 8-bit browser view — it is NOT a 16-bit heightmap.** No absolute heights (auto-exposure rescales black/white to the current view), so heights are relative and uncalibrated; the "z:x scale factor" on the page tells you the vertical exaggeration for true scale. **Use for quick reference/stamps/prototypes only — never as the shipping heightmap without re-calibrating.** For a 16-bit engine-ready export, use the Heightmap Level Generator (§4) or a DEM → GDAL path instead.
- Paid alternative noted in passing: 3DTexel Heightmap Generator — 16-bit PNG up to 4097×4097 from national LiDAR, 15 credits/export, 35 free credits at sign-up, account required — **paid/account-locked; not recommended, listed only to avoid confusing it with Tangram.**

### 3.8 terrain.party — HISTORICAL, do not rely on it
- Old URL: http://terrain.party/ — cited in many old tutorials (USGS data, 16-bit PNG, 1081 px, up to 60 km, 60 m/px outside US, 1024 m height range). **The site's current status was NOT verified in this pass and multiple 2024–2026 reports treat it as dead/unmaintained. Mark UNVERIFIED / presumed dead — use Tangram Heightmapper (§3.7) or Copernicus AWS (§3.1) instead. Do not put terrain.party in the pipeline.**

### 3.9 ALOS AW3D30 (JAXA) — global 30 m, account-locked
- 30 m DSM, global, optical stereo 2006–2011. Free, commercial use allowed under JAXA terms. **JAXA registration or OpenTopography key required.** Via OpenTopography (§3.5) is the easiest route. Not opened separately — listed for completeness; Copernicus covers the same need with no account.

---

## 4. Procedural terrain generation — repos (noise, hydraulic + thermal erosion)

Rule: offline authoring only. **Do not run erosion at runtime on the phone.** Generate the heightmap once (editor / desktop tool / offline script), erode it, export 16-bit PNG/R16, import to Terrain3D. Runtime generation on a Redmi 13C is a battery/heat trap; the only runtime noise should be cheap FastNoiseLite detail (footprints, sand deformation decals) if ever needed.

### 4.1 Built into Godot — FastNoiseLite (use this first)
- Upstream repo (verified by opening): https://github.com/Auburn/FastNoiseLite
- License: **MIT**. Languages: C# / C++ / C / Java / HLSL / GLSL / JavaScript / Rust / Go (+ more). 3,576 stars.
- Godot: **FastNoiseLite is built into Godot 4 as a native class** (`FastNoiseLite.new()`, `get_noise_2d/3d`, `get_image(w,h)`). No addon needed. Types: Simplex Smooth (default for terrain), Perlin, Cellular/Voronoi (biomes/cracks), Value, Value Cubic; fractal FBM / Ridged / Ping-Pong, 3–6 octaves; domain warp (OpenSimplex2-based + grid-gradient) for organic coastlines/dune swirls.
- Recipe for Desert Storm: two noises (height FBM + moisture/temperature) → thresholds → biome lookup; `frequency` 0.005–0.02 for world-scale features; seed per noise; `NoiseTexture2D` for editor preview / splat masks. Heightmap mesh: grid vertices from noise → `SurfaceTool` → `ArrayMesh` + `HeightMapShape3D` for collision; build mesh data on `WorkerThreadPool`, add nodes on main thread (`call_deferred`).
- Upstream FastNoise2 (verified via search text, not opened): https://github.com/Auburn/FastNoise2 — MIT, C++17, SIMD, node-graph, 3–6× faster than Lite in C++ (per benchmarks on the Lite README: FastNoise2 AVX2 ~494M pts/s 3D Value vs Lite ~64M). **Godot extension: https://github.com/Zylann/godot_fast_noise_2 — search-verified only, and a Godot Forum thread (https://forum.godotengine.org/t/fastnoise2-in-godot/132309) reports it crashing Godot 4.5.1 on enable on two machines. Treat as UNVERIFIED / do-not-adopt without testing in a throwaway project. Godot's built-in FastNoiseLite is fast enough for a 1024–2048 heightmap baked offline; FastNoise2 is an authoring-time optimisation, not a requirement.**

### 4.2 Sebastian Lague — Hydraulic Erosion (C#, Unity) — the reference implementation
- Repo (verified by opening): https://github.com/SebLague/Hydraulic-Erosion
- License: **MIT** (LICENSE file in repo). 1,047 stars, 160 forks.
- What: particle/droplet hydraulic erosion (Beyer 2015 thesis, "Implementation of a method for hydraulic erosion" — PDF linked from README: firespark.de). Droplets spawn randomly, roll downhill with inertia, pick up sediment when fast/steep, deposit when slow/flat, evaporate over lifetime; precomputed brush spreads each event smoothly. Video: https://www.youtube.com/watch?v=eaXk97ujbPQ ; interactive demo: https://sebastian.itch.io/hydraulic-erosion
- Godot port notes: **Unity C# project — not a Godot plugin.** The erosion core is ~300 lines of plain C# operating on a `float[]` heightmap; port to GDScript (slow — use only for ≤512² offline bakes, or port to C# in a Godot .NET helper, or to a small standalone C++/Python tool that writes PNG). Performance guide from a downstream issue: ~50k droplets on 500×500 texels ≈ 100–300 ms single-core — acceptable offline. For 1024²+, run 200k–500k droplets and expect seconds, not frames. **Do not port the Unity compute-shader version blindly — Godot compute shaders differ; the CPU version is the portable part.**
- Also by Lague: Procedural Landmass Generation repo (https://github.com/SebLague/Procedural-Landmass-Generation — from search results, not opened) — LOD/chunked terrain + mesh seam fixing; useful reading for the chunk/LOD design, Unity C# again.

### 4.3 weigert — SimpleErosion (C++, minimal, MIT) — best code to steal
- Repo (verified by opening): https://github.com/weigert/SimpleErosion
- License: **MIT** (README: "MIT License — see my website for a more detailed copyright notice"). 135 stars.
- What: minimal particle-based hydraulic erosion on a square grid, C++ + OpenGL3 + Dear ImGui demo. The erosion is isolated in `world.h` / `world.cpp` — that is the file to read/port. Depends on glm + libnoise for the demo renderer only.
- Godot port notes: the cleanest port target in this file — small, no Unity dependency, plain grid math. Port the droplet loop to GDScript for a ≤512² bake, or to C++ as a tiny offline CLI that reads/writes 16-bit PNG (via stb_image or GDAL) and hands Terrain3D a finished heightmap. Blog explaining it: linked from README as `weigert.vsos.ethz.ch` (not opened separately).
- Catch: demo renderer is SDL2/OpenGL/ImGui/Boost — ignore the renderer, take `world.h/.cpp` only.

### 4.4 weigert — SoilMachine (C++, hydraulic + wind, layered soil) — advanced, not first
- Repo (verified by opening): https://github.com/weigert/SoilMachine
- License: **MIT**. 327 stars. In development / "probably will not be done soon" per README.
- What: unified geomorphology simulator — particle hydraulic + wind erosion, layered terrain data structure (surface + sub-surface, multiple soil types, run-length-encoded sediment sections), vertex-pool rendering (no remesh). Exports heightmap + colour map to PNG on exit (`-oh` / `-oc` flags). Article: "An Efficient Data Structure for 3D Multi-Layer Terrain and Erosion Simulation" (nickmcd.me, linked from README).
- Godot port notes: **research reference, not a drop-in.** The layered-soil model is overkill for a desert heightmap; the wind-erosion particle model is the interesting part for dunes (wind is the dune-forming force — hydraulic erosion alone makes river valleys, not dunes). Read the wind particle code if dunes look wrong; do not adopt the whole simulator. Build: Ubuntu 20 LTS, TinyEngine dependency (https://github.com/weigert/TinyEngine).

### 4.5 TerraForge3D (Jaysmito101) — free open-source Gaea/World Machine alternative
- Repo (verified by opening): https://github.com/Jaysmito101/TerraForge3D
- License: **MIT** (`LICENSE.md`). 1,273 stars, 1,116 commits, releases to v2.3. Fork also at https://github.com/ExcitedElf/TerraForge3D/ (search-verified, same MIT).
- What: cross-platform (Windows/Linux/macOS — "the only high-end procedural generator supported on Linux") OpenGL/C++ terrain tool, node editor (40+ nodes), GPU (OpenCL 2.0) + CPU generation, **physically-based hydraulic + wind erosion**, texture baker (bake any node output tiled), shader nodes exportable to GLSL, custom sky/sea-level, texture store.
- Exports: **heightmaps PNG/JPG, meshes OBJ/GLTF/GLB/STL**, textures. Docs: https://jaysmito101.github.io/TerraForge3D/documentation/index.html (linked from README, not opened). Download: https://github.com/Jaysmito101/TerraForge3D/releases/tag/v2.3 (linked from README).
- Catch: OpenCL 2.0 for GPU mode (falls back to CPU); large project, UI is ImGui/node-editor, not a polished commercial tool; texture store contents — verify each texture's licence before shipping (README says "free of cost" — that is not a licence statement).
- Desert use: **strongest free end-to-end alternative to Gaea** — generate + erode + bake heightmap + splat in one tool, export R16/PNG to Terrain3D. Test it before paying $99 for Gaea Indie; if its wind erosion gives good dunes, it may be the only external tool needed.

### 4.6 Heightmap Level Generator (m-w-marker) — free, browser, Godot/Terrain3D export — try today
- Repo (verified by opening): https://github.com/m-w-marker/heightmap-level-generator
- Live tool (from README): https://m-w-marker.github.io/heightmap-level-generator/ — needs WebGPU (desktop Chrome/Edge).
- License: **MIT** (LICENSE file). "Everything you export is yours, also in commercial games. Textures are CC0." 11 stars (new, Sep 2026 — small, but the export claim is explicit).
- What: GPU terrain in the browser, live sliders: hills, mountains, cliffs, rock terraces, **erosion, rivers, lakes**, 256–1280 m at 0.5 m/px; road network with towns (grade-limited, never under water); **four biomes incl. desert + steppe** (try the Badlands preset for rock bands); first-person walkthrough, seed sharing via link.
- Exports (for **Godot (Terrain3D)**, Unreal, Unity, three.js): **16-bit heightmap (PNG / .r16), splatmap, colour map; masks (road, town, water, water level, slope, normals, curvature, flow); layout JSON (towns, roads, rivers, lakes); 3D mesh as glTF .glb.** Engine-ready sizes + import values in metadata.
- Catch: WebGPU-only (no Firefox/Safari at check, no mobile browser); new project (11 stars — verify the export files open in Terrain3D before depending on it); 1280 m max extent per map — for a 2–4 km BR map, generate 2–4 tiles and stitch, or use it for the 1 km prototype and Gaea/L3DT for the full map.
- Desert use: **fastest path to a playable desert heightmap with roads + towns placed** — generate a desert/steppe map, export .r16 + splatmap + masks, import to Terrain3D, and the road/town masks directly give the drivable-road and town-pad layout. Test this first, this week.

### 4.7 Other erosion / terrain repos (shortlist, search-verified — open before adopting)
| Repo | URL | License | Note |
|---|---|---|---|
| simonmeister / hydraulic-terrain-modeler | http://github.com/simonmeister/hydraulic-terrain-modeler (URL as returned by search, with port — use the https github.com/simonmeister/hydraulic-terrain-modeler form; **not opened, UNVERIFIED**) | MIT (per search) | 2D grid, CUDA + OpenGL, Qt UI — CUDA requirement makes it a poor fit; reference only |
| Sahriz / MinecraftTerrain | https://github.com/Sahriz/MinecraftTerrain | MIT (per search) | GPU voxel (compute shaders, indirect draw), FBM + splines — voxel, not heightmap; reference for GPU noise only |
| Zylann / godot_voxel | Not opened in this pass | — | Voxel terrain for Godot; see §1.6 — **UNVERIFIED here** |
| Beyer thesis (erosion paper) | https://www.firespark.de/resources/downloads/implementation%20of%20a%20methode%20for%20hydraulic%20erosion.pdf (linked from Lague README) | Academic paper | The algorithm all droplet-erosion ports implement — read before porting |

### 4.8 Thermal erosion (talus / scree) — note
No standalone thermal-erosion repo was verified as a drop-in in this pass. Thermal erosion (material slides downhill when slope exceeds the angle of repose — makes talus slopes at mountain feet, stabilises cliffs) is implemented as: for each cell, if slope > threshold, move a fraction of height to the lowest neighbour; iterate. It is ~30 lines on a heightmap and is usually bundled inside Gaea / World Machine / TerraForge3D's erosion stacks rather than shipped alone. **Do not hunt for a separate thermal-erosion library — use the erosion stack in Gaea/TerraForge3D/Wilbur, or add the 30-line pass to the offline bake script.** For desert mountains/rocky outcrops, thermal erosion matters more than hydraulic (dry mountains erode by rockfall, not rivers).

---

## 5. Godot 4 terrain shaders — splatting, triplanar, de-tiling

### 5.1 acegiak — Godot4TerrainShader (Apache-2.0) — the one to copy first
- Repo (verified by opening): https://github.com/acegiak/Godot4TerrainShader
- License: **Apache-2.0** (LICENSE file; Asset Library entry confirms: "Submitted by user acegiak; Apache-2.0; 2023-02-17"). 31 stars.
- What: **split-texture, stochastic-sampled, triplanar terrain shader for Godot 4.** Two textures: `wall_tex` (steep/cliff) + `top_tex` (flat/ground), each with scale (`wall_tex_scale`, `top_tex_scale`), colour tints, blend values (starting point 2,0,0,1). Based on a Unity stochastic-sampling shader + a Godot 3 split-triplanar shader.
- Godot import: unzip so `addons/terrain-shader` is in the project `addons/` folder → create a ShaderMaterial → use `Terrain.gdshader` → set scales > 0, colours lighter than black (mid-grey start), assign `wall_tex` / `top_tex`, tune blends. Example material included.
- Catch: only 2 layers (wall/top) — enough for sand + rock, not for sand + rock + road + grass + town-dirt. Extend it (or use Terrain3D's built-in 32-texture painting, §5.4) for more layers. Small repo (9 commits) — read the single `.gdshader` file before adopting; it is short.
- Asset Library: https://godotengine.org/asset-library/asset/1514 ("Terrain Shader v1.1, Shaders, 4.0, Community").

### 5.2 Godot Shaders (godotshaders.com) — shader library, copy-paste with attribution check
- Tag page (verified via search): https://godotshaders.com/shader-tag/terrain/
- Individual shaders (search-verified; each page carries its own licence — **most godotshaders.com shaders are MIT/CC0 by the author, but CHECK the licence line on the individual page before shipping; do not assume**):
  - **Triplanar Stochastic Terrain Shader** — https://godotshaders.com/shader/triplanar-stochastic-terrain-shader/ — triplanar + stochastic sampling (de-tiling) in one; the most directly useful for sand (kills visible tiling).
  - **Stochastic Procedural Texture Shader** — https://godotshaders.com/shader/stochastic-procedural-texture-shader/ — stochastic filter to hide tiling (based on Heitz's research: https://eheitzresearch.wordpress.com/722-2/).
  - **Hextiling triplanar terrain** — https://godotshaders.com/shader-tag/stochastic/ (listed under stochastic tag) — hexagonal tiling, stronger de-tiling than stochastic alone, more ALU cost — test on mobile.
  - **godot4 5 layer splatmap shader** — https://godotshaders.com/shader/godot4-5-layer-splatmap-shader-for-terrain-or-something/ — splat map with true hex colours (red/green/blue/alpha/black = 5 layers), per-layer albedo/roughness/AO/metallic/normal, stochastic `textureNoTile` sampling. **Closest to a PUBG-style multi-layer ground shader in a single file — but it is a community shader with toon render modes in the example; strip `diffuse_toon/specular_toon` for realistic desert.**
  - **Simple Splat-map Shader for 3D Terrain (vertex colours as splatmap)** — listed on the terrain tag page; vertex-colour splatting is the cheapest mobile splat (no splat texture fetch) — good for the low-end fallback.
  - **Layer SplatMap**, **Triplanar normal mix + detail options**, **Cheap terrain with fake normal map or POM**, **Terrain Mesh Blending with Dithering** — all on the terrain tag page; POM (parallax occlusion) is **not recommended on mobile** (expensive, and Compatibility renderer support is limited) — use fake normal / detail normal instead.
- Tutorial — triplanar from scratch: https://blog.febucci.com/2025/10/how-to-make-a-triplanar-shader-in-godot/ — full GLSL at the end, world-space projection, `pow(abs(NORMAL), sharpness)` weights, notes Godot's built-in `VisualShaderNodeTextureParameterTriplanar`. Good onboarding read for whoever writes the terrain shader.
- Theory — de-tiling: the Obsidian note that aggregates these (https://publish.obsidian.md/xybre/permalink/8129bf8c-d11a-4315-99b2-124483dd23fb) links the same shaders + a YouTube "3D World Generation #5: Triplanar / Infinite Splatting / Blending / Bombing" — useful, secondary.

### 5.3 Terrain3D's own shader (use before writing a custom one)
Terrain3D ships its own terrain shader (32 textures, detiling, slope/height blending, colour/wetness painting, contour + slope debug views in 1.1). **Do not write a custom splat shader until Terrain3D's built-in material is proven insufficient on the target phone.** Custom shaders are for: (a) the non-Terrain3D fallback mesh (HTerrain / hand-rolled ArrayMesh), or (b) a specific desert look (sand dune ripples via detail normal + distance blending) that Terrain3D's material cannot express. Terrain3D extras also include example shaders in `addons/terrain_3d/extras` (per v1.0.0 release notes).

### 5.4 How splatting works in Godot 4 (for the implementer)
- **Splatmap:** one RGBA texture where each channel is a layer weight (R=sand, G=rock, B=road/dirt, A=grass/scrub) — 4 layers per texture; a second splatmap gives 8 layers. Sample the splatmap with the terrain UV, sample each layer albedo/normal with world-space (triplanar) or tiled UV, blend by weight. Cost: 4 albedo + 4 normal fetches per pixel — heavy on mobile; use 2–3 layers + a detail map on low-end, or Terrain3D's texture-array path which is designed for this.
- **Height/slope splatting (no paint needed):** blend by height + slope in the shader — sand on flat/low, rock on steep, dark wet sand near water level. The Baltor gallery example "Noise terrain with height and slope splatting" (https://app.baltor.ai/gallery/terrain-slope-height — search-verified, MIT, tested on Godot 4.7.2 / Compatibility) shows the pattern: FBM vertex displacement + height/slope fragment splatting on a subdivided PlaneMesh. Useful as a **prototype shader**, not as the shipping terrain (it displaces in the vertex shader — see §6).
- **Vertex-colour splatting:** bake layer weights into `COLOR` per vertex (Blender or offline script) — zero texture fetch for weights, cheapest on mobile, but resolution = vertex density. Good for large desert areas where layers change slowly.
- **Triplanar:** project each layer from X/Y/Z by world position, weight by `pow(abs(normal), sharpness)` (sharpness 4–8). Fixes stretching on cliffs/mountains. Costs 3× texture fetches per layer — **use triplanar only for the rock/cliff layer, not for flat sand** (flat sand can use plain top-down UV). The acegiak shader does exactly this split (wall = triplanar, top = planar).
- **Distance blending / macro variation:** blend a large-scale low-frequency variation (world-space noise or a macro colour map) over the tiled detail at distance, so the desert does not read as a repeating tile from the plane/parachute view. This is the single highest-value desert shader feature — the player sees the map from 500 m up at match start.

---

## 6. Tessellation / displacement for mobile — what works, what does NOT

### 6.1 Godot 4.7 core: NO hardware tessellation in spatial shaders
- **Godot's standard spatial shader API does not expose hardware tessellation (tessellation control/evaluation shaders) or geometry shaders.** Confirmed by multiple secondary sources in this pass, including a Godot-4 waterways research doc that states it explicitly ("Godot 4 does not currently expose hardware tessellation… natively through its standard spatial shader API") and cites Godot proposal **godotengine/godot-proposals#5995** ("Implement tessellation as an alternative to parallax occlusion mapping") — **proposal issue number from search text; the issue URL was not opened — cite as #5995, do not link a guessed URL.**
- Consequence: you cannot write `shader_type spatial` with tessellation and expect the GPU to subdivide a low-poly plane at render time. Any tutorial claiming "Godot tessellation shader" is either (a) vertex displacement on a pre-subdivided mesh, or (b) a Terrain3D 1.1 feature (§6.2), or (c) wrong.

### 6.2 Terrain3D 1.1 displacement — the exception (and its cost)
- **Terrain3D v1.1.0 adds texture-height vertex displacement with mesh tessellation (PR #747).** Per 80.lv (https://80.lv/articles/real-displacement-coming-soon-to-godot-engine-in-terrain3d — verified via search): the terrain starts as flat geometry with 2D textures, then is "tessellated near the camera with up to seven levels of detail"; the feature "works with Mobile, Web, and Compatibility renderers, and is compatible with Godot 4.4.1" (at preview time). Per Creative Bloq coverage (https://www.creativebloq.com/3d/video-game-design/this-new-tool-takes-one-of-the-best-free-game-engines-a-step-closer-to-high-end-graphics — verified via search): **15–45% performance impact depending on tessellation detail.**
- How it works (from the Terrain3D texture-prep doc, fork mirror — verify in live docs): Godot does not support texture displacement via tessellation/geometry shaders in the renderer, so Terrain3D provides the option of **subdividing the terrain mesh** to allow textures to displace vertices. I.e. it is CPU/GDExtension-side mesh subdivision + vertex displacement in the vertex shader, not GPU hardware tessellation. That is why it works on Mobile/Compatibility — it does not need a tessellation stage.
- **Desert Storm rule: displacement OFF by default on Android.** The base heightmap already carries dune/mountain shape (that is what the heightmap is for). Use displacement only for micro-detail (sand ripples, small rocks) in a small radius near the camera, at the lowest tessellation level, and only if the Redmi 13C profile allows it. The 15–45% cost is unaffordable on a mid-range phone in a BR firefight.

### 6.3 Alternatives that DO work on Android/mobile
| Technique | Works on mobile? | Cost | Notes for Desert Storm |
|---|---|---|---|
| **Pre-baked high-poly mesh** (Blender / Gaea / TerraForge3D export, decimated) | Yes — it is just a mesh | VRAM + draw; use LOD | Best for hero rocks/mountains/dune ridges. Export at 2–3 LODs, use Godot `LOD` / `GeometryInstance3D` visibility ranges. |
| **Vertex displacement in the vertex shader on a pre-subdivided mesh** | Yes (all renderers) | Vertex cost ∝ subdivision; fragment cost unchanged | Subdivide a PlaneMesh 128×128 (Baltor example) or use Terrain3D's mesh; displace `VERTEX.y` by heightmap/noise in `vertex()`. **Requires dense geometry — a low-poly mesh displaced = spikes.** Recompute normals via finite differences (costly) or bake normals. Collision must be computed separately on CPU with the same function. |
| **Terrain3D clipmap LOD** (10 LOD levels, geomorphing) | Yes | Built-in | The terrain mesh itself LODs by distance — this is the primary mobile LOD mechanism. Do not fight it with a second LOD system. |
| **Normal maps + detail maps (fake displacement)** | Yes — cheapest | 1–2 extra fetches | **The recommended mobile approach for sand:** a tiling sand normal/detail map + macro colour variation gives 90% of the dune look for ~5% of the displacement cost. Use POM only on desktop. |
| **Parallax occlusion mapping (POM)** | Technically in shaders, **not recommended on mobile** | Expensive per-pixel raymarch | Skip on Android; the "Good enough parallax POM" shader on godotshaders.com is a desktop technique. |
| **Hardware tessellation / geometry shaders** | **No — not exposed in Godot 4.7 spatial shaders** | — | Do not plan around it. See §6.1. |
| **Compute-shader terrain** | Mobile renderer: limited | — | Godot compute shaders exist but the Mobile/Compatibility path is restricted; not a terrain strategy for this phone. |

### 6.4 LOD + culling checklist for the desert map
- Terrain3D: 10 LOD levels + geomorphing (smooth LOD transitions) + circular LODs — enable and profile; do not set the highest LOD radius larger than needed (players fight at 50–200 m, not 2 km).
- Props (rocks, trees, houses): MultiMesh + LOD via `MultiMeshInstance3D` / Terrain3D instancer (RenderingServer-only instances in 1.1) with per-LOD visibility ranges; impostors for distant trees/rocks if needed.
- Do not use a single 4 km terrain region at full density: split into regions (Terrain3D supports non-contiguous/variable regions) so distant regions can drop LOD / unload.
- Collision: Terrain3D dynamic collision (added in 1.0.0) — verify it works on Android export; fallback is a `HeightMapShape3D` built from the same 16-bit heightmap on the CPU (authoritative for gameplay height — never trust the rendered mesh for gameplay queries).

---

## 7. Terrain texture splatting / multi-layer texturing in Godot 4 — mobile performance

- **Terrain3D path (recommended):** up to 32 texture sets in a texture array; painting in-editor; detiling built in. Mobile caveats: texture arrays may not be fully supported on some devices (§1.4); keep the layer count low on mobile (4–6 layers: sand-light, sand-dark/wet, rock, road/dirt, scrub/grass, town-concrete) and test on the Redmi. Pack albedo+height and normal+roughness channel-packed (2 files per set) per the texture-prep doc; VRAM Compressed + mipmaps on.
- **HTerrain path:** `Classic4` / `Classic4Lite` shaders — 4 layers via classic splatmaps. `Classic4Lite` is the mobile choice (fewer fetches). Good enough for sand/rock/road/scrub.
- **Custom shader path:** 5-layer splatmap shader (§5.2) or acegiak 2-layer (§5.1). Budget per pixel on mobile: aim for ≤4 albedo fetches + ≤2 normal fetches in the terrain fragment shader on the Compatibility renderer. Every extra layer is a fetch on every terrain pixel on screen — in a BR the terrain is most of the screen.
- **Texture sources for the layers (do not invent sand):** Poly Haven CC0 sand PBR sets (albedo + normal + roughness + displacement, up to 16K — see the open-source-assets research file for exact sets; that file is the authority for texture URLs, this file does not duplicate it). Desert palette: light dune sand, darker compacted sand (roads/tracks), grey-brown rock (mountains/outcrops), pale concrete/asphalt (towns/airfield), sparse dry scrub. **Do not use a green-grass texture as a main layer — this is a desert.**
- **De-tiling is mandatory for sand:** a single tiling sand texture repeats visibly at 100 m. Use stochastic sampling (acegiak / triplanar-stochastic shader) + macro variation (large-scale noise tint) + distance blending (fade detail to a flat macro colour beyond ~150 m). Test from the parachute view (high, far) and from prone (low, near) — both must look un-tiled.
- **Mipmaps:** always on for terrain textures (prevents shimmering at distance); anisotropic filtering where the renderer allows it (Compatibility: limited — verify).
- **Splat painting workflow:** paint in Terrain3D editor (desktop) → splat/control maps are stored in the terrain data directory → they ship with the project. Do not paint at runtime. Roads: paint the road layer + flatten the heightmap under roads in the authoring tool (Heightmap Level Generator exports a road mask — use it as the paint mask).

---

## 8. Desert-specific pipeline (recommended, putting it together)

**Authoring (desktop, offline — no phone cost):**
1. **Base heightmap:** Heightmap Level Generator (§4.6) desert/steppe preset, 1024–1280 m tile(s) — free, exports .r16 + road/town masks. OR L3DT Standard (free, 2049 cap) for a designed map. OR Gaea Indie ($99) if erosion quality justifies it.
2. **Erosion pass:** Wilbur (freeware) — Fill Basins → Incise Flow / Precipiton for wadis; thermal-style smoothing on mountain feet. OR TerraForge3D wind erosion for dunes.
3. **Flatten gameplay areas:** town pads, roads, airstrip, racetrack — flatten in the authoring tool (mask-driven), not by hand in the editor.
4. **Export:** 16-bit PNG or R16 (+ splat/colour/masks). Keep the 32-bit EXR master.
5. **Import:** Terrain3D v1.1.0 (try) / v1.0.2 (fallback) on Godot 4.7.2 → import heightmap → paint 4–6 layers → instancer for rocks/scrub (MultiMesh) → bake.
6. **Textures:** Poly Haven CC0 sand/rock sets (see open-source-assets.md) + acegiak-style stochastic triplanar for the rock layer.
7. **Verify on device:** export a test APK with 1 region / 4 textures / max_regions 128 / Compatibility renderer to the Redmi 13C **before** building the full map. Check: terrain renders, textures are not black, frame time in a firefight area, memory.

**Runtime (phone):** Terrain3D clipmap LOD + texture-array splatting + detail normal for sand + macro distance blending. **No runtime erosion, no hardware tessellation, displacement OFF (or lowest, near-camera only, if profiled).** Gameplay height from the CPU heightmap, not from the rendered mesh.

---

## 9. Ranked Top 5 — integrate first (terrain)

### 1. Terrain3D v1.1.0 (try) / v1.0.2-stable (pin) — MIT
- https://github.com/TokisanGames/Terrain3D — Releases: https://github.com/TokisanGames/Terrain3D/releases — Docs: https://terrain3d.readthedocs.io/en/stable/docs/installation.html
- Why #1: the only Godot 4 terrain system with clipmap LOD, 32-texture painting, instancing, heightmap import, and Compatibility-renderer support — and it is MIT. Everything else in this file feeds into it.
- First action: throwaway project, Godot 4.7.2, install v1.1.0, import a 1024 R16 test heightmap, export to the Redmi 13C (max_regions 128, Compatibility). If it fails, pin v1.0.2 and retest. **Do not build the real map until the phone test passes.**
- Cost: **FREE (MIT)**. No account. Catch: Android "still a bit experimental", texture arrays may fail on some GPUs, API changed 1.0→1.1.

### 2. Heightmap Level Generator — MIT, browser, Godot/Terrain3D export
- https://github.com/m-w-marker/heightmap-level-generator — Live: https://m-w-marker.github.io/heightmap-level-generator/
- Why #2: free, no install, no account, exports 16-bit heightmap (.r16/PNG) + splatmap + road/town/water masks + layout JSON + .glb, with a desert biome — the fastest route to a *playable* desert heightmap with roads and towns already placed. The road/town masks plug straight into Terrain3D painting.
- First action: generate a desert preset, export .r16 + masks, import into the Terrain3D test project from #1.
- Cost: **FREE (MIT, exports yours incl. commercial, textures CC0)**. Catch: WebGPU desktop browser only; new project (11 stars); 1280 m max per map — tile/stitch for a larger map.

### 3. FastNoiseLite (built into Godot 4) + Sebastian Lague / weigert erosion (MIT) — offline bake
- FastNoiseLite: https://github.com/Auburn/FastNoiseLite (built into Godot — no download needed)
- Lague erosion: https://github.com/SebLague/Hydraulic-Erosion — SimpleErosion: https://github.com/weigert/SimpleErosion
- Why #3: zero-cost, zero-dependency procedural base + the reference droplet-erosion algorithm. Port the droplet loop (Lague or weigert `world.h/.cpp`) to an offline bake (GDScript ≤512², or a small C++/C# CLI for 1024²+) and erode any heightmap from #2 or from Blender/L3DT. This is the "WorldForge" terrain half: seeded noise → erosion → 16-bit heightmap.
- First action: port weigert's droplet loop to a standalone bake script; erode the #2 heightmap; compare before/after (wadis should appear).
- Cost: **FREE (all MIT)**. Catch: Lague is Unity C# (port needed); weigert demo renderer is SDL/OpenGL (ignore it, take `world.h/.cpp`); erosion is offline-only, never at runtime on the phone.

### 4. Blender A.N.T. Landscape + Wilbur (erosion pass) — FREE, zero-cost dune + wadi pipeline
- A.N.T. manual: https://docs.blender.org/manual/pt/3.3/addons/add_mesh/ant_landscape.html (Blender-bundled, GPL) — Wilbur tutorial: https://pmc.editing.wiki/doku.php?id=wilbur:erosion-tutorial (freeware, Windows)
- Why #4: Blender is already installed for this project; A.N.T. makes dune fields in minutes, Wilbur's Incise Flow + Precipiton carves the wadis no noise function can fake — and both cost nothing with no account and no export cap. This is the backup if #2's output is not good enough, and the tool for hero dune/mountain stamps.
- First action: A.N.T. dune field → bake heightmap (tutorial: https://gamedevgary.itch.io/50-free-terrain-heightmaps/devlog/527985/how-to-create-heightmaps-for-unreal-engine-using-blender-and-gimp) → Wilbur erosion → import to Terrain3D.
- Cost: **FREE (GPL / freeware)**. Catch: A.N.T. has no direct heightmap export (bake it); Wilbur is Windows-only, old, struggles >4000²; no tiling/LOD of its own.

### 5. acegiak Godot4TerrainShader (Apache-2.0) — stochastic triplanar sand/rock shader
- https://github.com/acegiak/Godot4TerrainShader — Asset Library: https://godotengine.org/asset-library/asset/1514
- Why #5: the cheapest de-tiling fix for sand. Two layers (wall = triplanar rock, top = planar sand), stochastic sampling — it directly solves "sand is a flat repeating plane", which is the #1 visual complaint about the current map. Use it on the fallback mesh (HTerrain / hand-rolled) and as the reference implementation for the rock layer if Terrain3D's built-in material needs a custom desert look.
- First action: read the single `Terrain.gdshader`, apply to a test plane with Poly Haven sand + rock, check tiling from parachute height and from prone.
- Cost: **FREE (Apache-2.0)**. Catch: only 2 layers — extend or pair with Terrain3D's painter for more layers; small repo, read it first.
- Also keep on hand: Triplanar Stochastic Terrain Shader — https://godotshaders.com/shader/triplanar-stochastic-terrain-shader/ (check its licence line before shipping) and the 5-layer splatmap shader — https://godotshaders.com/shader/godot4-5-layer-splatmap-shader-for-terrain-or-something/ — for when 2 layers are not enough.

---

## 10. Paid / account-locked flags (summary — do not silently adopt)

| Item | Flag |
|---|---|
| Gaea Community | **Non-commercial, export 1024²** — cannot ship. Indie $99 one-time to ship. |
| World Machine Basic | **Non-commercial, export 1025²** — cannot ship. Paid licence (price — re-check vendor) to ship. |
| World Creator Community (2026.4) | **Export-disabled, non-commercial** — cannot ship anything. Paid from $99 perpetual / $49/yr rental. Download needs email + captcha registration. MapTiler real-world streaming needs a paid MapTiler subscription. |
| Terragen Free | **Non-commercial or 30-day commercial eval; heightfield export 1025²; renders 1280×900, no animation.** Paid from ~$10/mo. |
| SRTM / ASTER / ALOS via NASA/JAXA | **Free account / free API key required** (NASA Earthdata login, JAXA registration, or OpenTopography key). Free, but account-locked — get the keys now. |
| OpenTopography | **Free account + free API key required.** Free, account-locked. |
| Copernicus GLO-30 via AWS | No account, free, commercial with attribution — **not locked. Preferred DEM source.** |
| USGS 3DEP via TNM API | No account, public domain — **not locked.** US only. |
| Tangram Heightmapper | No account, MIT — **not locked**, but export is 8-bit relative (not 16-bit calibrated). |
| terrain.party | **UNVERIFIED / presumed dead** — do not use. |
| WorldPainter | Free (GPL-3.0) but **Minecraft-only export — not usable for Godot.** |
| TerraForge3D texture store | "Free of cost" ≠ licence — **verify each texture's licence** before shipping. |
| godot_fast_noise_2 (Zylann) | **UNVERIFIED stability** — forum reports crashes on enable (Godot 4.5.1). Do not adopt without a throwaway test. |
| HTerrain licence | GitHub sidebar "NOASSERTION" — **read `LICENSE.md` in the checkout** before shipping (secondary sources say MIT). |
| Terrain3D texture-prep doc | The fork-mirror URL in §1.5 is **not the official repo** — confirm against ReadTheDocs before following it. |

---

## 11. What was NOT verified (honest gaps)

- **Vendor pricing pages not opened:** World Creator (world-creator.com), Gaea main site beyond the order page, World Machine pricing/order page, Terragen pricing page, L3DT store (reported closed for maintenance), Bundysoft downloads. Prices in §2 for those are from CG Channel / Specifiction / roundups (secondary) — re-check the vendor page before spending.
- **terrain.party live status** — not opened; presumed dead from secondary reports.
- **TerraBrush, godot_voxel, TXA Landscape repo contents, godot_fast_noise_2** — named but not opened; marked UNVERIFIED where they appear.
- **No GDC talk was found that is terrain-specific and citable as a URL in this pass.** GDC Vault terrain talks exist (e.g. on procedural terrain / erosion) but are mostly paywalled / account-locked on gdcvault.com — no direct verified link is claimed here rather than inventing one. The Beyer erosion thesis + Lague video + weigert blog are the citable primary sources for the algorithm instead.
- **Old-forum depth:** Polycount / Blender Artists / gamedev.net / Reddit threads were surfaced via search (Blender Artists TXA thread, ProFantasy Wilbur threads, Unreal forums on terrain.party/Tangram, Steam forums on Tangram) — the durable findings from them are Wilbur's erosion recipe, TXA Landscape, and the Tangram/terrain.party history, all cited above. No additional buried forum post yielded a distinct terrain tool or dataset beyond those.
- **archive.org:** Wilbur's original site is down and survives via mirrors + archive.org copies (per community reports); no specific archive.org URL was opened and verified in this pass, so none is listed — use the opcenter mirror (UNVERIFIED) or search archive.org for `ridgenet.net/~jslayton` at integration time.

---

## 12. Sources consulted (verification log, 2026-12-02)

Opened (browser.open): github.com/TokisanGames/Terrain3D; github.com/TokisanGames/Terrain3D/releases; terrain3d.readthedocs.io/en/stable/docs/platforms.html; terrain3d.readthedocs.io/en/stable/docs/installation.html; github.com/acegiak/Godot4TerrainShader; github.com/SebLague/Hydraulic-Erosion; github.com/weigert/SimpleErosion; github.com/weigert/SoilMachine; github.com/Jaysmito101/TerraForge3D; github.com/m-w-marker/heightmap-level-generator; github.com/Auburn/FastNoiseLite; github.com/Zylann/godot_heightmap_plugin; opentopography.org/; tangrams.github.io/heightmapper/; www.world-machine.com/.
Searched (browser.search, verbatim URLs in the Full-URLs sections): Terrain3D, Gaea, World Machine, World Creator, Terragen, SRTM/USGS/OpenTopography, Copernicus AWS, ASTER GDEM, Tangram/terrain.party, Wilbur, L3DT, WorldPainter, FastNoiseLite/FastNoise2, Sebastian Lague erosion, Godot terrain shaders/triplanar/splatting, Godot tessellation/mobile, hydraulic-erosion GitHub repos.
