# MEGA RESEARCH — Houses, Interiors, Furniture & Cities
## For Battle Royale "Desert Storm" (Godot 4.7.2)

**Researcher:** R4 — Houses, Interiors, Furniture & Cities
**Date:** 2026-12-02
**Scope:** every house must have its own design and a furnished, destructible interior. Target quality: rival/exceed Battlefield 6, Call of Duty: Modern Warfare and GTA VI interiors — within what free/open tech allows.
**Method:** deep search beyond first results — GitHub, Godot Asset Library, old forums, OpenGameArt collections (2018), BlendSwap (10+ years old), 0 A.D. mod assets, itch.io, Sketchfab, Poly Haven, Reddit threads, GDC-adjacent talks, Digital Foundry breakdowns, EA/DICE and Rockstar interviews. Buried/old sites counted.
**Rule followed:** every URL below is copied verbatim from a search result or a page actually opened. No URL was invented. Where a license could not be confirmed on the page itself, it is flagged.

**How to use this file:** §1 is the fast pipeline. §2–§7 are the asset catalogues (each entry: URL, exact license, format, Godot 4.7 import notes, catch). §8 is how BF6 / CoD MW / GTA VI actually build interiors and cities, translated into free Godot equivalents. §9 is the Desert Storm house-archetype design spec. §10 is the destructible-interior system design. §11 is the ranked **Integrate-First Top 10**.

---

## 1. The Godot 4.7 import pipeline (read first — applies to everything below)

1. **Preferred format: GLB (binary glTF 2.0).** Drop the file into the project; Godot 4.7 imports it as a scene. One file, textures embedded, no converter. Most 3DAssets.dev, Kenney, Low Poly City Kit and itch.io GLB packs work this way.
2. **FBX / OBJ / .blend (Quaternius, Kenney alternates, BlenderKit):** Godot 4 imports FBX natively (Assimp-based, good for static meshes; check scale — Quaternius FBX is often in cm, scale 0.01 on import). OBJ imports but loses PBR materials — re-assign materials in Godot. `.blend` files are NOT imported by Godot directly — open in Blender 4.0.2 and export GLB.
3. **Batch conversion (the workhorse command):** `blender --background --python convert.py` where the script loops over a folder and exports every FBX/OBJ to GLB with `bpy.ops.export_scene.gltf(filepath=..., export_format='GLB')`. Do this once per pack, commit the GLBs, keep the sources in `assets/models/src/`.
4. **Scale rule:** real-world metres everywhere. A door is 2.05 m, a seat 0.45 m, a table top 0.76 m, a person 1.8 m. Check every pack's scale on first import — Quaternius and Kenney are consistent within a pack; Poly Haven is real-world scale; 3DAssets.dev is metres +Y up.
5. **Collision:** Godot does NOT auto-generate good collision for interiors. For each house: generate `StaticBody3D + CollisionShape3D` from the wall/floor meshes (concave for walls, boxes for furniture). The Roommate/Atrium tools (§5) can export collision with the mesh.
6. **Materials:** never unique a material per house instance. One shared material/texture set per pack (the metro-ops-3d project proves this works at 142 buildings + 129 interiors in Godot — see §7.4). Per-lot tinting = vertex colour or a second material slot, not a material copy.
7. **Mobile budget (Redmi 13C target):** interiors are the most expensive thing in the game. Rules: furniture ≤ ~2,000 tris per piece (Kenney/KayKit/Quaternius are 100–2,000); Poly Haven photoscanned furniture is 4k–60k tris — use only 1K texture tier and only for hero rooms, or decimate in Blender first. Cap: one house interior ≈ 15–25k tris total. Use MultiMeshInstance3D for repeated props (chairs, lamps, books). Hide interior contents when the player is outside (visibility ranges / occlusion culling).
8. **License hygiene:** keep the license file that ships inside every ZIP in `assets/licenses/<pack>/`. CC0 needs no attribution but keep the file anyway. CC-BY needs a credit line in the game credits (see §2–§4 flags). "Royalty-free" on BlenderKit/CGTrader is NOT the same as CC0 — read the per-asset page.

---

## 2. House & building model packs

### 2.1 Kenney — the backbone (all CC0, GLB included, no account)

Kenney is the single highest-value free source for Desert Storm's town: every pack is CC0, ships FBX + GLB/glTF + OBJ + PNG textures, and is low-poly enough for a phone.

| Pack | URL | Models | Godot notes |
|---|---|---|---|
| **Furniture Kit** | https://kenney.nl/assets/furniture-kit | 140 assets, released 2018-10-20 | GLB direct drop-in. Chairs, sofas, tables, bookcases, kitchen, bathroom. The interior base layer. |
| **City Kit (Suburban)** | https://kenney.nl/assets/city-kit-suburban | 40 files, v2.0 | GLB. Residential houses with roof/facade variations — the house exteriors. |
| **City Kit (Commercial)** | https://kenney.nl/assets/city-kit-commercial | 50 files, v2.1 | GLB. Shops, offices, downtown blocks. |
| **City Kit (Industrial)** | https://kenney.nl/assets/city-kit-industrial | 40 files, v2.0 | GLB. Factories, warehouses, utility buildings. |
| **City Kit (Roads)** | https://kenney.nl/assets/city-kit-roads | 90 assets, v2.2 | GLB. Roads, sidewalks, signs, traffic lights, dumpsters, street lamps — the town glue. |
| **Modular Buildings** | https://neonroof.com/software/game-assets/kenney-modular-buildings | 100 model files | GLB/FBX/OBJ. Wall/roof/window pieces to assemble custom houses — the "every house its own design" kit. Direct ZIP `kenney_modular-buildings.zip` (1.74 MiB), SHA-256 verified 2026-11-04. |
| **Building Kit** | https://neonroof.com/software/game-assets/kenney-building-kit | 80 files | GLB/FBX/OBJ. Individual structures: walls, stairs, roofs. |
| **Retro Urban Kit** | https://neonroof.com/software/game-assets/kenney-retro-urban-kit | 120 files | GLB/FBX/OBJ. Retro city blocks. |
| **Fantasy Town Kit** | https://neonroof.com/software/game-assets/kenney-fantasy-town-kit | v2.0 | GLB/FBX/OBJ. Medieval town — useful for ruins/village variant. |

**Verified mirrors / indexes (same packs, second source):** https://flockbay.com/assets/c/building/ (129 building models from six Kenney packs, all CC0, with per-model GLB), https://meshcrate.vip/3d-models/architecture (26 source-attributed references, live previews, CC0), https://www.codexve.cn/en/asset/oga-modular-3d-buildings/ (mirror of Kenney Modular Buildings, CC0).

**Catch:** stylised low-poly look, flat colours, no interiors inside the house shells — exteriors only. Interiors must be built from §3 packs inside these shells. That is exactly the recommended architecture: Kenney shell + Quaternius/KayKit interior.

### 2.2 Quaternius — Downtown City MegaKit (the city builder)

- **Downtown City MegaKit** — https://quaternius.com/packs/downtowncitymegakit.html — **CC0**, 315 modular Boston/NYC-style city pieces (May 2026), FBX/OBJ/glTF/Blend. Also on itch.io $0: https://quaternius.itch.io/downtown-city-megakit. 7 pre-built example buildings. Shared optimised texture sets. The paid Source version adds a Godot project with a **fake window-interior shader**, vertex-colour wear, fake normal bevels and simple collisions — that shader technique is the key lesson even if you only use the free Standard tier (Standard ≈ 60–70% of the pack, ~223 MB ZIP).
- **Proven Godot integration (read this first):** https://github.com/aloshi999/metro-ops-3d/blob/HEAD/assets/city/district_downtown/PACK.md — a real Godot project that integrated exactly this kit: 142 Godot `.gltf` + 36 shared textures, plus Ultimate House Interior (123 GLBs), cars and transport. Rules proven there: one shared texture set, no per-lot material copies, `instance_manifest.json` listing only files that exist, GLB bulk via GitHub Releases/LFS not a giant commit. **Copy this pattern.**
- **Catalogue verification:** https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/3d/quaternius-downtown-city-megakit.md (license CC0 verified 2026-08-25, formats FBX/OBJ/glTF/Blend).

