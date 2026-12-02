# R2-D — Sky, Lighting & Cinematic Look

**Game:** Desert Storm (Battle Royale, Godot 4.7.2, Android target — Redmi 13C-class phones)
**Researcher:** R2-D (Sky, Lighting & Cinematic Look)
**Date:** 2026-12-02
**Status:** URLs + written specs only. Nothing downloaded into the project. No game files edited.

> **Verification rule used throughout:** every URL below was either opened directly
> (`browser.open`, page content confirmed) or returned verbatim by web search with
> supporting snippet text. A URL I could not verify is marked **UNVERIFIED** — never
> treat it as confirmed. Licences are stated only where the source page states them;
> "licence not stated" means read the file before shipping it.

---

## 0. The one fact that decides everything: renderer truth table

Desert Storm ships on Android, so the **Mobile renderer** (Vulkan) is the target, with
Compatibility (OpenGL) as fallback. The official docs are unambiguous:

| Feature | Compatibility | Mobile | Forward+ |
|---|---|---|---|
| SDFGI | ❌ | ❌ | ✔️ |
| VoxelGI | ❌ | ❌ | ✔️ |
| SSIL / SSAO / SSR | ❌ | ❌ (SSAO/SSIL/SSR not supported) | ✔️ |
| Volumetric fog + FogVolume | ❌ | ❌ | ✔️ |
| LightmapGI **rendering** | ✔️ (baked maps render) | ✔️ | ✔️ |
| LightmapGI **baking** | ❌ (needs RenderingDevice) | ✔️ (editor only) | ✔️ |
| ReflectionProbe | ✔️ (2/mesh) | ✔️ (8/mesh) | ✔️ (unlimited) |
| Glow, fog (non-volumetric), tonemap, LUT | ✔️ | ✔️ | ✔️ |

