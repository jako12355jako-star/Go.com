# UE5 + Unity 6 Techniques for Desert Storm (Godot 4.7.2)

- **Researcher:** U1 — 2026-12-02
- **Project:** Battle Royale "Desert Storm", Godot 4.7.2, `~/workspace/battle-royale/`
- **Scope:** The game STAYS in Godot. UE5/Unity editors cannot run on this VM (no GPU, 1.5 shared CPUs, ~6 GB RAM) and the game will NOT be rebuilt in another engine. This file harvests their NEWEST techniques and maps each one to a Godot 4.7 equivalent or an open-source implementation we can actually use.
- **Status:** research only. No game files edited, nothing downloaded. Every repo URL below was verified by web search on 2026-12-02 or copied from a sibling research file in `research-reference/` (which verified it first). Anything marked UNVERIFIED was not confirmed and must be checked before use.
- **Sibling files:** `mega-engine-systems.md` (R6), `mega-characters-animation.md` (R1), `mega-world-terrain.md` (R2), `mega-vehicles-weapons.md` (R3), `mega-houses-interiors.md` (R4), `mega-ui-audio.md` (R5), `open-source-assets.md`, `weapons-animation.md`, `reference-summary.md`.

---

## §0 — LICENSE CORRECTION (2026-12-02): the old "Unreal-only / Unity-only" claims are WITHDRAWN

The user corrected the assistant: the licenses are open and free assets CAN be used by anyone in other engines. The assistant re-verified from the vendors' CURRENT pages on 2026-12-02 and the user was RIGHT. The two old claims below are formally withdrawn.

### 0.1 Quixel Megascans — FULLY USABLE IN GODOT (corrected)

- **What changed:** On **5 November 2026** Epic/Quixel made the **full Megascans library (~23,000 photogrammetry-scanned assets) free on Fab indefinitely** ("free for good"), after a short free period in 2024. Listings rolled out free between 5–12 November 2026. Refunds to Epic Account Balance for purchases on/after 1 January 2025.
- **License:** **Fab Standard License.** Epic's press release: *"The Fab Standard License enables you to use the assets, including Megascans, in any game engine or tool you want."* Multiple independent reports confirm Unity and **Godot explicitly included, not just Unreal**. Assets come in FBX and glTF (glTF optimal for UE 5.3+; FBX for Blender/older DCCs), with full PBR map sets (BaseColor, Roughness, Normal, AO, Cavity, Gloss, Specular, Bump, Displacement on the high tier).
- **AI rights:** Quixel updated the terms for ALL Quixel assets — Megascans and Megaplants may now be used to **train AI models** (listings show "Allows usage with AI: Yes"). This is a change from the old Fab EULA NoAI rule, which no longer applies to Megascans.
- **Cautions (read before shipping):**
  - **5 tree packs and 11 scenes are Unreal-only** (per parent brief — VERIFY on each Fab listing; the per-listing license text is binding).
  - **No standalone redistribution** of the raw assets: shipping them inside a game/film is fine; selling or giving away the raw files, a texture pack, or an add-on that bundles them is NOT.
  - **Personal / Professional tiers at $100,000 revenue** over the last 12 months (Epic docs). Fab shows the license type in the download popup — check it there.
  - **Read the license text on each Fab listing before shipping.** The full Fab EULA (Standard License, last updated 1 October 2024) is the binding text.
- **Import path (no UE editor needed):** download free products straight from fab.com (sign-in required, accept license, pick FBX or glTF) → import glTF into Godot 4.7 → PBR maps go into StandardMaterial3D. Alternatively the Epic Games Launcher's Fab export plugin handles Blender 4.x/3.6, Maya, 3ds Max, Cinema 4D 2023–2026, Unity 2022/2023/6. Blender 4.0.2 is already installed on this VM and can process/convert the files.
- **Sources:** https://venogame.com/en/quixel-megascans-free-for-good-game-developers/ · https://twirl.tools/blog/is-megascans-free · https://evermotion.org/articles/show/13351/quixel-megascans-is-free-again-and-this-time-it-s-permanent · https://www.vibestackweekly.com/ai-texture-generator-for-games/ · https://whatvis.com/epic-games-makes-quixel-megascans-library-permanently-free-for-all-creators/ · https://interfacewire.com/articles/epic-makes-quixel-megascans-free-permanently-adding-ai-training-rights

### 0.2 MetaHuman — USABLE IN ANY ENGINE (corrected)