### 2.3 Low Poly City Kit (CC0, GLB native, Godot-tested)

- **Low Poly City Kit** — https://kkyqr.itch.io/low-poly-city-kit — **CC0 1.0**, **129 low-poly models in GLB**, houses, shops, public services, parks, modular road/terrain tiles (2×2), vehicles, street furniture, trees. ≤1,500 tris per model. "Opens directly in Godot 4." Source on GitHub: github.com/kayquer/kit-cidade-lowpoly (per the itch page). Every model is also a short Blender Python script — so the team can **regenerate variants** (change colours, roofs, sizes) instead of hand-modelling. This is the best "every house different" engine in the free world: script → 129 base models → parametric colour/size variants = hundreds of houses.
- **Catch:** Brazilian-flavoured (native trees, Portuguese file names), flat-colour look, exteriors only. Reskin with the desert palette.

### 2.4 3DAssets.dev — realistic GLB packs (all CC0, CDN + manifest)

Every pack on 3DAssets.dev is CC0, self-contained GLB with embedded textures, metres +Y up, with a JSON manifest listing every model + CDN URL and a one-file starter scene. Godot import = copy GLB into project.

- **Modular Survival Base Builder** — https://3dassets.dev/packs/modular-survival-base-builder — 182 GLB models, 9.9 MB total. Foundations, floors, walls with doors/windows, roofs, stairs, ramps in timber/log/wattle/corrugated/rubble finishes, all snapping to one grid. Manifest: https://3dassets.dev/api/v1/packs/modular-survival-base-builder. **This is the modular-house construction kit for Desert Storm's buildable/destructible houses.**
- **Modular Greybox Architecture Kit (two-storey blockout)** — https://3dassets.dev/assets/modular-greybox-architecture-kit-two-sto-e85cd478-starter-scene — 12×12 m two-storey blockout on a 4 m grid, 3.0 m storey pitch, CC0, ~1 MB GLB. Use as the house blockout template.
- **Historical props & furniture (415 GLBs)** — https://3dassets.dev/assets?category=props&style=realistic&theme=historical&page=2 — realistic furniture/props, each <25 MB GLB.
- **Historical environments (138 GLBs)** — https://3dassets.dev/assets?sort=newest&theme=historical&category=environments
- **Realistic buildings (1,418 GLBs)** — https://3dassets.dev/assets?category=buildings&style=realistic&page=6

**Catch:** AI-assisted original geometry (stated on the site). Quality varies per model; inspect each GLB before use. No collision/navmesh — the game supplies those.

### 2.5 OpenGameArt — buried treasure (old, CC0, still downloadable)

- **Modular House** (Keith / Fertile Soil Productions, 2018) — https://opengameart.org/node/85465 — **CC0**. Modular pieces: walls, windows, doors, steps, railings, **kitchen and bathroom fixtures**, decorations. `.obj` format (Asset Forge format). Convert OBJ→GLB in Blender. `house_collection.zip` 508 KB, `modular_house_collection.zip` 1.3 MB.
- **CC0 – 3D Buildings collection** — https://opengameart.org/content/cc0-3d-buildings — a curated collection incl. Modular Medieval House Packs 01–04, Medieval House Pack, Suburb Houses, **Arabian house**, **Adobe Cabin**, **Mali buildings**, LowPoly House Interior, Medieval Tavern Interior, Medieval Blacksmith Interior, 3D House Construction Site (LowPoly, CC0), LowPoly Medieval Village Pack, Soviet Panel Apartment House.
- **LowPoly House Interior Pack** — listed in the collection above (OpenGameArt). Doors/windows/kitchen/bathroom/furniture, 120+ models, FBX/OBJ/Blend — this is the Quaternius pack mirrored (see §3.1); mirrored at https://codexve.cn/en/asset/oga-lowpoly-house-interior-pack/ (CC0).
- **Furniture Kit (Kenney mirror)** — https://www.codexve.cn/en/asset/oga-furniture-kit/ — CC0.
- **3D Furniture and other interior/Exterior Decorables under CC0** — https://opengameart.org/node/85929 — huge 2018 collection: Furniture Kit, 3TD Furniture Pack, Low Poly Furniture, beds, lamps, radios, pool table, kitchen sets, bathroom (Bath Tube), office sets, etc. All CC0.
- **Objects in a house** — https://opengameart.org/node/5736 — **CC-BY 3.0** (attribution required). Living-room objects: lamps, books, vases, radio, telephone, glasses. `.blend` + textures, 753 KB.
- **3D Models collection** — https://opengameart.org/node/66889 — incl. Low Poly House Interior, LowPoly House Interior Pack, Modular Medieval House Pack 04, 3TD Furniture Pack, Bed (low poly), Medieval furniture.

### 2.6 Desert / Arabic / Middle-Eastern architecture (the game's identity)