Sources (verified via search snippets from the official docs):
- https://docs.godotengine.org/en/4.4/tutorials/rendering/renderers.html
- https://docs.godotengine.org/en/4.4/contributing/development/core_and_modules/internal_rendering_architecture.html
  ("VoxelGI and SDFGI are only available in the Forward+ renderer, not the Mobile or
  Compatibility renderers." / "Volumetric fog: Only available in the Forward+ renderer")

**Consequence for Desert Storm:** SDFGI, VoxelGI, volumetric fog, SSAO, SSR and SSIL
are **desktop-preview-only**. The shipped mobile look must be built from: baked
LightmapGI (static houses/props), ReflectionProbes, one DirectionalLight3D sun with
cascaded shadows, non-volumetric exponential + height fog, sky-driven ambient light,
ACES/AgX tonemapping, glow, and a good sky shader. Anything Forward+-only is a
"screenshot tier", never a gameplay dependency.

---

## 1. Godot 4 sky — built-ins, custom shaders

### 1.1 Official docs (verified)

- **Environment and post-processing (Godot 4.2 docs)** — the master page for sky,
  ambient light, tonemap, glow, fog, adjustments:
  https://docs.godotengine.org/en/4.2/tutorials/3d/environment_and_post_processing.html
- **PhysicalSkyMaterial class reference (4.1 docs)** — full property list:
  https://docs.godotengine.org/en/4.1/classes/class_physicalskymaterial.html
- **Custom sky shaders in Godot 4.0** (official Godot blog, Mar 2020, updated 2021):
  https://godot-website.vercel.app/article/custom-sky-shaders-godot-4-0
  — explains `shader_type sky;`, `EYEDIR`, `LIGHT0_DIRECTION`, converting a built-in
  sky material to a ShaderMaterial and editing it.
- **Docs source (same content, GitHub):**
  https://github.com/godotengine/godot-docs/blob/master/tutorials/3d/environment_and_post_processing.rst

### 1.2 The three built-in sky materials

| Material | What it does | Cost / limits | Best for Desert Storm |
|---|---|---|---|
| **PanoramaSkyMaterial** | 360° panorama image (2:1). HDR (`.hdr`/`.exr`) for real HDR; `.png`/`.jpg` is LDR. | Cheap. Static — no time-of-day unless you crossfade panoramas. | Cheap skybox from a CC0 desert HDRI (see §6). Good fallback / menu background. |
| **ProceduralSkyMaterial** | Gradient sky + up to **4 suns**, colours editable. Sun position auto-derived from the first 4 DirectionalLight3D nodes. | Cheapest procedural option. Not physical; sunset colours must be hand-tuned. | **Default choice for mobile.** Drives day/night by rotating the sun + lerping the 4 colours. |
| **PhysicalSkyMaterial** | Preetham daylight model: Rayleigh + Mie scattering, turbidity, sun disk scale, `night_sky` texture slot. **One sun only**, from first DirectionalLight3D. | Slightly more expensive than Procedural. Fades to black after sunset — **no night sky by itself**; docs say convert to ShaderMaterial and add a night sky for a full day/night cycle. | Best-looking built-in day sky; needs the night-sky workaround for full cycle. |

Key properties (PhysicalSkyMaterial, from class docs): `rayleigh_coefficient` 2.0,
`rayleigh_color` Color(0.3, 0.405, 0.6), `mie_coefficient` 0.005, `mie_color`,
`mie_eccentricity` 0.8, `turbidity` 10.0, `sun_disk_scale` 1.0, `energy_multiplier` 1.0,
`ground_color`, `night_sky` (Texture2D), `use_debanding` true.

**Import notes (Godot 4.7):** Sky is a sub-resource of `Environment` on a
`WorldEnvironment` node. Set `Environment.background_mode = SKY`,
`ambient_light_source = SKY` (or `ambient_light_sky_contribution` < 1.0 + an energy
value) so the sky actually lights the scene. `Sky.radiance_size` controls reflection
quality (lower = cheaper on mobile). Any built-in sky material has a
"Convert to ShaderMaterial" option — the fastest route to a custom desert sky:
convert ProceduralSkyMaterial, then add FBM clouds + sun disc tint in `sky()`.

### 1.3 Custom sky shader repos (verified by opening)

- **GDQuest — godot-4-stylized-sky** (310★, 20 commits, Godot 4)
  https://github.com/gdquest-demos/godot-4-stylized-sky
  Gradient sky (3 colours), twinkling starfield, scrolling volumetric-style clouds,
  sun/moon "astro" sprite positioned from the DirectionalLight3D, shooting stars.
  Optimisation notes in README: remove `TIME` for a static sky; reduce cloud samples.
  Licence: repo contains a `LICENSE` file (GitHub did not classify it); the shader is
  widely cited as MIT (e.g. afarber/godotcraft credits "MIT-licensed Stylized Sky by
  GDQuest"). **Read the LICENSE file before shipping.**
  Import: single `.gdshader` + `.tres`; drop into a `ShaderMaterial` on the Sky.
  Mobile-safe: yes — plain sky shader, no compute.
- **Mahamaya Sky Shader** — see §3.3 (full day/night sky shader, CC-BY 4.0).
- **MMqd Nishita sky** — see §3.4 (physical sky + volumetric clouds, MIT).

**UNVERIFIED:** the standalone official "Sky shaders" docs page URL
(`docs.godotengine.org/.../sky_shaders.html`) — I did not get a verbatim URL from
search; use the Environment docs page above, which links to it.

---

## 2. Day/night cycles in Godot 4

### 2.1 ★ Sky3D — the production-ready answer (VERIFIED by opening)

- **Repo:** https://github.com/TokisanGames/Sky3D
- **Licence:** MIT (confirmed in README + `LICENSE.txt`, © 2023–2026 Cory Petkovsek /
  Tokisan Games). **Caveat:** star-map assets under `assets/thirdparty` have their own
  licences and ask for credit to their author.
- **Stats:** 974★, 72 forks, 321 commits, Godot **4.3+**, actively maintained (v2.1.0,
  2026-05-19).
- **Features:** automatically rotating sun, moon and stars with **moon phases**;
  dynamic atmosphere, fog and clouds that change with the cycle; consolidated lighting
  + camera-exposure controls; game-time management (current time, day length,
  day/night). Works on **Forward, Mobile and Compatibility** renderers (Compatibility
  needs tweaks: `Sky Contribution = 0.75`, `Fog Density = 0.01`).
- **Install:** copy `addons/sky_3d` → project `addons/`, enable plugin, delete the old
  `WorldEnvironment`, add a `Sky3D` node. Pure GDScript, no GDExtension.
- **Also listed at:** https://store.godotengine.org/asset/tokisangames/sky3d/ and
  https://gamefromscratch.com/sky3d-add-on-for-godot-by-tokisan-games/
- **Catch:** a store review notes nights can be "pitch-black most of the time" — tune
  the night ambient / moon energy for gameplay readability (a battle-royale night must
  stay playable). Sky3D drives light energy/colour/angle itself; don't fight it by
  editing the child light nodes directly — adjust via `Sky3D` / `SkyDome` settings.
- **Verdict:** **integrate first for the day/night system.** It is the only option
  that is MIT, maintained, mobile-compatible, and complete (sun+moon+stars+fog+clouds)
  in one addon.

### 2.2 TCA Weather System (MIT, Godot 4.6+, mobile-claimed)

- **Repo:** https://github.com/kS222138/TCA_Weather_System
  (repo URL from https://flockbay.com/plugins/tca-weather-system/ ; asset-library
  listing: https://godotengine.org/asset-library/asset/edit/21697 — note this is the
  edit URL returned by search; the public listing is under the same asset ID)
- **Licence:** MIT. Version 1.4.0 (2026-04-24), Godot 4.6+.
- **Features:** complete environment system — Rayleigh + Mie sky shader, 3-layer
  dynamic clouds with wind, **volumetric clouds (custom raymarching)** with
  self-shadowing, day/night cycle with sunrise/sunset, 10+ weather presets, seasons,
  rain/snow/fog, god rays, water shader. Claims "zero-texture, procedurally generated,
  and optimized for mobile devices"; quality table Low/Medium/High/Ultra with
  "Mobile Recommended: Low Quality".
- **Catch:** huge scope (water + weather + seasons) — far more than Desert Storm needs
  for sky/lighting; the volumetric-cloud path will not run on the Mobile renderer
  (volumetric fog/compute is Forward+-only) despite the "mobile optimised" claim, so
  treat the Low preset as the only honest mobile tier and verify on-device. Use it as
  a **reference / cherry-pick source** (sky shader, fog blending, time controller),
  not as a drop-in whole.
- **Note:** I verified this via search snippets + the Flockbay page, not by opening
  the GitHub repo (browser rate-limited at that point). Mark repo contents as
  **search-verified, open-before-integrating**.

### 2.3 Tutorials / code patterns (verified via search)

- **GameDev Academy — "How To Make A Day Night Cycle In Godot 4"**
  https://gamedevacademy.org/godot-day-night-cycle/
  Beginner-friendly: DirectionalLight3D sun + duplicated moon light
  (`Sky Mode = Light Only` on the moon so the sky sun stays the sun), rotate over
  time, change colour/intensity. Free article; project files linked on the page.
- **Ericdataplus — godot-4-ultimate-documentation, §08 3D Rendering**
  https://github.com/Ericdataplus/godot-4-ultimate-documentation/blob/main/08-3d-rendering.md
  Contains a compact day/night snippet: `time_of_day` 0–1, sun rotation
  `(time_of_day - 0.25) * TAU`, `light_energy = max(sin(time*PI), 0)`,
  ambient-energy switch day/night. Licence not stated on the page — treat code
  snippets as reference, not a vendored asset.
- **bgrenat — godot-3d-lighting skill (incl. `day_night_cycle.gd`, `sun_controller.gd`)**
  https://github.com/bgrenat/godot-game-dev-studio/blob/HEAD/skills/godot-3d-lighting/SKILL.md
  Sun controller pattern: 15°/hour rotation, energy ramp 06:00–07:00 and 17:00–18:00,
  orange `Color(1.0, 0.7, 0.4)` at dawn/dusk, neutral white midday. Also covers
  VoxelGI vs SDFGI vs LightmapGI and shadow cascades.
- **Ladvien — atmospheric systems research note (Godot 4.x, pixel-art focus but the
  shader analysis is general)**
  https://github.com/ladvien/pixy_terrain/blob/HEAD/slop/research/2026-01-27-godot-atmospheric-systems-sun-moon-stars-wind-clouds.md
  Good formulas: `night_amount = clamp(-LIGHT0_DIRECTION.y, 0, 1)` for star fade;
  day/sunset/night blends from `LIGHT0_DIRECTION.y` in sky shaders; confirms Sky3D
  as the production-ready pick.

### 2.4 How a day/night cycle should work in Desert Storm (spec)

- One `DirectionalLight3D` = sun (rotated by time-of-day), one = moon (opposite phase,
  `sky_mode = Light Only`, dim blue, energy ~0.05–0.15).
- Sun elevation drives everything from one curve: light energy, light colour
  (Kelvin table §6), sky material colours or Sky3D time, fog colour/density,
  ambient energy, tonemap exposure, glow.
- **Match length consideration:** a full 24 h cycle is wrong for a ~15–20 min match.
  Ship **fixed time-of-day presets per match** (golden-hour late afternoon as the
  signature look; midday; dusk; night) with a slow drift within the match, plus an
  optional full cycle in lobby/menu. Sky3D's "day length" can be set very long to
  achieve the slow drift.

---

## 3. Volumetric clouds in Godot

Reality check first: **true volumetric raymarched clouds are a desktop effect.**
They need compute shaders / compositor passes / Forward+ and they cost milliseconds
a phone cannot spare. For Desert Storm the ladder is:

1. **FBM clouds painted into the sky shader** (cheap, mobile-safe) — §3.5/§3.6.
2. **Billboard cloud cards** — `GPUParticles3D` with QuadMesh, or a few large
   transparent planes with a cloud texture, drifting with wind. Near-zero cost,
   reads as clouds at battle-royale camera distances.
3. **Half-resolution raymarched cloud layer inside the sky shader** (`use_half_res_pass`)
   — Mahamaya / GDQuest style. Mid cost; test on the Redmi 13C before committing.
4. **Full volumetric clouds** (clayjohn v2 / SunshineClouds2 / Nishita) — Forward+
   desktop only; use for trailers/screenshots, **not** the shipped Android build.

### 3.1 ★ clayjohn — godot-volumetric-cloud-demo-v2 (VERIFIED by opening)

- **Repo:** https://github.com/clayjohn/godot-volumetric-cloud-demo-v2
- **Stats:** 251★, 22 forks, Godot **4.2+**. By clayjohn (Godot rendering contributor).
- **What it is:** animated clouds from ray marching 3D (Perlin-Worley) noise textures,
  physically accurate atmosphere, automatic time-of-day from sun rotation. V2 renders
  the hemisphere to a texture over 64 frames and interpolates — **~20× faster than v1**.
- **Renderer:** Forward+ **or Mobile** (per README) — but note it uses compute shaders
  (`TextureRD`); "Mobile" here means the Mobile renderer on capable hardware, not a
  low-end phone. Treat as desktop/high-end only until profiled.
- **Licence:** repo has `LICENSE.md`, but GitHub reports licence "Other (NOASSERTION)".
  **Read LICENSE.md before using any code.**
- **Use:** assign `cloud_sky/clouds_sky.tres` to the Environment Sky; attach `sun.gd`
  to the DirectionalLight3D. Reference implementation of Horizon-Zero-Dawn-style
  clouds in Godot — study it, don't ship it on mobile.
- **V1 (older):** https://github.com/clayjohn/godot-volumetric-cloud-demo — same
  author, slower, sky-shader-only approach. (URL from the v2 README; not separately
  opened — **search-verified only**.)

### 3.2 ★ SunshineClouds2 (VERIFIED by opening)

- **Repo:** https://github.com/Bonkahe/SunshineClouds2
- **Licence:** **MIT** (confirmed on page). 644★, 27 forks, Godot **4.4+**.
- **What it is:** fully volumetric procedural clouds as an addon (compositor-based
  since v2.0), paintable density/colour in-editor, MSAA support, fog-compatibility
  slider, view-distance discarding, soft or cartoony styling, fly-through capable.
- **Install:** Asset Library ("Sunshine Clouds 2") or GitHub → enable plugin →
  add `SunshineCloudsDriverGD` node → WorldEnvironment present → "Generate Clouds
  Resource" → add directional light to "Tracked Directional Lights".
- **Tutorials (YouTube, from README):** beginner
  https://www.youtube.com/watch?v=aEDDkGIfwDY and 30-min deep dive
  https://www.youtube.com/watch?v=hqhWR0CxZHA — video IDs from the repo README
  (verified on the opened page).
- **Catch:** compositor/compute-based; **desktop-first**. Outstanding issue: no screen
  space shadows yet. The earlier research note in this project warns CompositorEffect
  GLSL-compute paths can log errors on the Mobile renderer in 4.7.2 — **test on
  Mobile renderer before any integration decision; assume Forward+ only.**
- **Verdict:** best-looking turnkey volumetric clouds for Godot; candidate for
  PC/trailer tier only.

### 3.3 Mahamaya Sky Shader (VERIFIED by opening)

- **Repo:** https://github.com/MahamayaGames-5/Mahamaya-Sky-Shader
- **Licence:** **CC-BY 4.0** (confirmed in README + `LICENSE.md`) — **attribution required**.
- **Stats:** 3★, 1 commit, created 2026-09-07 — **very new, single-author, unproven**.
  Also on itch.io: https://mahamayagames.itch.io/mahamaya-sky-shader and forum thread
  https://forum.godotengine.org/t/mahamaya-sky-shader-a-totally-procedural-and-realtime-sky-shader-for-godot-4/143941
- **What it is:** ONE `.gdshader` file — fully procedural day/night sky, volumetric
  cloud layer with ray-marching + self-shadowing, atmospheric scattering, moon with
  phases, star field. Driven by a single `normalised_time` (0 = midnight, 0.5 = noon).
  Cloud layer uses `use_half_res_pass`; `clouds_samples` 8–32, `shadow_sample` 1–4.
  README gives a full uniform reference (sky colours, sun colours at top/mid/horizon,
  scatter, moon, clouds, stars) and the perf advice: start at `clouds_samples = 8`,
  `shadow_sample = 1` on low-end targets.
- **Catch:** brand-new repo, no community vetting, no demo project, needs noise
  textures supplied (`cloud_shape_sampler`, `cloud_noise_sampler`,
  `high_clouds_sampler`, `moon_texture`). Single-file = easy to audit, easy to fork.
- **Verdict:** the most promising **mobile-plausible** day/night + clouds shader —
  evaluate head-to-head against Sky3D + a cheap FBM sky. Attribution (CC-BY) must be
  kept in credits.

### 3.4 MMqd — godot-nishita-sky-with-volumetric-clouds (VERIFIED by opening)

- **Repo:** https://github.com/MMqd/godot-nishita-sky-with-volumetric-clouds
- **Licence:** **MIT** (confirmed). 135★, 6 forks, 2 releases.
- **What it is:** Nishita physical sky shader (raymarched atmosphere, based on a
  Scratchapixel tutorial) + clayjohn-style raymarched volumetric clouds, Milky Way
  night-sky texture, realistic moon with phases/eclipses (incl. blood moon), sun-coloured
  directional light, quality toggle, clouds on/off.
- **Catch:** **last updated Jul 2023, Godot 4.0-era** — stale; README itself lists
  limitations: "Performance heavy, especially with clouds on", camera must stay below
  clouds, clouds "jumping" bug in TODO, sun saturation hacks. Textures sourced from
  NASA (moon albedo, night-sky HDRI, earth albedo — public-domain NASA imagery).
- **Verdict:** reference/study only. Do not integrate as-is; its Nishita implementation
  is the thing to learn from if a physical sky is ever wanted.

### 3.5 GDQuest stylized sky — clouds (see §1.3)

Scrolling volumetric-style clouds in a plain sky shader, MIT-ish (verify LICENSE),
310★. The cheapest credible cloud look. Good baseline to beat.

### 3.6 godotshaders.com — sky/cloud shaders (search-verified, licence caveat)

Godot Shaders is a community code-sharing site; each shader page shows the full code.
**Licence is not stated on the individual shader pages I saw — check the site's
terms / the shader's header comment before shipping any of them.**

- **Cloudy Sky 3D** (lightweight, FBM clouds + Voronoi starfield, "optimised for
  low-end hardware (2GB–4GB RAM)", stars toggleable):
  https://godotshaders.com/shader/cloudy-sky-3d/
- **AAA Fake Volumetric Clouds** (layered 2D noise, fake volumetric shading, dynamic
  sun lighting, `use_half_res_pass`, by Velvet Katana Studios, "no copyrights"):
  https://godotshaders.com/shader/aaa-fake-volumetric-clouds/
- **Procedural Night Sky – Clouds, Moon & Stars** (fully procedural, no textures,
  tested on Godot 4.7.2 per page):
  https://godotshaders.com/shader/procedural-night-sky-clouds-moon-stars/
- **Procedural Sky Blended Cover, Wind, and Clouds** (Godot 4.4; converts the default
  ProceduralSky, fixes pole pinching, wind + cloud "churning"):
  https://godotshaders.com/shader/procedural-sky-blended-cover-wind-and-clouds/
- **Panoramic textured sky with clouds** (panorama + procedural clouds, Shadertoy
  origin https://www.shadertoy.com/view/4tdSWr):
  https://godotshaders.com/shader/panoramic-textured-sky-with-clouds/
- **Stylized Cloud as texture** (spatial shader for cloud planes/billboards, Godot 4.3):
  https://godotshaders.com/shader/stylized-cloud-as-texture/

### 3.7 Mobile-safe cloud alternatives (spec, no download needed)

- **Billboard clouds:** 6–12 large `QuadMesh` planes (or `GPUParticles3D` quads) at
  150–400 m altitude, unshaded/transparent cloud texture (generate the texture from
  a CC0 photo or from the FBM shader baked to PNG), slow wind drift, fade by distance.
  Cost ≈ one draw call per card with a shared material. This is the shipped-mobile
  recommendation.
- **Skybox clouds:** bake the FBM cloud layer into the sky shader itself (§3.5/§3.6)
  — zero extra draw calls, works on every renderer.
- **Cloud shadows:** real cloud shadows need shadow cookies / screen-space shadows
  (not available on Mobile). Fake it: a large, soft, slowly-moving dark decal/blob
  under a cloud card, or modulate directional-light energy subtly. Do not chase real
  volumetric cloud shadows on mobile.

---

## 4. Fog — Godot 4

### 4.1 Docs (verified via search)

- **Volumetric fog and fog volumes (official docs source):**
  https://github.com/godotengine/godot-docs/blob/master/tutorials/3d/volumetric_fog.rst
  (rendered docs: `docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html` —
  that rendered URL is **UNVERIFIED**; use the `.rst` link above, which was returned
  verbatim.)
- **FogVolume class (4.0 docs):**
  https://docs.godotengine.org/en/4.0/classes/class_fogvolume.html
- **Environment class (fog properties)** — `fog_enabled`, `fog_mode` (exponential /
  depth), `fog_density`, `fog_light_color`, `fog_light_energy`, `fog_sky_affect`,
  `fog_height`, `fog_height_density`, `fog_aerial_perspective`, `fog_depth_begin`,
  `fog_depth_end`, `volumetric_fog_*`:
  https://rokojori.com/en/labs/godot/docs/4.3/environment-class (mirror of the
  official class docs, search-verified)

### 4.2 The three fogs

| Fog | Where it lives | Mobile? | Desert Storm use |
|---|---|---|---|
| **Non-volumetric fog** (exponential or depth) | `Environment.fog_*` | ✅ all renderers | **The shipped fog.** Exponential, density ~0.001–0.005 for haze; `fog_sky_affect` ~0.3–0.5 so the sky isn't eaten; warm `fog_light_color` at golden hour. Depth mode (`fog_depth_begin`/`fog_depth_end`) gives art-directed control of the far fade. |
| **Height fog** | `fog_height` + `fog_height_density` (same non-volumetric system) | ✅ all renderers | **Dust/haze hugging the ground.** Positive `fog_height_density` = denser lower down. Perfect for desert heat haze + dust layer. Negative value inverts it. |
| **Volumetric fog** | `Environment.volumetric_fog_*` + `FogVolume` nodes | ❌ **Forward+ only** | Desktop/trailer tier only. Density is exponential; albedo ~white for mist, darker for smoke; `emission` + `emission_energy` soften harsh shadows; `anisotropy` ~0.7 for god-ray feel; `temporal_reprojection` on to avoid noise. `FogVolume` (ellipsoid/cone/cylinder/box/world) adds/removes fog locally — negative-density FogMaterial *removes* fog. Light `volumetric_fog_energy` per light; set 0 for short-lived lights (muzzle flashes) to avoid ghosting. |

### 4.3 Performance notes

- Volumetric fog cost lives in **Project Settings →
  `rendering/environment/volumetric_fog/volume_size` and `volume_depth`**.
  Community measurements (SourceWeft Godot 4.7 lighting skill, search-verified):
  volume size 64 too low, 256 a good compromise, 512 best; ~+1.5–2.7 ms at 1080p for
  256, ~+3.9 ms for 512. God-ray look wants anisotropy ≈ 0.7 and a shorter length.
  Treat these as starting points, not gospel — profile on the actual phone.
- Non-volumetric fog is nearly free; height fog is the same pass. Use it liberally
  on mobile.
- Docs recommendation: enable **both** fogs together to hide distant areas —
  on mobile that means non-volumetric fog + height fog + a warm haze colour, which
  reads as desert atmosphere without any volumetric pass.
- **Desert dust storms:** a `FogVolume` box + height fog + drifting billboard dust
  particles is the mobile-safe sandstorm; volumetric fog is the desktop version.

---

## 5. Cinematic colour grading / ACES tonemapping

### 5.1 Built-in: Environment tonemap (verified via docs + tutorials)

`Environment.tonemap_mode` (in the WorldEnvironment → Environment resource):
**Linear** (default, clips harshly), **Reinhard** (smooth highlight rolloff, slightly
flat), **Filmic** (film-stock curve), **ACES** (Narkowicz ACES fit — the industry
cinematic curve; S-curve toe + soft shoulder, reaches white ~8–10). Recent Godot 4.x
also lists **AgX** (Blender's default filmic transform; keeps saturated colours from
hue-shifting as they brighten — ACES drifts bright reds toward orange/yellow).
**Verify AgX is present in the 4.7.2 editor** — community material lists it for 4.x,
but I did not open a page that pins the exact version it landed in.

- Docs: https://docs.godotengine.org/en/4.2/tutorials/3d/environment_and_post_processing.html
- Tutorial (Cosmic Learn, search-verified):
  https://www.cosmiclearn.com/godot/post-processing.php — covers tonemap modes,
  glow/bloom, auto-exposure, DOF, SSR/SSAO, LUT colour correction
  (`env.adjustment_color_correction = lut_texture`, `adjustment_saturation`,
  `adjustment_contrast`, `adjustment_brightness`), and the Compositor system.
- Background: https://calculator-toolbox.com/apps/learn/shaders/color-grading/ —
  excellent interactive explainer of clamp vs Reinhard vs ACES vs AgX curves and of
  grading controls (exposure, white balance, saturation, contrast, lift/gamma/gain).

### 5.2 How to get the cinematic desert look (spec)

1. **Tonemap ACES**, `tonemap_exposure` ~1.0–1.15, `tonemap_white` ~ adjust to taste.
   (AgX is the alternative if skin/sand reds shift too orange under ACES — A/B both.)
2. **Glow (bloom):** threshold ~1.0–1.2 so only the sun, muzzle flashes and emissives
   bloom — not the fog wash; `bloom` 0.1–0.2, `blend_mode` Screen/Softlight.
   Keep it minimal on mobile (it is supported on Mobile, but it costs).
3. **Adjustments:** `adjustment_enabled = true`; warm the grade for golden hour —
   contrast ~1.03–1.08, saturation ~0.95–1.05 (desert should not be candy-coloured),
   brightness 1.0. A **LUT** (`adjustment_color_correction`, a 2D LUT texture) is the
   film-style way to bake a per-time-of-day grade: author one LUT per preset
   (golden / noon / dusk / night) in any image editor and swap the texture at runtime.
   LUT works on all renderers including Compatibility.
4. **Auto-exposure:** Forward+ only (`CameraAttributes`). On Mobile use fixed
   `exposure_multiplier` / `tonemap_exposure` per preset instead — do not depend on AE.
5. **Vignette + film grain:** via `CompositorEffect` (Forward+ only) or a cheap
   fullscreen overlay quad / canvas shader on mobile. Keep grain subtle or off on
   low-end.
6. **Fog colour = grade anchor:** warm haze (`#E8C9A0`-ish at golden hour) does more
   for the "cinematic desert" than any LUT.

---

## 6. Desert lighting references — golden hour / late afternoon

### 6.1 Sun colour temperature by time of day (verified)

| Condition | Sun elevation | Colour temp | Light character |
|---|---|---|---|
| Sun on horizon (0–2°) | 0–2° | ~2,000–2,500 K | Deep orange-red, warmest light |
| **Golden hour** | **2–6°** | **~2,500–3,500 K** | Warm gold, soft, long shadows |
| Low sun | 6–15° | ~3,500–4,500 K | Still warm, fading |
| Mid-morning / afternoon | 15–40° | ~4,500–5,000 K | Near-neutral, slightly warm |
| Midday | > 40° | ~5,000–5,500 K | Neutral white, hard shadows |
| Blue hour (sky only) | below horizon | ~10,000 K+ | Cool, even blue |

Sources: https://www.digitalcameraworld.com/features/what-and-when-is-golden-hour-photography
("~2,000 K at sunrise, ~3,500 K golden hour, ~5,500 K midday") and
https://lightplan.app/howto/golden-hour/ (full table above, incl. sun-angle bands).
Also: https://www.photographytalk.com/the-role-of-color-temperature-in-photography-and-how-to-use-it-deliberately/
and https://biologyinsights.com/what-kelvin-is-natural-light-a-look-at-daylight-color/

**Godot translation:** a DirectionalLight3D has no Kelvin input — set `light_color`
directly. Approximate sRGB colours: 2,000 K ≈ `#FF7A1A`–`#FF8C2E` (deep orange);
3,000 K ≈ `#FFB347` (golden amber); 3,500 K ≈ `#FFC46B`; 5,500 K ≈ `#FFF2E0`–`#FFFFFF`
(neutral). Sky/ambient goes the opposite way at golden hour: warm sun + **cool blue
sky fill** (`ambient_light_color` bluish, low energy) is what makes the long shadows
read. Desert dust/haze pushes golden hour even warmer than the table.

### 6.2 Real photo references (free licences, verified via search)

Unsplash photos are free to use (Unsplash licence). The pages below are
SampleShots mirrors of Unsplash photos (photographer, camera, location confirmed in
the snippets) — use them as art-direction reference; download the originals from
Unsplash (search "desert golden hour" / "desert sunset"):

- **Wadi El Hitan, Egypt — dunes at sunset, golden ridges, deep blue sky**
  (Kaŕeem Saleh, Nikon Zfc, 2024-04-27):
  https://www.sampleshots.com/photos/NXvcPmqUeJo/
- **Wadi Rum, Jordan — dunes + rugged cliffs at dusk** (Aleksei Filimonov, 2026):
  https://www.sampleshots.com/photos/jvxTd8LDOJM/
- **Merzouga Desert, Morocco — camel caravan silhouettes, orange sunset**
  (Mehdi El marouazi, Canon EOS RP, 2022-09-01):
  https://www.sampleshots.com/photos/nqqH7np9JGk/
- **Huacachina, Peru — lone figure, warm late-afternoon dune ridges**
  (Jared Schwitzke, iPhone X, 2021-05-21):
  https://www.sampleshots.com/photos/e5m9k5JADBs/
- **Golden dune ridges, wind ripples, long shadows** (Jeremy Bishop, DJI Mavic Air 2,
  2020-07-16): https://www.sampleshots.com/photos/pQ6FrHGKOHI/
- **Dusk silhouette over desert dunes, orange-pink gradient sky**
  (Thomas Marquize, Canon EOS 650D, 2023-01-07):
  https://www.sampleshots.com/photos/Scrb4nwTEXY/
- **Vivid desert landscape at golden hour — CC0** (Evan Kirby, FreeRangeStock):
  https://freerangestock.com/photo/164247/vivid-desert-landscape-at-golden-hour
- **Dubai desert, golden hour, public domain** (Hippopx listing):
  https://www.hippopx.com/en/free-photo-jqicc

**What to steal from these photos:** (1) sky is a gradient — pale yellow at the
horizon → soft pink → pale blue at zenith, never a flat blue; (2) sunlit dune faces
are warm gold, shadow faces are cool mauve/blue — that warm/cool split IS the desert
look; (3) distant dunes fade into warm haze (aerial perspective) — that's fog colour,
not fog density; (4) ripples catch the low sun as thin bright lines — normal-mapped
sand + low sun angle sells it.

### 6.3 Free desert HDRIs (for PanoramaSky / reference)

- **Poly Haven — "Goegap" desert HDRI, CC0, up to 16K HDR/EXR** (Greg Zaal).
  Listed in the aggregator https://3d.shep.bot/assets/free-desert-hdris (which also
  lists "Orange Sunset Desert Dunes" 8K EXR, "Dunes Desert Golden Hour HDRI" 4K,
  "Desert clear sky"). **UNVERIFIED:** the direct Poly Haven page URL for Goegap —
  I could not open the aggregator page (browser rate-limit) to confirm the exact
  Poly Haven slug. Do not guess it; go to polyhaven.com → HDRIs → search "Goegap"
  / "desert". Poly Haven assets are CC0 — free for commercial use, no attribution.
- **BlenderKit** desert HDRIs (Royalty Free, free tier) are also listed on that
  aggregator — check each asset's licence on its own page before use.

---

## 7. Battlefield 6 / Call of Duty: Modern Warfare — lighting breakdowns

### 7.1 Battlefield 6 (Frostbite, 2025-10-10) — Digital Foundry

**Videos (YouTube IDs verified from forum/search snippets):**
- DF PS5 review: https://www.youtube.com/watch?v=B8EuSu_n9b4
  ("Battlefield 6 - PlayStation 5 DF Review - Rock-Solid Performance, Excellent
  Multiplayer")
- DF console face-off (PS5 / PS5 Pro / Xbox Series X|S, every mode):
  https://www.youtube.com/watch?v=oDVDQbgL3Rs
- **Access note:** DF's written articles moved behind their independent site/paywall
  after DF left Eurogamer; the YouTube videos are the free primary source. Summaries
  below are from NeoGAF/ResetEra/TwistedVoxel/AllKeyShop/GameGPU write-ups of those
  videos (search-verified):
  - https://www.neogaf.com/threads/digital-foundry-battlefield-6-playstation-5-df-review-rock-sold-performance-excellent-multiplayer.1688960/
  - https://www.neogaf.com/threads/digital-foundry-battlefield-6-the-big-console-face-off-ps5-ps5-pro-xbox-series-x-s-every-mode-tested.1689154/
  - https://twistedvoxel.com/battlefield-6-console-comparison-ps5-ps5-pro-and-xbox-series-x-deliver-remarkable-parity/
  - https://www.allkeyshop.com/blog/battlefield-6-pc-settings-boost-fps-news-r/
  - https://en.gamegpu.com/test-gpu/action-fps-tps/battlefield-6-open-beta-test-gpu-cpu-obzor-i-sravnenie-graficheskikh-nastroek-a-takzhe-ikh-vliyanie-na-proizvoditelnost

**What BF6 actually does (and the Godot equivalent):**

| BF6 technique (per DF) | What DF found | Free Godot 4 equivalent for Desert Storm |
|---|---|---|
| **No ray tracing at all** (even on PC) | Deliberate: RT skipped for framerate; game still looks strong | Nothing to copy — Godot has no RT GI on mobile anyway. Validates the "no-RT" approach. |
| **SSGI (screen-space GI)** on PS5 Pro + PC | More natural bounce, kills the dark SSAO halos of base PS5 | **SDFGI (Forward+ only)** is the closest Godot analogue; on Mobile, fake it with baked LightmapGI + a warm "bounce" fill light. |
| **GTAO** on base PS5 | Cheaper AO, visible dark halos + temporal smearing | **SSAO (Forward+ only)** in Godot; on Mobile, bake AO into lightmaps / vertex AO. |
| **Coarse GI, light leaking** through barriers | DF's main lighting criticism | Lesson: don't oversell GI. A slightly leaky look is what even AAA ships. |
| **SSR + cube maps** for reflections | Obvious SSR artefacts; Series S drops to cube maps only | **ReflectionProbe** (all renderers) + SSR (Forward+ only). On mobile: probes only. |
| **Low-res sun shadows, visible cascade lines** | Shadows are BF6's weak point even in AAA | Godot: 4 cascades, `directional_shadow_max_distance` ~100–200 m, PSSM splits tuned; accept soft shadows. |
| **Volumetric lighting** (well-defined on PS5 balanced mode) | Kept even in performance mode, scaled back | **Volumetric fog (Forward+)** / height fog + light shafts on Mobile. |
| **Performance lesson** | Sun Shadow Quality + SSAO&GI are the two biggest FPS costs on PC (up to 14 FPS for SSAO Ultra→Low, ~72% total gain from DF's recommended settings) | Same on mobile: shadows + GI are the first things to scale. Ship quality tiers. |

**Older, deeper Frostbite lighting source (free, "buried" GDC 2011 material):**
- **"Lighting You Up in Battlefield 3" — Kenny Magnusson (DICE), GDC 2011.**
  Full slide deck on SlideShare:
  https://www.slideshare.net/slideshow/gdc11-lighting-youupinbattlefield3/37525405
  Real-time radiosity in Frostbite 2, HDR, deferred rendering, dynamic lights in
  destructible worlds. The direct ancestor of BF6's lighting philosophy.
- **"SPU-based Deferred Shading for Battlefield 3 on PS3" — Christina Coffin (DICE),
  GDC 2011:** https://www.slideshare.net/slideshow/spu-based-deferred-shading-for-battlefield-3-on-playstation-3/267764665
- Session index (with the original GDC schedule links):
  https://colinbarrebrisebois.com/tag/battlefield-3/
- **Access note:** GDC Vault itself is account-locked / paid for video; the
  **SlideShare decks above are free** and carry the full technical content.

### 7.2 Call of Duty: Modern Warfare — lighting

**Modern Warfare 4 (2026, Infinity Ward Poland) — Digital Foundry:**
- https://www.digitalfoundry.net/features/inside-call-of-duty-modern-warfare-4-the-new-game-changing-tech-powering-every-mode
  (DF feature, Oct 2026 — free to read per search result)
- Key tech: **brand-new volumetric ray-marched smoke & fog** on a unified voxel
  framework (smoke reacts to gunfire/vehicles, server-synced so all players see the
  same smoke — competitive integrity); **height fog + overhead clouds** on the same
  voxel system; dynamic weather (sun/rain/snow) in open modes; **neural light grid**
  (ML-compressed dynamic AO + GI) replacing screen-space artefacts; SSA + SSBN +
  SSGI screen-space stack; full path tracing kept as **internal reference only**,
  rasterisation optimised to look near-path-traced; RT GI/reflections PC-only.
- **Godot translation:** voxel smoke/fog and neural light grids have **no Godot
  equivalent** — do not chase them. The transferable lessons: (1) fog/smoke must be
  consistent for all players in multiplayer (no client-side randomness in
  gameplay-relevant smoke); (2) optimised rasterisation + good tonemapping beats
  half-baked RT; (3) SSGI-style bounce can be faked with baked GI + probes.

**Modern Warfare (2019 reboot) — Digital Foundry / Eurogamer (free articles):**
- DF trailer tech analysis (PS4 Pro, real-time):
  https://www.playstationlifestyle.net/2019/06/04/digital-foundry-call-of-duty-modern-warfare-trailer-analysis
- Eurogamer write-up of the same DF visit:
  https://gamegeeksnews.com/modern-warfares-engine-revamp-promises-a-generational-leap-in-fidelity-%e2%80%a2-eurogamer-net/
- Key tech: **photogrammetry** PBR materials (scanned objects with real roughness/
  reflectivity); **every light source volumetric** — atmospheric density adjustable
  (dust, humidity, fog); god rays are "actual results of accurately rendering
  volumetric lights", not post-processing; coloured lights blend realistically;
  **skybox lighting sampled from real locations**; **spectral rendering** (IR/thermal
  for night vision); 5× geometry vs prior CoD.
- **Godot translation:** photogrammetry → use Poly Haven / Quaternius CC0 scanned
  assets (see the project's open-source-assets research); volumetric lights →
  volumetric fog on desktop, height fog + fake light shafts on mobile; real-location
  sky sampling → use a real desert HDRI as the PanoramaSky / lighting reference (§6.3).

---

## 8. Godot 4 global illumination — SDFGI vs VoxelGI vs LightmapGI

### 8.1 Docs (verified via search)

- **Renderers comparison (4.4):**
  https://docs.godotengine.org/en/4.4/tutorials/rendering/renderers.html
- **Using SDFGI (official docs source, Polish mirror returned verbatim):**
  https://docs.godotengine.org/pl/4.x/_sources/tutorials/3d/global_illumination/using_sdfgi.rst.txt
  (English rendered page is `.../tutorials/3d/global_illumination/using_sdfgi.html` —
  **UNVERIFIED** as a literal URL; the `.rst.txt` source above is verified.)
- **SDFGI design doc (Juan Linietsky, Godot co-creator)** — DDGI-based, cascades,
  irradiance + occlusion probes:
  https://www.docdroid.net/file/download/YNntL0e/godot-sdfgi-pdf.pdf?e=1790875739&s=4a9a89f3fd2db891b0cbe36122b51076
  (DocDroid mirror of the original design PDF; link returned by search — content is
  the well-known SDFGI paper, but the mirror URL carries expiry parameters; treat as
  a secondary source.)
- **Godot 4.0 SDFGI announcement (godotengine.org, Jun 2020):**
  https://godotengine.org/article/godot-40-gets-sdf-based-real-time-global-illumination/?ref=news.itsfoss.com
- **Internal rendering architecture (GI + volumetric fog availability):**
  https://docs.godotengine.org/en/4.4/contributing/development/core_and_modules/internal_rendering_architecture.html

### 8.2 Comparison

| | **SDFGI** | **VoxelGI** | **LightmapGI** |
|---|---|---|---|
| What | Signed-distance-field GI, DDGI-based, cascades, semi-real-time | Voxel-based GI, per-node bounds | Baked lightmaps (GPU compute bake in editor) |
| Renderer | Forward+ only | Forward+ only | Bake: Forward+/Mobile (editor); render: all incl. Compatibility |
| Setup | Enable in Environment; meshes `GI Mode = Static` | One VoxelGI node per room/area, tight `size` extents | `LightmapGI` node + bake; meshes need UV2 lightmap UVs |
| Dynamic lights | ✅ supported | ✅ fully supported | ❌ baked only (use "Shadowmasking" hybrid for dynamic shadows) |
| Dynamic occluders / emissives | ❌ not supported | Partially | ❌ |
| World size | Any (cascades follow camera) | Small–medium interiors | Any static geometry |
| Performance | **Most demanding GI in Godot** | Moderate | **Free at runtime** (texture lookup) |
| Quality notes | Some light leak; `bounce_feedback` > 0 = multi-bounce; `energy`, `normal_bias`, `probe_bias` tunable | Needs tight bounds or perf tanks | Noisy without denoiser (OIDN/JNLM in Project Settings); bake time grows with map size |
| Desert Storm verdict | **Desktop preview tier only.** Use it to light/grade screenshots and to validate the baked look. Never a runtime dependency. | **Interiors only** (houses, garages): one VoxelGI per building interior on desktop; skip on mobile. | **✅ THE shipped-mobile GI.** Bake the static world (houses, rocks, terrain) once per time-of-day preset; dynamic objects (players, cars) sample it via lightmap + probes. |

### 8.3 Mobile GI recipe (spec — what to actually build)

1. **Baked LightmapGI** for all static geometry, per time-of-day preset (golden-hour
   bake is the hero). Bake in the editor on Forward+/Mobile renderer; ship the
   `.lmbake` data with the project.
2. **ReflectionProbes** at key gameplay spots (town centre, garage, oasis) for
   specular response on cars/weapons.
3. **One warm directional sun + one cool sky ambient** (ambient from sky, energy
   tuned per preset) — this carries 80% of the look.
4. **Fake bounce:** 1–2 dim, shadowless fill lights (or a hemisphere-style ambient
   tweak) under overhangs / on shadow sides, warm sand-bounce colour
   (`#C98F5A`-ish, energy 0.1–0.3). Cheaper than any GI and reads as bounce.
5. **Baked AO:** bake ambient occlusion into lightmaps; never rely on SSAO on mobile.
6. **Quality tiers:** High = baked GI + probes + 4 shadow cascades; Medium = baked GI
   + probes + 2 cascades; Low = ambient + sun only, fog doing the heavy lifting.

---

## 9. Recommended Desert Storm presets (starting values — tune in-editor)

These are **starting values derived from the sources above**, not measured in-engine.
Verify on the Redmi 13C before locking.

### 9.1 Golden hour (signature look — late afternoon, sun ~10°)

- Sun: `rotation_degrees` ≈ (-10° elevation, azimuth to taste), `light_color`
  `#FFB347` (~3,000 K), `light_energy` 1.1–1.3, `shadow_enabled` on, 4 cascades,
  `directional_shadow_max_distance` 150 m.
- Sky: PhysicalSkyMaterial, turbidity 6–10, `rayleigh_color` slightly warm,
  or ProceduralSkyMaterial with horizon `#FF9A3C`, sky `#7FA8D8`, ground `#8A6B4A`.
- Ambient: source Sky, energy 0.35–0.5, sky contribution 0.7.
- Fog: exponential, density 0.0025, `fog_light_color` `#E8B98A`, `fog_light_energy`
  0.8, `fog_sky_affect` 0.4; height fog `fog_height` 0, `fog_height_density` 0.02.
- Tonemap: ACES, exposure 1.05; glow threshold 1.1, bloom 0.15; adjustments
  contrast 1.05, saturation 1.0; golden-hour LUT.
- Clouds: FBM sky-shader clouds, warm-lit (`cloud_color` tinted `#FFD9A8` on the
  sun side), coverage 0.3–0.5.

### 9.2 Midday (harsh desert sun)

- Sun: elevation ~65°, colour `#FFF2DF` (~5,500 K), energy 1.4–1.6, shadows hard
  and short. Sky: deep blue zenith `#3E7CC4`, pale horizon `#CFE0EA`. Fog density
  0.0015, colour `#CFE0EA`. Exposure 1.0. Clouds sparse, white, high.

### 9.3 Dusk / night (playable, not pitch-black)

- Sun below horizon: energy 0, moon light `#7A8FBF`, energy 0.12–0.2.
- Sky: dark blue gradient + stars (Sky3D) or Mahamaya night colours
  (`night_top_color #050C0D`, `night_horizon_color #14191E`).
- Ambient energy 0.08–0.15 — **never 0** (Sky3D's "pitch-black nights" complaint).
- Fog density 0.001, colour `#1A2436`. Tonemap ACES, exposure 1.1. Emissive windows /
  lamps + glow carry the scene; muzzle-flash lights with `volumetric_fog_energy` 0
  on desktop (avoid ghosting).

---

## 10. Ranked Top 5 — integrate first (sky/lighting)

1. **Sky3D (TokisanGames) — MIT — the day/night system.**
   https://github.com/TokisanGames/Sky3D
   One addon gives sun/moon/stars/moon-phases/fog/clouds/exposure on **all three
   renderers**, pure GDScript, maintained, 974★. Set match presets (golden hour hero)
   with slow drift; fix the pitch-black-night complaint with a night ambient floor.
   *First because it replaces five separate systems with one maintained one.*

2. **Built-in PhysicalSkyMaterial + ProceduralSkyMaterial + ACES tonemap + baked
   LightmapGI — $0, built into Godot.**
   Docs: https://docs.godotengine.org/en/4.2/tutorials/3d/environment_and_post_processing.html
   The shipped-mobile look: physical sky by day, ACES grade, baked GI for statics,
   probes for cars/weapons, exponential + height fog. No addon risk, works on every
   renderer. *First because it is the only stack guaranteed to run on the Redmi 13C.*

3. **Cheap FBM clouds in the sky shader (GDQuest stylized sky / Cloudy Sky 3D) +
   billboard cloud cards.**
   https://github.com/gdquest-demos/godot-4-stylized-sky ·
   https://godotshaders.com/shader/cloudy-sky-3d/ ·
   https://godotshaders.com/shader/aaa-fake-volumetric-clouds/
   Mobile-safe clouds with zero compute. Verify the GDQuest LICENSE file and the
   godotshaders.com terms before shipping (licence not stated on shader pages).
   *Third because clouds are the most visible sky feature after the sun, and this is
   the only cloud tier that survives on mobile.*

4. **Mahamaya Sky Shader — CC-BY 4.0 — the all-in-one shader candidate.**
   https://github.com/MahamayaGames-5/Mahamaya-Sky-Shader
   Single-file day/night + raymarched half-res clouds + moon phases + stars, with a
   full uniform reference and low-end starting values (`clouds_samples = 8`).
   Evaluate head-to-head against #1+#3 on the actual phone; keep it if it looks
   better at the same frame cost. Attribution required (CC-BY). *Fourth because it
   is new/unvetted (3★, 1 commit) — promising, not proven.*

5. **Poly Haven CC0 desert HDRIs (Goegap et al.) as PanoramaSky + lighting reference.**
   Source listing: https://3d.shep.bot/assets/free-desert-hdris (CC0, up to 16K).
   Use a golden-hour desert HDRI as the menu/lobby sky and as the colour reference
   for the procedural sky presets; bake its lighting into the golden-hour look.
   *Fifth because it is reference + menu art, not a runtime system — but it is the
   cheapest way to make the sky look like a real desert.*

**Explicitly NOT in the top 5 (desktop/trailer tier only):** clayjohn volumetric
clouds v2, SunshineClouds2 (MIT, but compositor/compute — Forward+), MMqd Nishita
(MIT, but stale 2023 + performance-heavy), SDFGI/VoxelGI/volumetric fog/SSAO/SSR
(Forward+-only — use for screenshots and grading reference, never as a mobile
dependency).

---

## 11. Paid / account-locked flags

| Item | Status |
|---|---|
| GDC Vault **video** (all GDC talks) | **Account-locked / paid** — Vault subscription required for video. The SlideShare slide decks (§7.1) are free and carry the content. |
| Digital Foundry **written articles** (digitalfoundry.net) | **Partially paywalled** since DF went independent; YouTube videos remain free. |
| Mahamaya Sky Shader (itch.io page) | Free; the shader itself is CC-BY 4.0 on GitHub. No payment. |
| zyynx-hub Day/Night & Weather System (itch.io) | **PAID — $14.99**, 2D only (canvas_item) — **irrelevant to Desert Storm 3D**; listed only because it surfaced in search. Do not buy. |
| zyynx-hub Cinematic Shader Pack | **PAID — $9.99**, 2D only. Same verdict. |
| TCA Weather System | Free, MIT. (Asset Library + GitHub.) |
| SunshineClouds2 / Sky3D / clayjohn demo / GDQuest sky / MMqd Nishita | Free, open licences as stated. |
| Poly Haven HDRIs | Free, CC0. |
| Unsplash / Pexels photos | Free (Unsplash licence). |

## 12. UNVERIFIED items (do not cite as confirmed)

- Direct Poly Haven page URL for the "Goegap" HDRI (aggregator page could not be
  opened — browser rate-limit; go to polyhaven.com and search "Goegap").
- Standalone official "Sky shaders" docs page URL (use the Environment docs page).
- Rendered (non-`.rst.txt`) English URL of the official "Using SDFGI" docs page.
- TCA Weather System GitHub repo contents (search + Flockbay verified; repo itself
  not opened — open before integrating).
- AgX tonemapper's exact Godot version of introduction (confirm in the 4.7.2 editor).
- clayjohn v2 exact licence text (LICENSE.md exists in repo; GitHub reports
  NOASSERTION — read the file).
- GDQuest stylized-sky exact licence (LICENSE file exists; widely cited as MIT —
  read the file).
- godotshaders.com shader licences (not stated on the pages seen).

## 12. Sources index (all URLs in this file)

Docs: Environment & post-processing (4.2) · PhysicalSkyMaterial class (4.1) · Renderers
(4.4) · Internal rendering architecture (4.4) · Volumetric fog `.rst` · FogVolume class
(4.0) · Using SDFGI `.rst.txt` · SDFGI announcement (godotengine.org) · Custom sky
shaders blog · Godot docs GitHub mirror.
Repos: TokisanGames/Sky3D (MIT, opened) · Bonkahe/SunshineClouds2 (MIT, opened) ·
clayjohn/godot-volumetric-cloud-demo-v2 (LICENCE.md TBD, opened) ·
MahamayaGames-5/Mahamaya-Sky-Shader (CC-BY 4.0, opened) ·
MMqd/godot-nishita-sky-with-volumetric-clouds (MIT, opened) ·
gdquest-demos/godot-4-stylized-sky (LICENSE file TBD, opened) ·
kS222138/TCA_Weather_System (MIT, search-verified).
Tutorials: GameDev Academy day/night · Cosmic Learn post-processing · calculator-toolbox
colour grading · bgrenat godot-3d-lighting skill · Ericdataplus 08-3d-rendering ·
Ladvien atmospheric-systems note · godotshaders.com (6 shaders) · SourceWeft Godot
4.7 rendering/lighting skill (volumetric fog cost numbers).
References: DigitalCameraWorld golden hour · LightPlan golden-hour guide ·
PhotographyTalk colour temperature · BiologyInsights daylight Kelvin ·
SampleShots/Unsplash desert photos (8) · FreeRangeStock CC0 golden hour ·
Hippopx Dubai desert · shep.bot free desert HDRIs (Poly Haven/BlenderKit).
AAA: DF BF6 PS5 review (YT B8EuSu_n9b4) · DF BF6 console face-off (YT oDVDQbgL3Rs) ·
NeoGAF/ResetEra/TwistedVoxel/AllKeyShop/GameGPU DF summaries · GDC 2011 BF3 lighting
decks (SlideShare, Magnusson + Coffin) · DF MW4 feature (digitalfoundry.net) ·
DF MW 2019 analysis (PlayStation Lifestyle / Eurogamer via GameGeeksNews).

*End of R2-D report.*
