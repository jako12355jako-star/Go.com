# R2-C — Water & Vegetation — Desert Storm (Godot 4.7.2)

- Researcher: R2-C — Water & Vegetation
- Date: 2026-12-02
- Game: Desert Storm, Godot 4.7.2, Android target (mid-range phone, e.g. Redmi 13C-class). Mobile renderer is the assumed export renderer unless a source says Forward+ only.
- Scope: water shaders, swimming/buoyancy, wet sand, desert vegetation, wind sway, LOD / MultiMesh optimisation for mobile, oasis design references.
- Method: every URL below was either (a) opened in this session and the licence/download path confirmed on the page itself — marked **VERIFIED (opened 2026-12-02)**, or (b) found only via search results and NOT opened — marked **UNVERIFIED — not opened in this session, do not treat as confirmed**. No URL was invented. No file was downloaded into the project; this file is URLs + written specs only.
- Verification rule applied throughout: a search snippet is not proof of a licence. Where the opened page did not state the licence in its own text, that is said explicitly.

> **Headline for the coordinator:** Desert Storm does not need an ocean. It needs **one small, cheap, readable water system**: a shallow oasis pool + a river/lake strip, depth-tinted, with shore foam, plus a simple swim/float state — and **one vegetation system**: date palms + dry bushes + cacti + reeds, all low-poly, all MultiMesh-instanced, all wind-swayed by one vertex shader. Do NOT import a GPU FFT ocean, a shallow-water fluid solver, or photoreal Poly Haven trees. Those are the three traps this research keeps hitting: they are desktop/Forward+-only, or 50k–1M triangles per plant, and they will kill a mid-range phone.

---

## 1. Water shaders for Godot 4

### 1.1 VERIFIED — Boujie Water Shader (the ocean reference; use as reference, NOT as-is for an oasis)

- URL: https://github.com/Chrisknyfe/boujie_water_shader
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **MIT** — stated on the GitHub repo page ("License: MIT License (MIT)") and `LICENSE.md` in the repo root. Copyright © 2023-present Zach Bernal and contributors (per secondary licence index; the opened page confirms MIT, not the full text).
- Author: Chrisknyfe (Zach Bernal), building on Tom Langwaldt / MrMinimal's Godot 3 water shader.
- Stats on opened page: 190 stars, 11 forks, 152 commits, created 2023-08-03, last commit `25f3c2d`. Also listed in the Godot Asset Library as v1.0.1, 2023-09-22, MIT.
- Format: GDScript + `.gdshader`, Godot addon. Install path on the page: copy `res://addons/boujie_water_shader/` into the project, instantiate a prefab from `res://addons/boujie_water_shader/prefabs/`, see `example/boujie_water_shader/water_shader_examples.tscn`.
- Godot version: stated "Godot 4.1+", tested with Godot 4.1.1-stable. No 4.7-specific test claimed on the page. Expect it to load in 4.7.2 (plain spatial shader + GDScript), but re-test refraction/depth behaviour — Godot 4.3+ changed depth handling (reverse-Z), see §1.3.
- What it does: Gerstner-wave vertex displacement (multiple averaged Gerstner waves), refraction, Fresnel, Snell's window, sea foam modulated by Gerstner waves, **shore foam around solid objects**, depth fog, distance fade, fade-out of vertex waves/foam with distance. Runtime-generated ocean plane with several LOD meshes (fewer polygons further from centre) plus a far plane to the horizon. `CameraFollower3D` node makes the plane follow the camera for an infinite-ocean illusion (wave height from global position). `GerstnerWave` resources (steepness / amplitude / direction / frequency / speed / phase). `WaterMaterialDesigner` node syncs shader parameters from Ocean/CameraFollower settings.
- Mobile performance notes — **the catch**:
  - This is an **ocean** system, not a pond system. The runtime LOD plane generation, screen-texture refraction (`hint_screen_texture`), and multi-wave vertex displacement are all real GPU cost.
  - The README itself gives the optimisation route: copy the shader and comment out `#define` lines to disable features you do not need. For Desert Storm that means: disable refraction, Snell's window, sea foam, and far-plane generation; keep at most 1–2 Gerstner waves or none (an oasis pool barely moves); keep depth fog + shore foam only.
  - No mobile FPS numbers are published on the page. Do not assume it runs at 60 fps on a Redmi 13C. Test the stripped version on-device before committing.
  - Screen-texture refraction does not work in the Compatibility renderer; it needs Forward+ or Mobile. Desert Storm's Android export must therefore use the Mobile renderer at minimum for any refraction-based water.
- Godot 4.7 import notes: drop `addons/boujie_water_shader` in, enable nothing special (it is a shader + scripts, not an editor plugin in the usual sense — the prefabs are scenes). Do NOT use the infinite-ocean `Ocean` node for the oasis; extract `water.gdshader` alone onto a flat `PlaneMesh` sized to the pool/river, and drive it with the stripped `#define` set.
- Verdict: **reference / donor shader, not a drop-in.** Take its shore-foam + depth-fog ideas; do not ship the ocean.

### 1.2 VERIFIED — Free Stylized Water, CC0, Godot 4.7 (godotlearning.com) — BEST FIT for the oasis/river

- URL: https://godotlearning.com/shaders/stylized-water
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0** — stated in the page title itself ("Free Stylized Water (CC0, Godot 4.7)") and on the page. No attribution required.
- Format: single `stylized_water.gdshader` + `water_material.tres` + 2 tileable normal-map PNGs (+ their `.import` files, which carry the normal-map import settings) + the `.gdshader.uid` file (the material finds the shader by that UID — copy the `.uid` too or the material breaks).
- Godot version: **Godot 4.7 explicitly.** This is the only water source in this file that claims 4.7 outright.
- What it does (confirmed on the opened page, with full code walkthrough):
  - Depth from the depth buffer (`hint_depth_texture`, `filter_nearest`): reconstructs the world position behind the water via `INV_PROJECTION_MATRIX` / `INV_VIEW_MATRIX`, then measures water depth **straight down in metres** (`surface_world.y - behind_world.y`). Handles the Forward+/Mobile vs Compatibility NDC difference with `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY` (Vulkan 0–1 vs OpenGL −1–1). The page documents a real bug it caught: without that branch, 561,987 of 587,751 water pixels read as <0.2 m deep under Compatibility and turned to foam.
  - Shallow → deep colour mix: `mix(shallow_color, deep_color, clamp(water_depth / depth_distance, 0.0, 1.0))`, alpha mixed with colour (shallow alpha 0.45, deep 0.94 by default). Defaults: shallow `Color(0.24, 0.80, 0.76, 0.45)`, deep `Color(0.02, 0.17, 0.33, 0.94)`, `depth_distance` 2.0 m.
  - Shore foam from the same depth: `edge = 1 - clamp(water_depth / foam_width, 0.0, 1.0)`, thresholded against the scrolling ripple normals so the band breaks into drifting patches; `foam_width` 0.2 m default (on a 12° shore slope that is ~1 m of foam band). Foam is flat/matte (`normal_scale` forced to 0 under foam).
  - Vertex waves: 4 sine waves, `wave_height` 0.1 m, `wave_length` 4.0 m (other three are 0.71×, 0.53×, 0.37×), `wave_speed` 0.5 (loop repeats every 4 s). **Analytic normals**: slope from the derivative of the sine sum (`a·cos(phase)·k·d`), `NORMAL`/`TANGENT`/`BINORMAL` all tilted — cheaper and more correct than finite differences.
  - Ripples: 2 scrolling tileable normal maps (`hint_normal`, RGTC compression), sampled from world position, scrolled in different directions, slopes added, `NORMAL_MAP_DEPTH = normal_scale` (0.25 default).
  - Seamless loop + `TIME` rollover safety: everything repeats after 2 units of `TIME × wave_speed`; `wave_speed` steps of 0.01 keep the 3600 s default rollover seamless.
- Mobile performance notes: this is the cheapest credible water in this file — one plane, no refraction pass, no screen texture, no compute, no Gerstner. Cost drivers are (1) plane subdivision: vertices ~0.25 m apart (a 48 m plane needs 191 subdivisions per side — that is ~36k vertices for one pool; **shrink the pool plane and/or widen spacing to 0.5 m for a small oasis, wave_height 0.05**), and (2) the depth-texture read, which is free on Forward+/Mobile but **unavailable in Compatibility**. Transparent materials cannot cast shadows and do not appear in the depth texture (only opaque sand/rocks/posts make foam — stated on the page).
- Godot 4.7 import notes (from the page): copy the 6 files into e.g. `res://water/`; add `MeshInstance3D` + `PlaneMesh`, set Size (not node scale) and Subdivide Width/Depth; drag `water_material.tres` into Surface Material Override; leave rotation 0, scale 1, move Y to set water level; opaque geometry must exist under/through the water or it reads as `deep_color`; needs a `WorldEnvironment` + sky + `DirectionalLight3D` (sky reflection + sun glint come from those). Duplicate the `.tres` per water body if colours differ.
- Desert Storm adaptation: recolour shallow to oasis turquoise-green (`(0.25, 0.75, 0.65)`-ish, alpha ~0.5) and deep to dark teal-blue; set `depth_distance` 1.0–1.5 m (oasis pools are shallow — a 2 m range wastes the gradient); `foam_width` 0.15–0.25 m; `wave_height` 0.03–0.06 m (nearly still water); `wave_length` 2–3 m.
- Verdict: **integrate-first candidate #1 for water visuals.** See Top 5.

### 1.3 VERIFIED — Stylized Water for Godot 4.x (godotshaders.com) — usable donor, older code