- **REMOVED 2026-12-02 per user order:** the religious-building pack entry in this section was deleted — no religious content in this game.
- **Middle-Eastern palace with iwan and courtyard (Innerscene)** — https://www.innerscene.com/tools/library/3d-parts/middle-eastern-palace-with-iwan-and-courtyard-generic-c82e393c — **CC0**, GLB, 60×50×20 m. Buff brick ranges round a courtyard with marble-edged pool, blue-tiled pointed-arch arcades, tall iwan portal, three turquoise-tiled domes. Generic, no text. **Use for:** the hero villa / palace POI.
- **Mali buildings (Sudano-Sahelian mud-brick)** — https://opengameart.org/content/mali-buildings — **CC0**, 20 buildings, one texture, Blender 2.79 source, made for the open-source game 0 A.D. Mud-brick/adobe architecture — the closest free reference to desert vernacular building. Also used in the 0 A.D. African-civs mod: https://github.com/0ADMods/African-civs (license note: all m7600 buildings CC0). Mirror: https://codexve.cn/en/asset/oga-mali-buildings/.
- **Arabian house** — in the OpenGameArt CC0 Buildings collection (§2.5): https://opengameart.org/content/cc0-3d-buildings.
- **Adobe Cabin** — same collection.
- **Sketchfab (search, don't browse):** search terms that work — "Arabic sofa", "Majlis sofa", "Middle Eastern furniture", "Moroccan house", "mud brick house", "desert villa". Filter: **Downloadable + CC0 / CC-BY**. Guide: https://thediplomariot.com/blog/free-arabic-sofa-3d-models-download-now-1767648483 and https://thediplomariot.com/blog/free-arabic-sofa-3d-model-downloads-1767648484. **Catch:** Sketchfab licences vary per model; free download needs a free account; many "free" models are CC-BY-NC (not usable) — check the licence badge on each model page before use.
- **Meshy.ai free interiors** — https://www.meshy.ai/tags/interior — 4,232+ free interior models, **CC0**, GLB/FBX/OBJ, PBR textures. Community AI-generated models. **Catch:** quality varies wildly; single-mesh models (walls+floor+furniture fused) are useless for destructible interiors — take only models that are separate props, or split in Blender.
- **SketchUp 3D Warehouse** — 4M+ free models, many CC-licensed, UAE-relevant (Arabic patterns, villa models). Guide: https://www.chasingillusions.com/blog/top-10-free-3d-warehouse-models-you-can-download-today. **Catch:** licences vary per model (must verify each), formats .skp/.dae (convert via Blender), polygon counts often huge — decimate before import.

### 2.7 Ruins & construction sites (for the war-torn look)

- **Quaternius Ultimate Modular Ruins Pack** — listed on https://assethoard.com/free-game-assets/environments (CC0, FBX/OBJ/Blend). Ruined walls, broken columns, rubble — the destroyed-state kit for houses after demolition.
- **3D House Construction Site (LowPoly, CC0)** — OpenGameArt, in the CC0 Buildings collection (§2.5). Scaffolding, half-built walls — a POI and a destruction staging.
- **Modular Survival Base Builder rubble finishes** — §2.4 (rubble wall pieces double as destroyed-house remains).

---

## 3. Interiors & furniture

### 3.1 The big three (use all three — they complement, not duplicate)

| Pack | URL | Count | License | Format | Godot notes |
|---|---|---|---|---|---|
| **Quaternius Ultimate House Interior Pack** | https://quaternius.com/packs/ultimatehomeinterior.html | **123 models** | CC0 (pack-page licence icon; "free to use in personal and commercial projects"; independently verified CC0 2026-08-25 in the Free-Game-Dev-Assets catalogue) | FBX, OBJ, Blend (no native GLB — convert) | Doors, windows, kitchen + bathroom fittings and furniture. The single most complete interior pack. **Verified by opening the page 2026-12-02.** Download is via Quaternius Google Drive. Convert OBJ→GLB with the Blender batch script (§1.3). Proven in Godot: metro-ops-3d converted all 123 to GLB, 1.8 MB total. |
| **Kenney Furniture Kit** | https://kenney.nl/assets/furniture-kit | **140 assets** | CC0 | FBX, GLB, OBJ, PNG | GLB direct. Chairs, sofas, tables, bookcases, kitchen, bathroom. The low-poly workhorse. |
| **KayKit Furniture Bits** | https://kaylousberg.itch.io/furniture-bits | **50+ models** (free tier) | CC0 | OBJ, FBX, glTF | glTF + .bin pairs — convert to GLB with gltf-pipeline or Blender. Single gradient atlas texture (1024², downsample to 128² for mobile). GitHub: https://github.com/KayKit-Game-Assets (repo `KayKit-Furniture-Bits-1.0`). Verified mirror: https://www.nextgenrungames.com/free-assets/packs/community-kaykit-furniture-bits-1-0. Paid EXTRA ($3.95) adds 20 gaming-setup items + 3 alt textures; SOURCE ($5.95) adds .blend files. |

### 3.2 Realistic furniture (hero rooms only — high poly, use sparingly)

- **Poly Haven furniture (85 GLB models)** — https://www.mixos.io/free-models/furniture (85 free CC0 models with triangle counts and GLB download; source is Poly Haven). Examples: Sofa 01 (4,101 tris, 0.5 MB GLB), Sofa 03 (8,004 tris), Modern Arm Chair 01 (8,916 tris), Gothic Cabinet 01 (12,170 tris, 1.0 MB), Round Wooden Table 01 (8,640 tris), Gothic Bed 01 (18,745 tris), Vintage Cabinet 01 (61,096 tris — **too heavy, decimate or skip**). Individual pages: https://www.mixos.io/free-models/furniture/Sofa_01, https://www.mixos.io/free-models/furniture/GothicCabinet_01, https://www.mixos.io/free-models/furniture/sofa_03, https://www.mixos.io/free-models/furniture/ClassicConsole_01. Poly Haven originals come as .tar with 1K/2K/4K/8K texture tiers — **always take the 1K tier for the phone** (e.g. Side Table 01 1K = 499 KB vs 8K = 23.1 MB). Model pages (CC0): https://3dcghub.com/cc0/3d-models/polyhaven-side-table-01/, https://3dcghub.com/cc0/3d-models/polyhaven-mid-century-lounge-chair/, https://3dcghub.com/cc0/3d-models/polyhaven-ottoman-01/, https://3dstuff.at/3d-models/metal_stool_02.html.
- **Catch (Mixos):** Mixos requires a free account and limits free downloads to 20/day. Download from **Poly Haven directly** instead (no account, CC0, direct .tar download) — use Mixos only as the catalogue with triangle counts.
- **BlenderKit (48,000+ free assets)** — https://www.blenderkit.com/ — free models/materials/HDRIs, **Royalty-Free and CC0** licences, usable in commercial projects. ~17,000 free 3D models. Strengths: hard-surface assets, plants, furniture. Search inside Blender via the BlenderKit add-on (drag-and-drop), or browse online. Example free furniture: Kitchen Furniture (BlenderKit, 4K, BLEND+GLB), Modern Kitchen Furniture Set Minimalist (2K), Small kitchen furniture set (4K), Bathroom Furniture Set (2K) — all listed on https://3d.shep.bot/assets/free-furniture-3d-models. Individual: https://www.blenderkit.com/asset-gallery-detail/3227d687-10ee-406d-9571-942af2946e2c/ (Net Chair), https://www.blenderkit.com/asset-gallery-detail/c3050329-fa54-466b-8dac-6370251c887f/ (Orione Large table), https://www.blenderkit.com/asset-gallery-detail/d413043f-8fef-49bf-9747-09554e8595b1/ (Coffee Table). Overview: https://www.cgchannel.com/2025/09/get-over-48000-free-3d-models-materials-and-hdris-from-blenderkit/. **Catch:** download needs the Blender add-on or the website "Get this" flow; some assets are paid (marked $ / Full Plan); free assets are RF or CC0 — check the licence field per asset; .blend files may be saved in Blender 5.x (won't open in 4.0.2 — export GLB from the add-on instead).

### 3.3 More free furniture packs (itch.io + old web)

- **Avramania — Interiors & Furniture** — https://avramania.itch.io/interiors-furniture — 82 low-poly medieval furniture models, **25 free under CC0** (table, chair, bench, bed, chest with opening lid, cushion, rug, curtain, painting, plant, shelf, candle, lantern, wall torch, flames, cauldron, pot crane, pot, woodpile, anvil, workbench, altar, pew). Real-world scale (seat 45 cm, table 76 cm), one 256×256 palette texture for the whole library, GLB + FBX, Godot 4 tested by the author. Full 82 = paid royalty-free.
- **SynofPlay — Low Poly Home Set (Living + Home Office)** — https://synofplay.itch.io/low-poly-home-set-living-and-home-office — **80+ modern furniture models, free, CC0** (no attribution required). Sofas, chairs, desks, shelves, tables, lamps, monitors, books, walls, windows. .blend pack + Unity pack + demo scene (furnished living room + office). 100–400 tris per item. **Catch:** licence forbids redistributing/reselling the pack itself (fine — we ship it inside the game, not as a pack).
- **Elegant Crow — Retro Modular House Pack** — https://elegantcrow.itch.io/retro-modular-house-pack — **170+ models, FREE, CC0**. Walls, doors, windows, roofs and more. Textures from AmbientCG (CC0).
- **Left It Running — Low-Poly Cozy Christmas Interior Kit** — https://leftitrunning.itch.io/cozy-christmas-interior-kit — **32 models, CC0**, GLB/FBX/OBJ/.blend. Modular walls (2 m snap), fireplace, sofa, armchairs, piano, coffee table, lamps, rug — a complete room kit in one palette. Same shop has free town kits (Rainy Night Town 33 models, Viking Village 30, Frontier Town 38, Lakeside Campsite 34). AI-built (Claude + Blender Python), human-reviewed.
- **Lowbit Lab — PSX 90s House (free sampler)** — https://lowbitlab.itch.io/free-psx-90s-house-sampler — 5 free props: **CRT TV** (118 tris — the destructible TV!), rotary phone, cereal box, soda can, teddy bear. Full 90-model pack (living room, kitchen, bedroom, bathroom, laundry, modular walls/doors/stairs/floors) $2.99–$5.99. GLB + PNG textures, real-world scale, Godot-ready. **The CRT TV is the single best "TV that explodes" asset in the free world.**
- **Vinish.dev — 12 free low-poly furniture models** — https://vinish.dev/free-3d-models/low-poly-furniture — **CC-BY 4.0** (credit required — add "vinish.dev" to credits). Sofa, armchair, double bed, dining set, coffee table, bookshelf, wardrobe, desk+chair, floor lamp, TV cabinet, bedside table, **kitchen unit with sink and hob**. 160–2,046 tris, GLB/glTF/OBJ/STL, flat colours (easy recolour), real-world metres.
- **Surprise Development — Indoor Furniture Pack** — https://surprise-development.itch.io/indoor-furniture-pack — 1,000 stylised low-poly furniture models in 20 categories; **first 50 (chairs & stools) free as GLB**, full pack $9.90. LOD0/LOD1/LOD2 included per model (avg ~2,100 / ~1,260 / ~730 tris). Royalty-free.
- **Low Poly Interior Pack (Midnight Misfit Studio)** — https://itch.io/devlog/1768070/furnish-a-reading-nook-four-interior-sets-one-palette.amp — 119 models in 4 sets (furniture 28, books 30, desk props 33, wall decor + lights 28), one flat-colour palette; **25-model free starter set**.
- **erenkatsukagi — 86 free low-poly furniture models (CC0)** — https://www.blender3darchitect.com/furniture-models/86-free-low-poly-furniture-models-in-cc0/ — sofa, treadmill, chairs, desk with computer, oven, bathtub, bed, cabinets, gardening. Blend/FBX/OBJ. Originally posted on Reddit. Same author/article notes another collection of 120 free low-poly furniture models.
- **3TD Furniture Pack** — OpenGameArt (in the §2.5 collections). **CC0.**
- **Quaternius Ultimate Furniture Pack** — https://quaternius.com/packs/ultimatefurniture.html — 20 models, CC0, FBX/OBJ/Blend.
- **Quaternius Fantasy Props MegaKit** — https://tmhsdigital.github.io/Free-Game-Dev-Assets/entry/quaternius-fantasy-props-megakit/ — 200+ CC0 props: furniture, weapons, tools, market stalls, potions, low-poly + shared textures. FBX/glTF/Blend/OBJ.
- **KID ROOM FURNITURE SET 1** — Gazebo Fuel, **CC-BY-4.0**, listed on https://3d.shep.bot/assets/free-furniture-3d-models.
- **Aggregator (search across 28 sites at once):** https://3d.shep.bot/assets/free-furniture-3d-models and https://3d.shep.bot/assets/free-house-3d-models and https://3d.shep.bot/assets — live search of Poly Haven, BlenderKit, Kenney, Quaternius, itch.io, OpenGameArt with licence shown per card. Use this first when a specific prop is missing.

### 3.4 What is NOT in any free pack (build it in Blender — small, scripted)

- **Majlis seating (Arabic floor seating):** no free pack has a proper majlis. Build once in Blender: low platform + floor cushions + back cushions + rug + low table + dallah (coffee pot) + small cups. ~6 primitives, one palette. This is the game's signature room — it must be original, not a Western sofa.
- **Dallah / Arabic coffee pot, oud (incense burner), mashrabiya lattice screen:** small original props, Blender script, reuse across houses.
- **Camel saddle / stable tack:** the 3DAssets stables pack (§7.3) has 20 tack props — use those.
- **Kitchen (modern Gulf):** BlenderKit free kitchen sets (§3.2) cover this; add a gas cylinder + stove as original props.

---

## 4. Interior lighting (Godot 4.7 — the techniques that make rooms look real)

Sources: https://github.com/xyrces/godot-ecs-gamedev-playbook/blob/HEAD/skills/3d_lighting_and_environment/SKILL.md, https://github.com/bgrenat/godot-game-dev-studio/blob/HEAD/skills/godot-3d-lighting/SKILL.md, https://github.com/Ericdataplus/godot-4-ultimate-documentation/blob/main/08-3d-rendering.md, https://sourceweft.com/skills/gh-scenario-labs-skills-scenario-godot-rendering-lighting-skills-game-engines-godot-scenario-godot-rendering-lighting-e86ec790bf184fdc, https://calculator-toolbox.com/apps/learn/godot/materials-lighting/

| Technique | When | Cost | Notes for Desert Storm |
|---|---|---|---|
| **LightmapGI (baked)** | Static house interiors — the best quality, cheapest at runtime | Bake time in editor; needs UV2 on meshes | **Use for all house interiors.** Highest quality, works on Mobile/Compatibility renderers. Meshes need UV2 (enable Light Baking in import settings) and GI_MODE_STATIC. Use the denoiser (OIDN/JNLM). |
| **VoxelGI** | Indoor rooms where lights move (lamps switching, muzzle flash) | Medium | One VoxelGI node per house, extents = house bounds. **Never use without setting extents** (tanks performance). Never with paper-thin walls. |
| **SDFGI** | Open world outdoors | High GPU, Forward+ only | Use for the outdoor world. **Never use SDFGI + VoxelGI together.** Never trust SDFGI on frame one (it converges). **Never use real-time SDFGI on Mobile/Compatibility** — use LightmapGI + probes there. |
| **LightmapProbe** | Dynamic objects (players, bots) inside baked interiors | Low | Grid of probes through each house so characters pick up the baked bounce light. |
| **ReflectionProbe** | Floors, TVs, windows | Low–medium | One per hero room. |
| **OmniLight3D / SpotLight3D (lamps)** | Every lamp, TV glow, kitchen light | Shadow only where needed | Turn `shadow_enabled` on only for lights that need it — shadows are the biggest frame cost. Set `light_bake_mode` correctly (Static for baked lamps, Dynamic for muzzle/explosion lights). |
| **AreaLight3D (Godot 4.7 NEW)** | Window light, TV screens, glowing panels | Low | Rectangular area light with soft shadows — prefer over emissive-material + GI workarounds for windows and TV screens. |
| **Volumetric fog + light shafts** | Windows, doorways, dust in sunbeams | Medium | Fog volume through windows + dust particles = the "cinematic interior" look for almost free. |
| **Tonemapper** | Whole game | — | AgX (lowest p95, no clipping, keeps orange emitters orange) or ACES. Always set explicitly — a new Environment is Linear. |
| **Fake window interiors** | City buildings that are NOT enterable | ~Free | Quaternius Downtown MegaKit Source version ships a fake window-interior shader (lit room texture behind glass). **Copy the technique, not the asset:** emissive room texture + parallax offset behind window glass. Every non-enterable building gets this — the city reads as alive at zero interior cost. |
| **Interior HDRIs (reference/lighting)** | Baking reference, menu backgrounds | — | Free indoor HDRIs (rooms, halls, lounges) listed on https://3d.shep.bot/assets — use as lighting reference and for LightmapGI environment, not shipped in the APK. |

**Interior lighting recipe per house (Desert Storm standard):**
1. LightmapGI baked for walls/floors/furniture (static).
2. One OmniLight3D per lamp (no shadow except the main room lamp), warm colour (1.0, 0.82, 0.6), range = room size.
3. SpotLight3D or AreaLight3D at each window, cool daylight, low energy — the sun coming in.
4. TV = emissive screen + AreaLight3D (flickers subtly) + point light when it explodes.
5. Volumetric fog shaft at the main window + dust motes (GPUParticles3D, 20 particles, slow).
6. LightmapProbe grid at 1.5 m height so the player/bots are lit correctly inside.

---

## 5. Procedural house generation & Godot tools

### 5.1 Roommate — procedural 3D level builder (MPL-2.0, Godot Asset Library)

- **GitHub:** https://github.com/hoork/roommate — **MPL-2.0**. Godot 4 editor plugin. Docs: https://deepwiki.com/hoork/roommate, install: https://deepwiki.com/hoork/roommate/2.1-installation-and-setup. Asset Library listing: search "Roommate" in the AssetLib tab (listed under #level: https://store.godotengine.org/search/?url_changed=true&query=%23level).
- **What it does:** define rooms as area nodes (like CSG boxes), apply rule-based styles (CSS/SQL-inspired), one click generates **meshes + collision + navigation mesh + instantiated scenes** (furniture from your packs). Purpose-built for indoors. RoommateRoot → RoommateSpace (room interiors) / RoommateOblique (slopes/roofs) / RoommateOutOfBounds (solid walls). Exports editable native Godot scenes.
- **Use for Desert Storm:** the house generator. Define room templates (majlis, living room, kitchen, bedroom, bathroom, garage, stable) as Roommate spaces; the generator assembles a unique floor plan per house seed, then instantiates furniture scenes from §3 into the rooms. **This is the "every house its own design" machine.**
- **Catch:** authoring tool, not a content kit — furniture/art/lighting are separate work. MPL-2.0 licence (file-level copyleft — keep the addon's licence file, no problem for a game).

### 5.2 Atrium — procedural 3D room & dungeon authoring (MIT, Godot 4.7.2-tested)

- **Repo:** Dragonboon/Atrium — catalogue page http://reporank.net/en/repo/dragonboon-atrium.html — **MIT**, GDScript, 89 stars. README specifies **Godot 4.7.2 stable** for its checks.
- **What it does:** generates seeded dungeons and **house blockouts with semantic rooms (kitchen, bedroom, bathroom, storage)**, 2–8 floors connected by an enclosed switchback stair wing, editable room blueprints with openings/materials/geometry validation, exports editable native Godot scenes with meshes, markers, static bodies and collision shapes.
- **Use for Desert Storm:** multi-floor villas (the 3-floor family villa!). Atrium builds the shell + stairs; Roommate or hand-placement furnishes it.
- **Catch:** blockouts only — no furniture, no art. Multi-floor layouts use cardinal floors + one stair-wing design.

### 5.3 Floor Generator — seeded room-based floors (Godot 4.7.2-tested)

- **Itch:** https://wupss.itch.io/floor-generator — pure GDScript, no dependencies. Builds a floor plan from a seed (grid 5×5 to 25×25), rooms with doors mid-side, boss/treasure/shop rooms on dead ends, ASCII room templates in JSON, GridMap 3D instancer + minimap control. **Tested on Godot 4.7.2 headless: 10,000-seed campaign, zero disconnected floors, zero crashes.** 90 headless tests, exit code 0.
- **Use for Desert Storm:** the floor-plan *data* layer — generate the plan, then build walls/floors from it with your own renderer. Honest limit (author's own): it generates the plan and assigns templates; enemies, items, doors, art are yours.

### 5.4 ManiaMap.Godot — room-template layout generation

- **Docs:** https://mpewsey.github.io/ManiaMap.Godot/md_pages_layout_generation_instructions.html — procedural arrangement of rooms from user-defined room templates (RoomNode3D), door connections, layout graphs, generation pipelines. **Use for:** the town-level layout — place house room-templates on the map and generate the town's room graph.

### 5.5 Awesome-Godot (the index that lists all of the above)

- https://github.com/godotengine/awesome-godot — curated free/libre Godot list; Roommate, Material Maker (procedural PBR materials — use for wall/floor/sand materials), ProtonGraph (procedural 3D generation). Raw README: https://raw.githubusercontent.com/Calinou/awesome-godot/master/README.md.

---

## 6. Destructible interiors

### 6.1 The honest state of Godot destruction (2026)

There is **no built-in** destructible system in Godot 4.7 (the `DestructibleArea3D` core node is only a proposal: https://github.com/godotengine/godot-proposals/issues/14021 — "creating realistic destruction in Godot 4 is currently complex and costly"). Everything below is an addon or a hand-built pattern. That is fine — BF6 and CoD also use hand-built patterns (see §8), not a magic engine feature.

### 6.2 Free / open-source destruction for Godot 4 (3D)

| Tool | URL | License | What it does | Catch |
|---|---|---|---|---|
| **VoronoiShatter** | https://deepwiki.com/robertvaradan/voronoishatter (GitHub: robertvaradan/voronoishatter) | Open source (check repo LICENSE) | **Runtime Voronoi fracture of 3D meshes in pure GDScript.** Editor node + GDScript API (`VoronoiWorker`/`VoronoiGenerator`) + C# adapters. Pipeline: point sampling → Delaunay tetrahedralisation (`Geometry3D.tetrahedralize_delaunay()`) → Voronoi cells → CSG clipping. Fragments become RigidBody3D with exact convex hulls. Texture3D control of fracture density. | Runtime fracture is CPU-heavy — budget it (fracture furniture/TVs, not whole houses at runtime). Pre-bake fractures in the editor for hero pieces. |
| **Godot Destruction Plugin (Jummit)** | https://github.com/Jummit/godot-destruction-plugin | Open source (see repo) | Pure GDScript. Replaces an intact mesh with a **pre-broken ("segmented") version** at destruction; each fragment becomes a rigid body. The simple half of a Blender→Godot destruction pipeline. Latest release v7.2 (2024-06-23); Asset Library holds the Godot 3 version — **install from GitHub releases for Godot 4**. | Needs pre-broken pieces — fracture the mesh in Blender first (Blender Cell Fracture). "Only tested in very small scenes" (author). Catalogue: https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/godot-destruction-plugin.md |
| **Destructibles CSharp** | http://reporank.net/en/repo/zachar3-destructibles-csharp.html (GitHub: ZachAR3/Destructibles-CSharp) | **MIT**, 64 stars | C# addon: **runtime mesh fracture, pre-baked shards, physics debris, partial cuts**, destructible 3D objects. Fracture patterns, noise types, shard quantity, seeds, interior roughness in the demo. Trigger from GDScript with `Destroy`/`Hit`; signals on completion. Shards are rigid bodies with mesh + collision. | **C#/.NET required** — Desert Storm is GDScript-only, so this is a reference/pattern, not a drop-in. Use its design (shard budgets, main-thread queue) in the GDScript implementation. |
| **Blender Cell Fracture** | (Blender built-in add-on — enable in Preferences) | Blender GPL | Fractures a mesh into shards in Blender; export intact + segmented versions; pair with Jummit's plugin. **This is the standard pipeline.** | Editor-time work per asset. Do it once per furniture archetype (chair, table, TV, shelf, door). |
| **Godot Destruction Core (Lite)** | https://huginhelm.itch.io/godot-destruction-core — Lite free on GitHub: https://github.com/openclawaimac/godot-destruction-core-lite | **Lite: MIT (free)**; Pro: commercial EULA, €16 | Deterministic **2D** destruction: destructible cell terrain, structural collapse, chain reactions, fire spread. Pure GDScript, 142 tests. | **2D only** — NOT usable for the 3D game. Listed so nobody wastes time on it; its collapse/fire-spread *design* (support checks, crush damage, chain reactions) ports to 3D as a pattern. |
| **Pixel Destructible FX Vol.1/Vol.2** | https://yuzukikaku.itch.io/pixel-destructible-fx-vol1, https://yuzukikaku.itch.io/pixel-destructible-fx-vol2 | Free sampler; full pack paid | 40–42 animated pixel-art breakables (crates, barrels, pots, rocks, **glass panes**, doors, walls, bridges) with crack stages, break, remains, debris, dust, loot glow. Godot 4 addon, tested in **Godot 4.7**. | **2D pixel art** — not usable as 3D models. But the *system design* is the best free reference for crack-stage state machines: crack stage → break → remains + debris list + dust + loot. Copy the state machine into 3D. |

### 6.3 Paid (flagged — do NOT buy without the user's approval)

- **ShatterKit** — https://indiedevwilliam.itch.io/shatterkit — **$19.99**, Godot 4.7+, pure GDScript. Seeded Voronoi fracture, progressive damage (dust → dents → carved holes → full shatter), structural collapse, 48 physics chunks + 2048-shard MultiMesh cosmetic pool (mobile-budgeted), deterministic (replay/netcode-safe), Blender Cell Fracture bridge, headless acceptance suites. **The best Godot 4 destruction kit found. Flag: paid.** If the user approves $19.99, this replaces the hand-built Voronoi work.

### 6.4 The Desert Storm destruction pattern (hand-built, free, proven pieces)

Build this from the free pieces above — no purchase needed:

1. **Health tiers per material** (copy CoD MW's material language, §8.2): drywall/wood = breakable by bullets; brick/concrete = bulletproof but breakable by explosives; glass = shatters on touch; metal = dent only.
2. **Crack-stage state machine** (copy Pixel Destructible FX): every destructible has `hp → crack_stage (0–3) → break → remains + debris`. Swap the mesh/material per stage (crack decal texture on stage 1–2; broken mesh on break).
3. **Pre-fractured hero pieces:** in Blender Cell Fracture, fracture ONE chair, ONE table, ONE TV, ONE shelf, ONE door, ONE wall panel. Export intact + segmented. Jummit's plugin (or 20 lines of GDScript: `hide intact → instance shards as RigidBody3D with impulse`) does the swap.
4. **Runtime fracture for the rest:** VoronoiShatter for anything not pre-fractured (walls hit by rockets). Budget: max 48 physics chunks alive (ShatterKit's mobile budget — copy it), rest as MultiMesh cosmetic shards that fade.
5. **Debris rules (copy BF6):** rubble stays and becomes cover; dust cloud + sound per material (wood splinter, glass tinkle, plaster thud); fire spreads only on wood/fabric (not on concrete).
6. **TV explosion:** CRT TV (Lowbit Lab, §3.3) + glass-shatter particles + screen flash (AreaLight3D spike) + electric crackle sound. The TV is the signature destructible — it must feel great.
7. **Structural collapse (simple version):** each house has a support graph (walls → roof). If ≥50% of ground-floor load-bearing walls are destroyed, the roof collapses as pre-fractured slabs + dust. No full physics sim needed — scripted collapse with debris is what ships on mobile.

---

## 7. Cities & towns

### 7.1 Town layout (use the kits, don't hand-place)

- **Kenney City Kits + Roads** (§2.1): suburban houses + commercial + roads + street furniture = a complete town in one afternoon. Roads kit has 90 pieces (straights, curves, T-junctions, crossroads, crosswalks, parking lots, bridges).
- **Quaternius Downtown City MegaKit** (§2.2): the downtown district (315 pieces, 7 example buildings).
- **Low Poly City Kit** (§2.3): 129 GLB models incl. modular road/terrain tiles (2×2 grid) — the fastest town blockout.
- **Town layout references (how real games lay out towns):** main street + market square + residential ring + industrial edge + gas station on the highway + farm/stable on the outskirts. PUBG's Erangel/Miramar and GTA's towns all follow this. Put loot density highest in the market + gas station + garages (players fight over them), lowest in pure residential.

### 7.2 Points of interest for Dust Valley (each with a source above)

| POI | Source | Notes |
|---|---|---|
| Family villa (3 floors, hero house) | Atrium multi-floor shell (§5.2) + Quaternius/Kenney interior (§3) + majlis (§3.4) | The Hilal family home. Majlis + living room + kitchen + 2 bedrooms + bathroom + garage. |
| Majlis (standalone) | Modular Survival Base Builder walls (§2.4) + majlis props (§3.4) | Floor seating, rugs, dallah, low tables. |
| Market / souk | Kenney Commercial + Quaternius Fantasy Props market stalls + 3DAssets desert ground modules | Stalls, awnings, crates, rugs. |
| Gas station | **BlendSwap Low Poly Gas Station** — https://blendswap.com/blend/18287 — **CC0**, Blender 2.7x, 94.9 KB, 539 downloads. Also CGTrader free gas station (FBX, CGT-checked): https://www.cgtrader.com/free-3d-models/architectural/architectural-street/gas-station-8a3fbd6f-531b-42f1-b049-def8d418f9cb — **check licence on the page before use** (CGTrader free ≠ CC0). | Pumps, canopy, kiosk. Explosive — the fun POI. |
| Garage / workshop | Kenney Industrial + car props | Tools, tyres, workbench, fuel drums. |
| Camel stable | **Horse Stables and Equestrian Yard (3DAssets.dev)** — https://3dassets.dev/packs/equestrian-yard-and-stables — **CC0, 107 GLB models, 5.2 MB**. 8 horse studies (standing/grazing/trotting/rearing + pony/draft/foal/donkey) in 4 coat colours, modular stable bays on a 3.6 m grid, covered aisles, paddock/arena fencing, show-jump course (12 pieces), 20 tack/care props, yard vehicles. Manifest: https://3dassets.dev/api/v1/packs/equestrian-yard-and-stables. Starter: https://cdn.3dassets.dev/assets/23846/v1/model.glb. **This is the Hilal stable.** Also: Open Stable (polyfork, CC-BY 4.0): https://polyfork.dev/asset/open-stable-dbf2d5 (1,754 tris, GLB: https://polyfork.dev/cdn/open-stable-dbf2d5.glb). | Horses are static (no rigs/animation) — use as the stable's animals; the hero camel Hilal is a separate rigged model. |
| Warehouse / market hall | Kenney Commercial + Quaternius Modular Buildings | Storage hall + market stalls, crates, shelves. |
| Ruins | Quaternius Modular Ruins + rubble finishes (§2.7) | War-torn district. |
| Construction site | 3D House Construction Site, OpenGameArt (§2.7) | Half-built walls, scaffolding, crane props. |
| Racetrack (Al Marmoom) | Kenney Roads (straights/curves) + fencing + grandstand from Modular Buildings | Dirt oval, fences, flags, announcer box. |

### 7.3 Streets & dressing

- Kenney City Kit (Roads): 90 pieces — roads, sidewalks, signs, traffic lights, dumpsters, street lamps, electricity poles.
- Poly Haven urban extras (CC0, 2K max): street lamp https://polyhaven.com/a/street_lamp_01, painted wooden bench https://polyhaven.com/a/painted_wooden_bench (proven in Godot by metro-ops-3d).
- Quaternius Public Transport Pack: https://quaternius.com/packs/publictransport.html (CC0, Drive download) — bus stops, benches.
- Quaternius Cars Pack: https://quaternius.itch.io/lowpoly-cars (CC0, $0).

### 7.4 Proof that this stack works in Godot (the reference project)

**metro-ops-3d** — https://github.com/aloshi999/metro-ops-3d/blob/HEAD/assets/city/district_downtown/PACK.md — a Godot project that shipped exactly this combination (Quaternius Downtown MegaKit + Ultimate House Interior + Kenney City Kits + Poly Haven extras) with measured on-disk numbers and instance rules. **Verified by opening the page 2026-12-02.** If the team follows its PACK.md rules (shared materials, manifest, no per-lot copies, GLB via Releases/LFS), the town will import and run.

---

## 8. How BF6 / CoD MW / GTA VI build interiors & cities — and the free Godot equivalent

### 8.1 GTA VI — hand-crafted rooms, architect-led layouts (Rockstar, 2026 interviews)

- **Source:** https://finalweapon.net/2026/11/25/gta-6-interview-rockstar-games-world-design-music-combat/ (Rockstar launch interview, 2026-11-25), https://gamingbolt.com/inside-gta-6-how-rockstar-made-the-game-of-the-generation (GamingBolt, incl. quotes from Rockstar), https://mobidevices.com/en/rockstar-gta-6-manually-created, http://vgtimes.com/gaming-news/176079-gta-6-took-months-to-animate-characters-opening-doors-with-full-hands.html.
- **What they do:** every room is **manually created** — a specific developer owns each room, decides who lives there, where they sit, what they drink, what surrounds them. Layouts and sketch models are done by **trained architects**; set dressing by people with **interior-design and product-design backgrounds**; concept artists paint it up. Details most players never notice: marks left by objects on tables, photos on walls depicting the people in the room, tattoos preserved, family members in the photos. Reference trips to Florida with locals. 600,000+ animations. Interiors are "an extension and extrapolation" of previous games, not a new system.
- **Free Godot equivalent:** (1) **Room templates with a "story" field** — every house archetype gets a one-line inhabitant story ("retired racer, lives alone, trophies on the shelf") and the dressing follows it (trophies, not generic props). (2) **Architect-led blockouts** — Atrium/Roommate floor plans drawn with real dimensions (door 2.05 m, room 3×4 m minimum, corridor 1.2 m), not random boxes. (3) **Lived-in dressing rules** (§9.3): objects leave marks (rug under table, cup ring on wood, photo frames with faces, clothes on chairs). (4) **Hand-place hero rooms, generate filler rooms** — the villa/majlis/market are hand-dressed; the 40 filler houses use seeded Roommate layouts + furniture pools.

### 8.2 Call of Duty: Modern Warfare — bullet penetration & material language

- **Sources:** https://www.pcgamesn.com/call-of-duty-modern-warfare/bullet-penetration (Infinity Ward interview, 2019), https://www.joshh3d.com/call-of-duty-modern-warfare-singleplayer (environment artist Josh H — Piccadilly 1:1 recreation, **Clean House** townhouse set-dressed as "a quite familiar home", **The Embassy** level "all about destruction… the inner workings of architectural details through breaking things apart", **Hometown** photoscanned busted concrete), https://store.steampowered.com/news/posts/?feed=eurogamer&appids=10180&enddate=1596621445 (Eurogamer/Digital Foundry on the IW8 engine: PBR materials, volumetrics on every light, hybrid tile-based streaming, 60 fps).
- **What they do:** (1) **Material-based bullet penetration** — every gun has a penetration value; flimsy materials (cardboard, hollow wood-veneer doors) break through, brick/solid wood don't. (2) **A visual language for destructible doors** — players can tell at a glance which doors break and which don't (colour/wear cue). (3) **Levels as movie sets** — environment art = set dressing a familiar home, then destroying it. (4) **Photoscanned destruction** — real busted concrete scanned for close-ups.
- **Free Godot equivalent:** (1) **Material table** — every wall/furniture material gets `penetration_class` (0 = stops bullets, 1 = bullets pass with damage falloff, 2 = breaks). Implement in the shooting raycast: check material, reduce damage, continue the ray. (2) **Visual language** — destructible doors are a distinct colour/wear (e.g. pale wood + scratches); indestructible doors are dark metal. Teach it once in the tutorial house. (3) **Set-dress then destroy** — build the hero rooms furnished first, then define the destruction states (see §6.4).

### 8.3 Battlefield 6 — Tactical Destruction (Frostbite)

- **Sources:** https://www.ea.com/news/how-battlefield-6-redefined-destruction (EA/DICE, 2025-11-10 — "the most advanced destruction system in the franchise's history"; "we wanted the players to create a war-torn battlefield, not a moon landscape… the result of destruction should stay, creating interesting ruins and level-designed debris piles that reshape the player space"; "chaos agents" — players and assets affect the destruction systems), https://www.gamingbible.com/features/battlefield-6-campaign-developer-interview-839897-20251016 (DICE/Criterion interview: destruction is "one of the pillars of the series", "destruction is almost another character"), https://www.tweaktown.com/news/107400/battlefield-6s-technical-director-tells-us-why-frostbite-is-the-perfect-engine-for-the-game/index.html (Frostbite technical director Christian Buhl), https://infinitestart.com/2025/04/dice-shares-early-look-on-battlefield-6s-destructible-environments/ (rubble stays and becomes cover — "a colossal technical feat"), https://www.pcguide.com/news/battlefield-6-producers-explain-why-theyre-sticking-with-frostbite-instead-of-something-generic-like-unreal-engine/ ("this kind of destruction… isn't possible in a generic engine"), https://dev.to/wlz/why-battlefield-6-bet-on-frostbite-the-difficult-house-engine-behind-7-million-copies-in-3-days-3n51 (Frostbite history: Destruction 1.0 Bad Company 2008 → 3.0 BF3 2011 → Levolution BF4 2013 → Tactical Destruction BF6; 7M copies in 3 days; budget $400M+), Digital Foundry analysis via https://ixbt.games/en/news/2025/10/10/battlefield-6-vyzala-maksimum-iz-ps5-razbor-ot-digital-foundry.html (PS5: 60 fps, dynamic ~1440p, FSR, destruction + particles + dynamic debris; no ray tracing) and https://www.windowscentral.com/gaming/battlefield-6-runs-shockingly-well-on-xbox-series-s (Series S 60 fps, 1080p, memory re-engineering made "the whole game better").
- **What they do:** (1) **Tactical Destruction** — destruction is gameplay: blow holes in walls for new paths, collapse buildings to kill squads, reshape the battlefield. (2) **Rubble persists and becomes cover.** (3) **Systemic + controlled** — "a war-torn battlefield, not a moon landscape": destruction is authored per-material with limits, not total procedural chaos. (4) **Audio sells it** — HDR audio, rubble sounds different per material. (5) **Optimisation is a feature** — the Series S memory work improved the whole game.
- **Free Godot equivalent:** (1) **Authored destruction per house** — each wall/furniture piece has a destruction state designed in advance (§6.4), not random. (2) **Persistent rubble** — debris stays as StaticBody3D cover (with a cap: oldest rubble fades after N minutes). (3) **Material audio** — one impact sound per material (wood/glass/plaster/metal), pitched randomly. (4) **Mobile-first budgets** — 48 physics chunks max, MultiMesh cosmetic shards, LOD on rubble (copy ShatterKit's budgets, §6.3).

### 8.4 The honest gap (say it plainly)

BF6 cost $400M+ with five studios and 17 years of Frostbite destruction tuning. GTA VI has 600,000+ animations and architects on staff. **Desert Storm cannot match their headcount or budget.** What it CAN match, with the free stack in this file: the *techniques* — material-based penetration, authored destruction states, persistent rubble, architect-dimensioned floor plans, story-driven room dressing, fake window interiors, baked GI interiors. The gap is scale and hand-crafted detail per room, not the absence of a technique. Say so in the README; never claim parity, prove the techniques instead.

---

## 9. Desert Storm house-archetype design spec (build this)

Twelve archetypes. Each: distinct footprint, distinct roof, distinct interior layout, distinct dressing story, distinct loot. No two houses share a floor plan.

| # | Archetype | Footprint / floors | Roof | Interior (rooms) | Dressing story | Loot bias |
|---|---|---|---|---|---|---|
| H1 | **Family villa (hero, 3 floors)** | 12×10 m, 3 floors + garage | Flat + parapet + dome accent | Majlis, living room, kitchen, 2 bedrooms, bathroom, garage, roof terrace | Retired camel racer (Malik's house) — trophies, photos, old racing gear | Rifle, medkit, photos (story) |
| H2 | **Modern villa** | 10×8 m, 2 floors | Flat, glass front | Living room, kitchen, bedroom, bathroom, balcony | Young family — toys, laptop, plants | SMG, ammo, armour |
| H3 | **Majlis house** | 8×8 m, 1 floor | Flat + wind tower | Big majlis, small kitchen, bedroom | Elder host — cushions, dallah | Shotgun, money |
| H4 | **Farmhouse** | 9×7 m, 1 floor + loft | Pitched, corrugated | Kitchen, bedroom, storage, animal pen | Farmer — tools, feed sacks, boots | Rifle, grenades |
| H5 | **Mud-brick house** | 7×6 m, 1 floor | Flat mud + beams | One big room + kitchen corner | Old desert dwelling — mats, clay pots, lantern | Pistol, water |
| H6 | **Shop / market stall** | 6×5 m, 1 floor | Awning + flat | Shop floor, back storage | Merchant — shelves of goods, scale, till | Money, pistol, ammo |
| H7 | **Gas station kiosk** | 5×4 m + canopy | Flat canopy | Kiosk, storage, toilet | Attendant — snacks, till, radio | Money, SMG |
| H8 | **Garage / workshop** | 8×6 m, 1 floor | Pitched metal | Workshop, office corner | Mechanic — tools, tyres, oil drums | Grenades, armour, fuel |
| H9 | **Stable** | 12×6 m, 1 floor | Mono-pitch | Stalls ×4, tack room, feed store | Camel stable (Hilal) — saddles, bridles, feed | Rifle, medkit |
| H10 | **Warehouse / market hall** | 15×12 m hall | Flat + skylights | Storage hall, market stalls, office | Merchant stores — crates, shelves, goods | Medkit, money |
| H11 | **Ruin** | 8×8 m, broken walls | Collapsed | Exposed rooms, rubble | Destroyed house — charred furniture, rubble | Ammo, grenades (scavenged) |
| H12 | **Construction site house** | 9×7 m, half-built | Open / scaffolding | Half walls, material piles | Unfinished villa — cement bags, scaffolding, tools | Rifle, armour |

**Floor-plan rules (architect dimensions, from §8.1):** door 2.05 m high × 0.9 m wide; corridor ≥1.2 m; living room ≥3×4 m; bedroom ≥3×3 m; kitchen ≥2.5×3 m; ceiling 3.0 m (ground), 2.8 m (upper). Stairs: switchback, 1.0 m wide, per Atrium (§5.2). Every room has ≥1 window (light + escape route) and ≥2 loot spawns.

**Dressing rules (lived-in, from GTA VI §8.1):**
- Every room has a "story object": the thing that says who lives here (trophy, toy, tool, photo).
- Objects leave marks: rug under the table, cup on the side table, shoes by the door, clothes on a chair.
- Photos on walls: use the game's own character renders (no real people).
- Clutter budget: 5–8 small props per room (books, cups, boxes, plants) from the §3 packs — cheap, high impact.
- No empty rooms. Ever. An empty room is a bug.

**Loot placement:** weapon on the table/bed (visible), ammo in drawers/shelves (search), medkit in bathroom/kitchen, money in till/donation box/drawer, armour in bedroom wardrobe, grenades in garage/workshop. Never put the best loot in the open — put it behind a destructible (break the shelf, find the stash).

---

## 10. Destructible-interior system design (Desert Storm spec)

**Damage model (per object):**
- `hp` (wood 30, plaster/drywall 40, glass 5, brick 150, concrete 300, metal 200, TV 15, furniture 25–50).
- `penetration_class`: 0 stops bullets / 1 bullets pass with −40% damage / 2 breaks on bullet impact.
- `crack_stages`: 0 intact → 1 cracked (decal) → 2 heavily cracked → 3 broken (swap mesh + spawn debris + dust + sound).
- `remains`: broken state mesh (rubble pile, shattered frame, bent shelf).
- `debris`: 4–12 RigidBody3D shards (pre-fractured where possible, VoronoiShatter at runtime otherwise), lifetime 60 s, then fade; rubble persists as StaticBody3D cover.
- `loot_on_break`: some furniture hides loot (shelf → ammo, drawer → money, TV → nothing, it's a trap — it explodes).

**Destruction triggers:** bullets (per material), grenades/rockets (radius + falloff), melee (wood/glass only), vehicle impact (walls/fences), fire (wood/fabric spread, §6.4.5).

**Structural collapse (per house):** support graph — ground-floor load-bearing walls (marked in the archetype data) → roof/floor above. If ≥50% of a floor's supports are destroyed → scripted collapse: roof slabs fall as pre-fractured pieces + dust cloud + sound. Roof collapse kills/blocks — telegraphed by creaking sounds + dust falling first (fairness).

**Performance budgets (mobile):** max 48 live physics chunks; max 2,048 cosmetic MultiMesh shards; debris fade after 60 s; rubble cap 12 piles per house; no runtime Voronoi on objects >2 m (pre-fracture those in Blender instead).

**Sound per material:** wood splinter / glass tinkle / plaster thud / metal clang / brick crumble — one base sound each, random pitch ±15%, distance falloff. (SFX list lives with the audio researcher — R5.)

---

## 11. Ranked Integrate-First Top 10

| Rank | What | Source | Why first | Effort |
|---|---|---|---|---|
| 1 | **Quaternius Ultimate House Interior Pack (123 models)** | https://quaternius.com/packs/ultimatehomeinterior.html | The single pack that furnishes every house: doors, windows, kitchen, bathroom, furniture. Nothing else gives 123 interior pieces free. | Medium — OBJ→GLB batch convert, then place |
| 2 | **Kenney Furniture Kit (140) + City Kits (Suburban/Commercial/Roads)** | https://kenney.nl/assets/furniture-kit, https://kenney.nl/assets/city-kit-suburban, https://kenney.nl/assets/city-kit-roads | GLB-native, phone-light, town + interiors in one afternoon. The base layer everything else sits on. | Low — drop GLBs in |
| 3 | **Roommate (MPL-2.0) + Atrium (MIT)** | https://github.com/hoork/roommate, Dragonboon/Atrium (§5.2) | The "every house its own design" machine + multi-floor villas. Without these, houses stay hand-placed boxes. | Medium — install addons, define room templates |
| 4 | **Warehouse / market hall kit (Kenney Commercial + Quaternius Modular Buildings)** | https://kenney.nl/assets/city-kit-commercial | The neutral large-hall POI: storage hall, market stalls, crates. | Low — drop GLBs in |
| 5 | **KayKit Furniture Bits (50+)** | https://kaylousberg.itch.io/furniture-bits | Fills the gaps (desks, beds, shelves) with one shared atlas texture — the cheapest draw calls in the game. | Low — glTF→GLB convert |
| 6 | **Low Poly City Kit (129 GLBs)** | https://kkyqr.itch.io/low-poly-city-kit | The town blockout + parametric variants (Blender scripts regenerate houses). | Low — drop GLBs in; Medium — script variants |
| 7 | **VoronoiShatter + Jummit Destruction Plugin + Blender Cell Fracture** | https://deepwiki.com/robertvaradan/voronoishatter, https://github.com/Jummit/godot-destruction-plugin | The free destruction stack: runtime fracture + pre-broken swap + Blender fracture. No purchase needed. | High — per-asset fracture work, budgets |
| 8 | **Horse Stables & Equestrian Yard (107 GLBs)** | https://3dassets.dev/packs/equestrian-yard-and-stables | The Hilal stable — modular bays, horses, tack, fencing. A whole POI in one pack. | Low — drop GLBs in |
| 9 | **Poly Haven furniture (1K tier, hero rooms only)** | https://www.mixos.io/free-models/furniture (catalogue), download from Poly Haven direct | The only photoscanned-realistic furniture free. Use in the hero villa/majlis only — it is what makes the screenshots look AAA. | Medium — 1K tier, decimate, place |
| 10 | **LightmapGI interior lighting recipe (§4)** | Godot 4.7 built-in | Costs nothing, changes everything: baked GI + lamp OmniLights + window AreaLights + volumetric shafts = the cinematic interior look. | Medium — bake per house, probe grids |

**Next after the Top 10:** Modular Survival Base Builder (modular walls), Mali buildings (mud-brick vernacular), Retro Modular House Pack (170 models), Avramania 25 free (medieval furniture), PSX 90s House CRT TV (the exploding TV), Innerscene palace (hero villa POI), BlendSwap gas station, metro-ops-3d PACK.md as the integration pattern.

---

## 12. Verification log & caveats

**Pages actually opened and read (2026-12-02):**
- https://quaternius.com/packs/ultimatehomeinterior.html — 123 models, FBX/OBJ/Blend, "free to use in personal and commercial projects", download via Google Drive. Licence icon present; CC0 confirmed via the independent Free-Game-Dev-Assets catalogue (verified 2026-08-25) and AssetHoard.
- https://github.com/aloshi999/metro-ops-3d/blob/HEAD/assets/city/district_downtown/PACK.md — measured Godot integration of Quaternius Downtown MegaKit (142 glTF) + Ultimate House Interior (123 GLB) + Kenney + Poly Haven; instance rules confirmed.

**Everything else** is from search results whose snippets quoted the licence, format and download path (NeonRoof file verification with SHA-256, TMHSDigital catalogue entries with dated verification, itch.io pages stating CC0, OpenGameArt pages stating CC0). **Rule for the build team: before shipping any asset, open its page once more and read the licence file inside the downloaded ZIP.** Licences on community mirrors (Codexve, NeonRoof, 3DCGHUB, Mixos) are summaries — the ZIP's licence file and the creator's page are controlling.

**Paid / account flags (do not mistake for free):**
- ShatterKit $19.99 (paid — needs user approval).
- Quaternius "Source" kits (paid; free Standard tier is CC0 and sufficient).
- KayKit EXTRA ($3.95) / SOURCE ($5.95) — free tier is complete for our needs.
- Avramania full 82-model pack (paid; 25 free CC0).
- Lowbit Lab full PSX 90s House pack ($2.99–$5.99; 5-model sampler free).
- Surprise Development full 1,000-model pack ($9.90; 50 free).
- Mixos: free account + 20 downloads/day — use Poly Haven direct instead.
- Sketchfab: free account needed; check the per-model licence badge (CC-BY-NC is NOT usable).
- BlenderKit: some assets paid; check the Free filter (`is_free:true`).
- CGTrader free gas station: check the licence on the page (CGTrader free ≠ CC0).
- SynofPlay pack: free/CC0 but redistribution of the pack itself is forbidden (shipping inside the game is fine).
- RigModels (rigmodels.com): login wall — **not recommended**; listed only because it surfaced gas-station models. Prefer BlendSwap/CGTrader instead.

**What this file does NOT claim:** no asset here was downloaded or tested in Godot by this researcher (brief: URLs + specs only). Triangle counts are as stated by the sources. "Godot 4.7-tested" claims are the authors' own (Floor Generator, Atrium, Pixel Destructible FX). The build team must import each Top-10 pack, check scale/materials/collision, and report back with screenshots — a pack is not "integrated" until it renders in the game.
