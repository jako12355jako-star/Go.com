# R2-B — Sand, Desert, Rocks & Mountains — Research
**Game:** Desert Storm (Godot 4.7.2, Android / Redmi 13C target)
**Researcher:** R2-B · **Date:** 2026-12-02
**Scope:** sand/desert textures, colour, dune science, ripple/footprint shaders, rocks, mountains, cliffs, caves.
**Rule followed:** nothing downloaded into the project; URLs + written specs only. Every URL below was
returned by a live web search in this session and/or opened and read. Where a page could not be opened
(browser rate-limit at the end of the session), that is flagged explicitly — never presented as opened.
**Verification key:** ✅ = page opened and read in this session · 🔍 = returned by live search, content
quoted from the search result, page not opened in this session · ⚠️ UNVERIFIED = named but the exact
URL could not be confirmed — do not use until checked.

---

## 0. How to use this file (Godot 4.7 import notes — read first)

Poly Haven / ambientCG / TextureCan PBR sets all ship the same map family. Import into Godot 4.7 as:

| Map | Godot slot | Import setting |
|---|---|---|
| Colour / Albedo (`*_col` / `*_diff`) | `StandardMaterial3D.albedo_texture` | sRGB (default) |
| Normal GL (`*_nor_gl`) | `StandardMaterial3D.normal_texture` | **Normal Map** import mode; use the **GL (OpenGL, +Y)** variant — Godot expects OpenGL normals. The DX variant will look inverted. |
| Roughness (`*_rough`) | `StandardMaterial3D.roughness_texture` | Non-color data; roughness comes from the **green** channel in Godot |
| Displacement / Height (`*_disp` / `*_height`) | Bake into the terrain heightmap in Blender/offline, or use as `heightmap_texture` in a shader with parallax — **do NOT use Godot's tessellation on mobile** (Forward+ mobile renderer has no hardware tessellation; displacement is a render-time cost you cannot pay on a Redmi 13C) |
| AO (`*_ao`) | Multiply into albedo in Blender, or `ao_texture` | Non-color data |

**Mobile rules for Desert Storm:**
- Terrain textures: **1K JPG** (2K max for the hero dune material). Poly Haven/ambientCG 8K/16K zips are 100 MB–2 GB — download 1K–2K only. A 2K JPG set is ~20–30 MB on disk, ~16 MB VRAM per map at runtime.
- Normal maps on mobile: keep `normal_scale` ~0.5–1.0; strong normals + low sun = shimmering on a phone GPU.
- One shared sand material tiled across the whole Terrain3D/heightmap terrain, with a second detail/ripple normal map blended at a different UV scale (detiling) — this is how you kill visible tiling over a 400 m+ map.
- Rocks: decimate scans to **≤ 2–5k tris** for hero boulders, **≤ 500 tris** for scatter rocks; bake the scan's 8K textures down to 1K.
- Terrain3D note: its texture arrays require **all albedo + normal maps at identical resolution and format** — batch-convert the Poly Haven/ambientCG set to the same size before assigning slots (see §9).

---

## 1. Poly Haven CC0 sand / dune / desert textures (with normal / roughness / displacement)

Poly Haven publishes **everything under CC0 1.0** (public domain, no attribution, commercial use OK).
No account, no login. Download = pick a texture page → choose resolution (1K/2K/4K/8K) → `.zip`
(or `.tar`) containing colour + normal (GL + DX) + roughness + displacement + AO.
Site: ✅ opened — https://polyhaven.com/textures/ground-terrain?s=fractured (category page, live 2026-12-02)
and the official API ✅ opened — https://api.polyhaven.com/assets?type=textures&category=ground-terrain
(the API listing below is the verification source for each named texture: name, author, max resolution,
description and download counts were read from the API JSON in this session).

**Page-URL pattern:** `https://polyhaven.com/a/<slug>` — pattern confirmed on the opened page
✅ https://polyhaven.com/a/quarry_03. Individual `/a/sand_01` etc. pages were **not** individually
opened (rate limit); the assets themselves are confirmed to exist via the official API, so they are
marked 🔍, not UNVERIFIED.

### 1A. Desert-sand textures — integrate these first

| Texture (slug) | Author | Max res | What it is (API description) | Best use in Desert Storm |
|---|---|---|---|---|
| **Sand 01** (`sand_01`) 🔍 https://polyhaven.com/a/sand_01 | Rob Tuytel | 8K | Dry, trampled sand-clay, uneven plaster-like surface, shallow footprints, cracked hard-packed patches | **Hero ground sand** — the trampled/footprint character is exactly a battle-royale playfield |
| **Sand 02** (`sand_02`) 🔍 https://polyhaven.com/a/sand_02 | Charlotte Baglioni | 8K | Dark, gritty coastal sand, granular detail, wet-looking patches, subtle ripples, footprints | Dark/wet sand variant (oasis edge, wadi floor) |
| **Coast Sand 01** (`coast_sand_01`) 🔍 https://polyhaven.com/a/coast_sand_01 | Rob Tuytel | 8K | Fine coastal sand (API: 92,903 downloads) | Clean dune sand, base layer |
| **Coast Sand 02** (`coast_sand_02`) 🔍 https://polyhaven.com/a/coast_sand_02 | Rob Tuytel | 8K | Coastal sand variant | Second sand layer for detiling/blending |
| **Coast Sand 05** (`coast_sand_05`) 🔍 https://polyhaven.com/a/coast_sand_05 | Rob Tuytel / Dario Barresi | 8K | Coastal sand variant | Blend layer |
| **Coast Sand Rocks 02** (`coast_sand_rocks_02`) 🔍 https://polyhaven.com/a/coast_sand_rocks_02 | Rob Tuytel | 8K | Sand mixed with rocks | Rocky-sand transition zones (mountain feet, wadi) |
| **Gravelly Sand** (`gravelly_sand`) 🔍 https://polyhaven.com/a/gravelly_sand | Dario Barresi | **16K** | Coarse dusty brown surface, compacted soil, fine grit, scattered small stones/debris | Desert pavement / gravel plains between dune fields |
| **Aerial Beach 01** (`aerial_beach_01`) 🔍 https://polyhaven.com/a/aerial_beach_01 | Rob Tuytel | 8K | Aerial beach sand, wavy wind-sculpted ripples, fine-grained, low-gloss; 163,011 downloads | **Dune-field texture seen from the plane/parachute** — the ripple pattern reads at altitude |
| **Aerial Sand** (`aerial_sand`) 🔍 https://polyhaven.com/a/aerial_sand | Rob Tuytel | 8K | Aerial coastal sand, tan compacted ripples, tire/foot ruts, wet-dark patches | Dune field from the air; ruts = vehicle tracks |
| **Aerial Beach 03** (`aerial_beach_03`) 🔍 https://polyhaven.com/a/aerial_beach_03 | Rob Tuytel | 8K | Trampled coastal sand, brown/uneven, footprints, tire tracks, compacted ridges | Playfield with baked-in tracks (cheap storytelling) |
| **Forest Sand 01** (`forrest_sand_01`) 🔍 https://polyhaven.com/a/forrest_sand_01 | Rob Tuytel | 8K | Forest-floor sand | Scrub/oasis undergrowth ground |
| **Sandy Gravel 02** (`sandy_gravel_02`) 🔍 https://polyhaven.com/a/sandy_gravel_02 | Dario Barresi | 8K (up to 16K) | Sandy gravel, stony/dusty/pebbly — 1K zip 4.8 MB, 2K 20.8 MB, 4K 82 MB, 8K 301 MB | Gravel wadi beds, roads |
| **Dry Ground 01** (`dry_ground_01`) 🔍 https://polyhaven.com/a/dry_ground_01 | — | 8K | Dry cracked ground | Sabkha (salt flat) / dried lake bed |
| **Mud Cracked Dry 03** (`mud_cracked_dry_03`) 🔍 https://polyhaven.com/a/mud_cracked_dry_03 | — | 8K | Cracked dry mud | Sabkha, dried wadi |
| **Rocks Ground 09** (`rocks_ground_09`) 🔍 https://polyhaven.com/a/rocks_ground_09 | — | 8K | Rocky ground | Mountain-base transition |
| **Rocky Terrain 02 / 03** (`rocky_terrain_02`, `rocky_terrain_03`) 🔍 | Rob Tuytel | 8K | Rocky terrain | Cliff/mountain ground blend |