- URL: https://godotshaders.com/shader/stylized-water-for-godot-4-x/
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **MIT** — footer on the page: "The shader code and all code snippets in this post are under MIT license and can be used freely."
- Format: single spatial shader pasted on the page (copy-paste, no download). Godot 4.3 code per the comment in the shader.
- What it does: depth fade via Beer–Lambert law (`exp(-depth × beer_law_factor)`), shallow/deep colour mix, edge foam (`edge_color`, `edge_scale`), Fresnel, screen-texture refraction sample, 2 scrolling noise textures + a wave texture driving `VERTEX.y`, normal map. Port/combination of kmitt91's stylized water and StayAtHomeDev's water shader (originals linked on the page: https://godotshaders.com/shader/stylized-water-shader/ and https://stayathomedev.itch.io/godot-water-shader-v1 — those two links were present on the opened page but were NOT themselves opened; treat as UNVERIFIED).
- Catches: (a) pre-4.3 depth convention in places (`depth * 2.0 - 1.0` in `calc_depth_fade` / `rim()`); in Godot 4.7 Forward+/Mobile that double-conversion is wrong — the godotlearning shader (§1.2) is the correct 4.7 reference for depth reconstruction, prefer it; (b) needs 3 external textures (noise1, noise2, wave, normalmap) that are NOT supplied on the page — you must provide your own tileable noise/normal maps; (c) screen-texture read = no Compatibility renderer; (d) the page itself notes a known edge-effect bug if two commented lines are enabled.
- Verdict: donor code only. Do not use as the primary water; steal the Beer–Lambert depth-fade idea if §1.2's linear mix looks too flat.

### 1.4 VERIFIED — Realistic Shoreline & Ocean Waves, REBOOT16 (GPU shallow-water solver) — DO NOT USE on mobile; steal the wet-sand idea only

- URL: https://reboot16.itch.io/godot-rsw
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **MIT code, CC0 assets** — stated on the page ("Free", "MIT-licensed code, CC0 assets, no strings").
- Price: **Free.** No account lock mentioned on the page (itch.io download).
- Format: full Godot project + demos; 9 GLSL compute kernels, 6 surface shaders, GDScript runtime (`SimController`), HTML manual (`docs/index.html`).
- Godot version: **Godot 4.7+ explicitly**, Forward+ renderer (compute shaders). "Developed and verified on Windows with NVIDIA. The kernels are standard Vulkan GLSL; other Forward+ platforms are untested."
- What it does: a real GPU shallow-water solver (Kurganov–Petrova 2007 central-upwind finite-volume scheme, up to 2048×2048 cells, 4.2M cells over 2×2 km in the island demo). Breaking waves, shoaling, run-up/backwash, foam carried by the flow field, **sand darkens the instant water covers it and dries over 45 seconds**, foam arcs stranded by draining swash, wave impacts wet walls upward. Plus a standalone 8-component trochoidal/Gerstner deep-water shader. Simulation state exposed as zero-copy GPU textures (`Texture2DRD`: water surface, momentum, foam, **wetness**) — bindable to any material.
- Mobile performance notes — **the disqualifier**: measured on an **RTX 4070 laptop at 1080p** — Beach demo 608×608 cells at 5 cm: 60 fps, solver <5% GPU; Island demo 2048×2048 at 1 m: ~28 fps **render-bound** on that laptop; Open ocean shader-only: 200+ fps. Page states: "A desktop-class GPU. Grid sizes and quality settings scale down." There is **no Android / mobile measurement anywhere on the page**. Compute shaders do not run on the Mobile renderer the way this needs them to, and a Redmi 13C is orders of magnitude below an RTX 4070 laptop. **Do not integrate the solver into Desert Storm.**
- What to take instead: (1) the **wet-sand spec** — wetness as a GPU texture/parameter, sand darkens on contact, dries over ~45 s (see §3); (2) the shoreline-water shader structure (refraction, depth absorption, aeration, foam lace) as a design reference for a *baked/faked* version; (3) the honest-limits section as a template for what to admit in the README.
- Companion repo (same author/system, GPU shallow-water + erodible sand): https://github.com/kanaworksai-hue/beach-sandbox — **UNVERIFIED (not opened in this session)**; search snippet describes two-way coupling of the KP07 solver with an erodible sand heightfield in Godot 4.7 compute shaders. Same mobile disqualifier applies.

### 1.5 Other water shaders / systems (UNVERIFIED unless noted — search results only)

- **Godot Realistic Water (godot-extended-libraries)** — URL: https://github.com/godot-extended-libraries/godot-realistic-water — **VERIFIED (opened 2026-12-02) with a major caveat.** Repo page: 992 stars, 61 forks, default branch `4`, last update 2026-04-15. GitHub licence metadata says **Other (NOASSERTION)**; the README itself says **MIT** (licence badge linking to choosealicense MIT) and names creator UnionBytes / Achim Menzel (AiYori). **Contradiction to resolve before use: GitHub metadata NOASSERTION vs README MIT — read `LICENSE.md` in the repo before integrating, and keep the MIT notice if it is MIT.** README usage still says "Download Godot 3.4.2-stable" — the project is Godot 3-origin; the `4` branch is the Godot 4 port and its completeness is not proven on the page. Features claimed (from awesome-godot listings): realistic water with foam and caustics. **Verdict: do not use as primary water in 4.7.2 without a headless import + visual test; §1.2 is newer, CC0, and 4.7-native.** A Godot 4 fork is mentioned in a forum thread (decryptedchaos/godot-realistic-water) — **UNVERIFIED, not opened; do not use that URL without opening it first.**
- **Tessendorf FFT ocean (tessarakkt/godot4-oceanfft)** — README URL: https://github.com/tessarakkt/godot4-oceanfft/blob/devel/README.md — **UNVERIFIED (not opened in this session).** Search snippets + a secondary research doc describe: MIT licence, requires Godot 4.3+, FFT ocean via compute shaders, CDLOD surface, basic buoyancy, basic underwater effect, whitecaps. Self-described "early work in progress", no tagged releases, last activity Nov 2025, shore interaction / splashes / multiplayer sync on TODO. **Verdict: reference only; FFT + compute = Forward+/desktop, wrong tool for a shallow desert oasis.**
- **Godot Water [FFT] (Water Wizard, itch.io)** — URL: https://waterwizard.itch.io/godot-water — **UNVERIFIED (not opened). PAID — $3.99 USD** (per search result). Claims: built/tested on Godot 4.7.2, GDScript + GLSL, no GDExtension, GPU FFT ocean, wind sea + swell, Beaufort presets, whitecaps, buoyancy, boat wakes, underwater effects, surface queries (height/normal/depth/orbital velocity). Licence restricts resale/redistribution as an asset pack. **Verdict: paid + ocean-scale + FFT = do not buy for Desert Storm.**
- **OceanPro 1.0 (Cornfield Labs, Godot Forum)** — URL: https://forum.godotengine.org/t/oceanpro-1-0-gpu-fft-ocean-system-for-godot-4-7/144004 — **UNVERIFIED (not opened). PAID — US$25.** Claims: GPU FFT, 3-layer waves, whitecaps, contact foam/wetting, GPU surface sampling + buoyancy, Low/Medium/High/Ultra, Godot 4.7.x, **Forward+ renderer with Vulkan, Windows 10/11 only**. **Verdict: paid + Windows/Forward+-only = do not buy.**
- **Swell — free water system for Godot 4.7.2+ (Godot Forum)** — URL: https://forum.godotengine.org/t/swell-a-free-water-system-for-godot-4-7-2-some-4-8-features/146916 — **UNVERIFIED (not opened). NOT YET AVAILABLE.** Forum post (per search snippet) says addon + tech demo will be free on GitHub, release expected late 2026 or Q1 2027; covers boats/buoyancy/wakes/sailing, floating via shared wave maths. **Verdict: watch-list only; cannot integrate something unreleased. Re-check in Q1 2027.**
- **Cool Water — water shader for Godot 4 (EmaceArt, itch.io)** — URL: https://emaceart.itch.io/emaceart-cool-water-water-shader-for-godot-4 — **UNVERIFIED (not opened). Free** (per search snippet; Unity version of the same water is paid, Godot version released free). Claims: Godot 4.7+, **Forward+ only** (depth-buffer reconstruction, will not start on Compatibility), 1–8 colour bands by depth, world-space caustics projected on the bottom, 5 foam patterns, toon specular + glitter, 3 materials (tropical turquoise / pool blue / green lagoon), demo with lake + 2 pools. **Verdict: promising backup to §1.2 if its Forward+-only requirement is acceptable; open and verify licence before use (licence not stated in the snippet).**
- **Stylized Water — Godot Shaders: Stylized FX pack (ADLq Studio, itch.io)** — URL: https://adielfru.itch.io/stylized-fx-shaders-godot/devlog/1807382/stylized-water-in-godot-4-shallowdeep-colour-shoreline-foam-from-the-depth-texture — **UNVERIFIED (not opened).** Devlog gives a complete minimal depth-tint + foam shader inline (same principle as §1.2, Godot 4.3+ reverse-Z, Forward+/Mobile only) and says the full pack was made/tested in **Godot 4.7.2**; the shader snippet itself is stated free to use. The full pack is a paid itch product; the snippet is free. **Verdict: the inline snippet is a usable fallback if §1.2 is unavailable; the pack itself is paid — do not buy for one shader.**
- **Creating a Stylized 3D Water Shader (gameidea.org)** — URL: https://gameidea.org/2026/02/01/creating-a-stylized-3d-water-shader/ — **UNVERIFIED (not opened).** Tutorial, Godot 4.6, simple noise (no FFT), depth-as-grayscale → colour, underwater fog, Gerstner-like vertex waves, detailed normals. Page notes the finished shader is a **paid download** on the author's asset store; the tutorial text is free to follow. **Verdict: tutorial only.**
- **Godot Asset Library — water filter** — URL: https://godotengine.org/asset-library/asset?page=0&max_results=200&category=&godot_version=&sort=updated&filter=water — **UNVERIFIED (not opened).** Search results confirm Boujie Water Shader is listed there (Shaders 4.1, MIT, Chrisknyfe 1.0.1, 2023-09-22). Use the Asset Library inside the editor as the install route for Boujie rather than a manual zip.

### 1.6 River / lake / oasis specifics — what Desert Storm actually needs

Desert Storm's water is **not** an ocean. The spec that falls out of §1.1–§1.5:

| Water body | Shape | Shader | Notes |
|---|---|---|---|
| Oasis pool | Small ellipse, 8–20 m across, 0.5–1.5 m deep, sand bottom | §1.2 stylized water, recolored (§1.2 adaptation) | The hero water. One `PlaneMesh`, subdivisions ~0.5 m. Palm shadows + reeds at the edge sell it, not wave height. |
| River / wadi strip | Long thin plane following terrain, 3–6 m wide, shallow | Same shader, second `.tres` instance, greener/browner tint, `wave_speed` slightly higher, flow suggested by scrolling normal maps in one direction | Do NOT simulate flow with a fluid solver. Scroll the normal maps + drift the foam band; add a `BoundedBuoyancyWater` current (see §2) for gameplay drift only. |
| Lake (Map 2, if any) | Larger plane, same shader, deeper `depth_distance` | Same shader, `depth_distance` 2–3 m | Only if Map 2 has a real lake; otherwise skip — one water material reused twice is cheaper than three systems. |

Flow-map note: **no verified free Godot 4 flow-map water shader was found in this pass.** Boujie and §1.2 both fake flow by scrolling textures / Gerstner direction. For a river, that fake is sufficient at BR camera distances: set the two normal maps scrolling downstream at different speeds + a slow downstream drift of the foam threshold. Do not add a flow-map texture pipeline (extra texture, extra shader complexity, no proven mobile benefit) until the basic river reads correctly in a screenshot.

Shore foam + depth tint checklist (from §1.2, the verified implementation):
- Foam comes from **depth ≈ 0**, not from a painted mask. That means the sand/terrain under the water edge must actually slope into the water — a flat plane meeting a vertical bank gives a hard foam line; a 10–15° beach slope gives a believable band.
- The bottom must be **opaque** and present in the depth buffer, otherwise the shader falls back to `deep_color` everywhere.
- Keep `foam_width` small (0.15–0.25 m) on gentle slopes; larger values on steep banks look like a glow, not foam.

---

## 2. Swimming & buoyancy in Godot

### 2.1 VERIFIED — Bounded Buoyancy (NPARKYN84 / ValerieX) — BEST FIT for floating props; overkill for the player, useful for boats/crates

- GitHub URL: https://github.com/NPARKYN84/bounded-buoyancy
- Asset Store URL: https://store.godotengine.org/asset/valeriex/bounded-buoyancy/
- Status: **VERIFIED — GitHub page opened 2026-12-02.** Asset Store page NOT opened in this session (search result only) — treat the store listing as UNVERIFIED, the GitHub repo as verified.
- Licence: **MIT** — stated on the opened GitHub page ("License: MIT License (MIT)"), `LICENSE` file in repo root. Also listed on the Asset Store as MIT by ValerieX.
- Author: NPARKYN84 (Godot) / ValerieX (Asset Store publisher). Companion paper: https://doi.org/10.5281/zenodo.23304509 (DOI link present on the opened page; the paper itself was NOT opened).
- Godot version: **Godot 4.4+** stated on the opened page. Works with Godot Physics and Jolt. Install from Asset Store (search "Bounded Buoyancy" in editor, Godot 4.7+) or by hand: copy `addons/bounded_buoyancy` into `addons/` and enable under Project Settings → Plugins. Optional native kernel `addons/bounded_buoyancy_native` for Windows/Linux speed-up (Mac: build from `native/`).
- Stats on opened page: created 2026-10-11, 54 commits, 14 releases/tags, 1 star / 0 forks at crawl time (very new repo — the Asset Store version is the established distribution; the GitHub repo is the new home). Demo: `addons/bounded_buoyancy/demo/demo.tscn`, press F6.
- What it does (confirmed on opened page): the key insight is **added mass** — a plain upward force on a body's own mass launches light objects at absurd accelerations (air bubble: 815g first frame with the naive method; 1.99g with Bounded Buoyancy). This plugin puts the submerged water's mass into the body's inertia every physics step (`M = ρ_body·V + C·ρ_water·V_submerged`), so no fall exceeds g and no rise exceeds ~2g. Features: any shape (sphere/box/cylinder/capsule/convex/any mesh, auto-closed), tilt + self-righting (buoyancy at centre of immersed part), settling after a few bobs, `BoundedBuoyancyWater` nodes anywhere (own level/density/waves/Sea State Calm→Phenomenal), confined water that rises with displacement, rivers/currents (slower by the banks), wind + sails, boats (keel/rudder/sail/propeller), flooding/sinking via compartments, cannonballs skipping, fishing, splashes + `water_entered`/`water_exited` signals, balloons/hot-air balloons, full 2D version, hundreds of bodies at once (native kernel).
- Usage (from opened page): add `BoundedBuoyancyBody` (a `RigidBody3D`) + `CollisionShape3D` children; set **Density** kg/m³ (or pick **Made Of**: 21 materials, foam 30 → gold 19,300; water 1000); add a `BoundedBuoyancyWater` node or set Water Level / point Water Surface at a node. The script sets mass, disables built-in gravity/damping, applies weight/buoyancy/drag/righting itself. Size water nodes with **Size**, not by scaling them. Test suite: `godot --headless --fixed-fps 60 --script res://tests/run_tests.gd`.
- Mobile performance notes: no mobile FPS published. Cost is per-body physics, not per-pixel — cheap for a handful of floating crates/boats, and the "hundreds of bodies" claim is desktop + native kernel. For Desert Storm: **use it only for RigidBody3D props** (floating crates, a boat/raft, supply drops in the river). Do NOT put it on the player — the player is a `CharacterBody3D` (kinematic), not a `RigidBody3D`, and this plugin is a rigid-body system.
- Godot 4.7 import notes: copy addon, enable plugin, add nodes as above. Pin the exact release (14 tags exist) and record the commit in the README; the repo is weeks old, so treat the API as moving.
- Verdict: **integrate-first candidate for floating props / boats.** See Top 5.

### 2.2 Simple buoyancy (no addon) — the player swimming spec

No addon is needed for the player. The verified pattern from multiple sources (see §2.3) is:

1. **Water volume:** one `Area3D` per water body (pool/river/lake) with a box `CollisionShape3D` hanging `depth` below the surface and a small `surface_margin` above. `body_entered` / `body_exited` set `in_water`. **Hysteresis is mandatory:** a plain `feet.y < water_level` check flips every frame for a body bobbing at the surface — one measured Godot 4.7 test (pixeldreamerstudio, UNVERIFIED — not opened, see §2.3) reports 157 enter/exit flips in 10 s at 60 fps, 374 at 144 fps, with only 2 cm of jitter. Fix: enter at `surface − 0.15 m`, exit at `surface + 0.15 m` (margin larger than wave height + bob). Implement as a tiny `water_state.gd` (`RefCounted`, `entered`/`exited` signals, `update(feet_y)` every physics frame) — the pattern is described in that source; re-implement it, do not copy-paste unverified code blindly.
2. **Swim state (CharacterBody3D):** while `in_water`: override gravity — spring the body toward a `swim_draft` (feet ~0.3–0.5 m below surface for a wading/swimming capsule), clamp vertical velocity, reduce move speed to ~40–50% of run speed, increase damping/drag (water drag), disable sprint/jump (or allow a weak "jump surfaces" impulse), switch to swim animation, muffle audio + tint the camera when the camera goes under (underwater overlay + fog). On exit: restore gravity/speed, play climb-out once (gated by the hysteresis above so it fires once).
3. **Buoyancy for the player (optional, cheap):** do NOT run rigid-body buoyancy on the player. Instead, sample the *visual* water height at the player's XZ: if using §1.2's shader, the height is the analytic sine sum — re-implement the same 4 sines in GDScript (`get_water_height(x, z, t)`) so the float matches what is seen. Keep wave height tiny (0.03–0.06 m) so a flat water level + draft spring is visually indistinguishable — **simplest correct choice for an oasis: flat water level, no wave-height sampling at all.**
4. **Currents (river only):** add a constant downstream velocity to the player's `velocity` while in the river `Area3D`, scaled by depth (stronger mid-river, weaker at banks — Bounded Buoyancy does this for rigid bodies; mirror the idea with a falloff for the player).

### 2.3 Other swimming / buoyancy sources (UNVERIFIED — search results only, not opened)

- **CBerry22 — Buoyancy in Godot 4 (simple implementation)** — URL: https://github.com/CBerry22/Buoyancy-in-Godot-4/blob/master/Water.gd — **UNVERIFIED (not opened).** Search snippet shows a `Water.gd` (`MeshInstance3D`) with `get_height(world_position)` sampling a noise texture (`noise.get_pixelv`) scaled by `noise_scale`/`wave_speed`/`height_scale`. That is the minimal "sample the wave texture in GDScript" pattern — useful as a 30-line reference for §2.2 step 3 if the team wants wave-matched floating for props without Bounded Buoyancy. Licence not stated in the snippet — **check the repo root before copying anything.**
- **Hydro (godot-extended-libraries, C++ module)** — URL: https://github.com/godot-extended-libraries/hydro — **UNVERIFIED (not opened).** Search snippet: native module for Godot 3 and 4, `HydroRigidBody` + `WaterArea3D`, buoyancy + drag + flow direction, custom wave function, boat thrust/steering nodes. **Catch: must compile Godot from source with the module (`modules/hydro`) — that breaks the Android export pipeline and is a hard no for Desert Storm.** Listed here so the coordinator does not rediscover it as a "solution". Licence per snippet: MIT.
- **2D water + buoyancy (marvfash)** — URL: https://github.com/marvfash/godot-4.x-2d-water-with-bouyancy — **UNVERIFIED (not opened). 2D only** (`Polygon2Dwater`, `RigidBody2D`). Irrelevant to a 3D BR game; listed only to prevent confusion.
- **Interactive water / swimming tutorials (yelzkizi.org)** — URL: https://yelzkizi.org/interactive-water-godot-4-ripples-shaders-buoyancy/ — **UNVERIFIED (not opened).** Tutorial roundup: 2D spring water vs 3D PlaneMesh + shader, Area-based buoyancy, shader height sampling, CharacterBody3D float pattern (Area3D entry, upward velocity every frame, override gravity). Useful as a reading list; no code to integrate.
- **Splash hysteresis (pixeldreamerstudio)** — URL: https://www.pixeldreamerstudio.com/learn/splash-plays-over-and-over-floating-at-water-surface-enter-exit-margin/ — **UNVERIFIED (not opened).** Source of the 157-flips measurement and the 0.15 m margin fix cited in §2.2. Read it before implementing splash sounds.
- **Project Meanwhile — water-physics doc (foxspellcaster)** — URL: https://git.foxspellcaster.com/foxspellcaster/project-meanwhile/src/branch/master/docs/water-physics.md — **UNVERIFIED (not opened).** A real Godot 4.7.2 project's water plan (Jolt, 60 Hz): open sea visual-only, pools as `WaterVolume` Area3D, swimming via draft spring, boat via buoyancy spring, flotsam as RigidBody3D with buoyancy, currents/moods. Good architectural precedent — same split Desert Storm should use (visual sea/pool vs physics volume vs kinematic swim).

---

## 3. Wet sand / darkening near water

### 3.1 What is verified vs what is a spec

**Verified:** REBOOT16 (§1.4, opened) ships a working wet-sand system: "Sand darkens the instant water covers it and dries over 45 seconds", with a sand shader that takes **wetness + caustics**, and the solver exposes wetness as a GPU texture (`Texture2DRD`) bindable to any material. That is the only verified, shipped wet-sand implementation found in this pass.

**Not found as a verified standalone tutorial:** no Godot-specific "wet sand darkening" tutorial/repo with an opened, licence-confirmed page was found. The itch.io product below is search-only. Everything else in this section is therefore a **written spec derived from the verified REBOOT16 behaviour + standard PBR practice**, labelled as such — do not present it as a copied implementation.

### 3.2 VERIFIED-adjacent — Water & Splash VFX (gennai, itch.io) — wet-surface overlay system

- URL: https://gennai.itch.io/water-splash-vfx-godot-4 — **UNVERIFIED (not opened). PAID with a free Lite.** Search snippet: "48 wet surface, water spell and splash presets for Godot 4, in 3D and 2D"; `soak(hit_point)` on a node under any mesh — wet patch spreads from the hit, runs downhill, **darkens and shines, then dries from the edges**; works on skinned characters and multi-material meshes without touching the base material/texture; Godot 4.4+, tested 4.4.1 and 4.7.2, Forward+/Mobile/Compatibility; free Lite zip at the bottom of the page; full version paid (bundle "Weather & Water $7.99" mentioned in snippet — price not confirmed on an opened page, treat as indicative). Licence text is in `LICENSE.txt` in the download; snippet warns to keep `addons/undalux_fx` out of public repos. **No water surface included** — splashes appear at a `surface_y` you supply. **Verdict: interesting for wet *characters/props* (soak on hit), not needed for wet sand; evaluate the free Lite only if the team wants dynamic wetting beyond the static shoreline band. Do not buy before testing the Lite.**

### 3.3 Wet-sand spec for Desert Storm (spec — implement in-house, ~1 shader, no addon)

Desert Storm needs **two** wetness effects, in priority order:

**A. Static shoreline wet band (do this; cheap, always visible).**
- In the terrain/sand shader, add a `wetness` factor computed from **distance to the waterline in world space**: `wet = 1 - smoothstep(0.0, wet_band_width, distance_to_water_edge)` where `wet_band_width` ≈ 0.5–1.5 m, or from **height relative to water level**: `wet = 1 - smoothstep(water_y, water_y + 0.3, world_y)` for the strip just above the waterline (water wicks up sand ~0.2–0.4 m).
- Apply: `ALBEDO *= mix(1.0, 0.45–0.6, wet)` (wet sand is roughly half as bright — Poly Haven sand albedo references darken ~40–55% when wet; use 0.5 as the starting value and tune from a screenshot), `ROUGHNESS = mix(roughness_dry, 0.15–0.25, wet)` (wet sand is glossy — that specular streak at the waterline is what reads as "wet" at distance), `SPECULAR` up slightly.
- Implementation choice: cheapest is a **painted wetness mask** — bake a darkened, glossier sand strip into the terrain texture / vertex colours around the oasis pool and river banks at authoring time (the pool/river do not move, so the wet band never needs to move). That is zero runtime cost and works on every renderer including Compatibility. Do this first.
- Next step up (only if the water level animates): pass the water level as a shader uniform and compute wetness from world Y in the sand shader (one `smoothstep`, negligible cost).

**B. Dynamic wetting + drying (defer; REBOOT16 behaviour, faked).**
- REBOOT16's real behaviour: wet on contact, dry over **45 s**. Fake it for Desert Storm without a solver: when a splash / player / vehicle enters water, stamp a decal (a dark, glossy radial-gradient `Decal` node, or a second sand material patch) at the exit point on the bank; fade its opacity over ~30–45 s with a tween. That gives "wet footprints / wet track where the player climbed out" for the cost of one decal. Only implement if playtesting shows the static band is not enough — it is polish, not core.
- For characters: wet skin/clothes = same trick at small scale (darken + lower roughness on the lower body via a second material or a `soak()`-style overlay). Defer until the character shader pass; the gennai Lite (§3.2) is the fallback if in-house proves fiddly.

**What NOT to do:** do not import the REBOOT16 compute solver to get wet sand (§1.4 — desktop-only); do not use a screen-space wetness pass; do not darken sand by painting a separate dark mesh on top (z-fighting + double draw calls).

---

## 4. Desert vegetation — packs & individual models

Style decision the coordinator must make first: **Desert Storm's vegetation must be low-poly stylized, not photoreal.** Every photoreal tree found is 150k–1M+ triangles; every usable desert plant is low-poly. Mixing the two styles in one map will look broken. The packs below are all low-poly/stylized and mutually compatible (Kenney + KayKit + Quaternius + Polyy.AI all share a flat-colour, low-poly language; Quaternius is the most textured/detailed of the four).

### 4.1 VERIFIED — Polyy.AI [FREE] 3D Desert Plants Pack — BEST FIT for desert flora (the only desert-specific pack found)

- URL: https://polyyai.itch.io/3d-desert-plants-pack
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0 1.0 Universal** — stated on the opened page, with the explicit terms: use commercially, modify/remix, **do not resell unmodified** (packaging the raw files as your own pack is not allowed; remix work is fine).
- Price: **Free.** No account lock mentioned on the page (itch.io direct download).
- Format: **GLB**, PBR textures embedded (base colour + metallic/roughness, **no normal maps**), one mesh + one PBR material per file.
- Contents (from opened page): **39 desert plants** — cacti (saguaro, organ pipe, barrel, prickly pear, pincushion), agaves, aloes, yuccas, sotol, **fan and date palms**, mesquite, palo verde, ironwood and other desert trees/shrubs, plus a dead snag and a saguaro skeleton. Each plant alone, no ground.
- Two downloads: **full-detail** (~51,000–55,000 triangles each — **too heavy for instanced scatter on mobile; use only as hero plants, 1–3 per oasis**) and **low-poly** (decimated to **3,700–12,800 triangles**, same materials/filenames — **use the low-poly set for all scatter; 3.7k tris is still heavy for grass-tier scatter, so reserve it for palms/trees and use Kenney/KayKit for bushes/grass**). 39 preview GIF turntables included.
- Godot 4.7 import notes — **read this before importing**: Y-up, **origin at the centre of the bounding box, normalised to ~1 unit across** — a barrel cactus and a palm ship at the same size; **you must set scale per species in-engine** (e.g. date palm ~6–9 m tall, barrel cactus ~0.6 m). Pivot is NOT at ground level — either re-pivot in Blender (move origin to base) or offset the instance transform by half height in the scatter script. No normal maps = flat PBR, fine for stylized; roughness/metallic embedded.
- Verdict: **integrate-first candidate #1 for vegetation.** The low-poly set is the desert flora core. See Top 5.

### 4.2 VERIFIED — Kenney Nature Kit — BEST FIT for cheap scatter (cacti, palms, bushes, rocks)

- URL: https://kenney.nl/assets/nature-kit
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0** — stated on the opened page ("CC0 License", 330 assets). No attribution required.
- Price: **Free.** Direct download from kenney.nl (the opened page shows a donation interstitial — "Continue without donating…" — no account lock).
- Format: **glTF / FBX / Blend** (per the licence index; the opened page itself lists the pack as 3D, 330 assets, released 2020-04-29, tags nature/tree/rock/foliage). Individual models also downloadable as separate GLBs (per secondary index).
- Contents relevant to Desert Storm (confirmed via secondary credits/indexes, not by opening every model — the pack page itself does not list individual filenames): **330 files** including `cactus_short`, `cactus_tall`, `tree_palm`, `tree_palmBend`, `tree_palmTall`, `tree_palmShort`, `tree_palmDetailedShort/Tall`, `plant_bush` / `plant_bushLarge` / `plant_bushSmall` / `plant_bushDetailed`, `grass` / `grass_large`, `rock_largeA`, `rock_tallB`, `stone_tallA`, `log_large`, `stump_old`, flowers, mushrooms, lily pads (useful for the oasis edge), fences/paths/bridges (useful for oasis dressing).
- **Catches (verified via secondary measurement, flag for the coordinator):**
  - **Scale:** measured across all 329 GLBs, trees have a **median height of 1.33 m**, rocks 0.32 m — Kenney models are miniature-scale. **Apply ~5× uniform scale** before they sit beside Quaternius trees (7–10 m) or a 1.8 m player. Bake the scale into the import (or the MultiMesh transform) once, not per instance.
  - **Triangle count:** median **~166 triangles** per tree — extremely cheap, which is the point. Side-by-side with Quaternius (~3,600 tris/tree) the density difference (~20×) is visible; **use Kenney for distant filler / scatter, Quaternius/Polyy for hero palms, or commit to one style per scene.**
  - **No textures:** flat material colours throughout, median file ~7 KB. Recolouring is a material edit, not a texture edit. That is ideal for a desert palette (recolour foliage to dry olive / dusty green in the material, no texture work).
- Godot 4.7 import notes: drag the `.glb` in; Godot 4 imports glTF natively. Set import scale / use the scatter script's scale. Flat colours + `StandardMaterial3D` = zero texture memory.
- Verdict: **integrate-first candidate for scatter/filler.** See Top 5.

### 4.3 VERIFIED — KayKit Forest Nature Pack — BEST FIT for single-atlas instancing

- URL: https://kaylousberg.itch.io/kaykit-forest
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0** — stated on the opened page ("Free for personal and commercial use, no attribution required. (CC0 Licensed)"). Creator's request (not a licence condition): do not resell unmodified copies or claim authorship.
- Price: **Free tier** (100+ models); **EXTRA $9.99+** (200+ models, modular terrain, 8 colour variations, 1,558 assets total); **SOURCE $14.99+** (.Blend source). **Free tier is sufficient for Desert Storm — do not buy EXTRA/SOURCE unless the coordinator wants the modular terrain.**
- Format: **.FBX, .GLTF, .OBJ**.
- Contents (opened page): **200+ unique (1,500+ including recolours), 1,588 low-poly models total** — trees (varying styles/sizes), bushes, **grass in two styles + cluster sizes, singlesided variation included, unshaded base version for use with grass/vertex shaders**, rocks, terrain (EXTRA). Free tier: 100+ models of trees, rocks, bushes, grass.
- **Why this pack matters for mobile:** all models share **one 1024×1024 gradient atlas texture that can be downsampled to 128×128** — one material, one texture, one draw call per MultiMesh layer. That is the cheapest instancing story in this file. The unshaded grass variant is made for vertex/wind shaders (§5) — use it for dry grass tufts and reeds.
- Catches: stylized forest look (lush green by default) — **recolour the atlas gradient toward dry desert tones** (olive, khaki, dusty green) or the oasis will look like a temperate forest. No desert species (no palm, no cactus) — this pack is bushes/grass/rocks/ generic trees only; palms/cacti come from §4.1/§4.2.
- Godot 4.7 import notes: drag `.gltf` in; keep the single atlas (do not let Godot split it per model); use the unshaded grass meshes with the wind shader in §5.
- Verdict: **integrate-first candidate for grass/bushes/reeds.** See Top 5.

### 4.4 VERIFIED — Quaternius Stylized Nature MegaKit — hero trees + bushes (textured, heavier)

- URL: https://quaternius.itch.io/stylized-nature-megakit
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0 1.0 Universal** — stated on the opened page ("Free to use in personal, educational and commercial projects. (CC0 License)", asset-licence field: Creative Commons Zero v1.0 Universal).
- Price: **Standard free** (99 MB zip); **Pro $9.99+** (172 MB); **Source $14.99+** (684 MB, includes Godot/Unity/Unreal source projects). **Standard is sufficient — do not buy Pro/Source for vegetation.**
- Format: **.FBX, .OBJ, .glTF**. Source version ships with stylized shaders already implemented in Unity (URP), Unreal and **Godot (v4.2.2 stated — works in 4.7.2, re-test the bundled Godot shaders, do not assume)**.
- Contents (opened page): **116 unique models — 40 trees, 35 plants/flowers, 27 rocks, grass, bushes and more.** All textured; tree leaves can be switched for variety (7 leaf variants per secondary sources). Rated 5.0/5 (86 ratings).
- Godot 4.7 import notes: use the Standard `.glTF` files; ignore the bundled Godot 4.2.2 source project except as a reference for the leaf shader. Trees are ~7–10 m tall at import (per secondary measurement) — **check scale against the player on first import; do not assume 1 unit = 1 m across packs.**
- Catches: Ghibli/stylized look (lush, saturated) — needs desert recolouring like KayKit; ~3,600 tris/tree (per secondary measurement) — fine for hero trees, too heavy for thousand-instance scatter (use Kenney/KayKit for scatter, Quaternius for the 5–15 hero palms/trees per oasis).
- Also on quaternius.com (same pack, alternate download): https://quaternius.com/packs/stylizednaturemegakit.html — **UNVERIFIED (not opened)**; the itch.io page above is the verified one.
- Verdict: hero-tree source; not the scatter source.

### 4.5 VERIFIED — Quaternius Ultimate Stylized Nature Pack — palms + tropical plants

- URL: https://quaternius.com/packs/ultimatestylizednature.html
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: **CC0** — the opened page's licence icon/text is not fully extracted in the crawl, but the pack is consistently listed as CC0 in every secondary source checked (including a third-party credits file that records "License: Creative Commons Zero 1.0 Universal (CC0)" with this exact URL), and the page text says "free to use in personal and commercial projects". **Action before integrating: open the `License.txt` inside the downloaded zip and confirm CC0; if it says anything else, stop and report.**
- Price: **Free** (download button on the page; Patreon support is optional and buys Source-kit claim credits — not required).
- Format: **FBX, OBJ, Blend, glTF** (stated on opened page).
- Contents (opened page): **60+ nature assets (63 models per secondary counts), seamless textures + normal maps**, May 2022. Secondary usage records (credits files) list the specific models Desert Storm wants from this pack: **`PalmTree_1`, `PalmTree_3`, `Plant_3`, `Plant_4`, `Lilypad`, `Grass_2`, `BushBerries_1`, `CommonTree_3`, `Willow_2`, `Rock_Moss_1/4`** — i.e. this is the pack with **named palm trees + lilypads + reeds-adjacent plants**. Also per secondary: `trees.glb` (`NormalTree_1`…`5`), `rocks.glb`, `grass.glb` (`Grass_Large_Extruded`, `Grass_Small`), `flower-bushes.glb` (`Plant_2`, `Plant_Flowers`) when split per-collection.
- Godot 4.7 import notes: use the `.glTF` split; palms are the oasis hero — import `PalmTree_1`/`PalmTree_3` first, check frond alpha (leaves use cutout/alpha — set the leaf material to **Alpha Scissor**, not blend, for mobile; see §5).
- Verdict: **palm source #2 (after Polyy §4.1).** If Polyy's date palms read better, use Polyy for palms and this pack for lilypads/undergrowth only.

### 4.6 Other vegetation sources (UNVERIFIED unless noted)

- **Quaternius Ultimate Nature Pack (2019)** — URL: https://quaternius.com/packs/ultimatenature.html — **UNVERIFIED (not opened).** Secondary credits list it as CC0 with models used elsewhere including `tree_palm_01`, `tree_dead_01` (dead/withered tree — useful for desert), `rock_desert_01` (desert rock formation), `tree_oak_01`, `tree_pine_01`. **Open and verify before use; the dead tree + desert rock are the reason to check it.**
- **Quaternius Simple Nature Pack / Stylized Tree Pack / Texture Fantasy Nature Pack** — no direct pack URLs verified in this pass. Do not guess quaternius.com pack slugs; find them from https://quaternius.com/ (opened in search as the index page — **UNVERIFIED as a download source, not opened**) and verify each pack page the same way as §4.4/§4.5.
- **Poly Pizza — palm search (browse + per-model download)** — URL: https://poly.pizza/search/palm — **VERIFIED (opened 2026-12-02) as a search/browse page.** 53 results for "Palm". Confirmed on the opened page: multiple **Palm Tree — Quaternius** entries, **Date palm tree — Poly by Google** at https://poly.pizza/m/f9HQ8FJxn-o (link present on the opened page), Queen/Coconut/Royal/Lady/Umbrella palm — Poly by Google, Palm Tree 01/02 — Jarlan Perez. **Licence is per-model on Poly Pizza — Poly by Google models are CC-BY (attribution required, historically CC-BY 3.0 for Google Poly); Quaternius models are CC0. Check the licence badge on each individual model page before downloading; do not assume the search page licence.** The page also surfaces paid Unity Asset Store picks at the top — **ignore those; they are ads, not Poly Pizza models.** No login required for free models (per secondary sources). Godot import: download the `.glb`/`.gltf` per model.
- **Poly Haven — trees (photoreal, hero-only)** — **No Poly Haven model URL was opened in this session; do not use a guessed polyhaven.com URL.** What the search evidence establishes: Poly Haven has ~20 photoreal tree models (firs, pines, saplings, stumps, **Quiver Tree 02** — a desert succulent/tree from South Africa/Karoo, CC0, by Dario Barresi / Rico Cilliers — relevant as a desert hero), all **CC0**, in `.tar` packages at 1K/2K/4K/8K, FBX or Blend, **file sizes 60 MB–1.2 GB per tree** and **meshes ~150,000 to millions of triangles** (per the FoliMesh guide: https://folimesh.com/blog/free-3d-tree-models-for-games — **UNVERIFIED, not opened**). **Verdict: do not use Poly Haven trees in Desert Storm except possibly one Quiver Tree as a distant hero, decimated hard in Blender first. The triangle + download cost is unjustifiable on mobile.** If the coordinator wants a Poly Haven tree, the integrator must open the specific model page on polyhaven.com, confirm CC0 + the 1K FBX download, decimate to <5k tris, and screenshot it — otherwise skip.
- **LowPolyCrate — Date Palm (700 tris)** — URL: https://lowpolycrate.com/explore?tag=palm — **UNVERIFIED (not opened).** Search snippet: "Date Palm — tall date palm with ringed, gently leaning trunk, crown of arching fronds, hanging clusters of dates. 700 tris. GLB, FBX, OBJ, Blender." Licence not stated in the snippet. **Verdict: interesting because 700 tris is the cheapest date palm found anywhere; open the page, confirm licence + download, before using. If CC0/CC-BY, this becomes the scatter palm.**
- **Vinish.dev — 12 free palm models (CC BY 4.0)** — URL: https://vinish.dev/free-3d-models/palms — **UNVERIFIED (not opened).** Search snippet: coconut palm, **date palm with fruit (~12.5 m tall, straight trunk of diamond leaf bases, 40 stiff grey-green fronds, 4 hanging bunches of orange dates)**, royal palm, fan palm, bottle palm, golden cane palm, banana plant, traveller's palm, tree fern, cycad, mangrove, screw pine. GLB/glTF/OBJ/STL, **CC BY 4.0 (credit required — "credit vinish.dev")**, no login. **Verdict: the most botanically accurate date palm found; CC-BY means a credits line is mandatory. Open and verify before use; use only if Polyy/Quaternius palms fail visually.**
- **OpenGameArt — Nature Pack (extended, Kenney)** — URL: https://opengameart.org/comment/50911 — **UNVERIFIED (not opened; the URL is a comment link, not the pack page — do not use it as the download source).** The pack itself is the same Kenney Nature Pack as §4.2 (CC0, 180× separate OBJ models in the extended version). Use §4.2's kenney.nl page instead.
- **3DAssets.dev — Desert Canyons and Oases set** — URL: https://3dassets.dev/assets?style=low-poly&page=128 — **UNVERIFIED (not opened).** Search snippet lists "Young date palm (2.6k tris)", "Dead date palm (276 tris)", "Mature date palm (4.1k tris, textured trunk, heavy crown, fruit bunch)", "Branched columnar cactus" — all under the site's "free to use and modify in commercial projects without attribution" claim. **Verdict: the dead date palm at 276 tris is notable (dead palms are desert storytelling); open the site, confirm the per-model licence, before using.**

### 4.7 Desert vegetation spec — what to place, per oasis (written spec)

| Species / role | Source | Count per oasis | Notes |
|---|---|---|---|
| Date palm (hero, 6–9 m) | Polyy §4.1 low-poly, or Quaternius §4.5 `PalmTree_1/3`, or LowPolyCrate 700-tri (§4.6, verify first) | 5–12 clustered, not evenly spaced | Cluster in 2–3 clumps; lean trunks 5–10° in random directions; fronds must overhang the water (shade + reflections sell the oasis). |
| Fan palm (secondary) | Polyy §4.1 | 2–4 | Shorter, near the water edge. |
| Dead palm / snag | Polyy §4.1 (dead snag), or 3DAssets dead palm (§4.6, verify) | 1–2 | Storytelling: a dead palm says "desert" louder than ten live ones. |
| Cactus (saguaro / barrel / prickly pear) | Kenney §4.2 (`cactus_tall/short`) for scatter; Polyy §4.1 for hero cacti | Scatter: 15–30 per map sector; hero: 2–3 | Kenney cacti are the cheapest scatter in the file (~166 tris). Do not place cacti *in* the oasis (they grow in dry ground, not at the waterline). |
| Dry bush / shrub | KayKit §4.3, Kenney §4.2 `plant_bush*` | 30–80 per sector (MultiMesh) | Recolour to dusty olive/khaki. The main ground-cover. |
| Dry grass tuft | KayKit §4.3 unshaded grass variant | 100–400 per sector, only near camera (cull at 35 m, §6) | Use the unshaded variant + wind shader (§5). Never place uniform grass — clump it along the wadi/river line and the oasis edge. |
| Reeds / lilypads (water edge) | Quaternius §4.5 `Lilypad`, `Grass_2`; Kenney `lily` | 10–25 at the pool edge | Lilypads only where water is still (oasis pool, not the river). Reeds in a thin ring where water meets sand. |
| Desert tree (mesquite / palo verde / ironwood) | Polyy §4.1 | 3–6 per map | Mid-size shade trees away from the oasis; break up the dune silhouette. |
| Rocks (desert) | Kenney §4.2, KayKit §4.3, Quaternius §4.4 | Scatter with bushes | Rocks are not vegetation but they anchor the planting — a bush without a rock beside it floats visually. |

**Placement rules (design, not engine):** vegetation concentrates where water is or was — oasis ring, wadi/river banks, shaded north sides of dunes/rocks. The open desert between water points is **empty** (1 bush per 50–100 m² at most). That emptiness is what makes the oasis feel like an oasis, and it is also what keeps the triangle budget alive.

---

## 5. Wind sway shaders for vegetation (Godot 4)

### 5.1 VERIFIED — Official Godot docs: "Making trees" — THE reference implementation

- URL: https://docs.godotengine.org/en/4.2/tutorials/shaders/making_trees.html
- Status: **VERIFIED (opened 2026-12-02)**
- Licence: Godot docs (CC BY 3.0 for docs; the shader code on the page is a tutorial snippet — reusable as a pattern; no separate code licence stated on the page).
- Godot version: page is up to date for **Godot 4.2**; the shader is plain spatial GLSL and works unchanged in 4.7.2 (no 4.3+ breaking change affects it).
- The method (confirmed on the opened page, with code):
  1. **Paint vertex colours** on the tree: colour = how much that part sways (trunk base = black/no sway, leaf tips = red/full sway). Any 3D tool's vertex-paint; TreeIt (see §5.2) does it automatically.
  2. **Leaf shader** (`shader_type spatial; render_mode depth_prepass_alpha, cull_disabled, world_vertex_coords;`): `depth_prepass_alpha` (fewer depth artefacts from transparency, leaves cast shadows), `cull_disabled` (leaves visible from both sides), `world_vertex_coords` (sway phase from world position so duplicated/moved trees stay in sync with each other).
  3. **Vertex sway** — the canonical 6 lines:
     ```
     uniform float sway_speed = 1.0;
     uniform float sway_strength = 0.05;
     uniform float sway_phase_len = 8.0;
     void vertex() {
         float strength = COLOR.r * sway_strength;
         VERTEX.x += sin(VERTEX.x * sway_phase_len * 1.123 + TIME * sway_speed) * strength;
         VERTEX.y += sin(VERTEX.y * sway_phase_len + TIME * sway_speed * 1.12412) * strength;
         VERTEX.z += sin(VERTEX.z * sway_phase_len * 0.9123 + TIME * sway_speed * 1.3123) * strength;
     }
     ```
     Each axis uses a slightly different multiplier (~1.12/1.12/1.31) so axes do not sync. Strength is multiplied by the vertex colour's red channel.
  4. **Fragment:** albedo texture + alpha, `METALLIC 0.0`, `ROUGHNESS 1.0`, `TRANSMISSION` colour for back-lighting (fake subsurface scattering — leaves glow when the sun is behind them; essential for palm fronds).
  5. Trunk shader: same, minus alpha/prepass/transmission.
- Mobile-safe approach (this is the answer to the task's "mobile-safe" question): **yes — this is the mobile-safe pattern.** Cost is 3 `sin()` calls per vertex per frame, zero per-frame CPU cost (all GPU, driven by the built-in `TIME`), no textures, no scripts. The only mobile risks are (a) `depth_prepass_alpha` + `cull_disabled` on dense leaf cards = overdraw (see §6 — use Alpha Scissor / `alpha_to_coverage` where possible, and keep leaf cards few), and (b) high vertex counts (sway cost scales with vertices, so keep sway on low-poly palms/bushes/grass, not on 50k-tri hero plants).
- Desert Storm adaptation:
  - **Palms:** sway the fronds only (paint frond tips red, trunk black, frond bases ~0.3). `sway_strength` 0.03–0.08 (palm fronds are stiff — less sway than a leafy tree), `sway_speed` 0.8–1.2. Add a constant lean: `VERTEX.x += wind_bias * COLOR.r` for a prevailing wind direction so all palms lean the same way.
  - **Grass/reeds:** use the KayKit unshaded grass variant (§4.3) with the same shader but `sway_strength` 0.10–0.15 and a bend weighted by UV.y (top bends, base anchored — see §5.2 for the 2D equivalent of the same idea; in 3D use vertex colour or `UV.y`).
  - **Global wind:** drive `sway_speed`/`sway_strength` from **one global uniform** (or a single shared `ShaderMaterial` per species) so a gust event changes every plant at once. Do not give each tree its own material instance with different values — that breaks batching.
  - **MultiMesh + sway:** the shader uses `world_vertex_coords` and `TIME`, so it works identically on MultiMesh instances (phase from world position desyncs neighbouring instances automatically). No per-instance CPU work. Confirm in §6 that the sway shader is applied to the MultiMesh's material, not per instance.
- Verdict: **use this as the single wind shader for all vegetation.** Do not write a second one.

### 5.2 Other wind-sway sources (UNVERIFIED — search results only, not opened)

- **2D Wind Sway for Grass & Foliage (godotshaders.com)** — URL: https://godotshaders.com/shader/2d-wind-sway-for-grass-foliage/ — **UNVERIFIED (not opened). 2D only** (`canvas_item`). MIT (per snippet, © 2026 assetsmith). Features: base anchored, top bends, phase from world X (neighbours desync), gusts rolling across the scene, `sway_strength`/`sway_speed`/`phase_scale`/`wind_bias`/`stiffness`/`pivot_y`/`gust_strength`/`gust_speed`/`curve_amount`. Works Godot 4.3+ (Compatibility/Forward+/Mobile). **Verdict: 2D only — not usable for Desert Storm's 3D vegetation, but the uniform list is a good checklist for the 3D shader's gust parameters.**
- **How to implement a tree moved by wind (dlab.ninja)** — URL: https://www.dlab.ninja/2024/10/how-to-implement-tree-moved-by-wind-in.html — **UNVERIFIED (not opened). 2D** (`canvas_item` tree shader, `Shaders/Tree.gdshader`, wind_strength / horizontal_offset / maximum_oscillation_amplitude). Same verdict as above: 2D pattern only.
- **Create trees with wind effect (Godot Forums + RPG Refuge mirror)** — URLs: https://godotforums.org/d/32248-create-trees-with-wind-effect and https://rpg-refuge.com/threads/create-trees-with-wind-effect.820/ — **UNVERIFIED (not opened).** The useful buried tip in the snippets: use the free program **TreeIt** to generate trees — it **paints the vertex colours for sway automatically** (blue channel, not red: replace `COLOR.r` with `COLOR.b` in the docs shader), exports `.fbx`, Godot 4 imports it. The RPG Refuge mirror adds a warning: **in Godot 4.7.2, loading a text shader for editing has been observed to crash the engine** on the reporter's machines (not in 4.6.3/4.8-dev6) — **flag: test shader editing in 4.7.2 on the team's machines before relying on in-editor shader tweaks; edit `.gdshader` files in an external editor if the crash reproduces.** TreeIt itself was not verified in this pass (no TreeIt download URL opened) — find it via a web search and verify before downloading.
- **GPU Gems 3, Ch. 16 (Crysis vegetation)** — URL: https://developer.nvidia.com/gpugems/GPUGems3/gpugems3_ch16.html — linked from the official Godot docs page (§5.1) as recommended reading. **UNVERIFIED (not opened).** The advanced reference for sway + bending + wind gusts if the team outgrows the docs shader. Desktop-era techniques — take the sway maths, leave the rest.

---

## 6. LOD / MultiMesh optimisation for mobile

### 6.1 VERIFIED — Official Godot docs: Visibility ranges (HLOD)

- URL: https://docs.godotengine.org/en/4.3/tutorials/3d/visibility_ranges.html
- Status: **VERIFIED (opened 2026-12-02)**
- Godot version: docs for **Godot 4.3**; the feature is unchanged in 4.7.2.
- What it says (confirmed on opened page):
  - Visibility ranges are a third tool alongside automatic Mesh LOD and occlusion culling, for large/complex 3D scenes. They work on any `GeometryInstance3D` (`MeshInstance3D`, `MultiMeshInstance3D`, `GPUParticles3D`, `Label3D`, `Sprite3D`, etc.).
  - **Use case for Desert Storm:** show a `MeshInstance3D` tree up close, replace it with a `Sprite3D` impostor at distance. A single larger mesh can replace several smaller meshes at distance (HLOD), cutting draw calls while preserving culling up close.
  - Properties: `Begin` / `End` (distance band, measured to the instance origin), `Begin Margin` / `End Margin` (hysteresis / fade distance — prevents popping when the camera sits on the boundary), `Fade Mode`: **Disabled** (instant switch, hysteresis only, **best performance — does not force transparent rendering**), **Self** / **Dependencies** (alpha fade, forces transparent rendering during the transition — costs performance; Dependencies is for HLOD with a Visibility Parent).
  - `Visibility Parent`: hide child nodes automatically when the parent (e.g. a merged `BatchOfHouses`) is visible — the HLOD wiring shortcut.
  - **Performance tips on the page:** use simpler materials at distance (disable normal map — especially on mobile — rim, clearcoat, anisotropy, height, subsurface scattering, back lighting, refraction, proximity fade on distant LOD materials; but note that more *unique* materials itself costs performance, so measure); **dithering beats alpha blending for LOD transitions** (faster, no transparency sorting glitches; visible noise during the fade; use `Distance Fade → Object Dither` on the material, Begin/End margins 0, expand Begin/End by the fade distance).
  - Automatic mesh LOD and visibility ranges **can be used at the same time, even on the same mesh**.
- Desert Storm rule from this page: **Fade Mode = Disabled everywhere on mobile.** Accept a hard LOD pop (hidden by distance + silhouette-matched LODs) rather than paying transparent-rendering cost on every transition.

### 6.2 Other LOD / MultiMesh sources (UNVERIFIED — search results only, not opened)

- **Godot 4 Forest Optimization: MultiMesh, LOD and Culling (FoliMesh)** — URL: https://folimesh.com/blog/godot-forest-performance — **UNVERIFIED (not opened).** The most complete forest-performance guide found. Key numbers from the snippet (treat as the author's example budget, not a benchmark): LOD0 0–30 m / 14,490 tris, LOD1 30–70 m / 3,984 tris, LOD2 70–150 m / 1,154 tris, impostor 150 m+ / 2 tris — each level ~3–4× lighter; **"On mobile, divide everything by two or three."** Automatic mesh LOD (meshoptimizer on glTF/FBX import, threshold in pixels, 1 px default, per-node LOD Bias) is good for rocks/buildings but **bad for tree crowns** (hundreds of leaf cards — generic simplification thins/distorts them); use visibility ranges with hand-made LODs for trees instead. Draw-call math: 100 separate trees = hundreds of draw calls (bark + leaves are separate meshes/materials); a detailed tree can be 40,000+ tris; overdraw from transparent leaf cards; shadows redraw every tree per cascade. **Verdict: read this before building the forest system; its budget table is the starting point for §6.4.**
- **How to Build a Forest in Godot 4 That Doesn't Kill Your FPS (FoliMesh / DEV)** — URL: https://mlh.forem.wtf/eviston/how-to-build-a-forest-in-godot-4-that-doesnt-kill-your-fps-multimesh-lod-and-visibility-ranges-1oi6 — **UNVERIFIED (not opened).** Same content as above (same author/guide). Adds the **critical MultiMesh catch**: one `MultiMeshInstance3D` draws any number of copies in **one draw call**, but **all instances share one LOD level, and culling only removes the node as a whole** (Godot issue #76436). Fix: a **grid of chunks**, each with its own MultiMesh per LOD level + its own visibility range (chunk size ~32 m in the example; LOD starts 0/35/80/160 m, cull 400 m). Includes a `ForestChunks.gd` sketch. **Verdict: this chunking pattern is the architecture for Desert Storm's vegetation scatter.**
- **Godot 4: a 400-tree forest in a handful of draw calls (ADLq Studio, itch.io devlog)** — URL: https://itch.io/devlog/1800139/godot-4-a-400-tree-forest-in-a-handful-of-draw-calls-multimesh-visibility-ranges.amp — **UNVERIFIED (not opened).** Concrete recipe with the author's Low Poly Nature Pack (35 models, **one material + one 512 px atlas**): one MultiMesh per asset (not one node per tree), random rotation/scale 0.8–1.25, fixed seed; visibility ranges per layer — big trees to ~120 m, bushes/logs ~60 m, **grass/flowers/mushrooms/reeds to ~35 m with a fade margin**; keep Godot's import-time "Generate LODs" on for GLBs. **Verdict: the 400-tree / handful-of-draw-calls claim is the closest thing to a mobile-relevant data point in this file — but it is the author's pack on unspecified hardware, not a Redmi 13C benchmark. Treat as a recipe, not a guarantee.**
- **Godot Mobile-Optimized Foliage plugin (duffrecords)** — URL: https://github.com/duffrecords/godot-mobile-optimized-foliage — **VERIFIED (opened 2026-12-02).** Licence: **MIT** (repo page). Godot **4.6**, **Mobile renderer**, **MSAA 3D at least 2×** required. A foliage instancing plugin for mobile GPUs (targeting Meta Quest): GPU-instanced leaf cards on a trunk/branch mesh (`MultiMeshInstance3D`, `BakedFoliage` node), **baked per-instance brightness** (`INSTANCE_CUSTOM.r`, computed once at bake time against the DirectionalLight — no per-frame lighting cost), **unshaded** leaf shader (no PBR overhead) with faked light/shadow, **`alpha_to_coverage_and_one`** transparency (MSAA, cheap on tile-based GPUs; page warns: do NOT switch to `blend_mix` — overdraw kills mobile), **LOD impostor**: 4 orthographic views baked into a 1024×1024 (512×512-per-cell) atlas, angle-aware billboard shader cross-fading between views, dithered fade, `lod_switch_distance` / `lod_fade_range` / `lod_cull_distance` exports, blob-shadow `Decal` under each shrub, terrain on a separate render layer so the decal only hits terrain. Repo is tiny (3 commits, 0 stars, created 2025-11-10) — **unproven, single-author, Quest-targeted, not Android-phone-tested.** **Verdict: do not integrate the plugin as-is; steal its three mobile rules (unshaded + baked lighting, alpha-to-coverage, impostor atlas) and apply them to Desert Storm's own MultiMesh vegetation. Revisit only if the team's own impostor pass fails.**
- **Godot docs — Mesh LOD (automatic)** — no direct docs URL was opened in this pass for the automatic-LOD page. The visibility-ranges page (§6.1) links it; the FoliMesh guide (§6.2) summarises it: import-time meshoptimizer LODs, switch by closest bounding-box point + pixel error (Rendering → Mesh LOD → LOD Change → Threshold Pixels, 1 px default). **Do not cite a docs URL for automatic LOD without opening it first.**

### 6.3 How many instances can a mid-range phone handle? — honest answer

**No verified published benchmark was found in this pass that states "a Redmi 13C / mid-range Android phone handles N trees / N MultiMesh instances at 60 fps in Godot 4.7".** Any number presented as a benchmark would be invented. What the sources do establish:

- **Draw calls, not instance count, are the binding constraint.** One `MultiMeshInstance3D` = 1 draw call per mesh/material regardless of instance count (within GPU vertex limits). 400 trees in "a handful of draw calls" (ADLq, §6.2) is achievable *if* they share one material/atlas. The failure mode in the FoliMesh guide is 200 separate trees → thousands of draw calls → frame rate halves.
- **Triangles are the second constraint.** The FoliMesh budget (LOD0 14.5k / LOD1 4k / LOD2 1.2k / impostor 2 tris, halve-or-third on mobile) implies a mobile LOD0 of ~5k tris. Desert Storm's vegetation is far cheaper than that budget: Kenney trees ~166 tris, KayKit low-poly, Polyy low-poly palms 3.7–12.8k tris (the most expensive item — reserve for heroes, not scatter).
- **Overdraw is the silent killer on tile-based mobile GPUs.** Transparent leaf cards layered over each other shade invisible pixels repeatedly. That is why the mobile foliage plugin (§6.2) insists on `alpha_to_coverage` + MSAA and unshaded materials, and why §5.1's `depth_prepass_alpha` matters.
- **Shadows multiply everything.** Every tree is redrawn into the shadow map, once per cascade. Budget: **one directional shadow cascade, 2048 px max, and disable shadow casting on grass/reeds/bushes beyond ~30 m** (or on all vegetation except hero palms — blob-shadow decals are cheaper, §6.2).

**Budget to enforce (team rule, not a sourced benchmark — profile on the Redmi 13C and adjust):**

| Layer | Max instances (whole map) | Tris each (LOD0) | Draw calls | Cull distance |
|---|---|---|---|---|
| Hero date palms | 15–25 | ≤5,000 (Polyy low-poly, decimated if needed) | 1 MultiMesh (or few MeshInstances) | 150 m |
| Desert trees (mesquite etc.) | 20–40 | ≤4,000 | 1 MultiMesh | 120 m |
| Bushes / shrubs | 200–400 | ≤300 (Kenney/KayKit) | 1 MultiMesh per species | 60 m |
| Cacti | 100–200 | ≤300 (Kenney) | 1 MultiMesh | 80 m |
| Dry grass tufts / reeds | 500–1,500 | ≤50 (KayKit unshaded, crossed quads) | 1 MultiMesh | 35 m |
| Rocks (with vegetation) | 200–400 | ≤300 | 1 MultiMesh | 120 m |

Total vegetation draw calls target: **<10**. Total vegetation triangles on screen at once: **<150k** (aim <100k). If the Redmi 13C cannot hold 60 fps at that budget, cut grass first (35 m → 25 m, 1,500 → 800), then bushes, never the hero palms.

### 6.4 LOD / MultiMesh architecture for Desert Storm (written spec)

1. **One MultiMesh per species per LOD band, chunked by 32 m grid cells** (§6.2 chunking pattern — solves the "one MultiMesh = one LOD, no per-instance culling" trap). Chunks outside the camera frustum / beyond cull distance cost nothing.
2. **LOD bands (visibility ranges, Fade Mode Disabled):** LOD0 0–30 m (full mesh + sway), LOD1 30–70 m (decimated mesh, ~¼ tris, sway off — bake a static pose), LOD2 / impostor 70–150 m (crossed-quad billboard or the mobile-foliage 4-view atlas, §6.2), culled beyond 150 m (palms) / 60 m (bushes) / 35 m (grass). Generate LOD1/LOD2 in Blender (Decimate modifier) or via Godot's import-time Generate LODs for rocks only (never for leaf crowns — §6.2).
3. **One material + one atlas per layer.** KayKit's single gradient atlas (§4.3) is the model; Kenney's flat colours are the same idea with no texture. Do not give each species a unique PBR material set.
4. **Sway shader on the MultiMesh material** (§5.1) — GPU-only, world-position phase, no CPU per frame.
5. **Leaves: Alpha Scissor (or `alpha_to_coverage_and_one` + MSAA 2× on Mobile renderer), never `blend_mix`.** Unshaded for grass/reeds; StandardMaterial3D with `TRANSMISSION` for palm fronds only.
6. **Shadows:** hero palms cast; everything else does not (blob decals under hero palms only, §6.2).
7. **Measure on device:** Godot Monitor tab (draw calls, vertices) before/after; profile on the Redmi 13C at 1280×720. If draw calls are <20 and fps is still low, the bottleneck is fragment/overdraw (reduce leaf transparency) or shadows — not instance count.

---

## 7. Oasis design references — how a real oasis looks

### 7.1 What a real oasis looks like (synthesis — use as the art brief)

From the reference photos below, a real desert oasis is **not** a blue swimming pool in yellow sand. Its signature is **contrast + layering**:

- **Water:** still, dark green-to-turquoise, often opaque with algae/silt (not Caribbean clear). It **reflects** the palms — the reflection is frequently more visible than the water itself. Edges are muddy/silty, not sandy-white.
- **Palms:** dense, **clustered** (a grove, not a ring of evenly spaced trees), trunks leaning in different directions, crowns overlapping into a near-continuous canopy that shades the water. Dead fronds hang under the crown (brown skirt) — include that silhouette; a palm without a dead-frond skirt reads as a theme-park palm.
- **Ground:** wet dark sand/mud at the waterline → damp dark earth → dry sand within a few metres. Green is confined to a **narrow ring** (reeds, grass, shrubs) hugging the water; 10 m from the water it is bare sand again. That hard green/brown boundary is the oasis's most recognisable feature from the air and from the ground.
- **Reeds/grass:** thin vertical reeds at the water's edge, lilypads only on the stillest pools, scattered fallen fronds on the ground.
- **Rocks:** dark rocks/boulders at the edge (not pale sandstone everywhere) — they anchor the composition and give the foam/shore something to break against.
- **Light:** harsh midday sun (short shadows, bleached sand) or golden hour (long palm shadows across the water). The water is darkest at midday (reflecting the sky) and most reflective at low sun.
- **Scale cue:** a real oasis pool that supports a palm grove is 10–30 m across. Smaller than that it reads as a puddle; larger and it reads as a lake. Desert Storm's oasis should be **12–20 m across** with **8–15 palms**.

Real-world reference locations to study (named in the photo sources below): **Huacachina, Peru** (dune oasis with a village + palms beside a calm river — aerial, crescent moon, DJI Phantom 4 Pro photo); **Chebika / Tamaghza / Mides Canyon, Tozeur, Tunisia** (palm oasis + canyon + desert mountains); **Sossusvlei / Namib-Naukluft, Namibia** (oasis among high dunes); **Erg Chebbi, Sahara, Morocco** (dunes + palms).

### 7.2 Photo references (licences matter — read before using any photo as a texture/reference)

- **Pixnio — "Oasis" tag (25+ free images)** — URL: https://pixnio.com/tag/oasis — **UNVERIFIED (not opened).** Search snippet lists: Chebika/Tamaghza (Tunisia), Sossusvlei (Namibia), Kerala lagoon palms, Arabian oasis at sunrise, Ait Benhaddou (Morocco) with palms. Pixnio images are generally free to use; **confirm the per-image licence on the page before downloading.**
- **Unsplash photo — Huacachina oasis (Jordan Beltran)** — URL: https://www.sampleshots.com/photos/KQqtFKX6EuM/ — **UNVERIFIED (not opened).** Search snippet: photo by Jordan Beltran on Unsplash, aerial of a dune oasis with village + palms beside a calm river, Huacachina, Peru, uploaded 2019-05-26, 2754×2754, DJI Phantom 4 Pro. **Unsplash Licence is NOT CC0** — free to use (including commercially) but not public domain; do not redistribute the photo itself as an asset. Use as a **visual reference only** (open the Unsplash search for "oasis" / "Huacachina" in a browser; **no Unsplash search URL is given here because none was opened — do not guess one**).
- **Pexels — oasis photos** — **no Pexels URL is given here: no Pexels page was opened in this session.** Search for "oasis" / "desert oasis" / "palm oasis" on pexels.com in a browser. **Pexels Licence is NOT CC0** — free to use, do not redistribute as-is. Use as visual reference only.
- **Freerange Stock — aerial tropical island with palms (CC0)** — URL: https://freerangestock.com/photo/102992/aerial-view-of-tropical-island-with-palm-trees — **UNVERIFIED (not opened).** Search snippet states licence **CC0**, 3500×2333, Unsplash-sourced. Aerial palm + clear water reference (tropical, not desert — use for canopy/water colour, not for sand).
- **StockCake / FreePixel oasis collections** — URLs: https://Stockcake.com/s/oasis-landscape and https://www.freepixel.com/graphics/oasis — **UNVERIFIED (not opened).** Search snippets describe AI/stock oasis renders (turquoise pools, palm rings, canyon walls). **Warning: StockCake/FreePixel content is largely AI-generated stock — do not use as a design reference for realism; the Pixnio/Unsplash photos above are the reliable references.**
- **Wikimedia Commons** — no specific oasis file URL was verified in this pass. Search Commons for "Huacachina", "Chebika oasis", "Sossusvlei" — Commons files carry explicit CC licences per file (many CC BY / CC BY-SA — attribution required). **Do not download from Commons without reading the per-file licence.**

**Rule for the team:** reference photos are for the artists' eyes, not for the game. Do not import a photo as a texture, skybox, or decal without confirming its licence on its own page. The oasis in Desert Storm should be built from the §1.2 water shader + §4 vegetation + §3 wet sand, not from a photo.

---

## 8. Ranked Top 5 — integrate first (water / vegetation)

Ranked by (mobile cost × desert fit × licence cleanliness × Godot 4.7 readiness). All five are free; none requires an account for the free tier.

### #1 — GodotLearning Free Stylized Water, CC0, Godot 4.7 (§1.2)
- URL: https://godotlearning.com/shaders/stylized-water
- **VERIFIED (opened). CC0. Godot 4.7.**
- Why first: the only water in this file that is (a) 4.7-native, (b) CC0, (c) cheap (one plane, depth-tint + foam, no refraction/compute/FFT), and (d) fully explained so the team can recolour it for an oasis. It is the oasis pool + river shader.
- First task: import the 6 files, build a 12–20 m oasis pool plane (subdivisions ~0.5 m), recolour shallow to turquoise-green / deep to dark teal, `depth_distance` 1.0–1.5 m, `wave_height` 0.03–0.06 m, screenshot against a sloped sand bank. Prove the foam band reads before adding anything else.
- Catch: Forward+/Mobile only (no Compatibility); needs opaque sand under the water.

### #2 — Polyy.AI 3D Desert Plants Pack, low-poly set, CC0 (§4.1)
- URL: https://polyyai.itch.io/3d-desert-plants-pack
- **VERIFIED (opened). CC0. Free.**
- Why second: the only desert-specific flora pack found — date/fan palms, cacti, mesquite/palo verde/ironwood, dead snag — with a **low-poly set (3,700–12,800 tris)** alongside the 51k-tri full set. It is the desert's plant identity; everything else in §4 is generic nature recoloured.
- First task: download, take the **low-poly** GLBs only, re-pivot date palm + fan palm + barrel cactus to ground origin in Blender, scale date palm to 6–9 m, screenshot one oasis cluster (5 palms + 2 cacti + 1 dead snag) with the §1.2 water.
- Catch: origin at bbox centre + normalised to 1 unit (must rescale per species); full-detail set is a trap — do not import it.

### #3 — Kenney Nature Kit, CC0 (§4.2) + KayKit Forest Nature Pack, CC0 (§4.3) — the scatter pair (counted as one integration)
- URLs: https://kenney.nl/assets/nature-kit and https://kaylousberg.itch.io/kaykit-forest
- **Both VERIFIED (opened). Both CC0. Both free.**
- Why third: together they are the cheap scatter layer — Kenney for cacti/palms/bushes/rocks (~166 tris, flat colours), KayKit for grass/bushes/rocks on **one 1024→128 atlas** with an **unshaded grass variant made for vertex shaders**. One material per layer, one MultiMesh per species, <10 draw calls for all scatter (§6).
- First task: import Kenney `cactus_tall/short` + `plant_bush*` + `grass_large` (apply ~5× scale) and KayKit unshaded grass; build one 32 m chunk MultiMesh per species with the §5.1 wind shader; cull grass at 35 m, bushes at 60 m; screenshot a wadi bank.
- Catch: Kenney is miniature-scale (median tree 1.33 m — scale ×5); KayKit is lush-green by default (recolour atlas to dusty olive/khaki); neither has a true date palm — that is what #2 is for.

### #4 — Bounded Buoyancy, MIT, Godot 4.4+ (§2.1) — for floating props / boats only
- URL: https://github.com/NPARKYN84/bounded-buoyancy
- **VERIFIED (opened). MIT. Free.**
- Why fourth: the only buoyancy system in this file that is physically correct (added mass — no 815g bubble launches), MIT, 4.4+, and works with the water shader Desert Storm already uses ("your ocean shader draws the water; this does the physics"). It is for **RigidBody3D props** — floating crates, a raft/boat, river debris — not for the player.
- First task: install the addon, pin a release tag, float 3 crates + 1 raft in the oasis pool / river with a `BoundedBuoyancyWater` node + a downstream current; verify they settle and drift instead of launching. Player swimming stays kinematic (§2.2 — Area3D + draft spring + 0.15 m hysteresis), no addon.
- Catch: repo is weeks old (created 2026-10-11, 1 star at crawl) — pin the version; no mobile FPS published; native kernel is Windows/Linux only.

### #5 — Official Godot "Making trees" wind shader + Visibility Ranges (HLOD) — the two docs pages that govern all vegetation (§5.1 + §6.1)
- URLs: https://docs.godotengine.org/en/4.2/tutorials/shaders/making_trees.html and https://docs.godotengine.org/en/4.3/tutorials/3d/visibility_ranges.html
- **Both VERIFIED (opened). Official Godot docs.**
- Why fifth: not an asset — the **rules**. One vertex-colour wind shader (3 `sin()` calls, GPU-only, zero CPU) for every palm/bush/grass, and visibility ranges with **Fade Mode Disabled** for every LOD switch. If the team follows only these two pages, vegetation will be cheap; if it invents its own sway/LOD, it will not.
- First task: implement the docs sway shader once as a shared material (fronds red = sway, trunk black = still, `TRANSMISSION` for back-lit fronds), apply it to the #2/#3 MultiMesh materials, set LOD bands 0–30 / 30–70 / 70–150 m + impostor, and profile draw calls + fps on the Redmi 13C before adding more species.
- Catch: TreeIt tip (§5.2) paints sway in the **blue** channel, not red — adjust the shader if TreeIt is used; a reported Godot 4.7.2 crash when editing text shaders in-editor (unverified report) — edit `.gdshader` externally if it reproduces.

---

## 9. Do-not-integrate list (for the coordinator — prevents wasted work)

| Item | Why not | Source |
|---|---|---|
| REBOOT16 shoreline solver / beach-sandbox | GPU compute, Forward+, RTX 4070 laptop numbers, no mobile measurement — will not run on a phone | §1.4, VERIFIED |
| Any FFT ocean (tessarakkt oceanfft, Water Wizard $3.99, OceanPro $25) | Ocean-scale, compute/FFT, Forward+/desktop; Desert Storm needs a pond | §1.5 |
| Hydro C++ module | Requires compiling Godot from source; breaks Android export | §2.3 |
| Poly Haven photoreal trees | 150k–1M+ tris, 60 MB–1.2 GB per tree, CC0 but unusable on mobile without heavy decimation | §4.6 |
| Godot Realistic Water (godot-extended-libraries) as primary water | Godot 3-origin, `4` branch unproven on the page, licence metadata NOASSERTION vs README MIT — needs a test + licence read first | §1.5, VERIFIED |
| Swell water system | Not released yet (late 2026 / Q1 2027) — watch-list only | §1.5 |
| Full-detail Polyy plants (51–55k tris) | Hero-only at most; never for scatter | §4.1, VERIFIED |
| Paid packs (Quaternius Pro/Source, KayKit EXTRA/SOURCE, gennai full, ADLq Stylized FX pack) | Free tiers cover everything Desert Storm needs — do not spend before the free tiers are proven in screenshots | §§1.5, 3.2, 4.2–4.4 |

## 10. Paid / account-locked flags (complete list from this pass)

- **PAID — do not buy without coordinator approval:** Godot Water [FFT] $3.99 (https://waterwizard.itch.io/godot-water — UNVERIFIED, not opened); OceanPro $25 (https://forum.godotengine.org/t/oceanpro-1-0-gpu-fft-ocean-system-for-godot-4-7/144004 — UNVERIFIED); Quaternius MegaKit Pro $9.99 / Source $14.99 (https://quaternius.itch.io/stylized-nature-megakit — VERIFIED, free Standard is sufficient); KayKit Forest EXTRA $9.99 / SOURCE $14.99 (https://kaylousberg.itch.io/kaykit-forest — VERIFIED, free tier is sufficient); Water & Splash VFX full version, bundle $7.99 mentioned (https://gennai.itch.io/water-splash-vfx-godot-4 — UNVERIFIED, free Lite exists); ADLq Stylized FX pack (paid itch product; the water snippet in its devlog is free — https://adielfru.itch.io/stylized-fx-shaders-godot/devlog/1807382/stylized-water-in-godot-4-shallowdeep-colour-shoreline-foam-from-the-depth-texture — UNVERIFIED); gameidea.org finished water shader (paid download; tutorial free — https://gameidea.org/2026/02/01/creating-a-stylized-3d-water-shader/ — UNVERIFIED).
- **Account-locked:** none of the Top 5 requires an account. itch.io downloads (Quaternius, KayKit, Polyy) work without an account for free/pay-what-you-want files; Kenney has a donation interstitial with a "Continue without donating" path, no account. Poly Pizza: no login for free models (per secondary sources). Sketchfab / RigModels were NOT used — RigModels requires login (per search snippet) and was excluded.
- **Licence traps to re-check at import time:** (1) godot-realistic-water — GitHub NOASSERTION vs README MIT (§1.5); (2) Quaternius Ultimate Stylized Nature — confirm `License.txt` in the zip is CC0 (§4.5); (3) Poly Pizza Poly-by-Google palms — CC-BY, attribution required (§4.6); (4) Vinish palms — CC BY 4.0, credit required (§4.6); (5) Polyy Desert Plants — CC0 but "do not resell unmodified" (§4.1); (6) Unsplash/Pexels photos — free to use, NOT CC0, reference-only (§7.2).

## 11. Verification log (what was opened, what was not)

**Opened and confirmed in this session (2026-12-02):** Boujie Water Shader (GitHub), Bounded Buoyancy (GitHub), godot-realistic-water (GitHub), godotlearning Stylized Water, Godot docs Making Trees, Quaternius Stylized Nature MegaKit (itch.io), KayKit Forest Nature Pack (itch.io), REBOOT16 Godot RSW (itch.io), godot-mobile-optimized-foliage (GitHub), godotshaders Stylized Water for Godot 4.x, Kenney Nature Kit, Quaternius Ultimate Stylized Nature Pack, Poly Pizza palm search, Polyy Desert Plants Pack (itch.io), Godot docs Visibility Ranges (HLOD).

**Search results only — NOT opened, marked UNVERIFIED in the text:** godot4-oceanfft, Water Wizard FFT, OceanPro, Swell, Cool Water, ADLq Stylized FX devlog, gameidea water tutorial, CBerry22 buoyancy, Hydro, marvfash 2D water, yelzkizi interactive water, pixeldreamerstudio splash hysteresis, Project Meanwhile water-physics, gennai Water & Splash VFX, Quaternius Ultimate Nature Pack, LowPolyCrate date palm, Vinish palms, 3DAssets Desert Canyons and Oases, FoliMesh forest guide, FoliMesh free-tree guide, ADLq 400-tree devlog, dlab wind tree, godotforums TreeIt thread, Poly Haven model pages (no direct URL opened — no polyhaven.com URL is asserted in this file), Unsplash/Pexels search pages (no search URL asserted), Pixnio/StockCake/FreePixel/Freerange oasis pages.

**Deliberately not asserted:** no `polyhaven.com/...` model URL, no `unsplash.com/s/...` or `pexels.com/search/...` URL, no quaternius.com pack slug beyond the two opened pages, no TreeIt download URL — none of these was opened, and guessing a URL would violate the brief.

---

*End of R2-C file. Nothing was downloaded into the project. Next step for the coordinator: hand §8 Top 5 to the integrator in order, with the first screenshot gate at #1 (oasis pool + foam) and #2 (one palm cluster) before any river, buoyancy, or grass work.*