- **What changed:** From **Unreal Engine 5.6** (June 2025; MetaHuman Creator moved in-engine, out of the browser), MetaHuman is covered by the **standard Unreal Engine EULA**. The official license page states verbatim: **"MetaHumans can be used with any engine or creative software."**
- **License (official, https://www.metahuman.com/license and https://www.metahuman.com/faq):**
  - Free for anyone making **under $1 million USD annual gross revenue**; standard Unreal Engine terms above that threshold.
  - MetaHuman characters and animation are classed as **Non-Engine Products** under the UE EULA — use as linear media output OR at runtime in games in other engines **does not trigger royalty obligations** (no 5% cut).
  - Above $1M/year gross revenue, rendering MetaHumans outside Unreal Engine needs an **Unreal Engine seat license** (currently $1,850/seat/year).
  - **MetaHuman for Maya and MetaHuman for Houdini are free on Fab under the Standard License.**
  - **MetaHuman Devkit:** Epic's collection for integrating MetaHuman tech outside UE; it starts with **OpenRigLogic — RigLogic and DNA libraries under an MIT license** (verified via https://www.mimicproductions.com/post/metahuman-explained and the MetaHuman FAQ). This is the portable, Godot-relevant piece.
  - MetaHuman characters/assets **can be sold** on Fab and third-party marketplaces (in the `.mhpkg` package format) — but ONLY characters created with MetaHuman Creator in **UE 5.6 or newer** (UE EULA). Characters created in the old web Creator for UE 5.5 or earlier are licensed under the old MetaHuman Creator EULA and are **UE-only — cannot be sold or distributed on Fab** (https://support.fab.com/s/article/Can-I-sell-characters-created-with-MetaHuman-Creator-on-Fab).
- **Cautions (read before shipping):**
  - **Authoring needs UE 5.6+ installed** — MetaHuman Creator, Mesh to MetaHuman and MetaHuman Animator live inside the UE editor (install UE 5.6+, check "MetaHuman Creator Core Data", enable the plugin). **This VM cannot run the UE editor** (no GPU) — the export pipeline must be solved outside this VM (see §5 item 2).
  - **NO AI TRAINING on MetaHumans, ever:** you may use them in workflows that incorporate AI, but you may NOT use MetaHuman characters or animation curves (or rendered output crafted to replicate MetaHuman) to build/enhance a database or to train/test AI, ML, deep learning or neural networks (UE EULA).
  - **Content acquired under the OLDER Content License addendum may still be UE-only** — check per asset.
  - MetaHuman 5.7 (Nov 2025) added body-conform improvements, joint-based hair art-direction, FBX round-tripping, Linux/macOS Creator support, Python/Blueprint batch API. MetaHuman 5.8 (June 2026) is the current version.
- **Export pipeline options (to be proven by the integration team — NONE verified on this VM yet):**
  1. **UE 5.6+ on a real workstation** (not this VM): create in MetaHuman Creator → export FBX/glTF → import into Godot 4.7, retarget with BoneMap/SkeletonProfileHumanoid. Needs a machine with a GPU — the user's own PC if it can run UE, or a cloud workstation.
  2. **Pre-made MetaHumans from Fab** (created in UE 5.6+, UE EULA): buy/download `.mhpkg` packages, convert to FBX/glTF, import. Requires an Epic account sign-in on Fab.
  3. **MetaHuman for Maya (free, Fab Standard License)** → Maya 2022–2025 → FBX → Godot. Needs Maya, which also cannot run on this VM.
  4. **Community Blender bridges** (e.g. MetaReForge add-on; Epic's official MetaHuman DNA Calibration repo on GitHub, Python + C++) — import MetaHuman DNA/rig into Blender 4.0.2 (installed here), export GLB to Godot. **Verify each bridge's license and Godot 4.7 import before depending on it.**
  5. **MetaHuman Devkit / OpenRigLogic (MIT)** — RigLogic + DNA libraries usable outside UE; the honest long-term path for runtime facial animation in Godot, but it is a library, not a finished addon — integration work required.
- **Sources:** https://www.metahuman.com/license · https://www.metahuman.com/faq · https://www.cgchannel.com/2025/06/you-can-now-sell-metahumans-or-use-them-in-unity-or-godot/ · https://www.mimicproductions.com/post/metahuman-explained · https://wiki.licenseware.io/wiki/twinmotion-realityscan-and-metahuman-licensing/ · https://support.fab.com/s/article/Can-I-sell-characters-created-with-MetaHuman-Creator-on-Fab · https://medium.com/@Jamesroha/a-beginners-guide-to-metahumans-in-unreal-engine-5-6-and-5-7-e9b14fadbf3d

### 0.3 Unity Asset Store — verify per asset, do not blanket-claim

- The Unity Asset Store EULA historically licenses assets for use **with Unity**. The parent brief corrects the old blanket "Unity-only, never usable" claim: **verify the EULA/license text on EACH listing**; some publishers grant broader rights, and some assets ship under their own open license (MIT/CC0). **Rule for this project: an Asset Store asset is usable in Godot ONLY if its own listing/license text permits use outside Unity — read it, screenshot it, record it in the README. Otherwise do not use it.** Prefer the open sources in §5 (Kenney/Quaternius/Poly Haven CC0, Fab Standard License) over Asset Store listings.

### 0.4 Lesson for the whole project (recorded 2026-12-02)

**Re-verify every license from the vendor's CURRENT page before calling it restricted.** Licenses change (Megascans went free 5 Nov 2026; MetaHuman went cross-engine in UE 5.6). A 2024-era article or an old memory entry is not proof. When in doubt: open the vendor's license page, read it, quote it, date it.

---

## §1 — Unreal Engine 5.5 / 5.6 (and 5.7 / 5.8) — technique by technique

Version facts (verified 2026-12-02): UE 5.5 Nov 2024; **UE 5.6 June 2025** (in-editor MetaHuman Creator, faster hardware-ray-traced Lumen, Fast Geometry Streaming experimental, Chaos overhaul, Motion Matching iteration); UE 5.7 Nov 2025 (Nanite Foliage production-ready, Mutable); **UE 5.8 June 2026 is the newest** (MegaLights, Iris replication, Movie Render Graph, Mutable, Chaos Cloth production-ready; Lumen Lite beta; Mesh Terrain; Substrate toon shading). Epic announced **Unreal Engine 6** in May 2026, early access targeted late 2027 — no UE6 techniques are usable yet; watch it, do not plan on it.
Sources: https://andrewaltimit.github.io/Documentation/docs/technology/unreal.html · https://gamestudio.n-ix.com/top-unreal-engine-features-for-game-development/ · https://biggo.com/news/202506032222_Unreal_Engine_5.6_Performance_Update · https://polylusion-games-site.pages.dev/blog/unreal-engine-roadmap

### 1.1 Nanite — virtualized geometry
- **What it does:** renders film-quality meshes with billions of triangles; the engine streams and clusters triangles per pixel, so no hand-made LODs. 5.1 added masked materials + World Position Offset (foliage); 5.4 Nanite Tessellation (experimental); 5.6/5.7 **Nanite Foliage** — whole forests from ~28 modular tree parts instanced thousands of times, distant leaves replaced by sub-pixel voxel cubes; skinned (skeletal) Nanite meshes in progress.
- **Why it looks cinematic:** real scanned rocks, cliffs and ruins at full density; no LOD popping; dense forests.
- **Godot 4.7 equivalent:** NONE — Godot has no virtualized geometry (verified: https://godotlearning.com/blog/unreal-to-godot-migration-guide, https://flockbay.com/unreal-to-godot/). Closest stack: **import-time auto-LODs** (Godot generates LODs on import by default) + **occlusion culling** (OFF by default — enable `Rendering > Occlusion Culling > Use Occlusion Culling` + OccluderInstance3D with baked occluders) + **MultiMeshInstance3D** for instanced rocks/trees/grass + **VisibilityRange HLOD** bands + **Terrain3D** (MIT, https://github.com/TokisanGames/Terrain3D) for the heightfield. Very dense meshes must be decimated before import (Blender Decimate / Quad Remesh).
- **Apply to Desert Storm:** decimate Megascans rocks/cliffs to phone-safe tri counts; scatter them as MultiMesh with 3 LOD bands (0–30 m full, 30–70 m mid, 70–150 m low); Terrain3D heightfield for dunes; occlusion culling on in the town (mud-brick houses occlude each other). **Priority P0 (terrain/rocks), P1 (foliage).** Scenes: 04, 09, 10, 15, 20 (terrain), 16 (market street).

### 1.2 Lumen — dynamic global illumination + reflections
- **What it does:** real-time bounce light and reflections every frame; moving objects, opening doors and time-of-day changes update lighting instantly, no lightmap bake. Software ray tracing (screen-space + global luminance map) or hardware ray tracing (sharper, skinned meshes). 5.6: hardware-ray-traced Lumen >2× faster than UE5 launch, targeting 60 Hz (and 120 Hz work) on consoles. 5.8: **Lumen Lite** (beta, cheaper).
- **Why it looks cinematic:** bounce light fills rooms, sunset warms the whole town, muzzle flash lights the street — the "golden hour" look of the 20 images.
- **Godot 4.7 equivalent:** **SDFGI** (Forward+ renderer only, real-time GI, lower fidelity than Lumen) or **VoxelGI** (small interiors, real-time) or **LightmapGI** (baked, works in ALL renderers including Mobile — the shipping choice on Android). Rule: **PC = SDFGI (+ VoxelGI in interiors); Mobile = baked LightmapGI + ReflectionProbe + fake AO.** No hardware ray tracing in Godot 4.7. (Sources: https://godotlearning.com/blog/unreal-to-godot-migration-guide · https://foro3d.com/en/2026/january/godot-4-and-unreal-engine-5-how-they-solve-dynamic-global-illumination.html)
- **Apply to Desert Storm:** day/night cycle via SDFGI on PC with a moving sun; bake LightmapGI for Dust Valley town + house interiors on mobile; warm sunset colour grade (ACES 1.05, peach horizon, warmed fog) to match images 01/02/04; muzzle/explosion lights as real OmniLight3D with shadows OFF (budget). **Priority P0.** Scenes: all, especially 02, 07, 08, 13, 16.

### 1.3 Virtual Shadow Maps (VSM)
- **What it does:** high-resolution, clipmap-based shadow maps that stay sharp at any distance; replaces cascaded shadow maps for Nanite scenes.
- **Why it looks cinematic:** crisp long shadows at sunset, no shadow acne or swimming.
- **Godot 4.7 equivalent:** none (no VSM). Closest: **PCSS soft shadows** (DirectionalLight3D shadow blur + `shadow_blur`), tuned shadow atlas, directional shadow max distance + split; keep shadow-casting lights few on mobile.
- **Apply:** PC tier: PCSS + 4096 shadow map + long sunset shadows; mobile: 2048, shadows only on the sun. **Priority P1.** Scenes: 01, 04, 10, 20 (long shadows).

### 1.4 MegaLights — "the Nanite of lights"
- **What it does:** (UE 5.5 experimental → 5.8 production-ready) thousands of shadowed dynamic local lights rendered efficiently via stochastic sampling; Epic demoed 1,700+ ray-traced lights at once.
- **Why it looks cinematic:** night town full of lamps, fires, headlights, muzzle flashes — all real lights, no fake blobs.
- **Godot 4.7 equivalent:** the **Forward+ clustered renderer already handles many dynamic lights** natively (that is its design); shadow-casting lights are the expensive part. Budget rule: unlimited non-shadow lights, ≤4–8 shadow lights per view; bake the rest into LightmapGI; use emissive + bloom for lamp glow.
- **Apply:** night scene 08: real OmniLights on lamps/fires (no shadows), muzzle flash light with shadow OFF, car headlights as SpotLight3D. **Priority P1 (PC), P2 (mobile).** Scene 08.

### 1.5 Substrate — layered materials
- **What it does:** (5.5 beta → 5.8 with toon shading) a layered BSDF — mix metal, fabric, skin, dirt in one material with per-layer parameters; replaces the single Uber-material.
- **Why it looks cinematic:** dusty cloth over armour, wet sand, scratched metal — layered realism.
- **Godot 4.7 equivalent:** none built-in. Closest: **StandardMaterial3D** (full PBR: albedo/normal/roughness/AO/displacement) + **custom ShaderMaterial** that blends 2–3 PBR layers by mask (dust on top, metal below) + detail/normal maps. Write one reusable "layered desert material" shader.
- **Apply:** soldier gear (cloth + armour + dust layer), vehicles (paint + rust + sand), sand (dry/wet/dirt states from the physics system). **Priority P1.** Scenes: 02, 03, 05, 11.

### 1.6 MetaHuman + MetaHuman Animator 2.0 + Devkit
- **What it does:** photorealistic rigged humans (115+ base scans in the old library; in 5.6 Creator is in-engine with expanded face/body scans, dynamic clothing that adapts to body types); **Animator 2.0** captures facial performance in real time from any webcam or smartphone; 5.6 animation framework supports 300+ animated skeletal meshes at 60 fps; **MetaHuman Devkit** (OpenRigLogic, MIT) exposes RigLogic/DNA outside UE.
- **Why it looks cinematic:** real faces, FACS blendshapes, eyes that track, mouths that match dialogue — the characters in images 01/02/05/19.
- **Godot 4.7 equivalent:** **MetaHuman itself — NOW USABLE (see §0.2)** — but authoring needs UE 5.6+ on a GPU machine, which this VM cannot run; pipeline in §0.2. **Fallbacks already in this project:** Microsoft Rocketbox (MIT, https://github.com/microsoft/Microsoft-Rocketbox — 115 realistic rigged avatars, 417 animations, FACS blendshapes; repo archived since 2022) + MPFB2/MakeHuman (CC0, https://github.com/makehumancommunity/mpfb2) + Mixamo (royalty-free for games, no standalone redistribution, no AI training) + Quaternius UAL 1+2 (CC0, ~250 clips) + **OpenFaceFX** (https://github.com/OpenFaceFX/OpenFaceFX — JALI-style lip-sync: dialogue → viseme curves → FACS/ARKit blendshapes; license — VERIFY in repo before use, see `mega-characters-animation.md`).
- **Apply:** hero characters (old Hamed, young Hamed, Malik, son) as MetaHumans if the pipeline is solved; otherwise Rocketbox as the base and MetaHuman as the upgrade path. Facial animation via FACS blendshapes + OpenFaceFX for dialogue clips 17/20/26. **Priority P0 (characters are in every image).** Scenes: 01, 02, 05, 12, 19.

### 1.7 Chaos — destruction, cloth, flesh, fluids
- **What it does:** rigid-body destruction with fracture, **Chaos Cloth** (production-ready 5.8), **Chaos Flesh** (procedural muscle deformation), pre-baked fluid dynamics; 5.6 overhauled vehicle/rigid-body simulation.
- **Why it looks cinematic:** walls that break into real chunks, cloth that moves, bodies that deform — scene 13 (explosion in a furnished house).
- **Godot 4.7 equivalent:** **Jolt physics** (built into Godot 4.6+, default for new projects — this project must switch explicitly; see `mega-engine-systems.md`) + **VoronoiShatter** (MIT, https://github.com/robertvaradan/voronoishatter — fracture meshes in-editor) + **Jummit godot-destruction-plugin** (MIT, https://github.com/Jummit/godot-destruction-plugin — swaps in a pre-fractured version at destruction time, fragments become rigid bodies; needs Blender Cell Fracture pre-broken pieces; v7.2, 2024-06-23, pure GDScript) + **Godot Voxel Destruction** (MIT, https://github.com/Terabase-Studios/Godot-Voxel-Destruction — MagicaVoxel .vox destruction). Cloth/hair: bone-chain + shader approximation (honest — no soft-body cloth on a mid-range phone); **TressFX-Godot** (MIT, https://github.com/ismailivanov/TressFX-Godot — real GPU strand hair in Godot 4.7; Android needs build-from-source + test on the Redmi 13C).
- **Apply:** house walls/furniture/TVs with health + VoronoiShatter/Jummit debris + persistent rubble; vehicle destruction via Jolt + debris; cloth sway via bone chains; hair via TressFX-Godot on PC, bone-chain fallback on mobile. **Priority P0 (destruction is a user order).** Scenes: 13, 03, 11, 18.

### 1.8 World Partition + HLOD + Fast Geometry Streaming
- **What it does:** automatic world streaming by grid cell + hierarchical LOD (distant cells collapse to cheap proxies); 5.6 Fast Geometry Streaming (experimental) streams Nanite geometry faster.
- **Why it looks cinematic:** a huge world with no loading screens and no pop-in.
- **Godot 4.7 equivalent:** no built-in World Partition. Build it: **chunked streamer** (load/unload 100 m cells around the player) + **VisibilityRange HLOD bands** (0–30/30–70/70–150 m) + **MultiMeshInstance3D** + **Terrain3D** (built-in LOD) + occlusion culling. This is the WorldForge streaming design (see `mega-world-terrain.md` §9–10).
- **Apply:** Dust Valley v2 on Terrain3D with chunked cells; town HLOD proxies; minimap reads the same cell registry. **Priority P0.** Scenes: 04, 09, 10, 20 (big world), 06 (map select).

### 1.9 TSR — Temporal Super Resolution
- **What it does:** reconstructs a full-resolution image from a lower-resolution render with temporal history; the upscaler that makes Nanite+Lumen affordable.
- **Why it looks cinematic:** high image quality at half the GPU cost.
- **Godot 4.7 equivalent:** **FSR 2.2 built into Godot** (added in 4.2 dev 6 as a viewport scaling option; AMD FSR 2.2.1, MIT-licensed by AMD) + FSR1 + FXAA + dynamic resolution scaling. **DLSS on PC only:** **godot-latency-upscaling** (https://github.com/M-Rocchinotti/godot-latency-upscaling — GDExtension for Godot 4.7 Vulkan: NVIDIA Reflex + DLSS Super Resolution/DLAA + DLSS Frame Generation/Multi Frame Generation up to 6× on RTX 50; v0.3.0; **license UNVERIFIED — read its LICENSE file before use**; NVIDIA runtime is fetched separately after accepting NVIDIA's licenses and is never part of the addon; PC/NVIDIA only, NOT for Android). MetalFX exists for Apple only.
- **Apply:** PC tier: FSR2 Quality (or DLSS where the addon proves clean); mobile: dynamic resolution scaling + FXAA, 60 fps target on Redmi-class hardware. **Priority P1.** All scenes (PC tier), mobile perf.

### 1.10 Motion Matching
- **What it does:** (5.6 iteration toward Fortnite parity) animation selected by searching a mocap database for the pose/trajectory that best matches current motion — no hand-built state machines for locomotion.
- **Why it looks cinematic:** feet that never slide, natural turns, weight.
- **Godot 4.7 equivalent:** NONE built-in. Closest: **AnimationTree with blend spaces + state machines** + UAL/Mixamo mocap clips + foot-IK via script + root-motion. There is no verified open-source motion-matching addon for Godot 4.7 — mark as a **gap**; do not claim one exists. (UNVERIFIED — if the integration team finds one, verify its license and Godot 4.7 import first.)
- **Apply:** locomotion blend spaces (walk/run/sprint/crouch/prone) from UAL clips; foot placement via raycast; no foot-sliding is a proof-gate item in the animation pass. **Priority P1.** Scenes: 02, 14, 15, 18, 19.

### 1.11 Niagara FX (+ fluid sim)
- **What it does:** GPU particle system with modules, fluid simulation, ribbons, mesh particles; pre-baked fluids in 5.6.
- **Why it looks cinematic:** muzzle smoke that curls, dust that hangs, explosion fireballs, sandstorms.
- **Godot 4.7 equivalent:** **GPUParticles3D / CPUParticles3D** + ParticleProcessMaterial + custom particle shaders + **Juicee** (MIT, https://github.com/Kelpekk/Juicee — 117 game-feel effects incl. bursts, shockwave, screen shake; Godot 4.3+, works in all three renderers). Fluids: pre-baked flipbook textures, not live sim.
- **Apply:** muzzle flash + smoke, explosion layered FX (flash/light/fire/smoke/debris/shockwave), dust kicked up by running/driving, sandstorm ambience. **Priority P0.** Scenes: 02, 11, 13, 18.

### 1.12 Sequencer + Movie Render Graph (cinematics)
- **What it does:** timeline-based cutscenes, camera tracks, and offline high-quality rendering (Movie Render Graph production-ready in 5.8).
- **Why it looks cinematic:** the plane-drop intro, victory screen, killcam — directed shots, not gameplay camera.
- **Godot 4.7 equivalent:** **AnimationPlayer** (cutscene timelines) + **Phantom Camera** (MIT, https://github.com/ramokz/phantom-camera — Cinemachine-inspired: follow/look-at modes, priority switching, smooth tween transitions between shots, Godot 4.4+, v0.11.0.4, verified) + **Movie Maker mode** (built-in, verified: https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html — offline non-real-time rendering via `--write-movie`, fixed fps, higher-than-screen resolution; use it to render the intro/victory cutscenes and to produce the 20 scene-match screenshots deterministically).
- **Apply:** plane-drop intro (scene 04), victory screen (12), killcam, menu soldier shot (01). **Priority P0.** Scenes: 01, 04, 12.

### 1.13 Mutable — runtime character customization
- **What it does:** (5.8 production-ready) parametric character variation at runtime — bodies, faces, outfits from one system.
- **Why it looks cinematic:** hundreds of distinct soldiers/civilians, no clones.
- **Godot 4.7 equivalent:** the **Character Forge** already specified in this project (parametric: base bodies × faces × hair × clothes × gear × skins; MPFB2 parametric generation in Blender + Quaternius modular outfits CC0). Implement as a GDScript registry, not an engine feature.
- **Apply:** Character Forge variants for players/bots/civilians. **Priority P1.** Scenes: 05, 19.

### 1.14 Iris replication (netcode, 5.8)
- **What it does:** Epic's newer replication system (production-ready 5.8), replacing the old actor replication for large player counts.
- **Why it matters:** 100-player matches need efficient replication.
- **Godot 4.7 equivalent:** **netfox** (MIT, https://github.com/foxssake/netfox — RollbackSynchronizer/TickInterpolator, verified on Godot 4.7.2) + ENet + TwoVoIP (MIT, https://github.com/goatchurchprime/two-voip-godot-4 — Opus voice chat). No Iris equivalent; netfox is the pick.
- **Apply:** LAN rollback + voice. **Priority P1.** Multiplayer scenes.

---

## §2 — Unity 6 (6000.0, Oct 2024; 6.1/6.2 updates) — technique by technique

Version facts (verified 2026-12-02): Unity 6 launched 17 October 2024 (formerly 2023 LTS). Unity 6.1 adds Deferred+ in GPU Resident Drawer, foldable/large-screen support, new build targets. Sources: https://unity.com/blog/unity-6-features-announcement · https://unity.com/blog/engine-platform/unity-6-preview-release · https://unity.com/blog/unite-2024-keynote-wrap-up · https://docs.unity3d.com/Packages/com.unity.render-pipelines.high-definition@17.0/manual/whats-new-17.html · https://unity.com/releases/editor/whats-new/6000.0.23f1

### 2.1 GPU Resident Drawer + GPU Occlusion Culling
- **What it does:** static objects live permanently on the GPU via the BatchRendererGroup API; the CPU stops submitting them every frame; GPU-side occlusion culling removes unseen instances. Big CPU + overdraw savings for large worlds.
- **Why it looks cinematic:** richer worlds at the same frame rate.
- **Godot 4.7 equivalent:** no GPU-driven rendering path — **honest gap**. Closest: **MultiMeshInstance3D** (one draw call for thousands of instances) + **occlusion culling** (enable it + OccluderInstance3D) + chunked streamer + HLOD bands. That is the practical equivalent and it is what the performance pass must implement.
- **Apply:** all scatter (trees, rocks, grass, houses) as MultiMesh with HLOD; occlusion culling on in the town. **Priority P0.** Scenes: 09, 10, 16, 20.

### 2.2 Adaptive Probe Volumes (APV) + Sky Occlusion + Scenario Blending
- **What it does:** light probes placed automatically by geometry density; baked indirect diffuse lighting with streaming; **Sky Occlusion** applies time-of-day sky lighting to static probes; **Scenario Blending** cross-fades between lighting scenarios (day/night/interior).
- **Why it looks cinematic:** interiors that feel lit by the world outside; smooth day→night transitions.
- **Godot 4.7 equivalent:** no APV system. Closest: **LightmapGI bake with a dense probe grid** (ReflectionProbe + VoxelGI probes in interiors) + **scenario blending as a technique**: bake two LightmapGI sets (day/night) and cross-fade, or use SDFGI on PC for true dynamic time-of-day. For mobile, bake day + night and blend by time.
- **Apply:** house interiors (LightmapGI probes), day/night cycle (SDFGI on PC; dual-bake blend on mobile). **Priority P0.** Scenes: 07, 08, 13.

### 2.3 Render Graph (URP) / HDRP
- **What it does:** a frame-graph rendering framework — passes declare inputs/outputs, the engine culls and reorders them; up to 50% less memory bandwidth on mobile (Unity's figure), better battery/heat.
- **Why it looks cinematic:** more post-processing budget for the same power.
- **Godot 4.7 equivalent:** no user-facing render graph. Closest: **the dual-renderer strategy already ordered** — Forward+ on PC (HDRP-like: SDFGI, PCSS, volumetric fog, SSAO), Mobile on Android (URP-like: baked GI, FXAA, reduced features) — plus **Compositor effects** in Godot 4.7 for custom post passes, and **Juicee** for screen-space FX. Keep the post stack lean on mobile.
- **Apply:** PC tier Forward+ with full post stack; mobile tier Mobile renderer with baked GI + minimal post. **Priority P0 (already ordered).** All scenes.

### 2.4 STP upscaler + FSR2
- **What it does:** Spatial-Temporal Post-Processing — Unity's cross-platform temporal upscaler (render low, upscale without fidelity loss); HDRP also integrates AMD FSR2.
- **Godot 4.7 equivalent:** same as §1.9 — **FSR 2.2 built in** + FSR1 + FXAA + dynamic resolution scaling. No STP equivalent.
- **Apply:** same as §1.9. **Priority P1.**

### 2.5 SpeedTree 9
- **What it does:** procedural trees with wind (SpeedTreeWind), now compatible with GPU Resident Drawer; `.st9` files from the SpeedTree Modeler.
- **Why it looks cinematic:** trees that sway believably, dense vegetation cheaply.
- **Godot 4.7 equivalent:** **SpeedTree itself is PAID middleware — DO NOT USE** (Modeler license required; `.st9` files need the licensed tool). Use instead: **Blender Sapling add-on** (built into Blender, GPL — generate trees in Blender 4.0.2, export GLB) + **Quaternius / Kenney Nature Kit trees (CC0)** + **Poly Haven / Polyy Desert Plants (CC0)** + wind via a shared vertex-shader (one "wind" shader for all vegetation). **Priority P1.** Scenes: 09, 14, 16.

### 2.6 Cinemachine
- **What it does:** procedural camera system — follow, look-at, framing, blending, noise, impulse (shake); the industry-standard game camera tool.
- **Godot 4.7 equivalent:** **Phantom Camera** (MIT, https://github.com/ramokz/phantom-camera — verified: follow modes incl. third-person, look-at modes, priority switching, tween transitions, viewfinder; Godot 4.4+, v0.11.0.4). This is the direct, verified, MIT-licensed equivalent. Pair with Juicee for impulse/shake.
- **Apply:** third-person follow cam, aim cam, killcam, victory cam, menu cam, plane-drop cam. **Priority P0.** All 20 scenes.

### 2.7 VFX Graph
- **What it does:** node-based GPU particle/effect authoring with URP/HDRP parity; 6-way lighting in URP, volumetric fog output in HDRP.
- **Godot 4.7 equivalent:** **GPUParticles3D + custom particle shaders** + **Juicee** (MIT). No visual graph for particles in Godot core — effects are authored in code/shaders. Acceptable: build a small library of reusable particle scenes (muzzle, explosion, dust, smoke, blood, sand).
- **Apply:** the FX library in §1.11. **Priority P0.** Scenes: 02, 11, 13, 18.

### 2.8 DOTS / ECS
- **What it does:** data-oriented entity-component-system + Burst compiler + Jobs — thousands of entities (crowds, bullets, AI) at C++ speed.
- **Godot 4.7 equivalent:** no built-in ECS. Options: **Godex** (MIT, https://github.com/GodotECS/godex — Godot ECS library, C++ module; **STALE — last push 2023-09-18, Godot 4.0-era, requires engine rebuild; use only if the team verifies it against 4.7.2, otherwise DO NOT ADOPT**) — or the pragmatic route: **data-oriented GDScript** (arrays of plain data, no per-entity nodes for bullets/particles) + **MultiMesh** + **compute shaders** for crowds. For this game, the pragmatic route is the right one; Godex is a research item, not a dependency.
- **Apply:** bullet/particle/crowd data as flat arrays; bots stay as nodes (only 6–16 of them). **Priority P2.** Scenes: 02, 09 (crowds).

### 2.9 Sentis (ONNX inference)
- **What it does:** runs ONNX neural-network models inside Unity — on-device ML (pose estimation, style transfer, NPC behaviour).
- **Godot 4.7 equivalent:** no built-in ML runtime. Closest: **ONNX Runtime itself is MIT-licensed** (Microsoft) — a GDExtension can bind it. One candidate found by search: **NRR (Neural Rendering Runtime)** addon (https://github.com/SamurAI-Official/NRR — GDExtension verified loading in Godot 4.7.2 by its own README; **license UNVERIFIED — read its LICENSE before use**). Practical note: NPC learning in this project is a **local profile system** (see `mega-engine-systems.md`), not a neural net — Sentis-style inference is NOT needed for the game; do not adopt ML inference unless a concrete use (e.g. voice-command classification) justifies it.
- **Apply:** none now; revisit only for explicit voice commands. **Priority P2 (deferred).**

### 2.10 Unity Muse — DO NOT USE
- **What it is:** Unity's proprietary AI assistant/tools (code, texture, sprite generation). **Proprietary service, not portable, not open — do not list it as a Godot-usable technology.** The equivalent workflow here is the agent team itself + open models (see `open-source-assets.md`).
- **Apply:** nothing. **Priority: never.**

### 2.11 Netcode for GameObjects / Multiplayer
- **What it does:** Unity's integrated multiplayer (NGO, Netcode for Entities, Multiplayer Play Mode, Relay).
- **Godot 4.7 equivalent:** **ENet (built-in) + netfox (MIT)** for rollback + **TwoVoIP (MIT)** for voice — same as §1.14. Unity's Relay/NAT punchthrough equivalent is **noray** (MIT, via netfox docs — see `mega-engine-systems.md`).
- **Apply:** LAN rooms + voice. **Priority P1.**

### 2.12 Timeline (cutscenes)
- **What it does:** track-based cutscene sequencing (animation, audio, camera, activation).
- **Godot 4.7 equivalent:** **AnimationPlayer** (tracks for animation, audio, method calls, camera) + Phantom Camera. Same as §1.12.
- **Apply:** intro/victory/killcam. **Priority P0.**

### 2.13 Split Graphics Jobs (DirectX 12)
- **What it does:** multithreads graphics processing on DX12 — PC/Windows only.
- **Godot 4.7 equivalent:** none, and **not portable to Android/Vulkan** — skip. Godot's equivalent performance work is the MultiMesh/occlusion/dynamic-resolution stack. **Priority: never.**

---

## §3 — LICENSE TRAPS (what is still NOT usable — read before touching)

1. **Unreal Engine 5 source code** — source-AVAILABLE under the Epic **Unreal Engine EULA**, NOT open source. You may study it; you may NOT copy UE renderer code (Nanite/Lumen/TSR/Chaos implementations) into a Godot project. Techniques may be re-implemented from first principles; code may not be lifted.
2. **Unity SRP code (URP/HDRP)** — under Unity's license; NOT freely reusable in Godot. Same rule: study the technique, re-implement it, do not copy the code.
3. **SpeedTree** — paid middleware; Modeler license required; `.st9` files need the licensed tool. DO NOT USE. (Use Blender Sapling + CC0 trees, §2.5.)
4. **Unity Muse** — proprietary AI service. DO NOT USE (§2.10).
5. **DLSS runtime** — NVIDIA license; fetched separately after accepting NVIDIA's terms; PC/NVIDIA only; never bundled in the addon. The `godot-latency-upscaling` addon's own license is UNVERIFIED — read it before use.
6. **MB-Lab / CharMorph `mb_*` bases** — AGPL derivatives. DO NOT USE (from `open-source-assets.md` §8). CharMorph is safe ONLY on Vitruvian CC0 / Antonia-Reom CC-BY bases.
7. **Mixamo** — free Adobe ID; royalty-free for games; **no standalone redistribution, no AI training**. Animations may ship inside the game, not as a standalone pack.
8. **BBC Sound Effects (33,000+)** — RemArc personal/educational/research only. DO NOT SHIP (from `mega-ui-audio.md`).
9. **MetaHuman: old addendum content** — content acquired under the older Content License addendum may be UE-only (§0.2). Check per asset; only UE 5.6+ EULA content is cross-engine.
10. **Megascans: tree packs + scenes** — reportedly Unreal-only (per parent brief; verify per listing) + no standalone redistribution + $100k revenue tiers (§0.1).
11. **Fab Standard License generally** — read the license text on EACH listing; the Fab EULA is binding; tiers and AI flags vary per listing.
12. **Quaternius licence nuance** — free Standard packs are CC0 with License.txt in the zip, but a newer "Quaternius Asset License" appears on some pages — read the License.txt inside each zip before shipping (from `open-source-assets.md` §8).
13. **RETROFLESHED Arsenal** — licence NOT confirmed as CC0 — verify before shipping (from `mega-vehicles-weapons.md`).
14. **ShatterKit** — PAID ($19.99), not free. Use VoronoiShatter/Jummit instead.
15. **Cascadeur Free / DeepMotion Free** — non-commercial tiers; cannot ship.
16. **Blender Studio** — mostly behind account/subscription wall; Agent 327's character not reusable at all.

**Standing rule (all researchers, all integrations):** a license is verified by reading the vendor's CURRENT license page or the LICENSE file inside the downloaded package — never by a 2024 article, never by memory. Record the license + source + date in the README asset list for every asset shipped.

---

## §4 — HONEST GAPS: what Godot 4.7 has NO equivalent for

| UE5 / Unity 6 tech | Godot 4.7 status |
|---|---|
| Nanite virtualized geometry | NO equivalent. LODs + occlusion culling + MultiMesh + decimation is the stack. |
| Lumen (esp. hardware RT) | NO equivalent. SDFGI/VoxelGI/LightmapGI at lower fidelity; no hardware ray tracing in 4.7. |
| Virtual Shadow Maps | NO equivalent. PCSS shadows only. |
| MegaLights (thousands of shadow lights) | NO equivalent. Clustered Forward+ handles many non-shadow lights; shadow lights stay budgeted. |
| Substrate layered BSDF | NO equivalent. Custom layered shaders. |
| Motion Matching | NO equivalent. AnimationTree blend spaces + mocap clips. |
| GPU Resident Drawer | NO equivalent. MultiMesh + occlusion culling + chunking. |
| Adaptive Probe Volumes | NO equivalent. LightmapGI probe grids + dual-bake day/night blending. |
| TSR / STP | NO equivalent. FSR 2.2 built-in (+ DLSS addon on PC only). |
| Chaos Cloth / Flesh (soft-body) | NO equivalent on a mid-range phone. Bone-chain + shader approximation; TressFX-Godot for hair (PC-first). |
| World Partition (automatic) | NO built-in. Hand-built chunked streamer + HLOD. |
| DOTS Burst-compiled ECS | NO equivalent. Data-oriented GDScript + MultiMesh + compute shaders; Godex is stale (2023). |
| MetaHuman Creator (authoring) | Authoring needs UE 5.6+ on a GPU machine — NOT on this VM. Output is usable; creation is the bottleneck (§0.2). |
| UE6 | Announced May 2026, early access late 2027. Nothing usable yet. |

**What this means for Desert Storm:** the achievable target is a **70–80% look on a phone** through these libraries + polish (same conclusion as R1 §14) — coherence, lighting, cameras, destruction and game-feel carry the image, not raw triangle counts. On PC (Forward+), the ceiling is higher: SDFGI, PCSS, volumetric fog, FSR2/DLSS, TressFX hair.

---

## §5 — INTEGRATE-FIRST TOP 10 (ranked)

Each item: repo URL (verified) + license + Godot 4.7 import notes + which of the 20 final-design images it improves. Scenes keyed to `concept-art/media-generation-desert-storm-inside-*.webp`: 01 menu, 02 combat, 03 driving, 04 plane drop, 05 character select, 06 map select, 07 looting house, 08 night combat, 09 zone, 10 sniper, 11 tank, 12 victory, 13 explosion house, 14 river swim, 15 landing, 16 market, 17 helicopter, 18 melee, 19 revive, 20 final circle.

### #1 — Quixel Megascans (Fab Standard License) — PBR surfaces, rocks, plants, props
- **URL:** Fab marketplace — Quixel Megascans seller page on fab.com (sign-in required; free products downloadable straight from the listing). No GitHub repo — it is a marketplace, not code.
- **License:** Fab Standard License (verified 2026-12-02, §0.1). Any engine incl. Godot; commercial use OK; no standalone redistribution; Personal/Professional tiers at $100k revenue; per-listing text binding; AI training allowed.
- **Import:** download glTF (or FBX) from fab.com → import into Godot 4.7 → PBR maps into StandardMaterial3D; or process in Blender 4.0.2 first (decimate, retarget). Start with: desert ground/sand PBR sets, rocks, cliffs, dry bushes, mud-brick wall surfaces, interior props.
- **Improves:** 02, 03, 07, 09, 10, 13, 14, 16, 20 — the ground, rocks and surfaces in nearly every outdoor scene; 07/13 interiors.
- **Proof gate:** one Megascans rock + one sand PBR set imported, rendered in a test scene screenshot, tri count + texture memory recorded.

### #2 — MetaHuman (UE EULA, Non-Engine Product) — realistic hero characters + FACS faces
- **URL:** https://www.metahuman.com (license: https://www.metahuman.com/license) · Devkit/OpenRigLogic (MIT) — see MetaHuman FAQ.
- **License:** UE EULA from UE 5.6; free under $1M/yr gross revenue; no royalties outside Unreal; seat license above $1M; NO AI training on MetaHumans; old-addendum content may be UE-only; check per asset (§0.2).
- **Import:** PIPELINE TO BE PROVEN — authoring needs UE 5.6+ on a GPU machine (not this VM). Paths: (a) UE workstation → FBX/glTF → Godot BoneMap retarget; (b) pre-made UE 5.6+ MetaHumans from Fab (.mhpkg) → convert → Godot; (c) MetaHuman for Maya (free, Fab) → FBX → Godot; (d) Blender bridges (e.g. MetaReForge — verify license + Godot 4.7 import) → GLB → Godot; (e) OpenRigLogic (MIT) for runtime facial animation. **Fallback if the pipeline stalls: Rocketbox (MIT) — do not block the character pass on MetaHuman.**
- **Improves:** 01 (menu soldier), 02, 05, 12, 19 — every scene with a visible face/hero character.
- **Proof gate:** one MetaHuman (or Rocketbox fallback) imported, rigged, animated, screenshotted close-up against image 01/02. If the MetaHuman pipeline is not proven in one sprint, ship Rocketbox and keep MetaHuman as the upgrade path.

### #3 — Phantom Camera (MIT) — Cinemachine for Godot
- **URL:** https://github.com/ramokz/phantom-camera — MIT (verified: GitHub license badge + https://tmhsdigital.github.io/Free-Game-Dev-Assets/entry/phantom-camera/ + https://mcpfield.com/en/skills/phantom-camera).
- **License:** MIT — Copyright (c) 2022 Marcus Skov. Keep the notice if redistributing the addon sources.
- **Import:** AssetLib or GitHub release — copy `addons/phantom_camera/` into the project, enable the plugin (Project Settings → Plugins). Godot 4.4+; pin release **v0.11.0.4** (pre-1.0 — minor versions may break API). GDScript nodes + official C# wrapper; no GDExtension binary.
- **Improves:** ALL 20 scenes — third-person follow, aim cam, killcam, victory cam, menu cam, plane-drop cam, smooth shot transitions.
- **Proof gate:** follow + aim + killcam shots screenshotted against images 02/04/12.

### #4 — Juicee (MIT) — game-feel effects (Unity FEEL equivalent)
- **URL:** https://github.com/Kelpekk/Juicee — MIT (verified: GitHub license badge; README: "Free & MIT").
- **License:** MIT.
- **Import:** copy `addons/juicee/` → enable plugin. Godot 4.3+; works in Forward+, Mobile and Compatibility (screen effects via BackBufferCopy + hint_screen_texture). 117 effects, 8 categories + 12 presets + visual graph editor; one-line API (`Juicee.shake_camera(...)`, `Juicee.preset_explosion(...)`, `Juicee.hit_stop(...)`, `Juicee.damage_number(...)`).
- **Improves:** 02 (hit flash, damage numbers, shake), 11 (explosion preset), 13 (shockwave, flash), 18 (hit-stop, melee), 12 (level-up/victory).
- **Proof gate:** hit + explosion + damage-number sequences screenshotted against images 02/13.

### #5 — Terrain3D (MIT) — terrain engine (UE Fast Geometry Streaming / World Partition equivalent)
- **URL:** https://github.com/TokisanGames/Terrain3D — MIT (from `mega-engine-systems.md` / `mega-world-terrain.md`; re-verify the release matches Godot 4.7.2 before installing — the Asset Library entry found by R2 was for GD 4.3).
- **License:** MIT.
- **Import:** install the release matching 4.7.2; **week-1 phone test on the Redmi 13C FIRST (hard gate from R2)** before building Dust Valley v2 on it; heightmap + FastNoiseLite erosion bake; 32 texture layers; Liwa sand palette `#D9A86C` / `#C98A2A`.
- **Improves:** 04, 09, 10, 15, 20 — dunes, wadi channels, mountains; the ground itself in every outdoor scene.
- **Proof gate:** Terrain3D running on the Redmi 13C at 60 fps target before Dust Valley v2 is built on it.

### #6 — FSR 2.2 (built-in, MIT) + DLSS GDExtension (PC) — UE TSR / Unity STP equivalent
- **URL (FSR):** built into Godot 4.2+ (AMD FSR 2.2.1, MIT-licensed by AMD) — project setting, no download. **URL (DLSS):** https://github.com/M-Rocchinotti/godot-latency-upscaling — GDExtension for Godot 4.7 Vulkan (Reflex + DLSS SR/DLAA + Frame Generation up to 6× on RTX 50; v0.3.0).
- **License:** FSR — MIT (AMD). DLSS addon — **license UNVERIFIED, read its LICENSE file before use**; NVIDIA runtime fetched separately after accepting NVIDIA's licenses, never bundled; PC/NVIDIA only.
- **Import:** FSR2 = viewport scaling setting (PC tier: Quality; mobile: dynamic resolution + FXAA). DLSS addon = drop-in GDExtension, PC only, refuses non-4.7.x cleanly; needs HAGS + VSync off for Frame Generation.
- **Improves:** ALL scenes on PC (image quality at half GPU cost); mobile via dynamic resolution scaling.
- **Proof gate:** PC tier renders at FSR2 Quality with FPS measured; mobile holds 60 fps with dynamic resolution.

### #7 — LightmapGI + SDFGI dual GI pipeline (built-in, MIT) — UE Lumen / Unity APV equivalent
- **URL:** built into Godot 4.7 (no download). Docs: https://docs.godotengine.org/en/4.7/ (LightmapGI, SDFGI, VoxelGI).
- **License:** MIT (Godot engine).
- **Import:** none. PC tier: SDFGI (Forward+) + VoxelGI in interiors; Mobile tier: baked LightmapGI + ReflectionProbe; day/night via SDFGI on PC, dual-bake day/night blend on mobile (APV scenario-blending technique).
- **Improves:** 07, 08, 13 (interiors + night), 02, 16 (golden-hour bounce).
- **Proof gate:** interior screenshot (scene 07) with baked GI vs. target; night screenshot (scene 08) with lamp lights.

### #8 — VoronoiShatter + Jummit destruction (MIT) — UE Chaos equivalent
- **URL:** https://github.com/robertvaradan/voronoishatter (Asset Library, MIT, v0.3) · https://github.com/Jummit/godot-destruction-plugin (MIT; code MIT, example assets CC0; latest release v7.2, 2024-06-23; pure GDScript; for Godot 4 install from GitHub releases, NOT the Asset Library).
- **License:** both MIT (Jummit: scripts MIT, example assets CC0).
- **Import:** VoronoiShatter fractures meshes in-editor; Jummit swaps in a pre-fractured version at destruction (fracture in Blender Cell Fracture, import both versions). Test on small scenes first (Jummit README: "only tested in very small scenes"). Pair with Jolt physics (built-in, switch explicitly).
- **Improves:** 13 (explosion in furnished house — the signature destruction scene), 03/11 (vehicle destruction), all houses.
- **Proof gate:** wall + TV + sofa destroyed by an explosion, debris + persistent rubble, screenshotted against image 13.

### #9 — GEVP vehicle physics (MIT) — UE Chaos vehicles equivalent
- **URL:** https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics — MIT (from `mega-vehicles-weapons.md`; R3's recommended base controller, 413 stars, verified repo).
- **License:** MIT.
- **Import:** GDExtension/GDScript vehicle controller (Pacejka-style tyres via the companion Dechode Advanced Vehicle, MIT, https://github.com/Dechode/Godot-Advanced-Vehicle — see `mega-vehicles-weapons.md`). Replace the current arcade vehicle model; keep the CharacterBody3D enter/exit + passenger interfaces.
- **Improves:** 03 (SUV with 4 players), 11 (tank), 17 (helicopter — air variant, same physics family).
- **Proof gate:** SUV + tank driving with speed-sensitive steering, body roll, crash damage, screenshotted against images 03/11.

### #10 — netfox + TwoVoIP (MIT) — UE Iris / Unity Netcode equivalent
- **URL:** https://github.com/foxssake/netfox (MIT, RollbackSynchronizer/TickInterpolator, verified on Godot 4.7.2) · https://github.com/goatchurchprime/two-voip-godot-4 (MIT, Opus voice chat, PTT/VOX ~6–16 kbps/speaker).
- **License:** both MIT.
- **Import:** netfox as the rollback/netcode layer over ENet; TwoVoIP for LAN voice; noray (MIT, via netfox docs) for NAT punchthrough if internet play is ever added. Authoritative host validation only (no kernel anti-cheat exists for Godot).
- **Improves:** LAN multiplayer scenes (rooms, squads); voice for scenes with squad play (19 revive with callouts).
- **Proof gate:** 2-device LAN match on a real hotspot with rollback sync + voice, no desync.

### Next 5 (do right after the top 10)
- **#11 Rocketbox + UAL + OpenFaceFX** — MIT/CC0 — the MetaHuman fallback and the animation library (115 avatars, 417 anims, ~250 UAL clips, JALI lip-sync). https://github.com/microsoft/Microsoft-Rocketbox · https://github.com/J-Ponzo/gltf-universal-animation-library · https://github.com/OpenFaceFX/OpenFaceFX (license — verify in repo). Scenes 01, 02, 05, 19.
- **#12 TressFX-Godot (MIT)** — real GPU strand hair — https://github.com/ismailivanov/TressFX-Godot (Android needs build-from-source + Redmi test; bone-chain fallback). Scenes 01, 02, 05.
- **#13 Sky3D (MIT)** — day/night sky — https://github.com/TokisanGames/Sky3D. Scenes 04, 08, 20.
- **#14 LimboAI (MIT) or Beehave (MIT)** — behaviour trees, pick ONE — https://github.com/limbonaut/limboai (v1.8.0 targets Godot 4.7) · https://github.com/bitbrain/beehave (v2.9.3). NPC squads + civilians. Scenes 02, 19.
- **#15 ProtonScatter (MIT)** — scatter system — https://github.com/HungryProton/scatter. Vegetation/props distribution. Scenes 09, 10, 16.

---

## §6 — Sources

- UE versions/features: https://andrewaltimit.github.io/Documentation/docs/technology/unreal.html · https://gamestudio.n-ix.com/top-unreal-engine-features-for-game-development/ · https://biggo.com/news/202506032222_Unreal_Engine_5.6_Performance_Update · https://polylusion-games-site.pages.dev/blog/unreal-engine-roadmap
- Unity 6: https://unity.com/blog/unity-6-features-announcement · https://unity.com/blog/engine-platform/unity-6-preview-release · https://unity.com/blog/unite-2024-keynote-wrap-up · https://docs.unity3d.com/Packages/com.unity.render-pipelines.high-definition@17.0/manual/whats-new-17.html · https://unity.com/releases/editor/whats-new/6000.0.23f1
- Godot equivalents: https://godotlearning.com/blog/unreal-to-godot-migration-guide · https://foro3d.com/en/2026/january/godot-4-and-unreal-engine-5-how-they-solve-dynamic-global-illumination.html · https://flockbay.com/unreal-to-godot/ · https://www.strayspark.studio/blog/godot-4-2026-vs-unreal-indie-developers-comparison · https://docs.godotengine.org/en/4.7/tutorials/animation/creating_movies.html · https://github.com/godotengine/godot-website/blob/HEAD/collections/_article/dev-snapshot-godot-4-2-dev-6.md
- Megascans correction: https://venogame.com/en/quixel-megascans-free-for-good-game-developers/ · https://twirl.tools/blog/is-megascans-free · https://evermotion.org/articles/show/13351/quixel-megascans-is-free-again-and-this-time-it-s-permanent · https://www.vibestackweekly.com/ai-texture-generator-for-games/ · https://whatvis.com/epic-games-makes-quixel-megascans-library-permanently-free-for-all-creators/ · https://interfacewire.com/articles/epic-makes-quixel-megascans-free-permanently-adding-ai-training-rights
- MetaHuman correction: https://www.metahuman.com/license · https://www.metahuman.com/faq · https://www.cgchannel.com/2025/06/you-can-now-sell-metahumans-or-use-them-in-unity-or-godot/ · https://www.mimicproductions.com/post/metahuman-explained · https://wiki.licenseware.io/wiki/twinmotion-realityscan-and-metahuman-licensing/ · https://support.fab.com/s/article/Can-I-sell-characters-created-with-MetaHuman-Creator-on-Fab · https://medium.com/@Jamesroha/a-beginners-guide-to-metahumans-in-unreal-engine-5-6-and-5-7-e9b14fadbf3d
- Addons: https://github.com/ramokz/phantom-camera · https://github.com/Kelpekk/Juicee · https://github.com/M-Rocchinotti/godot-latency-upscaling · https://github.com/robertvaradan/voronoishatter · https://github.com/Jummit/godot-destruction-plugin · https://github.com/GodotECS/godex · https://github.com/SamurAI-Official/NRR · https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/godot-destruction-plugin.md · https://github.com/jame581/godotprompter/blob/HEAD/docs/superpowers/notes/2026-07-13-phantom-camera-research.md
- Sibling research (repo URLs copied from these files): `mega-engine-systems.md` · `mega-characters-animation.md` · `mega-world-terrain.md` · `mega-vehicles-weapons.md` · `mega-houses-interiors.md` · `mega-ui-audio.md` · `open-source-assets.md` · `weapons-animation.md`

---

*End of file. Research only — no game files edited, nothing downloaded. Next step for the integration team: start at Top 10 #1 (Megascans — immediately actionable on this VM) and #3–#5 (Phantom Camera, Juicee, Terrain3D), and run the MetaHuman export-pipeline proof in parallel without blocking the character pass on it.*