### 1B. Poly Haven rock/ground textures for cliffs & mountains
Same CC0 terms, same download path. Useful as cliff-face and mountain materials (triplanar in a shader
or Terrain3D texture layers by slope):
- **Rock Surface / Gray Rocks** — named in independent research as Poly Haven rock textures (🔍 via
  https://github.com/wkyleg/neuroflight/blob/HEAD/overhaul-plan/deep-research-report-10.md).
- **Rubble** — Poly Haven ground PBR, Base Color + Normal + Height + Roughness, CC0 (🔍 via
  https://www.mixos.io/free-textures/ground/ph_rubble — note: Mixos itself requires a free account
  to download; go to Poly Haven directly instead).

### 1C. Poly Haven desert HDRIs (lighting reference + sky)
Category page ✅ opened: https://polyhaven.com/hdris/desert-arid?light_type=natural — 24 Desert & Arid
HDRIs, all CC0, up to 16K. Named desert HDRIs (🔍): **Goegap, Goegap Road, Klippad Sunrise 1/2,
Klippad Dawn 1/2, Rogland Sunset, Rogland Overcast, Valley Of Desolation, Nowhere Road, Quarry 03**
(✅ opened https://polyhaven.com/a/quarry_03 — desert/quarry HDRI, CC0). Use a 2K desert HDRI as the
Godot `WorldEnvironment` sky for colour/lighting reference, and as the source for the sun colour and
sky gradient values. Do not ship 16K HDRIs in the APK.

### 1D. Poly Haven Namaqualand 3D scan library (desert rocks + plants, photogrammetry)
- Article ✅/🔍: https://www.cgchannel.com/2024/10/download-poly-havens-free-namaqualand-3d-scan-library/
- What: 30+ high-quality 3D scans captured Sept 2023 in Goegap Nature Reserve, South Africa —
  **10 rock scans, 5 branch/ground-debris scans, 5 rock/ground materials, 10+ desert plant sets,
  10 desert HDRIs**. Formats: **Blender, FBX, glTF, USD**, up to 8K textures. License: **CC0**.
- Catch: scans are **high-poly** (photogrammetry) — must be decimated + retopologised in Blender
  (see §8) before they are phone-usable. This is the highest-realism rock source in this file.
- Download entry: Poly Haven collections/blog — search "Namaqualand" on polyhaven.com; the CG Channel
  article links the collection. ⚠️ The direct collection URL was not opened in this session — verify
  on polyhaven.com before downloading.

---

## 2. Other free sand / desert texture sources

### 2A. ambientCG — CC0, 2,000+ PBR materials (TOP PRIORITY, alongside Poly Haven)
- Site: https://ambientcg.com — ✅ opened asset pages below. **All assets CC0 1.0** (confirmed by
  multiple sources in-session: https://geturna.com/en/guides/free-3d-textures,
  https://illustrarch.com/articles/9122-best-texture-websites-to-download.html, and the Wikimedia
  Commons file record for Ground 060 citing
  https://docs.ambientcg.com/books/website-licensing/page/license-information).
  ⚠️ The ambientCG license docs page itself hit the browser rate limit at the end of this session
  and was **not** re-opened — re-check it before shipping, but the CC0 status is corroborated by
  three independent sources above.
- Download: per-material page → resolution (1K–16K JPG/PNG) → `.zip` containing colour, roughness,
  displacement, AO, **NormalGL + NormalDX** (use GL for Godot), plus a `.blend` file. **No account.**
- Named sand/ground materials (✅ pages opened, download buttons + sizes read):
  | Material | Page | Sizes / notes |
  |---|---|---|
  | **Ground 054** | ✅ https://ambientcg.com/view?id=Ground054 (shortlink https://ambientcg.com/a/Ground054) | 1K-JPG 8 MB → 16K-JPG 1,997 MB. Surface photogrammetry, ~3.5 m × 3.5 m, released 2022-05-15, **281,632 downloads**. Sand/ground — the most-downloaded ground material on the site |
  | **Ground 080** | ✅ https://ambientcg.com/view?id=Ground080 (shortlink https://ambientcg.com/a/Ground080) | 1K-JPG 7 MB → 8K-JPG 370 MB. Surface photogrammetry, released 2024-09-04, 80,316 downloads |
  | **Ground 093 C** | 🔍 https://ambientcg.com/view?id=Ground093 (listed in sand-texture indexes as 8K, CC0) | Ground/sand variant — verify ID on site |
  | **Ground 060** | 🔍 https://ambientcg.com/view?id=Ground060 | Ground texture, CC0 (Wikimedia Commons hosts its 8K NormalDX as CC0) |
  | **Ground 112** | 🔍 https://ambientcg.com/view?id=Ground112 | 1K ground material, CC0 |
  | **Sand 007 / Sand 008** | 🔍 via https://3d.shep.bot/assets/free-sand-textures | ambientCG sand materials — verify IDs on site |
- Godot note: ambientCG zips include a `.blend` with the material set up — open in Blender, export
  the maps you need, or just take the JPGs. **Use 1K-JPG for mobile.**

### 2B. TextureCan — CC0, no account
- Site: https://www.texturecan.com — 🔍 https://www.texturecan.com/tag/Desert/ (desert tag page) and
  https://www.texturecan.com/details/615/ (Sand Dunes page). License: **CC0 1.0** (maker states
  textures/graphics/photos are CC0; commercial use, no attribution — corroborated
  🔍 https://www.thegeeksclub.com/platforms/texturecan/, checked against maker pages 9 Oct 2026).
- Named desert textures (🔍):
  | Texture | Page | Notes |
  |---|---|---|
  | **Sand Dunes (Ground 0043)** | https://www.texturecan.com/details/615/ | "A sandy ground with a lot of dunes… the go-to material for a desert." 1K/2K/4K + SBSAR. Full PBR set: Base Color, Normal, Roughness, Displacement, AO |
  | **Sand and Beach (Ground 0024)** | via https://www.texturecan.com/tag/Desert/ | Wind-wave sand, beach/desert |
  | **Sand Ground with Wavy Pattern (Ground 0016)** | via https://www.texturecan.com/tag/Desert/ | Rippled sand |
- Catch: smaller library than Poly Haven/ambientCG; SBSAR files need Substance tools — ignore those,
  take the JPG/PNG map zips.

### 2C. OpenGameArt — mixed licenses, check each page
- **0 A.D. textures** (🔍 https://opengameart.org/node/38398 and siblings): seamless terrain textures
  with normal maps for some, PNG + DDS, mostly 512²/1024². Files include `desert_sand_smooth`,
  `desert_sand_smooth_b`, `desert_sand_scrub`, `desert_sand_stones`, `desert_sand_dunes_100`
  (+ `_norm` / `_spec` variants, e.g. https://opengameart.org/node/38400,
  https://lpc.opengameart.org/node/38392). License: 0 A.D. assets are **CC-BY-SA 3.0** (Wildfire
  Games) — **attribution + share-alike required**; usable but CC0 sources above are cleaner.
  Low resolution (512) = only good for distant/detail layers or stylised fallback.
- **Arid ground textures** (🔍 https://lpc.opengameart.org/node/33428): tileable 2048² PNGs of red
  earth/gravel/sand photographed near Canberra, synthetic normal maps (GIMP Insane Bump). CC-BY-SA
  (Liberated Pixel Cup). Useful reference; verify license on the page.
- **"Sand Texture — Sand — Seamless Texture with normalmap"** and **"Sand Texture — Sand and Grass"**
  (🔍 via https://3d.shep.bot/assets/free-sand-textures): individual OpenGameArt uploads — check
  each upload's license badge (CC0 vs CC-BY vs CC-BY-SA) before use.

### 2D. textures.com (formerly CGTextures) — ⚠️ ACCOUNT-LOCKED + RESTRICTIVE
- Site: https://www.textures.com — 🔍 https://library.senecapolytechnic.ca/photos/textures,
  https://www.thegeeksclub.com/platforms/textures-com/.
- Terms: **free account required**; free tier historically 15 MB / 15 credits per day, downloads
  limited to a **free sample selection** (full library is paid: Starter $13/mo, Pro $29/mo).
  License is **NOT CC0** — proprietary: use in permitted personal/commercial work allowed, but
  **redistribution as textures or competing products is forbidden**. That makes it a poor fit for a
  shipped game (textures baked into an APK are generally fine, but the terms are murkier than CC0
  and the daily cap makes bulk work painful).
- Verdict: **do not use as a primary source**. Only as a last-resort reference for specific
  hard-to-find surfaces (e.g. "Small Sandstone Rock 11", "Boulder Rock 22" 3D scans listed in rock
  indexes). Flagged as account-locked + paid-tier.

### 2E. Other aggregators / generators (secondary, verify before use)
- **Mixos** (https://www.mixos.io/free-textures/ground) — CC0 ground textures sourced from Poly
  Haven/ambientCG, but **download requires a free account**; use as a discovery index, download
  from the original source. 🔍
- **CGBookcase / 3DTextures.me / ShareTextures / 3DTexel** — repeatedly cited in texture guides
  as CC0/free PBR sources (🔍 https://geturna.com/en/guides/free-3d-textures,
  https://3d.shep.bot/assets/free-rock-3d-models). No specific sand asset verified in this session —
  ⚠️ UNVERIFIED for Desert Storm use; check license per asset.
- **normalmap.ai — Sand Dunes PBR generator** (🔍 https://normalmap.ai/procedural-texture/desert-sand-dunes/):
  procedural seamless sand-dune generator in-browser, 10 presets (Sahara Golden Dunes, Red Namib,
  White Sands, Mars Red Dunes…), exports Base Color + Normal (GL/DX) + 16-bit Height + Roughness +
  AO + ORM up to 4K. **Catch: free preview, each download costs 1 credit (5 free/day)** — account/
  credit-gated, and AI/procedural provenance is unclear. Useful for generating a custom ripple
  normal map in a pinch; not a primary source.
- **Meshy wind-rippled desert sand** (🔍 https://www.meshy.ai/textures/ground/wind-rippled-desert-sand):
  repackages ambientCG CC0 sand as 1K–4K JPG/PNG + PBR pack, free commercial use, no sign-up stated.
  Prefer ambientCG direct.

---

## 3. Real desert photo references (colour sampling + art direction)

**License warning — Unsplash is NOT CC0 any more:** photos published on Unsplash **before 5 June 2017**
are CC0; photos from 5 June 2017 onwards are under the **Unsplash License** (free to use, including
commercially, but **not** public domain and not CC0). Pexels photos are under the **Pexels License**
(free to use, no attribution required, but not CC0; no resale as stock). For *colour sampling /
reference only* (not shipping the photo), either is fine. **Do not ship Unsplash/Pexels photos as
in-game textures without checking the individual photo's date/license.**

### 3A. Pexels — verified photo pages (🔍, free download, no account)
| Photo | Page | Why it matters |
|---|---|---|
| Sahara dunes, Algeria (Djamel Ramdani) | https://www.pexels.com/photo/view-on-a-dunes-in-a-desert-10390494/ | 6720×4480, bright-sky dune field, Sahara — colour reference |
| Drone shot, Algerian Sahara | https://www.pexels.com/photo/drone-shot-of-sand-dunes-on-a-desert-10390368/ | 3840×1977 aerial dune patterns — dune-field layout reference |
| Vast dunes at twilight | https://www.pexels.com/photo/vast-sand-dunes-under-clear-sky-at-twilight-37070071/ | 5882×3600, warm twilight — dusk lighting palette |
| Namibia dunes (Jörg Hamel) | https://www.pexels.com/photo/beautiful-sand-dunes-landscape-in-namibia-35919479/ | 5472×3648, warm sunlight — red/orange sand |
| Mesquite Flat, Death Valley | https://www.pexels.com/photo/stunning-sand-dunes-at-mesquite-flat-california-31834073/ | 8192×5464, clear blue sky — noon desert |
| Desert Erg ripples (Walid Ahmad) | https://www.pexels.com/photo/desert-erg-1033077/ | 2267×2267, **ripple close-up** — the ripple reference |
| Morocco / Merzouga dunes (Rosa Vink) | https://www.pexels.com/photo/majestic-sand-dunes-in-the-desert-landscape-37256741/ | 6000×4000, tagged "Dubai Desert / Arabian Desert" |
| Namib orange dunes (Rino Adamo) | https://www.pexels.com/photo/majestic-sand-dunes-in-the-namib-desert-34799618/ | 5184×3456, towering orange dunes |
| Textured dunes close-up, Monahans TX | https://www.pexels.com/photo/textured-sand-dunes-in-monahans-state-park-37152375/ | 9504×6336, patterned sand — texture reference |
| Golden dunes under sunlight | https://www.pexels.com/photo/golden-desert-dunes-under-sunlight-28638869/ | 6000×4000, warm glow |

### 3B. Unsplash — specific pre-2017 CC0 photos + search entry
- **Sahara Desert (Unsplash C6lxjIKL3i0)** — 🔍 https://picryl.com/amp/media/sahara-desert-unsplash-c6lxjikl3i0-98e546
  (Picryl mirror; original https://unsplash.com/photos/C6lxjIKL3i0 — pre-June-2017, CC0).
- **Desert Exploration, Wadi Rum (Wilson Szeto, 2017)** — 🔍 https://commons.wikimedia.org/wiki/File:Desert_Exploration_(Unsplash).jpg
  (source https://unsplash.com/photos/SQYb6oxBxPU — CC0 per Wikimedia Commons record).
- **Hiking in Mojave (Joshua Sortino)** — 🔍 https://en.wikivoyage.org/wiki/File:Hiking_In_Mojave_(Unsplash).jpg
  (source https://unsplash.com/photos/m5P0c6ABWDs — CC0).
- **Namib Desert (Unsplash)** — 🔍 https://picryl.com/amp/media/namib-desert-namibia-unsplash-c9659b (pre-2017, CC0).
- **Ksar Ghilane, Tunisia (Unsplash)** — 🔍 https://timelessmoon.getarchive.net/amp/media/ksar-ghilane-tunisia-unsplash-657643 (pre-2017, CC0).
- Unsplash desert image IDs collected from a CC0 image list (🔍 https://github.com/ini-quee/plos/blob/HEAD/SEASONAL-IMAGES-URLS.md):
  `photo-1509316785289-025f5b846b35` (Golden Sand Dunes, Sahara), `photo-1473580044384-7ba9967e16a0`
  (Desert Dunes Sunset), `photo-1512553353614-82a7370096dc` (Sand Dunes Pattern),
  `photo-1547036967-23d11aacaee0` (Desert Sunset Sky), `photo-1584798860089-8bb6025b0d16`
  (Sand Ripples Close-up), `photo-1484402628941-0bb40fc029e7` (Desert Rock Formation).
  ⚠️ These are `images.unsplash.com/photo-<id>` URLs quoted from a third-party list — treat the IDs
  as leads; open the Unsplash photo page to confirm each photo and its license before use.
- **No verified Unsplash/Pexels page for Rub' al Khali / Liwa / Al Marmoom / Dubai desert specifically**
  was returned in this session. What exists: Hippopx public-domain Dubai/Liwa photos
  (🔍 https://www.hippopx.com/en/free-photo-akenq, https://www.hippopx.com/en/free-photo-akenj —
  "Qasr Al Sarab", "Liwa Oasis", "Dubai desert sunset" photos, labelled Public Domain), a Gulf News
  UAE-desert photo gallery (🔍 https://gulfnews.com/amp/story/going-out/uae-deserts-14-stunning-photos-of-deserts-across-the-country-1.1592729220004 —
  editorial photos, **not** freely licensed, reference only), and stock-photo pages for Rub' al Khali
  on Bigstock/Alamy/Getty (⚠️ **paid stock — do not use**).
  **Action:** search Pexels/Unsplash for "Liwa", "Rub al Khali", "Dubai desert" at integration time;
  the Pexels Morocco/Algeria photos above are the closest verified free colour references.

### 3C. Satellite / science imagery (free, public domain)
- **Copernicus / ESA Sentinel-2 — Rub' al Khali** (🔍 https://www.copernicus.eu/el/print/pdf/node/5926):
  rolling dunes of the Empty Quarter from Sentinel-2A, 22 Dec 2015. Copyright: "Contains modified
  Copernicus Sentinel data [2016], processed by ESA, **CC BY-SA 3.0 IGO**". Use for dune-field
  layout (erg patterns, sabkha flats between dune fields) — the single most accurate Rub' al Khali
  reference in this file.
- **NASA Earth Observatory / ASTER — Rub' al Khali** (via 🔍 https://www.bridgemanimages.com/en-US/noartistknown/photo-satellite-du-desert-de-rub-al-khali-rub-al-khali-desert-seen-from-space-le-rub-al-khali-le/photo/asset/4658475 — Bridgeman is a paid image library, but the
  underlying NASA Terra/ASTER image is US-government public domain; get it free from NASA Earth
  Observatory / Visible Earth instead — search "Rub al Khali ASTER" there).
- **NASA dune photos** in §5 (public domain) double as colour references.

---

## 4. Desert colour palettes (sampled / published)

### 4A. Published palettes with hex codes (🔍)
- **"Sunlit Dunes"** — 🔍 https://www.media.io/color-palette/desert-color-palette.html:
  `#F2E6D0` (pale sand) `#D9B98F` (mid sand) `#C97C5D` (terracotta) `#8F6B4A` (dark sand)
  `#2E2A27` (near-black brown). Mood: airy, sun-washed.
- **"Dune Dawn"** — 🔍 https://www.media.io/color-palette/desert-sand-color-palette.html:
  `#E7D8C6 #D6C0A6 #BFA083 #8B6A52 #3D2D24`.
- **"Canyon Clay"** — same source: `#F0E3D2 #D8BFA6 #C0845B #8E4E33 #2B1A14`.
- **"Saffron Sand"** — same source: `#F6E7CF #E7C89A #D7A15A #A76B3A #3F2416` (closest to Liwa's
  deep-orange sand).
- **"Adobe Sunrise"** — same source: `#F6D5B8 #E8A07E #C65A3A #7A3E2C #3B2A25`.
- **"Canyon Dusk"** — same source: `#F3CFA5 #D08C60 #9B5B3E #4E3A34 #1F1C1A` (dusk/night lighting).
- **"Ocher Ridge"** — same source: `#F8E7B5 #E1B65A #C98A2A #7E5A2B #2F261A`.
- **Coolors "Desert Sand"** — 🔍 https://coolors.co/f5ceb2: `#F5CEB2` (RGB 245,206,178);
  🔍 https://coolors.co/dfb7a5: `#DFB7A5`; 🔍 https://coolors.co/f6d5ba: `#F6D5BA`;
  🔍 https://coolors.co/eee4cb ("Sand Dune"): `#EEE4CB` (RGB 238,228,203).

### 4B. Recommended Desert Storm palette (derived from the sources above + Liwa/Rub' al Khali reality)
Liwa/Rub' al Khali sand is **more orange/red than the pale "desert sand" of stock palettes** —
the deep-orange Liwa dunes are the game's identity. Use these as `StandardMaterial3D.albedo_color`
tints over the Poly Haven/ambientCG textures (textures carry the detail; tint carries the identity):

| Role | Hex | Godot Color (approx sRGB) | Notes |
|---|---|---|---|
| Sunlit dune crest | `#E8C48F` | (0.91, 0.77, 0.56) | Brightest sand, noon sun |
| Mid dune sand (base) | `#D9A86C` | (0.85, 0.66, 0.42) | Main terrain albedo tint |
| Deep orange Liwa sand | `#C98A2A`–`#A76B3A` | (0.79, 0.54, 0.16) | Slip faces, Liwa megadunes |
| Shadowed sand / slip-face shade | `#8B6A52` | (0.55, 0.42, 0.32) | Lee sides, dusk |
| Dark rock / mountain | `#5A4B45`–`#3D2D24` | (0.35, 0.29, 0.27) | Hajar-style rocky outcrops |
| Sabkha (salt flat) | `#E6DED0`–`#EEE4CB` | (0.90, 0.87, 0.82) | Pale flats between dune fields |
| Sky noon | `#7FB2D9`→`#Cfe8F5` horizon | — | Pale blue, hazy horizon |
| Sky golden hour | `#F6D5B8`→`#E8A07E` | — | Sunset band |
| Sun light (DirectionalLight3D) | `#FFE3B3` noon, `#FFB36B` golden hour | — | Warm, low-angle at dawn/dusk |

⚠️ These hex values are **synthesised from the published palettes above, not sampled pixel-by-pixel
from a Rub' al Khali photo** — at integration, sample the Pexels/Copernicus references in §3 with a
colour picker and adjust. The Dubai brand palette (🔍 https://dubaitourism.getbynder.com/m/510f7ba42d1ad0f/original/Dubai-Brand-Colour-Palettes_2025.pdf)
gives official Dubai beige `#D6D2C4` and orange `#FA4616` — useful for UI accents, not sand.

---

## 5. Sand dune formation (for procedural dune shaping)

### 5A. The physics in one paragraph
Wind moves sand mainly by **saltation** (grains bouncing along the ground). Where wind slows —
behind an obstacle or a hollow — grains drop and a mound grows. Wind pushes grains up the long,
gentle **windward (stoss) slope** and drops them just past the crest, where they pile until the
slope exceeds the **angle of repose (~32–34°)** and avalanch down the steep **slip face**. The dune
creeps downwind one avalanche at a time. **Wind pattern, more than the sand, sets the shape.**

### 5B. The five dune types (use 3 in-game; Rub' al Khali is mostly linear + star)
| Type | Shape | Wind / sand conditions | Where it matters |
|---|---|---|---|
| **Barchan (crescentic)** | Crescent, horns pointing **downwind**; gentle windward slope, steep slip face | One wind direction, **limited** sand supply | Small scattered dunes on gravel plains; the classic recognisable dune |
| **Transverse** | Long ridges **perpendicular** to wind | One direction, **plentiful** sand; barchans merge into ridges | Dune-field interiors |
| **Linear / seif** | Long straight ridges **parallel** to wind, kilometres long | Two alternating wind directions | **Rub' al Khali's dominant form** — the Empty Quarter's great linear dunes run for 100+ km under the northwesterly *shamal* |
| **Star** | Pyramidal, 3+ arms radiating from a central peak; grows **upwards**, not sideways | Winds from **many** directions (seasonal shifts) | Tallest dunes on Earth; eastern Rub' al Khali; hero megadunes / map landmarks |
| **Parabolic** | Hairpin, horns pointing **upwind** (anchored by vegetation/moisture) | Moist, vegetated sand | Oasis edges only — mostly NOT for Desert Storm |

### 5C. Sources (🔍 — all public, free)
- **Planetary Science Institute — "Dunes"** (ask-an-expert): https://www.psi.edu/epo/ask-an-expert/dunes/
  — barchan vs longitudinal vs transverse, star-dune formation, megabarchans.
- **Geography Realm — "Five Basic Types of Sand Dunes"**: https://www.geographyrealm.com/types-sand-dunes/
  — formation by saltation, all five types, NASA public-domain photos, notes Sahara star dunes and
  Rub' al Khali star dunes in the eastern sector.
- **Geosciences LibreTexts — "20.2: Depositional Forms"**: https://geo.libretexts.org/Bookshelves/Geography_(Physical)/The_Physical_Environment_(Ritter)/20%3A_Eolian_Systems/20.02%3A_Depositional_Forms
  — USGS figures, slip-face angles (stoss <15°, slip face 32°), barchan/transverse/parabolic.
- **Canvas of Knowledge — "How sand dunes form and move"**: https://canvasofknowledge.com/stories/how-sand-dunes-form-and-move/
  — explicitly covers **Liwa megadunes** ("the megadunes around Liwa barely move while small dunes
  race across the desert") and the northwesterly shamal across the UAE. Best single article for
  this game.
- **ACC Physical Geology — "23.4 Deposition in Deserts"**: https://pressbooks.ccconline.org/accphysicalgeology/chapter/23-4-deposition-in-deserts-physical-geology-2nd-edition/
  — slip-face / cross-bedding explanation, all five types.
- **Gizmodo — "Barchan Dunes on Mars"** (NASA/JPL imagery): https://gizmodo.com/barchan-dunes-on-mars-1557347813
  — clear barchan anatomy (rounded crest, long gentle slope into wind, sharp lee slope, horns downwind).

### 5D. Procedural recipe for Desert Storm (from the sources above)
1. **Base terrain:** FastNoiseLite ridged/fBm heightmap (see §9) — broad undulation only.
2. **Dune field layer:** add **asymmetric sawtooth ridges** — long gentle windward slope (~10–15°),
   sharp brink, slip face at **32–33°**. Orient ridges **perpendicular to the prevailing wind**
   (transverse fields) or **parallel** (linear/seif fields, Rub' al Khali default). Bend crest lines
   with slow sine + noise so they wander.
3. **Hero megadunes (Liwa):** 1–3 star dunes — radial arms from a peak, tallest in the map, placed as
   landmarks / map-border mountains of sand. Small barchans scattered on the gravel plains between fields.
4. **Wind ripple detail:** NOT geometry — normal-map ripples (§6) + a ripple normal layer on the
   terrain shader, fading out on slip faces and at distance (prevents shimmer).
5. **Numbers to use:** slip face 32°, stoss slope 10–15°, angle of repose 33.7° (Werner model:
   height:width slab ratio 1:3 → tan⁻¹(2/3) = 33.7°).

---

## 6. Wind ripple / sand ripple shader techniques

### 6A. Ready-made Godot solutions (paid — flagged)
- **REEBOO Labs — Godot Stylized Surface Shaders** (🔍 https://reeboolabs.itch.io/godot-surface-shaders):
  30 animated surface shaders, 89 presets, Godot 4.4 (tested 4.4.1, **not tested on 4.5+**).
  Includes **"Wind-Rippled Sand" (3 presets)**: dune ripples across the wind, blowing sand streaks,
  glints, **footprints**. Ships `SurfaceTrails` / `SurfaceFootprints` nodes (`stamp_foot()`).
  **PAID** (price not stated on the search snippet — check the itch page). Free sample = 4 shaders
  (Lava, Deformable Snow, Deep Ice, Glowing Runes — **sand NOT in the free sample**). Forward+ and
  Mobile. ⚠️ Version risk: untested on Godot 4.7.
- **Vefects — Sand VFX (Godot)** (🔍 https://vefects.itch.io/sand-vfx-godot): **$34.99 USD**,
  Godot 4.7+, 52 sand effects with sounds, footsteps with footprint decals, sandstorms, dunes.
  GPUParticles3D scenes. **PAID** — effects/particles only, not a terrain ripple shader.
- **Iconoclast Studios — Interactive Surface FX** (🔍 https://iconoclaststudios.itch.io/interactive-surface-fx-footprints-snow-ground-deformation-for-godot-4):
  **$7.99 USD**, Godot 4.7 (tested 4.7.2), real sand deformation/footprints (see §7). **PAID.**

### 6B. Free techniques / references (build it ourselves — recommended)
- **Tripo3D — "A Realistic, Physics-Driven Desert Simulation" (Godot 4 prompt)** (🔍 https://www.tripo3d.ai/3d-prompts/physics-driven-desert-simulation-godot):
  full Godot 4 Forward+ GPU-compute desert spec: **Werner-type dune growth** (512 m domain, 0.5 m grid,
  3000 steps, 10–15° wind shadow, deposit ~4 m downwind, collapse slopes >33°, slip faces 31–33°),
  footprints with volume-conserving displacement, blowing-sand particles, and a custom shader whose
  **normals combine height + two wind-ripple patterns of different wavelengths/directions + pixel
  grain bumps**, d'Eon/Hapke lighting, blue skylight in shadow, sparkle glints, ray-marched
  self-shadowing, low sun (13–16°) downwind. This is the best single design doc for a realistic
  desert shader — treat as a spec, not copy-paste code (it's a prompt page, not a repo).
- **Shadertoy / GLSL ripple references:**
  - "Making of Moana (the ShaderToy)" (🔍 https://wallisc.github.io/rendering/2020/12/08/Making-Of-Moana-the-shadertoy.html):
    sand heightmap = high-frequency fBm grain noise + `sin(fBm)` dune displacement — the exact
    two-scale formula to port into a Godot `.gdshader` (grain + dune terms).
  - **Desert Sand Shader (shadcn/WGSL)** (🔍 https://www.shadcn.io/shaders/vue/desert-sand-shader):
    ray-marched dune field; ripples = "two fields of fine, wandering ridges ~0.25 units apart"
    tilting the normal; ripples fade on slip faces and at distance. The *description* of the
    ripple technique ports directly to Godot spatial shaders.
  - **gokayfem/glsl-studies** (MIT, 307 GLSL studies) — reviewed at
    🔍 https://www.ryuo.ai/research/what-can-307-glsl-studies-actually-do-in-real-game-engines:
    `common/wind.glsl` (192 lines, zero-dependency) was **ported to Godot 4.7.2** with a one-line
    syntax change and runs on 1,600 instanced blades. The repo also contains desert/cracked-mud
    procedural studies. Repo: https://github.com/gokayfem/glsl-studies (⚠️ URL from the review
    article — verify on GitHub; the article itself is the verified source).
- **Victor Karp — "Shader based foliage wind in Godot 4"** (🔍 https://victorkarp.com/godot-foliage-wind/):
  FastNoiseLite textures panned over time + vertex-colour masks — the same panning-noise trick
  drives *moving* ripple highlights / blowing-sand streaks on terrain.
- **Godot Asset Library — Simple Wind Shader** (🔍 https://godotengine.org/asset-library/asset/185):
  free wind shader (grass/plants) — not sand, but the asset-library pattern for shader distribution.

### 6C. Recommended ripple implementation for Desert Storm (no purchase)
1. **Static ripples:** bake from Poly Haven `sand_01`/`aerial_beach_01` normal maps (they contain
   real wind ripples) + a second procedural ripple normal generated in Blender/Substance-style
   (sine ridges distorted by noise, perpendicular to the shamal wind direction).
2. **Terrain shader:** `StandardMaterial3D` with detail normal map, or a custom `spatial` shader
   that blends two ripple normal layers at different scales/directions (per Tripo3D §6B) and fades
   ripples by slope (off on slip faces) and by distance (fade to flat beyond ~40 m — kills shimmer).
3. **Moving sand streaks:** a scrolling noise layer in the shader (panned FastNoiseLite texture,
   per Victor Karp) modulating roughness/albedo — cheap "wind blowing over dunes" life.
4. **Sparkle:** sub-pixel quartz glints (Tripo3D) — skip on mobile v1; add only if perf allows.

---

## 7. Footprints / sand deformation techniques

### 7A. Official Godot path — decals (free, built-in, recommended for v1)
- **Godot docs — "Using decals"** (✅/🔍 https://docs.godotengine.org/en/4.0/tutorials/3d/using_decals.html):
  Decal nodes project albedo/normal/ORM textures onto surfaces; the docs explicitly list
  **"footprints or wet puddles"** as a use case and note decals can inject PBR properties.
  **Catch:** decals work only in **Forward+ and Mobile** renderers, **not Compatibility**. Use
  `Decal` nodes spawned at each footstep (pooled, fade out + `queue_free()` after ~30–60 s),
  with a footprint albedo + normal texture. Cheap, proven, mobile-safe in small numbers.
  Keep a pool cap (e.g. 128 active decals) — decals cost a draw per decal.

### 7B. Render-target / trail-texture technique (free, best quality-per-cost for a big map)
- **SpriteCook — "Footprints, trampled grass and ripples from one trail texture"** (🔍 https://www.spritecook.ai/blog/2d-trail-render-texture-snow-grass-water):
  one black render texture follows the player; a soft brush paints where he steps (ping-pong
  textures, fade over time). Tested in **Godot 4.6** code. Written for 2D, but the pattern is
  exactly the 3D terrain technique: a **trail render-target sampled by the terrain shader** to
  darken/dent sand under footprints and vehicle tracks. For 3D: use a `SubViewport` rendering
  footprint stamps into a texture, feed it to the terrain shader as a mask (darken albedo +
  perturb normal). This scales to a whole match — one texture, not hundreds of decals.
- **Godot 4 heightfield deformation:** the terrain shader reads the trail texture as a height
  offset (dent where walked). Works on Terrain3D via its control/color maps, or on a custom
  heightmap mesh via `terrain.data.set_height()` (Terrain3D API) — see §9.

### 7C. Paid plug-and-play options (flagged)
- **Interactive Surface FX** (🔍 https://iconoclaststudios.itch.io/interactive-surface-fx-footprints-snow-ground-deformation-for-godot-4):
  **$7.99**, Godot 4.7.2-tested, **real material physics, not decals** — ground pushed aside, sand
  slides down slopes, debris, footfall audio signals, depth query (characters sink into tracks).
  Forward+/Mobile/Compatibility, no compute shaders. **Catch: Terrain3D NOT supported** (mesh
  terrain only); no character models/foot IK. Best value paid option if we use mesh terrain.
- **Surface Marks FX** (🔍 https://dimensionalmios.itch.io/almios-surface-marks): persistent decals
  (blood, scorch, **footprints, tyre tracks**), 16 brushes incl. boot/bare-foot/hoof/tyre/groove,
  2D + 3D, editor painter, save/load. Price not stated in snippet — check page. **PAID.**
- **Sand VFX** (🔍 https://vefects.itch.io/sand-vfx-godot): **$34.99**, Godot 4.7+, footsteps with
  footprint decals + sand puffs + sounds. **PAID.**

### 7D. Recommendation for Desert Storm
- **v1 (ship):** pooled `Decal` footprints + tyre-track decal ribbons (§7A) — free, built-in, works
  on Redmi 13C. Footprint texture: draw from Poly Haven `sand_01` (it already has shallow
  footprints baked in) or paint a boot-print alpha in Blender.
- **v2 (if perf allows):** trail render-target (§7B) — one texture for the whole map, footprints +
  vehicle tracks + explosion scorch in a single system; dents via terrain-shader height offset.
- **Do NOT buy** Interactive Surface FX until the terrain backend is decided (it excludes Terrain3D).

---

## 8. Rocks & mountains — sculpted / displaced rock meshes

### 8A. Poly Haven rock models (CC0, photogrammetry — highest realism)
- Category: Poly Haven models, rock scans. Named models (🔍 via https://3d.shep.bot/assets/free-rock-3d-models):
  **Rock Moss Set 01 / 02** (Kless Gyzen, 8K, **GLTF/BLEND/FBX**, CC0), **Coast Land Rocks 04**
  (Rob Tuytel / Rico Cilliers, 8K, GLTF/BLEND/FBX, CC0), **Coast Rocks 05** (Rob Tuytel, 8K,
  GLTF/BLEND/FBX, CC0). Download from polyhaven.com model pages (`https://polyhaven.com/a/<slug>`).
  **Catch:** 8K textures + high-poly scans — decimate to ≤5k tris and 1K textures for mobile (§8F).
- **Namaqualand rock scans** — §1D (10 rock scans, CC0, FBX/glTF, up to 8K).

### 8B. Quaternius — CC0 low-poly rocks (best bulk source)
- **Stylized Nature MegaKit** — ✅ opened https://quaternius.com/packs/stylizednaturemegakit.html:
  116 models: **40 trees, 35 plants/flowers, 27 rocks**, grass/bushes. Formats **FBX, OBJ, glTF**.
  License **CC0** ("Free to use in personal, educational and commercial projects"). **Catch: only a
  portion is free** — free tier / paid Pro / paid Source tiers (Source includes .blend + Godot 4.3
  implementation + custom shaders). Free tier contents must be checked on download.
- **Ultimate Nature Pack** — 🔍 https://quaternius.com/packs/ultimatenature.html: 150 models
  (trees/rocks/plants), CC0, FBX/OBJ/Blend (**no native glTF** — convert in Blender).
- **150+ LowPoly Nature Models** (itch.io) — 🔍 https://quaternius.itch.io/150-lowpoly-nature-models:
  150 models, .blend/.FBX/.OBJ, **CC0**, name-your-own-price (free).
- Godot note: glTF packs import directly; FBX/OBJ need a Blender → glTF export pass. Quaternius
  rocks are **stylised low-poly** (flat-shaded look) — consistent with each other, but a different
  style from Poly Haven photogrammetry. **Pick one style for rocks and stick to it** (do not mix
  photoreal scans + flat low-poly in the same scene unless the art direction explicitly blends them).

### 8C. Kenney Nature Kit — CC0, 330 models, native GLB
- ✅ opened https://kenney.nl/assets/nature-kit: **330 assets, CC0, released 2020-04-29**, tags
  nature/tree/**rock**/foliage. Formats include **GLB (glTF)** — Godot imports natively.
  **Catch:** donation interstitial ("Continue without donating" link bypasses it); models are
  **miniature scale** (independent measurement: rocks median height ~0.32 m, trees ~1.33 m) and
  **flat untextured colours, ~166 tris median** — recolour by material edit, rescale ×3–×6 for
  boulders. Tiny files (~7 KB median GLB). Best for **scatter rocks/pebbles**, not hero boulders.
  Also: `stone_largeE.glb` etc. are the named rock files (🔍 https://github.com/sun19970908/littlewhitebox/blob/HEAD/modules/xiaobai-os/apps/map/ui/three/assets/kenney/SOURCES.md).

### 8D. KayKit Forest Nature Pack — CC0, one shared atlas (best for mobile instancing)
- 🔍 https://kaylousberg.itch.io/kaykit-forest: **free tier 100+ models** (trees, **rocks**, bushes,
  grass); EXTRA tier $9.99 (200+ models, modular terrain, 8 colour variants); SOURCE $14.99 (.blend).
  Formats **FBX, glTF, OBJ**. License **CC0** (no attribution; creator asks not to resell unmodified
  copies or claim authorship). **All models share one 1024×1024 gradient atlas** (reducible to
  128×128) — ideal for MultiMesh instancing on mobile: one material, hundreds of rocks.
  **Catch:** stylised low-poly look; paid tiers for the full set.

### 8E. Other rock sources (verify license per asset)
- **Sketchfab — CC0/CC-BY rocks:** search Sketchfab with license filter "CC0"/"Creative Commons".
  Verified examples (🔍): **Kurvenwandel Rock 04** (CreDu, photogrammetry, Canon EOS 6D, 48 photos,
  1.8k tris, **CC-BY**) — https://sketchfab.com/3d-models/kurvenwandel-rock-04-6b8269bb0f6f4b2680f429791d5049b2;
  **Boulder 01** (Console Art Cybernetic, 124k tris, "Free Standard" license — **NOT CC0**, check
  Sketchfab Standard terms) — https://sketchfab.com/3d-models/boulder-01-0366bea2cc5e490195825e13ea4ec5b9;
  **Porous weathered boulder** (matousekfoto, 509k tris, 8K textures, photogrammetry — now on Fab,
  license unclear) — https://sketchfab.com/3d-models/porous-weathered-boulder-d6f513733d2b4034866732cad5f8bfb1.
  ⚠️ Sketchfab downloads usually need a **free account**; many "free" models are CC-BY (attribution
  required) or Sketchfab Standard (no redistribution of raw files). **Check the license badge on
  every single model page.**
- **3DAssets.dev — CC0 GLB boulders** (🔍 https://3dassets.dev/assets/medieval-mmo-starter-realm-boulder-large-d33fc947,
  https://3dassets.dev/assets/medieval-mmo-starter-realm-boulder-small-bcd61ff8): single-file `.glb`,
  CC0 1.0, direct CDN download, Godot-ready. Large boulder 168 tris (2.83×1.70×2.18 m), small
  boulder 66 tris (~1 m). Flat low-poly style, no textures. Good scatter filler.
- **BlenderKit — "Rocks"** (🔍 via https://3d.shep.bot/assets/free-rock-3d-models): BlenderKit
  assets are **Royalty Free, free tier** — check each asset (some are paid/pro). BLEND/GLB.
- **OpenGameArt — "Rock"** (🔍 via rock index): individual uploads, mixed licenses — verify per page.
- **ShareTextures — "Rock 5"** (🔍 via rock index): CC0 under ShareTextures' custom terms — verify.
- **textures.com 3D scans — "Small Sandstone Rock 11", "Boulder Rock 22"** (🔍 via rock index):
  Textures.com license, account-locked (§2D) — last resort only.
- **Poly Pizza** (poly.pizza) — individual CC0 low-poly models incl. rocks by Quaternius
  (🔍 https://github.com/fiazul/space-survey/blob/HEAD/docs/research/2026-08-22-universal-low-poly-planet-kit.md).
  ⚠️ Poly Pizza shut down / changed hosting in 2024–2025 — verify the site is still live before relying on it.

### 8F. Blender rock sculpting workflow (for original hero rocks — the brief's "sculpted, not cubes" fix)
Sources (🔍):
- **Blender Artists — "Modeling a rock terrain"** (old forum, 2017-era, still the canonical thread):
  https://blenderartists.org/t/modeling-a-rock-terrain/605147 — workflow: cube → Subdivision →
  sculpt (dynamic topology) → Remesh → Multires + Displace (Clouds/Marble texture) → retopo/decimate
  → UV unwrap → bake high-poly normal onto low-poly. Also warns: avoid Catmull-Clark smoothing for
  rocks (they need sharp cuts); use Smooth brush selectively; loop cuts under Multires for edges.
- **"How to Create Game Rocks" tutorial (YouTube transcript)** (🔍 https://prepubget.com/youtube-transcript/sZtKVi8LR1s):
  cube → Subdivision ×3 → convert to mesh → Sculpt (Grab, Clay Strips + Clouds texture, Draw/Anchor,
  Flatten) → Multires → duplicate → low-poly via **Decimate ratio ~0.05** → bake normal map in Blender.
  (Video ID in URL: `sZtKVi8LR1s` — find the video by that ID on YouTube.)
- **Blender Magic — "realistic low-poly rocks in ~2 minutes"** (🔍 https://www.facebook.com/reel/1382409439938731/):
  Icosphere → Subdivision ×2 → **Displace (Clouds texture)** ×2 with different strengths → texture
  from ambientCG → Shade Smooth → Subdivision → **Decimate (Un-Subdivide)** → Smart UV Project.
  Fastest recipe in this file.
- **3D Blender Tips — 230k-poly → 600-face rock** (🔍 https://www.facebook.com/reel/976693285162671/):
  duplicate → **Voxel Remesh** → Decimate → Smart UV Project → bake tangent-space normal
  (Cycles, Selected-to-Active) into a 4096² image. The 230,000 → 600 face reduction is the target
  ratio for phone rocks.

**Recommended pipeline for Desert Storm (Blender → Godot 4.7):**
1. Base: Icosphere (subdiv 2) or subdivided cube. 2. Displace with Clouds/Voronoi noise (×2 layers,
   coarse + fine). 3. Sculpt pass: Grab/Clay Strips/Flatten for silhouette + cracks. 4. Duplicate:
   HIGH (keep, ~200k–1.5M tris) / LOW (Voxel Remesh → Decimate to 500–5,000 tris by role).
   5. Smart UV Project on LOW. 6. Bake: normal (tangent space) + AO from HIGH → LOW, 1K (hero) /
   512 (scatter). 7. Export LOW as **.glb** (File → Export → glTF 2.0, +Y up). 8. Godot: import .glb,
   generate a **concave or convex collision shape** (or a simple box/sphere proxy — cheaper and
   usually better for gameplay), set material roughness ~0.9–1.0.
9. **Variation without extra memory:** 4–6 base rock meshes × random non-uniform scale (0.7–2.5×)
   × random Y-rotation × material tint variation = hundreds of distinct-looking rocks via MultiMesh.

### 8G. What "sculpted" must mean (acceptance bar)
The current project was criticised for "rocks/mountains not sculpted". A rock passes when: silhouette
is irregular on all axes (no cube/cylinder read), surface has ≥2 scales of noise (large lumps +
small cracks via normal map), top faces are sun-bleached and crevices are dark (AO bake or vertex
darkening), and no two adjacent rocks share the same silhouette. Proof: screenshot of a rock cluster
next to the Poly Haven scan it was derived from.

---

## 9. Cliff / mountain generation (procedural)

### 9A. Terrain systems for Godot 4 (free, MIT)
- **Terrain3D** — 🔍 https://github.com/TokisanGames/Terrain3D (MIT, 3,500+ stars):
  C++ GDExtension, GPU clipmap terrain, **64 m – 65.5 km**, up to **32 textures**, 10 LOD levels,
  foliage instancing + shadow impostors, sculpting, **holes**, texture painting, detiling, wetness
  painting, imports heightmaps (R16/EXR/PNG) from HTerrain/Gaea/WorldMachine/Unity/Unreal.
  Asset Library: https://www.godotengine.org/asset-library/asset/edit/17509 (v1.0.2-stable,
  Godot 4.4–4.6+; **verify a 4.7-compatible release exists before integrating** — GDExtension
  binaries are per-Godot-version). Docs: https://terrain3d.readthedocs.io/en/stable/index.html.
  **Mobile catch:** GDExtension .so must ship for Android (arm64) — confirm the release includes
  Android binaries; clipmap + 32 textures is heavy for a Redmi 13C — budget texture count
  (sand + rock + gravel + scrub = 4 layers) and region size. Also: Terrain3D has **no cave/overhang
  support** (heightfield only — see §10).
  Corroborated: 🔍 https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/terrain3d.md
  (MIT, R16/EXR/PNG, texture-array same-resolution rule) and
  🔍 https://github.com/waldsterbenn/gamedev-feudal/blob/HEAD/docs/skills/terrain3d/SKILL.md.
- **HTerrain (Zylann's heightmap plugin)** — 🔍 https://github.com/Zylann/godot_heightmap_plugin
  (godot4 branch, MIT, ~2k stars): pure GDScript, texture painting, grass/detail layers, LOW_POLY
  mode, holes, LOD. Lighter than Terrain3D, no GDExtension (no per-version binary risk) — the
  safer choice if Terrain3D has no 4.7 Android build. Slower than Terrain3D at large scale.
- **TerraBrush** — 🔍 https://github.com/spimort/TerraBrush (Asset Library ID 2700, MIT):
  minimal heightmap editor for Godot 4.3 with packed-scene scattering. Good for small hand-crafted
  areas; not for a huge map.

### 9B. Procedural heightmap tutorials (free)
- **GamePasta — "Creating procedural heightmap terrain from noise in Godot"** (🔍 https://www.gamepasta.com/posts/creating-procedural-terrain-from-noise/):
  FastNoiseLite → 2D height array → SurfaceTool triangles → mesh. The clearest Godot-4-specific
  heightmap tutorial in this file.
- **GameDev Academy — "Complete Guide to Godot Procedural Generation"** (🔍 https://gamedevacademy.org/godot-procedural-generation-tutorial/):
  mesh generation + subdivisions + noise shaping (hills/valleys/cliffs), free course + project files.
- **love-2-vibe wiki — Module 8: Procedural & Instanced Worlds** (🔍 https://github.com/josphk/love-2-vibe/blob/HEAD/wiki/engines/godot/module-08-procedural-instanced-worlds.md):
  FastNoiseLite types (incl. **FRACTAL_RIDGED — "inverts some octaves for sharp ridges, good for
  mountains"**), multi-scale noise layering (continent ×100 + hills ×20 + detail ×3), SurfaceTool
  mesh building, MultiMesh instancing, chunked streaming, LOD.
- **Ziva — "Procedural Generation in Godot 4: 5 Patterns"** (🔍 https://staging.ziva.sh/blogs/godot-procedural-generation):
  FastNoiseLite terrain + BSP + cellular-automata caves + WFC; warns: >100×100 tiles on the main
  thread locks the game 200 ms+ — use a worker thread / split across frames.

### 9C. Mountain/cliff recipe for Desert Storm
1. **Base:** FastNoiseLite `TYPE_SIMPLEX_SMOOTH` + `FRACTAL_FBM` for dune undulation.
2. **Mountains (map border + Hajar-style rocky ranges):** second FastNoiseLite with
   **`FRACTAL_RIDGED`** at low frequency, high amplitude — sharp ridges. Mask it to border bands
   and 2–3 interior massifs so the playable centre stays dune field.
3. **Cliffs:** slope-based texturing — where slope > ~35–40°, blend sand → rock texture (Poly Haven
   Rocky Terrain / rock texture, triplanar or slope-masked in the terrain shader). Add a
   **displacement/noise breakup** on cliff faces so they don't read as smooth ramps.
4. **Scree/talus:** scatter decimated rocks (§8) at cliff bases with a slope + noise mask.
5. **Dune shaping:** §5D (asymmetric sawtooth ridges + star-dune heroes).
6. **Offline bake option (recommended for the final map):** generate the heightmap once in Blender
   (Displace + sculpt) or in a Python/Werner sim (§5E), export 16-bit PNG/EXR, import into
   Terrain3D/HTerrain — runtime cost zero, art-directed result. Regenerate only when the map changes.

### 9D. Dune-simulation code (for the offline bake)
- **Brad Werner (1995) cellular automaton — explained + software:** 🔍 https://smallpond.ca/jim/sand/dunefieldMorphology/index.html
  (Jim — "Models of dune field morphology"): full explanation of Werner's model — random cell,
  slab lifted if not in shadow, moved downwind a fixed hop, deposited with p=0.4 (bare) / 0.6 (sand) /
  1.0 (shadow); avalanche if slope exceeds angle of repose (slab aspect 1:3 → 33.7°); shadow = <15°
  below a crest. Extensions: Momiji (wind speed-up on stoss slope), Baas/DECAL (vegetation),
  Pelletier. Links to the original software. **This is the algorithm to implement for the offline
  dune-field bake.**
- **Maspalomas dune mobility (Werner-style, Python + Pygame)** — 🔍 https://github.com/sjbmcg/maspalomas-dune-mobility:
  `brad_werner_sand_simulation.py` — configurable Werner cellular automaton, Sentinel-2 + DEM
  context, CLI (`--max-frames 100 --seed 42`). License: check repo (not stated in snippet).
  Directly runnable reference implementation.
- **Rescal-snow (LLNL)** — 🔍 https://github.com/llnl/Rescal-snow: cellular-automaton + lattice-gas
  dune/snow-wave model (erosion, deposition, saltation, avalanches); simulates a pile evolving into
  a **barchan**. Open-source (check license in repo). Heavier than Werner; use as reference, not
  as a runtime dependency.
- **Tristan Guest — "Simple Models" (ripples + dunes, interactive)** — 🔍 https://www.tristanguest.dev/content/simple-models:
  browser-run TypeScript/Python demos of Nishimori & Ouchi (1993) ripple formation and Werner
  (1995) dune cellular automata. Best interactive intuition-builder for the team.

---

## 10. Cave systems (enterable caves in Godot)

**Hard truth first:** heightfield terrain (Terrain3D, HTerrain, any heightmap) **cannot do caves** —
a heightmap has one height per (x,z); overhangs and tunnels are impossible. Caves need separate mesh
geometry placed into/through the terrain. Plan for that from the start.

### 10A. How to build them (techniques)
1. **Separate cave meshes (recommended):** model the cave as an inverted/displaced mesh in Blender —
   a tube/room shell with the **normals flipped inward** (or a rock shell with an opening), textured
   with Poly Haven rock textures; sink it into a mountain massif so only the mouth shows; cut a
   **hole in the terrain** above/around it (Terrain3D supports holes; HTerrain supports holes;
   a mesh terrain just leaves a gap). Collision: `StaticBody3D` with a concave trimesh shape built
   from the cave mesh (or simplified proxy boxes — cheaper and more reliable).
2. **Modular cave kit:** build tunnel segments (straight, bend, chamber, mouth) as reusable meshes,
   snap together like a dungeon kit (same idea as Quaternius Modular Ruins, but rock). Fastest way
   to get several caves.
3. **Cellular-automata cave layout:** generate the cave *plan* with cellular automata (the classic
   roguelike cave gen — see Ziva §9B), then instantiate tunnel segments along it. Layout only;
   geometry stays hand-made meshes.
4. **Rock-shelter cheat (v1):** overhanging cliff + boulder roof + dark interior — reads as a cave
   from gameplay distance, costs one rock arrangement instead of a full interior. Use for most
   "caves"; reserve true interiors for 1–2 hero caves (loot stashes).

### 10B. Lighting inside caves (the part that breaks)
- **Godot Forum — "How do I stop light entirely from leaking inside meshes?"** (🔍 https://forum.godotengine.org/t/how-do-i-stop-light-entirely-from-leaking-inside-meshes-from-directional-light3d-full-darkness/69747
  and reply /2): the canonical thread. Key fixes: (a) DirectionalLight3D **shadow distance must
  exceed the cave interior size**; (b) add a **hidden shadow-caster-only wall** behind cave walls
  (mesh set to cast shadows only) — fixes light bleeding through large faces; (c) **script the
  ambient light**: lerp `WorldEnvironment.ambient_light_color/energy` to black (or the sun off)
  when the player is inside, back to sky blue outside — use an `Area3D` trigger at the mouth;
  (d) smaller meshes (3×3×1 m) bleed less than huge faces.
- **In-cave lighting kit:** 1–2 `OmniLight3D` (warm, small range, no shadows or shadows only on the
  hero light) + emissive crystals/lamps + a player flashlight/torch `SpotLight3D`. Keep shadow-casting
  lights to **one** inside a cave on mobile.
- **Fog/adjustment:** Godot `Environment` fog is global — entering a cave should also lerp fog
  density/colour or the cave will look hazy-bright. Same trigger Area as the ambient lerp.
- **2D cave references (concepts transfer):** SpriteLab top-down cave guide
  (🔍 https://spritelab.dev/guides/top-down-level-from-tilesets — Godot 4.7, darkness overlay,
  TileMapLayer) and the Godot 4.7 cave-level Instagram demo
  (🔍 https://www.instagram.com/reel/DbkvRCnvJZ2/ — CanvasModulate + LightOccluder2D + campfire
  PointLight2D). Both are 2D; the *darkness + local-light* concept is what transfers to 3D.

### 10C. Cave assets / packs (no verified CC0 3D cave kit found)
- No CC0 modular cave kit was verified in this session. Candidates to check at integration:
  Quaternius **Ultimate Modular Ruins Pack** (CC0, FBX/OBJ/Blend — stone dungeon pieces, not caves,
  but the modular technique transfers); Kenney **Dungeon Kit** (CC0 — same caveat).
  ⚠️ UNVERIFIED as cave solutions — do not list as confirmed.
- **VibeForge — Side-View Level Kit: Mine Stage** (🔍 https://vibeforge.itch.io/mine-stage): a
  **paid** side-view mine/cave kit (Godot 4 scene, dark-by-default, lantern light, 86 tiles, 21 props).
  2D side-view — **not** usable for a 3D battle royale; listed only as a lighting-reference example.
  **PAID** (price on page).

### 10D. Cave checklist for the coordinator
- [ ] Decide: heightfield + separate cave meshes (only viable architecture).
- [ ] 1 hero cave (loot stash) + 2–3 rock shelters for v1; more only after the lighting trigger works.
- [ ] Terrain hole above each cave mouth (Terrain3D/HTerrain hole feature) or terrain gap.
- [ ] Ambient-light lerp trigger + fog lerp at every mouth (forum fix §10B).
- [ ] Hidden shadow-caster shell behind cave walls.
- [ ] Collision proxy (boxes), not raw trimesh, for the cave interior.
- [ ] Proof: screenshot from inside the cave at noon — must read dark, not sunlit.

---

## 11. Paid / account-locked flags (everything that costs money or a login)

| Item | Cost / lock | Source |
|---|---|---|
| REEBOO Godot Stylized Surface Shaders (wind-rippled sand + footprints) | **PAID** (price on itch page); free sample excludes sand | https://reeboolabs.itch.io/godot-surface-shaders |
| Vefects Sand VFX | **$34.99** | https://vefects.itch.io/sand-vfx-godot |
| Iconoclast Interactive Surface FX | **$7.99** | https://iconoclaststudios.itch.io/interactive-surface-fx-footprints-snow-ground-deformation-for-godot-4 |
| Surface Marks FX | **PAID** (price on page) | https://dimensionalmios.itch.io/almios-surface-marks |
| Quaternius Stylized Nature MegaKit — Pro/Source tiers | Paid tiers (free portion exists) | https://quaternius.com/packs/stylizednaturemegakit.html |
| KayKit Forest — EXTRA / SOURCE tiers | $9.99 / $14.99 (free tier exists) | https://kaylousberg.itch.io/kaykit-forest |
| textures.com | **Account + paid** beyond sample selection; proprietary license | https://www.textures.com |
| Mixos downloads | Free account required (source assets are CC0 elsewhere) | https://www.mixos.io/free-textures/ground |
| Sketchfab downloads | Free account; licenses vary (CC0 / CC-BY / Standard) | https://sketchfab.com |
| normalmap.ai sand-dune generator | 1 credit/download (5 free/day) | https://normalmap.ai/procedural-texture/desert-sand-dunes/ |
| CGTrader "Desert Wasteland" pack | **$2.00** | https://www.cgtrader.com/3d-models/textures/natural-textures/desert-wasteland-texture-pbr-pack-1 |
| CGAxis sand materials | Credit-based / subscription | https://cgaxis.com/product/sand-ground-90-08/ |
| Bigstock / Alamy / Getty Rub' al Khali photos | **Paid stock** — do not use | (search results §3B) |
| VibeForge Mine Stage (cave kit) | **PAID**, 2D only | https://vibeforge.itch.io/mine-stage |
| Poly Pizza | ⚠️ Site status unverified (may be dead) | poly.pizza |

**Everything in the Top 5 below is free, CC0/MIT, no account.**

---

## 12. Ranked Top 5 — integrate first (sand / rocks)

### #1 — Poly Haven Sand 01 + Coast Sand 01 + Aerial Beach 01 (CC0) + ambientCG Ground 054 (CC0)
**Why first:** the entire ground of the game. Sand 01 (trampled, footprints) = hero playfield;
Coast Sand 01 = clean dune sand; Aerial Beach 01 (ripples) = dune fields from the plane; Ground 054
(most-downloaded ambientCG ground, 281k downloads) = second opinion / blend layer.
**Do:** download **1K–2K JPG** only; build one shared sand `StandardMaterial3D` (albedo + NormalGL +
roughness); add a second detail normal at a different UV scale for detiling; tint with the §4B
Liwa palette (`#D9A86C` base, `#C98A2A` deep orange). Bake the displacement maps into the terrain
heightmap offline — never at runtime on mobile.
**URLs:** https://polyhaven.com/a/sand_01 · https://polyhaven.com/a/coast_sand_01 ·
https://polyhaven.com/a/aerial_beach_01 · https://ambientcg.com/view?id=Ground054
**License:** CC0 1.0, all. **Cost:** free, no account.

### #2 — Terrain3D (MIT) — or HTerrain if no 4.7 Android build — with a Werner dune bake
**Why second:** it is the terrain itself. Heightfield + 4 texture layers (sand / rock / gravel /
scrub) + holes for cave mouths + collision. The dune field is baked **offline** with the Werner
cellular automaton (§9D: https://smallpond.ca/jim/sand/dunefieldMorphology/index.html,
https://github.com/sjbmcg/maspalomas-dune-mobility) into a 16-bit heightmap, then imported —
asymmetric sawtooth ridges, slip faces at 32°, linear/seif fields for Rub' al Khali, 1–3 star-dune
heroes. Runtime cost: zero generation, just rendering.
**URLs:** https://github.com/TokisanGames/Terrain3D · fallback https://github.com/Zylann/godot_heightmap_plugin
**License:** MIT. **Cost:** free. **Catch:** verify a Godot 4.7 + Android (arm64) Terrain3D release
exists first; if not, use HTerrain (pure GDScript, no binary risk).

### #3 — Quaternius Stylized Nature MegaKit free tier + Kenney Nature Kit (both CC0)
**Why third:** rocks are the #1 scatter prop and the current game has none that look real.
Quaternius gives 27 textured rocks (glTF, direct import); Kenney gives 330 tiny GLB props
(scatter rocks/pebbles, instant import). Together they dress the whole map in one afternoon.
**Do:** import Quaternius rocks as hero/mid boulders; Kenney rocks as MultiMesh scatter;
rescale Kenney ×3–×6 (they ship miniature); **pick one visual style** — do not mix Quaternius
flat-shaded rocks with Poly Haven photogrammetry in the same view.
**URLs:** https://quaternius.com/packs/stylizednaturemegakit.html · https://kenney.nl/assets/nature-kit
**License:** CC0 1.0, both. **Cost:** free (Quaternius free tier; Kenney "Continue without donating").

### #4 — Poly Haven Namaqualand rock scans + Coast Rocks 05 (CC0) → Blender decimate pipeline
**Why fourth:** the "sculpted, not cubes" fix needs at least a few genuinely real rocks. The
Namaqualand scans (10 rocks) and Coast Rocks 05 are photogrammetry — the realism ceiling.
**Do:** decimate to ≤5k tris (hero) / ≤500 (scatter) in Blender per §8F (Voxel Remesh → Decimate →
Smart UV → bake normal+AO to 1K), export .glb. Use for hero boulders, cliff faces and cave mouths
only — 4–6 meshes × scale/rotation/tint variation via MultiMesh.
**URLs:** collection via https://www.cgchannel.com/2024/10/download-poly-havens-free-namaqualand-3d-scan-library/ ·
https://polyhaven.com/a/coast_rocks_05 (🔍, verify slug on site)
**License:** CC0 1.0. **Cost:** free, no account. **Catch:** high-poly source; the decimate pass is
mandatory, not optional.

### #5 — Free footprint/decal system + procedural ripple shader (built in-house, $0)
**Why fifth:** footprints and ripples are the two cheapest "this sand is real" signals, and both
have free paths. (a) **Footprints:** pooled Godot `Decal` nodes (docs:
https://docs.godotengine.org/en/4.0/tutorials/3d/using_decals.html — footprints are an explicit
docs use-case), footprint texture painted from Sand 01; cap ~128 active. (b) **Ripples:** terrain
shader blending two ripple normal layers at different scales/directions (Tripo3D spec:
https://www.tripo3d.ai/3d-prompts/physics-driven-desert-simulation-godot), fading on slip faces
and beyond ~40 m. (c) Later, upgrade footprints to the trail render-target technique
(https://www.spritecook.ai/blog/2d-trail-render-texture-snow-grass-water).
**License:** Godot docs / own code. **Cost:** free. **Do NOT buy** the $7.99–$34.99 footprint/sand
packs until v1 ships and the terrain backend is frozen (Interactive Surface FX excludes Terrain3D).

---

## 13. Gaps / things NOT verified (for the coordinator)
- Individual Poly Haven `/a/<slug>` texture pages were not all opened (browser rate limit at end
  of session); assets are confirmed via the official Poly Haven API, but open each page once before
  downloading to confirm the map set (normal/roughness/displacement) is present at 1K–2K.
- ambientCG license docs page (`docs.ambientcg.com/.../license-information`) was not re-opened
  (rate limit); CC0 status is corroborated by three independent sources — re-check once before shipping.
- No Unsplash/Pexels photo page specifically for Rub' al Khali / Liwa / Al Marmoom / Dubai desert
  was verified; use the Pexels Sahara/Morocco photos in §3A as colour references and search
  "Liwa / Rub al Khali" on Pexels at integration time.
- No verified CC0 modular 3D cave kit exists in this file — caves are a build-it-yourself item (§10).
- Terrain3D Godot 4.7 + Android binary availability is **unconfirmed** — check the releases page
  before committing to it over HTerrain.
- Poly Pizza's current status is unconfirmed; do not rely on it.
- Colour hex values in §4B are synthesised from published palettes, not pixel-sampled from a
  Rub' al Khali photo — sample the §3 references with a colour picker at integration.

## 14. Sources consulted (session log)
Poly Haven (site + API), ambientCG (Ground 054/080 pages), Kenney, Quaternius, KayKit, TextureCan,
OpenGameArt, textures.com (terms), Mixos, CG Channel (Namaqualand), 3d.shep.bot indexes (sand/rock),
geturna/illustrarch/allfloorplans (texture-site comparisons), Pexels (10 photo pages), Unsplash
(CC0 list + Wikimedia Commons records), Hippopx, Gulf News, Copernicus/ESA, NASA/PSI/Geography Realm/
LibreTexts/Canvas of Knowledge (dune science), smallpond.ca + GitHub maspalomas-dune-mobility +
Rescal-snow + Tristan Guest (dune sims), Tripo3D + Shadertoy/Moana + shadcn + Victor Karp (shaders),
Godot docs (decals), SpriteCook (trail texture), REEBOO/Vefects/Iconoclast/Surface Marks (paid FX),
Blender Artists + Blender Magic + 3D Blender Tips (rock sculpting), Terrain3D/HTerrain/TerraBrush
docs + GamePasta/GameDev Academy/Ziva (procedural terrain), Godot Forum (cave light leak),
Sketchfab (rock models), 3DAssets.dev, Coolors + media.io (palettes), Dubai Tourism brand palette.
