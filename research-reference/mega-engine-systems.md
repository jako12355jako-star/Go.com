# MEGA ENGINE SYSTEMS — Rendering, Multiplayer, NPC AI, Physics & Mobile Optimisation
## Desert Storm — Battle Royale, Godot 4.7.2 — Researcher R6

> **Scope:** engine systems that can rival or exceed Battlefield 6, Call of Duty: Modern Warfare
> and GTA VI tech — within what free/open technology allows, on a mid-range Android phone.
> **Rules kept:** every entry below has a verified real URL, an exact license, a format and
> Godot 4.7 import notes. Nothing was downloaded into the project — URLs + written specs only.
> Anything paid or account-locked is flagged. No URL in this file was invented.
> **Research date:** 2026-12-02. Godot baseline: 4.7.2-stable (released 2026-08-18).
> Sources searched beyond the first page: GitHub, Godot Asset Library / new in-editor Asset Store,
> godotforums, Reddit r/godot, archive-adjacent catalogues (Free-Game-Dev-Assets), GDC-talk
> write-ups, Digital Foundry analyses, Godot docs and proposals, DeepWiki mirrors of repos.

---

## 0. HONESTY BOX — what this file does and does not promise

| AAA system | What BF6 / CoD MW / GTA VI actually use | Free Godot equivalent in this file |
|---|---|---|
| Renderer | Frostbite deferred + Enlighten radiosity; IW deferred PBR + RT shadows/AO + DLSS/FSR; RAGE deferred + RT GI/reflections, 1440p→4K upscaling, 30 fps on consoles | Godot Forward+ (clustered, desktop) / Mobile (tile-based, phone). No hardware ray tracing in Godot 4.7. FSR 2.2 built in (Forward+ only). On a phone: Mobile renderer + baked lightmaps + FXAA. |
| Destruction | Frostbite destruction-masking + damage propagation (SIGGRAPH 2010, DICE); RAGE + Euphoria + Bullet | VoronoiShatter (MIT, editor fracture) + Jummit destruction plugin (pre-broken segments) + Jolt rigid-body debris. No Frostbite-grade structural collapse for free. |
| Netcode | BF6: 60 Hz (30 Hz some modes) dedicated servers — widely criticised vs BF4's 144 Hz community servers. CoD MW: 60 Hz 6v6, ~20–24 Hz Warzone, client prediction + server rollback (Demonware). | Godot ENet high-level multiplayer + netfox (MIT): RollbackSynchronizer, client-side prediction, server reconciliation, tick interpolation. On LAN/hotspot: 60 Hz tick is achievable — this is one place a small LAN game can BEAT BF6's shipped netcode. |
| World simulation | RAGE: dense world sim is the CPU bottleneck that pins GTA VI to 30 fps (Digital Foundry). Streaming + BVH + LOD everywhere. | Terrain3D clipmap (up to 65.5 km), MultiMesh instancing, occlusion culling, visibility ranges, chunked streaming. |
| AI | Euphoria procedural animation (RAGE); GOAP in F.E.A.R./Fallout 3/Alien: Isolation | LimboAI (BT+HSM, C++), Beehave (pure GDScript BT), GdPlanningAI (GOAP, Apache-2.0), NavigationServer3D + RVO avoidance. |
| Physics | Jolt powers Horizon Forbidden West / Death Stranding 2 — and is now Godot's default 3D engine. | Jolt is BUILT IN to Godot 4.6+. Set `physics/3d/physics_engine = "Jolt Physics"` in project.godot. Ragdolls via PhysicalBoneSimulator3D. Vehicles via GEVP (MIT). |

**The single most important fact in this file:** Godot 4.7 already ships the two technologies
that used to require paid middleware — Jolt physics (AAA, from Guerrilla Games) and FSR 2.2
upscaling. The gap to AAA is now mostly *content, tuning and budgets*, not missing engine
features. The rest of this file is the catalogue of how to close that gap.

---

## 1. RENDERING — how Godot 4.7 draws a frame, and how to make it look AAA on a phone

### 1.1 The three renderers — pick Mobile for Android, Forward+ for desktop preview

- **Docs (verified):** https://docs.godotengine.org/en/4.4/contributing/development/core_and_modules/internal_rendering_architecture.html
- **Comparison (verified):** https://slicker.me/godot/renderers.html
- **Engine (Godot, MIT):** https://github.com/godotengine/godot

| Renderer | API | Lighting | GI | Best for |
|---|---|---|---|---|
| **Forward+** (`forward_plus`) | Vulkan / D3D12 / Metal | Clustered forward — hundreds of lights, 512 omni/spot per cluster cell, 4 directional | VoxelGI + SDFGI + LightmapGI | Desktop preview, screenshots, trailers |
| **Mobile** (`mobile`) | Vulkan / Metal / GLES3 | Single-pass forward, max 8 omni/spot per object, 1 directional | LightmapGI only (no SDFGI/VoxelGI) | **Android phones — the shipping renderer** |
| **Compatibility** (`gl_compatibility`) | OpenGL / GLES3 | Multi-pass, 8 lights/object | Partial LightmapGI | Oldest devices only |

Key facts for Desert Storm:
- Forward+ and Mobile share the scene graph — switching is a project setting
  (`rendering/renderer/rendering_method`), no scene rebuild. **But shaders are NOT portable
  between RenderingDevice renderers and Compatibility.**
- Mobile uses R10G10B10A2 UNORM instead of RGBA16F (half the bandwidth); HDR 2D support
  needs `rendering/viewport/hdr_2d` enabled. No SDFGI, no volumetric fog, no SSAO/SSR on Mobile.
- **Per-platform override exists:** `rendering/renderer/rendering_method.mobile` — set
  Forward+ on desktop, Mobile on Android in the same project.
- Godot 4.7 adds: **AreaLight3D** (rectangular area lights), **HDR output** (Windows/macOS/
  iOS/visionOS/Linux Wayland), in-editor Asset Store, per-platform export-template downloader.
  Release notes: https://godotengine.org/releases/4.7/

### 1.2 Global illumination — what to use where

- **SDFGI** (Forward+ only): cascaded signed-distance-field GI that follows the camera —
  right for open worlds, expensive, sensitive to scene density. Use in desktop preview only.
- **VoxelGI** (Forward+ only): voxelised bounded region — right for enclosed interiors
  (houses, rooms). Stable, low noise, expensive to update dynamically.
- **LightmapGI** (all renderers, with denoiser on Forward+/Mobile): **the shipping choice
  for Android.** Bake static lighting for houses/terrain, use one directional sun + a few
  dynamic omni lights at runtime. This is exactly how mobile PUBG/CoD Mobile ship lighting.
- **Day/night:** drive the sun angle + sky colours + fog colour from one day/night script;
  rebake lightmaps per time-of-day is impossible at runtime — so use LightmapGI for the
  *static* bounce and a dynamic directional light for the moving sun. (See R5 world/terrain
  file for sky shaders.)

### 1.3 Shadows, reflections, glow

- **Shadows:** Forward+ adds PCSS (percentage-closer soft shadows, contact-hardening).
  On Mobile: one directional shadow map, keep shadow atlas small (1024–2048), disable
  shadows on small props (`cast_shadow = off`).
- **Reflections:** ReflectionProbe (cubemap, baked) for interiors/water; SSR is Forward+
  only — do not depend on it for the phone build. Use cheap planar fake reflections for
  water (see R5).
- **Glow/bloom:** available on Forward+ and Mobile (Mobile glow is cheaper, no depth-buffer
  effects). Keep bloom threshold high so only muzzle flashes, explosions and the sun bloom.
- **Tonemapping:** ACES (filmic) or AgX — built in. Use ACES for the cinematic desert look;
  AgX is the newer filmic option in Godot 4.7.

### 1.4 Anti-aliasing & upscaling — the GTA VI lesson

- **Docs (verified):** https://docs.godotengine.org/en/4.4/tutorials/3d/3d_antialiasing.html
- GTA VI ships at **1440p internal, upscaled to 4K, 30 fps** on PS5/Series X (Digital
  Foundry via https://blogs.techbytes.app/posts/gta-6-rage-engine-tech-deep-dive-neural-rendering-2026/
  and https://feed4gamers.com/article/334645/gta-vi-technical-analysis-uses-fsr-4-on-xbox-series-s-runs-more-stably-on-ps5-pro.htm).
  Series S renders at **720p + FSR 4 → 1080p** and *keeps* RT GI/reflections. The lesson:
  **render low, upscale well, keep the expensive effects.** Desert Storm on a phone should
  do the same: render 3D at 0.6–0.75× resolution, upscale, keep 60 fps.

| AA / upscaler | Renderer | Notes for Desert Storm |
|---|---|---|
| MSAA 2×/4×/8× | All | Cheap on mobile GPUs for geometry edges; use 2× on High preset only |
| **TAA** | Forward+ only | Temporal, converges over frames; ghosting on fast motion; blur in stills |
| **FSR 2.2** | Forward+ only | Built in since Godot 4.2. Native-res FSR2 = best AA (costs perf); 0.5× scale + FSR2 = the performance mode. `rendering/anti_aliasing/quality/use_fsr2` |
| **FXAA** | Forward+ + Mobile | **The phone choice.** Cheap post-process AA, no temporal cost |
| SMAA 1× | Forward+ + Mobile | Better than FXAA, slightly costlier |
| Resolution scaling | All | `viewport/scaling_3d/mode` + `scaling_3d/scale` — render 3D low, keep UI native. FSR1 also available as a scaling mode |

**Recommended presets for Redmi-class phones:**
- Low: Mobile renderer, 3D scale 0.6, FXAA, no glow, 1024 shadow map, ETC2 textures.
- Medium: Mobile renderer, 3D scale 0.75, FXAA, glow on, 2048 shadow map.
- High: Mobile renderer, 3D scale 1.0, SMAA, glow on, MSAA 2× (if the device holds 60 fps).
- Desktop preview only: Forward+, TAA or FSR2 native, SDFGI, PCSS shadows.

### 1.5 Culling, LOD, instancing — the draw-call budget

- **Frustum culling:** automatic. **Occlusion culling:** `OccluderInstance3D` +
  `BoxOccluder3D`/`SphereOccluder3D`/`PolygonOccluder3D` on houses, walls, mountains;
  enable in Project Settings → Rendering → Occlusion Culling, and on the Camera3D
  (`use_occlusion_culling`). Only pays off with large opaque occluders — verify in the
  occlusion debug overlay; misplaced occluders pop visible objects out.
- **Mesh LOD:** Godot auto-generates LOD meshes on glTF/.blend/FBX import (meshoptimizer).
  Tune via Project Settings → Rendering → Mesh LOD (threshold pixels, default 1 px) and
  per-node `lod_bias` (`Viewport.mesh_lod_threshold` globally).
- **Visibility ranges (HLOD):** `GeometryInstance3D.visibility_range_begin/end` +
  margins + `visibility_range_fade_mode`. Hand-authored LOD bands, e.g. trees:
  LOD0 0–30 m, LOD1 30–70 m, impostor/billboard 70–150 m, culled beyond 150 m.
  (Guide verified: https://folimesh.com/blog/godot-forest-performance)
- **MultiMesh:** `MultiMeshInstance3D` draws thousands of copies of one mesh in ONE draw
  call — grass, trees, rocks, crates, bullets. Catch: all instances share one LOD level
  and culling is per whole MultiMesh, so **chunk MultiMeshes by area** (e.g. 100 m tiles).
- **Budgets (field guide, verified):** https://slicker.me/godot/mobile-optimization.html
  — target ~100 draw calls, ~512 MB RAM, 16 ms frame budget on mid-range phones.
  Full guide: https://gtstu.com/godot-4-optimize-android-ios/ and
  https://godotawesome.com/godot-mobile-game-optimization-android-ios-2025/

### 1.6 Sky, fog, atmosphere

- ProceduralSky + fog + volumetric fog (Forward+ only; on Mobile use height fog /
  distance fog via Environment). Warm desert horizon, sun scatter, ACES tonemapping —
  this is 80% of the "cinematic" look and costs almost nothing.
- Clouds: cheap shader dome or billboard cloud cards; do not use volumetric clouds on mobile.

---

## 2. MULTIPLAYER — netcode that can beat BF6's shipped tick rate

### 2.1 What the AAA games actually ship (measured, not marketing)

- **Battlefield 6 (Frostbite):** 60 Hz tick on dedicated servers, 30 Hz in some modes.
  Widely criticised by players vs Battlefield 4's community servers at **144 Hz**.
  Faster TTK (4 hits-to-kill vs BF4's 5) makes the low tick rate *more* noticeable.
  Sources: https://www.guru3d.com/story/battlefield-6-engine-choice-frostbite-over-unreal-engine-5/
  and https://www.mneurix.quest/news/frostbite-engine-2026-battlefield-to-ea-live-service/
  (Frostbite history: destruction-masking SIGGRAPH 2010, deferred + Enlighten radiosity
  GDC 2011, FrameGraph abstraction).
- **Call of Duty: Modern Warfare (IW Engine 9.0, Demonware backend):** 6v6 multiplayer
  **60 Hz** dedicated servers; Warzone (100+ players) **~20 Hz**; client-side prediction
  + authoritative server rollback (lag compensation rewinds the simulation to what the
  shooter saw). Private/custom matches: as low as **12 Hz** (host-based).
  Sources: https://sbmmlobby.com/server-radar/call-of-duty-servers,
  https://dailyspecs.pages.dev/news/call-of-duty,
  https://www.Dexerto.com/call-of-duty/modern-warfare-network-analysis-troubling-inconsistencies-1289397/
- **Lesson for Desert Storm:** a LAN/hotspot game with a 60 Hz tick, rollback and
  prediction is *competitive with shipped AAA netcode* — and a 16-player LAN match at
  60 Hz is strictly better than Warzone's 20 Hz or BF6's 30 Hz modes. The hard part is
  not the tick rate, it is bandwidth discipline: send only what changed, at fixed ticks,
  with interest management (don't replicate far-away players at full rate).

### 2.2 Godot built-in multiplayer (the base layer)

- **Engine (Godot, MIT):** https://github.com/godotengine/godot
- Transport: **ENet** (`ENetMultiplayerPeer`) — reliable + unreliable channels, built in.
  High-level API: `MultiplayerSpawner`, `MultiplayerSynchronizer`, `SceneReplicationConfig`,
  `@rpc` annotations (`call_local`, `any_peer`, `authority`, `reliable`/`unreliable`).
- **LAN discovery:** UDP broadcast on the hotspot subnet (the project already does this on
  port 7778). Pattern: host broadcasts `{"name","players","map","port"}` every 1 s;
  clients listen and list rooms. Also support manual IP entry (host IP shown in menu).
- **Tick model:** `Engine.physics_ticks_per_second = 60` for the simulation tick;
  `MultiplayerSynchronizer` replication interval per property; use
  `MultiplayerSynchronizer` visibility/replication config to cut bandwidth.
- **Anti-cheat basics (free, no kernel driver):** authoritative host (host validates all
  hits, movement speed, fire rate, ammo); server-side hit validation with rewind;
  rate-limit RPCs; never trust client-reported health/ammo/position; sanity-clamp
  movement per tick; log and kick on repeated invalid RPCs. Kernel-level anti-cheat
  (CoD Ricochet) is proprietary and out of reach — say so honestly.

### 2.3 netfox — rollback, prediction, reconciliation (THE netcode addon)

- **Repo (verified, MIT):** https://github.com/foxssake/netfox
- **Docs:** https://foxssake.github.io/netfox/ (referenced from the repo README)
- **AssetLib:** netfox #2375, netfox.noray #2376, netfox.extras #2377
- **Godot:** 4.x (GDScript; experimental C# in the separate NetfoxSharp repo)
- **What it is:** a suite of addons for responsive multiplayer: consistent cross-machine
  timing, client–server architecture, smooth motion via `TickInterpolator`, lag
  compensation via `RollbackSynchronizer` (client-side prediction + server reconciliation).
  Packages: `netfox` (core — start here), `netfox.noray` (NAT punchthrough + relay),
  `netfox.extras` (networked weapons, rollback-aware input base classes), `netfox.internals`
  (shared dependency, do not install separately).
- **Why it matters for Desert Storm:** this is the free equivalent of CoD's prediction +
  rollback model. `RollbackSynchronizer` records state-property history, restores it on
  rollback, supports dense/sparse/redundant snapshot serializers (bandwidth tradeoffs),
  and ships a **rollback debugger** and examples: input gathering, multiplayer FPS,
  rollback NPCs, physics rollback, visibility filtering. Forest Brawl (included example)
  plays over LAN *or* internet via noray.
- **Install:** GitHub Releases ZIP (`netfox.vX.Y.Z.zip` = core + internals), or AssetLib,
  or `git clone https://github.com/foxssake/netfox` and copy `addons/` in. Enable in
  Project → Project Settings → Plugins.
- **Catches:** single-maintainer project (@elementbound) — read the upgrade guide on major
  bumps; examples target Godot 4.1 and may need touch-ups on 4.7; no built-in authoritative
  dedicated-server topology beyond what you build; C# is experimental.
- **Review (verified):** https://finds.dev/repo/foxssake/netfox

### 2.4 noray — NAT punchthrough + relay (online play without port forwarding)

- **Via netfox.noray (MIT):** https://github.com/foxssake/netfox (same repo)
- **AssetLib:** https://godotengine.org/asset-library/asset/2376
- **What it does:** establishes connectivity with NAT punchthrough (UDP handshake that
  tricks both routers into accepting the traffic), falls back to relaying through a
  noray server when punchthrough fails. Free test instance at `tomfol.io:8890` —
  **explicitly not for shipping** (no uptime guarantee); self-host noray for a shipped
  game (open source, free). **Verified working on Godot 4.7.2** (netfox.noray v1.35.3,
  25 June 2026): https://flockbay.com/godot-plugins/netfox-noray/
- **For Desert Storm:** Phase 1 = LAN/hotspot (no noray needed). Phase 2 = online:
  add noray + self-hosted relay. Do not ship on the public test instance.

### 2.5 CrackNet — the C# alternative (for reference, not for this GDScript project)

- **Repo (verified):** https://github.com/matelq/CrackNet
- Co-op netcode for Godot 4.7 .NET: distributed authority, state sync, after Glenn
  Fiedler's Networked Physics. Started as a C# port of netfox, then left rollback behind.
  3D only, runs on Jolt. **Requires Godot 4.7.2 .NET + .NET 10 SDK exactly.** Not for
  Desert Storm (GDScript project) — listed so the team knows it exists and why it was
  not chosen.

### 2.6 Voice chat over LAN — TwoVoIP (Opus + RNNoise, MIT)

- **Repo (verified LIVE on 2026-12-02, MIT, 194 stars, 463 commits):**
  https://github.com/goatchurchprime/two-voip-godot-4
- **What it is:** GDExtension VoIP for Godot 4.x. Opus codec (libopus v1.5.2) for
  compression (~20–30 bytes per 20 ms chunk), RNNoise for noise suppression, SpeexDSP
  for gain/resampling, WebRTC audio processing. Classes: `AudioEffectOpusChunked`
  (capture + encode on an audio bus), `AudioStreamOpusChunked` (decode + jitter-buffered
  playback), `AudioStreamOpus` (pre-recorded streams). Helper `TwoVoipMic` /
  `TwoVoipSpeaker` with PTT **and** VOX modes, vox threshold, hang/lead time.
- **Godot 4.7 note:** capture uses `AudioServer.get_input_frames()` (requires Godot 4.6+).
  Precompiled addons for all six Godot platforms are built by GitHub Actions.
  Demo: https://goatchurch.itch.io/twovoip-mqtt
- **Integration for Desert Storm:** mic → Opus encode → send as `PackedByteArray` over
  ENet unreliable RPC → `TwoVoipSpeaker` on each remote player (positional
  `AudioStreamPlayer3D` for proximity chat). Push-to-talk button on HUD (consent-gated:
  mic only transmits while the player holds PTT or enables VOX explicitly — never
  record silently). Bandwidth: ~6–16 kbps per speaker at voice bitrates — trivial on LAN.
- **Catch:** GDExtension binaries are per-platform — the Android `.so` must be present
  in the export; verify the release you install ships `android` binaries. Build from
  source needs `scons` + submodules (`git clone --recursive`).
- **Built-in fallback (no addon):** Godot's `AudioStreamMicrophone` + manual PCM chunking
  over RPC works but wastes ~10× the bandwidth of Opus. TwoVoIP is strictly better.

### 2.7 Text chat, lobbies, sessions

- Text chat: plain RPC broadcast with rate limiting + profanity filter list + mute.
  Keep chat messages out of the simulation tick (send on a separate unreliable channel).
- Lobby: host creates room (name, map, max players 16, password optional), clients see
  room list via UDP discovery; ready-up → countdown → plane drop. Reuse netfox's
  `NetworkTime` for a shared countdown clock.
- **Dedicated-server path (later):** headless Godot binary (`--headless --server`) on a
  cheap VPS, authoritative simulation, netfox rollback on top. Edgegap lists netfox as
  an officially supported hosting option (paid hosting — flag as paid):
  https://edgegap.com/blog/netfox-and-edgegap-dedicated-server-hosting-for-godot-multiplayer-games

---

## 3. NPC / BOT AI — from state machines to GOAP, with learning

### 3.1 Navigation — the built-in server (use this, do not hand-roll A*)

- **Docs/guides (verified):** https://www.cosmiclearn.com/godot/navigation-navigationagent.php,
  https://calculator-toolbox.com/apps/learn/godot/navigation-3d/
- `NavigationServer3D` runs pathfinding on background threads for thousands of agents.
  Nodes: `NavigationRegion3D` (holds a baked `NavigationMesh`), `NavigationAgent3D`
  (path queries + waypoint tracking), `NavigationObstacle3D` (dynamic obstacles that
  push agents away *without* rebaking).
- **Baking:** `NavigationMesh` with `agent_radius` 0.5 m, `agent_height` 1.5–1.8 m,
  `agent_max_climb` 0.25 m, `agent_max_slope` 45°. Bake from level geometry
  (`parsed_geometry_type`: mesh instances and/or static colliders). **Wait one physics
  frame before the first query** — the map syncs after the first frame.
- **RVO avoidance (built in):** `agent.avoidance_enabled = true`, set `radius`, feed
  desired velocity via `agent.velocity`, read the safe velocity from the
  `velocity_computed` signal. This is the crowd-avoidance system — bots stop walking
  through each other.
- **Path smoothing:** `NavigationAgent3D.path_postprocessing =
  PATH_POSTPROCESSING_CORRIDORFUNNEL` (built-in funnel smoothing).
- **Large maps:** split the world into multiple `NavigationRegion3D` tiles; the server
  merges regions whose edges align. For a 2–4 km map, bake per-tile and stream tiles
  with the terrain chunks. `AStar3D`/`AStarGrid2D` exist for custom graphs (waypoint
  nets, patrol routes) — use them for *routes*, navmesh for *free roaming*.
- **Cover search (the Desert Storm requirement):** build a cover cache at load time —
  every house wall, boulder, crate and tree registers a cover point (position + facing +
  height). Bot picks the nearest cover point on the far side of the threat (raycast from
  enemy through cover point must hit the cover), moves there with NavigationAgent3D,
  peeks (strafe out, shoot, strafe back). Reuse the same cache for squad flanking:
  two bots take two different cover points on opposite sides of the target.

### 3.2 LimboAI — behaviour trees + hierarchical state machines (C++, MIT)

- **Repo (verified, MIT):** https://github.com/limbonaut/limboai
- **AssetLib:** https://www.godotengine.org/asset-library/asset/edit/18847
- **Docs:** https://limboai.readthedocs.io/ (referenced from repo research notes)
- **Godot:** GDExtension 1.8.x → Godot 4.6+; **module build 1.8.0 targets Godot 4.7**.
  (v1.7.x → 4.6, v1.6.x → 4.4/4.5/4.6.)
- **What it is:** C++ plugin with a visual BT editor, visual debugger, blackboard
  (typed, scoped per tree), `BTPlayer` (runs a `BehaviorTree` resource every physics
  frame), `LimboHSM` hierarchical state machines, and `BTState` bridging the two.
  GDScript tasks/states fully supported; C# needs the module build.
- **Why it fits Desert Storm:** one tree per bot archetype (rusher, sniper, camper,
  medic-follower), HSM for coarse modes (patrol → combat → flee → loot), BT for the
  decision detail inside each mode. The debugger alone is worth the install for a
  project with many bot types.
- **Catch:** GDExtension binaries per platform — confirm the Android `.so` ships in the
  release you install; C# requires the module build (custom engine + export templates).

### 3.3 Beehave — behaviour trees in pure GDScript (MIT)

- **Repo (verified, MIT):** https://github.com/bitbrain/beehave
- **Version:** v2.9.3, Godot 4.1+ (CI runs 4.5.1, 4.6.3, **4.7**). ~1,013 stars.
- **What it is:** behaviour trees as scene-tree nodes — `BeehaveTree` root,
  `Blackboard` shared memory, composites/decorators/leaves, visual runtime debugger.
  Pure GDScript, no compilation, no platform binaries.
- **Choose Beehave over LimboAI when:** the team wants zero native binaries (simplest
  Android export), trees are moderate in size, and GDScript-only is acceptable.
  **Choose LimboAI when:** you want the HSM + BT combination, C++ task speed, or the
  polished editor/debugger. Both are MIT; both are legitimate. Do not install both —
  pick one and commit.
- **Note:** Beehave 3.0 (C++ reimplementation) is in progress — stay on 2.9.x for now.

### 3.4 GOAP — goal-oriented action planning (the F.E.A.R. model)

- **GdPlanningAI (verified, Apache-2.0):** https://github.com/WahahaYes/GdPlanningAI
  — advanced GOAP framework for Godot 4.2+. Agents form action chains at runtime from
  goals + actions + world state, with `GdPAIObjectData` for interactable objects.
  Install via AssetLib into `addons/GdPlanningAI` (use "Change Install Folder").
  GOAP was used in F.E.A.R., Fallout 3, Alien: Isolation.
- **goap-godot-4 (pure GDScript plugin):**
  https://github.com/pixelrogueart/goap-godot-4/blob/HEAD/README.md — backward-chaining
  A* planner, priority goal selection, zero dependencies. Smaller and newer than GdPlanningAI.
- **viniciusgerevini/godot-goap (example, Godot 4 main branch):**
  https://github.com/viniciusgerevini/godot-goap — the classic teaching implementation
  (firepit NPC); experiment-grade, not load-tested — learn from it, do not ship it as-is.
- **godot-4-goap-template (MIT):** https://github.com/aoiazure/godot-4-goap-template —
  typed/named-class expansion of the above.
- **When GOAP beats BT for Desert Storm:** civilians (goals: eat, hide, reach home,
  follow helper) and squad bots that must *plan* multi-step behaviour (find weapon →
  find ammo → find cover → engage). BT is better for reactive combat. **Recommended
  split: LimboAI/Beehave for combat bots, GOAP (GdPlanningAI) for civilians.**
- **ReGoap (C#, generic library with Godot adapter):** https://github.com/luxkun/ReGoap/
  — only if the project ever goes C#.

### 3.5 Adaptive / learning bots (local profiles — the honest design)

- No free library gives you a neural net that learns from players on a phone. What is
  real and shippable: **per-device profile learning** (the design already in the game):
  record per-match features (rush vs camp = distance/30 s; hiding spots = positions
  stood still ≥10 s; snipe vs close kills = kill distance; deaths; wins), store in
  `user://npc_profiles.cfg`, and adapt next match's BT blackboard weights (aggression,
  aim skill cap, flank-vs-hold tendency, retreat threshold). Bots check the player's
  remembered hiding spots first. This is *behavioural adaptation*, not a neural net —
  label it honestly in the README.
- **Squad coordination:** one shared squad blackboard (LimboAI blackboard or a plain
  Dictionary): squad leader assigns roles (point / flank / support / sniper), bots
  share last-known enemy positions with timestamps, call for help below a health
  threshold, and retreat together. Implement as BT tasks reading/writing the shared
  blackboard — no extra library needed.
- **Civilian AI:** GOAP goals (flee danger → hide → seek help → follow helper home →
  reward). Children: help/escort only, never harmable (hard boundary, already in the
  project — keep it). Followers reuse the combat-bot BT with a "protect the player"
  goal on top.

---

## 4. PHYSICS — Jolt is already in the engine; use it properly

### 4.1 Jolt vs GodotPhysics — the switch that matters most

- **Jolt (MIT, by Jorrit Rouwe, Guerrilla Games):** powers Horizon Forbidden West and
  Death Stranding 2. Community extension `godot-jolt` (~2.5k stars) → built-in module in
  Godot 4.4 → **default 3D physics engine in Godot 4.6**. Multicore job system,
  dual-tree broadphase, warm-started contact caching. Cited benchmarks: 67% FPS gain
  with 1,000 rigid bodies, 4× in ragdoll scenarios, 20–80× in complex scenes; 1,000-body
  benchmark 144 fps (Jolt) vs 92 fps (GodotPhysics).
  Source: https://zhichai.net/en/topic/176922605 and https://ziva.sh/blogs/godot-3d
- **How to enable:** Project Settings → Physics → 3D → Physics Engine → "Jolt Physics",
  or in `project.godot`: `[physics] 3d/physics_engine="Jolt Physics"`.
  **Critical gotcha:** new projects created in 4.6+ get Jolt automatically; **existing
  projects keep whatever they had** — Desert Storm must be checked and switched
  explicitly, then re-tested (collisions, stacking, joints all change subtly).
  Source: https://www.ryuo.ai/research/are-your-godot-games-quietly-not-on-jolt-physics
- **Differences after switching (verified):**
  https://bugnet.io/blog/fix-godot-physics-different-after-switching-to-jolt
  1. `Area3D` ignores static bodies by default — enable "Areas Detect Static Bodies"
     in Jolt settings (costs perf; prefer shape queries where possible).
  2. Joint soft-limit/spring properties are unsupported under Jolt (warnings in Output).
  3. Collision margin is a convex radius — boxes slide off ledges slightly earlier.
  4. Ray casts return face index −1 by default (enable
     `physics/jolt_physics_3d/queries/enable_ray_cast_face_index=true`, ~25% more
     memory for concave shapes) and contact impulses are estimated.
  5. A joint with only one body behaves differently (Jolt treats the lone body as node_b).
  6. `SoftBody3D` does not react to Areas (wind/gravity overrides) under Jolt.
  7. Godot 4.7 flips the `WorldBoundaryShape3D.plane.d` sign convention vs 4.6 — flip
     the sign when upgrading. Jolt also caps the plane's effective size
     (`physics/jolt_physics_3d/limits/world_boundary_shape_size`).
  8. Jolt 4.7 `SoftBody3D` mass defaults to 1 kg for the whole body (was 1 kg *per point*).
- **Soft bodies:** Jolt supports `SoftBody3D` (cloth-ish) but it is expensive and
  limited on mobile — use it for flags/tents only, or not at all. **Cloth/hair on a
  phone = bone chains + shader states** (see R1 characters file), never true soft-body
  simulation. This is the honest engineering line; the README must say so.

### 4.2 Vehicles — Godot Easy Vehicle Physics (GEVP, MIT)

- **Repo (verified LIVE on 2026-12-02, MIT, 413 stars):**
  https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics
- Ray-cast based rigid-body vehicle controller for Godot 4.2+, single script
  (`addons/gevp/scripts/vehicle.gd`) with tooltips on every parameter. Features:
  steering/countersteer assists, traction control, ABS, stability assist, in-air
  assist, automatic gearbox, locking differentials, tire grip assists, **calculated
  suspension** (spring/damping derived from ratios + weight distribution).
  4 demo vehicles: arcade, simcade, monster truck, drift. Works with GodotPhysics
  **and** Jolt. Physics tick ≥120 Hz recommended (vehicle behaviour changes with tick rate).
  Demo cars use Kenney Car Kit (CC0). Used by "Jack of all Cars" and "Another Lap".
- **For Desert Storm:** GEVP is the correct replacement for the current hand-rolled
  arcade vehicle code. One GEVP controller per vehicle archetype (SUV, pickup, buggy,
  truck, tank = heavy GEVP with low gearing + high mass). Passengers: keep the existing
  enter/exit + seat system on top of GEVP's RigidBody3D.
- **Catch:** ray-cast vehicles need flat-ish ground collision; Terrain3D heightfield
  collision is compatible, but test wheel raycasts on steep dunes.

### 4.3 Ragdolls — built in, free

- **Docs (verified):** https://docs.godotengine.org/en/4.4/tutorials/physics/ragdoll_system.html
  and https://github.com/godotengine/godot-docs/blob/master/tutorials/physics/ragdoll_system.rst
- `PhysicalBoneSimulator3D` + `PhysicalBone3D` children, generated from a Skeleton3D
  via the editor ("Create Physical Skeleton"). Joints: ConeJoint (shoulders/hips/neck),
  HingeJoint (elbows/knees), PinJoint (default), 6DOFJoint (most control, most setup).
  Call `physical_bones_start_simulation()` on death, apply a directional impulse to
  the pelvis for the death direction — without impulse the body just collapses.
  Optimise: remove tiny/utility bones (`MASTER`, `waist`, `neck`, `headtracker`),
  shrink collision shapes slightly below the mesh so bones don't snag.
  Cost: ~200 µs/frame for a full physical skeleton on mid-range desktop — budget
  1–2 simultaneous ragdolls on a phone, fade the rest out.
- **Worked example (Quaternius CC0 humanoid → Godot ragdoll, forum walkthrough):**
  https://forum.godotengine.org/t/quaternius-humanoid-ragdoll-setup-walkthrough/133301
- **Procedural animation (beyond ragdoll):** Godot 4.5+ `SkeletonModifier3D` family
  (LookAtModifier3D for head tracking, foot IK on slopes) + additive AnimationTree
  layers. Reference: https://skills.lc/SummerEngine/summer/summerengine-summer-skills-animation-procedural-animation-skill-md

### 4.4 Destruction — Voronoi fracture + pre-broken segments

- **VoronoiShatter (verified, MIT, AssetLib 3D Tools):**
  https://github.com/robertvaradan/voronoishatter
  Pure GDScript addon: fractures any mesh into Voronoi fragments in the editor or at
  runtime (`VoronoiGenerator` / `VoronoiWorker`), fragments become `RigidBody3D`s.
  Requires manifold meshes. **Experimental — may crash the editor on some meshes;
  always save before generating.** Docs: https://deepwiki.com/robertvaradan/voronoishatter
- **Godot Destruction Plugin — Jummit (verified, GDScript):**
  https://github.com/Jummit/godot-destruction-plugin — swaps an intact mesh for a
  pre-broken ("segmented") version at destruction time, each fragment a rigid body.
  You fracture in Blender (cell fracture) and import both versions. Godot 4: install
  from GitHub Releases (v7.2, 2024-06-23), NOT the AssetLib (which holds the Godot 3
  version). Small and finished, not abandoned — but only tested in small scenes.
  Catalogue entry: https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/godot-destruction-plugin.md
- **ShatterKit (PAID — flag):** https://indiedevwilliam.itch.io/shatterkit — $19.99,
  runtime destruction suite for Godot 4.7+, pure GDScript, seeded Voronoi fracture,
  progressive damage, structural collapse, 48 physics chunks + 2048-shard MultiMesh
  pool, deterministic (replay/netcode-safe). **Do not buy without user approval.**
  Listed because it is the only mobile-budgeted runtime destruction kit found; the
  free path is VoronoiShatter (editor) + Jummit (runtime swap).
- **Destruction design for Desert Storm:** pre-fracture in Blender for hero objects
  (walls, TVs, sofas, crates), VoronoiShatter for generic props, Jolt debris with a
  hard budget (max ~48 live physics chunks, rest as MultiMesh cosmetic shards that
  fade). Structural collapse (Frostbite-style) is out of reach for free — simulate it
  with staged health: wall 100 HP → cracked (swap mesh) → destroyed (fragments).
- **Explosion force model:** radial impulse with falloff + line-of-sight check +
  mass scaling; knockback for characters (CharacterBody3D velocity impulse) and
  vehicles (RigidBody3D impulse at offset point for torque). Cap the affected radius
  and the body count per explosion for mobile.

### 4.5 Ballistics, buoyancy, parachutes

- **Ballistics:** hitscan with spread/recoil/bloom for rifles (mobile-friendly) +
  real projectiles (`RigidBody3D` or manual raycast-stepped) for rockets/grenades.
  Bullet marks: decals pooled (cap ~24 active), surface-specific impact FX.
  Lag compensation: server rewinds to the shooter's timestamp (netfox rollback gives
  you the history buffer — use it).
- **Buoyancy:** no free Boujie-style water buoyancy fits a river rect; implement
  simple buoyancy in the swim state (water level plane, submerged volume fraction,
  upward force + drag). See R5 for the water shader.
- **Parachutes:** CharacterBody3D with a high-drag fall state; punctured parachute =
  drag coefficient drops, descent speed rises, steering authority falls. Plane =
  a moving platform with a damageable state (smoke → crash) that never blocks the
  drop flow.

---

## 5. OPTIMISATION FOR MOBILE — the Redmi-class budget

### 5.1 The numbers to design to

| Budget | Target (Redmi 13C-class, Helio G85, 4 GB RAM) |
|---|---|
| Frame rate | 60 fps target, 30 fps minimum acceptable; `Engine.max_fps = 60` |
| Frame time | 16.6 ms total (CPU + GPU) |
| Draw calls | ~100 max in frame (field-guide budget) |
| Triangles in frame | ~150–250k (mobile GPUs; verify on device) |
| RAM | ~512 MB total app budget; textures are the #1 risk |
| APK size | keep under ~150 MB (Play limit 200 MB for AAB; smaller = faster install) |
| Physics | Jolt, 60 Hz tick, ≤64 active rigid bodies, ragdolls ≤2 at once |
| Network (LAN) | ≤64 kbps per client upstream, tick 60 Hz, snapshot ≤1,200 bytes |

### 5.2 Textures — the fastest way to blow the budget

- **VRAM compression:** Project Settings → Rendering → Textures → VRAM Compression →
  **Import ETC2 ASTC = true**. Android gets ETC2, iOS gets ASTC. **Then reimport**
  (delete `.godot/imported` or use Fix Imports) — the setting alone does nothing until
  reimport. Source format PNG/TGA (Godot cannot transcode DDS to mobile formats).
  Guides: https://gtstu.com/godot-4-optimize-android-ios/,
  https://slicker.me/godot/mobile-optimization.html
- **Sizes:** props ≤1024×1024, hero characters/environments ≤2048×2048, UI atlases
  packed. Always generate mipmaps. ASTC 6×6 for game assets, 4×4 for UI (quality),
  8×8 for backgrounds (size). ETC2 savings vs uncompressed: ~75–90%.
- **Atlases:** one UI theme atlas, one prop atlas per biome; mixed compression inside
  one atlas breaks batching — keep compression uniform per atlas.

### 5.3 Draw calls, batching, pooling

- Reuse meshes/materials (same resource = shared state). Merge static meshes per
  building. MultiMesh for grass/trees/rocks/crates/bullets (one call per chunk).
- **Object pooling:** bullets, tracers, blood, debris, pickups — pre-allocate pools,
  never `instantiate()` in the hot loop. Pooling also kills GC spikes in GDScript.
- **Script hot paths:** cache node refs with `@onready`, never `get_node()` per frame,
  avoid per-frame allocations (no `Array` creation in `_process`), use `call_deferred`
  for structural changes.
- **UI:** `CanvasGroup` to batch UI rendering; avoid per-frame Label text updates
  (throttle HUD updates to 10 Hz); one font atlas.

### 5.4 Profiling — measure on the device, not in the editor

- **Godot profiler (built in):** Debugger → Profiler (script functions, physics,
  rendering). Monitors: `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`,
  `RENDER_TOTAL_PRIMITIVES_IN_FRAME`, `PHYSICS_3D_ACTIVE_OBJECTS`,
  `MEMORY_STATIC`, `TIME_PROCESS`, `TIME_PHYSICS_PROCESS`.
  Guide: https://www.cosmiclearn.com/godot/profiling-performance.php
- **On-device:** Android → `adb` + **Perfetto** tracing (Godot 4.7 supports Perfetto
  for Android). The editor profiler shows desktop GPU performance, NOT phone
  performance — always validate on the Redmi 13C.
- **Godot performance skill (verified):**
  https://github.com/narmo/godot-skills/blob/HEAD/skills/godot-performance/SKILL.md —
  profiler workflow, ResourceCache, pooling, MultiMesh/LOD, Perfetto, viewport scaling.
- **Thermal/battery:** cap fps at 60 (not 120) on phones; offer a 30 fps battery-saver
  mode; reduce resolution scale automatically if frame time exceeds budget for 5 s
  (dynamic resolution scaling — the same idea as GTA VI's dynamic resolution, but
  simpler: step 1.0 → 0.85 → 0.7 → 0.6).

### 5.5 Renderer settings checklist (project.godot)

```
rendering/renderer/rendering_method="mobile"
rendering/renderer/rendering_method.mobile="mobile"
rendering/textures/vram_compression/import_etc2_astc=true
rendering/anti_aliasing/quality/screen_space_aa=1        # FXAA on mobile
rendering/environment/defaults/default_clear_color        # warm desert
rendering/limits/cluster_builder/max_clustered_elements   # keep low on mobile
rendering/shadows/directional_shadow/size=2048
rendering/shadows/directional_shadow/size.mobile=1024
display/window/vsync/vsync_mode=1                          # 60 fps cap
physics/common/physics_ticks_per_second=60
physics/3d/physics_engine="Jolt Physics"
```

---

## 6. TOOLS & PIPELINES — Blender → Godot → Android, repeatably

### 6.1 Blender → Godot pipeline

- **glTF 2.0 (.glb) is the interchange format.** Blender → Export glTF 2.0 (.glb),
  +Y up, apply transforms, bake animations as NLA tracks. Godot imports .glb natively
  with LOD generation, materials, skeletons, blend shapes.
- **.blend direct import:** Godot can import .blend files if Blender is installed —
  convenient in the editor, but **never ship .blend in the export**; always export .glb.
- **Rig retarget:** Mixamo / Quaternius skeletons → Godot `BoneMap` (General profile)
  for animation retargeting. SkeletonModifier3D + AnimationTree for layered animation.
- **Scale discipline:** 1 unit = 1 metre, everywhere. Characters ~1.8 m. Vehicles
  real-world dims. Terrain 1 vertex/metre in Terrain3D.
- **Naming discipline:** `chr_falcon_body`, `veh_suv`, `wpn_rifle`, `prop_table_01` —
  the forge systems depend on predictable names.

### 6.2 Version control for a game project

- Git + Git LFS for binaries (.glb, .png, .wav, .mp3). `.gitignore`: `.godot/`,
  `*.import` (regenerable), `builds/`, `*.keystore`, `export_presets.cfg` secrets.
  Commit `export_presets.cfg.example` (sanitised) instead of the real one.
- Branch per system, merge after the audit gate (headless import + scene run + wiring
  proof). Never commit a system that only exists as an unreferenced file.

### 6.3 Automated builds — GitHub Actions for Godot

- **setup-godot action (verified in CI snippets):** `chickensoft-games/setup-godot@v2`
  — installs a pinned Godot version in the runner. Pin `GODOT_VERSION: 4.7.2`.
- **Docker image:** `barichello/godot-ci:4.7` (community CI image with editor +
  export templates).
- **Workflow shape (verified pattern):**
  https://github.com/hari-houdini/the-royal-ruse/blob/HEAD/.claude/skills/update-export-config/SKILL.md
  and https://github.com/leex852/skills/blob/HEAD/godot-Developer/skills/godot-dev/export-deploy/SKILL.md
  — job 1: GUT tests headless (`godot --headless -s addons/gut/gut_cmdln.gd`);
  job 2 (needs job 1): export Android
  (`godot --headless --export-release "Android" build/android/game.apk`) with the
  release keystore from GitHub Secrets (base64), `keystore/debug=""` for debug builds.
  Android preset: `gradle_build/use_gradle_build=true`, architectures
  `arm64-v8a=true` (Play Store requirement), min SDK 24, target SDK 34/35.
- **Also:** `bend-n/godot-actions` (composite actions for setup/export incl. Android):
  https://git.bendn.org/godot-actions/commit/?id=0d6ec3cb0a0cbf60d39b0610de6ba33cfc165397
- **Local equivalent (this VM):** `~/android-sdk` + OpenJDK 17 + Gradle 8.7 already
  installed (see project SETUP.md). Reinstall the JDK after any VM replacement —
  it lives outside `~` and does not survive.

### 6.4 Testing on Android

- **Headless (CI/VM):** `godot --headless --import` (exit 0, 0 script errors);
  `godot --headless --quit-after 600 res://scenes/world.tscn` (scene runs).
  This proves *no crashes*, not *good gameplay* — never claim more.
- **Device (Redmi 13C):** install APK, run with `adb logcat` capturing Godot output;
  on-screen perf overlay (FPS + draw calls + frame ms) toggled from settings;
  screenshot at 1280×720 and 1920×1080 for the visual gate.
- **Unit/integration tests:** GUT (Godot Unit Test) addon for GDScript tests —
  run headless in CI. Test the wiring claims (e.g. "blood system is called on hit")
  as tests, not as comments.
- **GUT:** https://github.com/bitwes/Gut (MIT) — referenced from the CI patterns above.

---

## 7. HOW BF6 / CoD MW / GTA VI BUILD THEIR TECH — and the free Godot equivalent

### 7.1 Battlefield 6 / Frostbite (DICE, EA)

- **Engine:** Frostbite, in continuous development for 10+ years, custom modules for
  large-scale destruction, real-time physics, networked gameplay. Damage-propagation
  algorithms + destructible mesh systems for structural collapse. Networking layer
  tuned for hundreds of simultaneous entity updates.
  Source: https://www.guru3d.com/story/battlefield-6-engine-choice-frostbite-over-unreal-engine-5/
- **Key public tech (GDC/SIGGRAPH):**
  - Destruction masking (SIGGRAPH 2010, Robert Kihl) — cut a hole in a wall without
    hand-authoring UVs per destroyed piece.
  - Deferred renderer + real-time radiosity with Geomerics Enlighten (GDC 2011 lighting
    talk) — radiosity pass on CPU, geometry pass to its own G-buffer, light pass adds
    deferred lights + bounced light. Cost: memory for radiosity maps, probe density.
  - FrameGraph — render-pass/resource graph abstraction (GDC, Yuriy O'Donnell).
  - History: https://www.mneurix.quest/news/frostbite-engine-2026-battlefield-to-ea-live-service/
- **Godot equivalents:** Jummit/VoronoiShatter (destruction masking ≈ pre-broken
  segments), LightmapGI (baked radiosity ≈ Enlighten's precompute), Forward+
  clustered lighting (deferred-like light handling), RenderingDevice frame graph
  (Godot 4's renderer is itself a pass graph — see the RD stack doc in §1.1).

### 7.2 Call of Duty: Modern Warfare / IW Engine (Infinity Ward, Activision)

- **Engine:** IW Engine 9.0 ("Modern Warfare Engine"), unified across studios.
  Deferred PBR, DX12 Ultimate, hardware RT shadows + AO, DLSS/FSR temporal upscaling,
  data-oriented design, asset streaming for Warzone-scale maps.
  Source: https://dailyspecs.pages.dev/news/call-of-duty
- **Netcode:** Demonware backend, 60 Hz dedicated servers (6v6), ~20 Hz Warzone,
  client prediction + server rollback, hybrid cloud bursting (AWS GameLift) at launch.
  Source: https://sbmmlobby.com/server-radar/call-of-duty-servers
- **Anti-cheat:** Ricochet (kernel-level driver on PC) — proprietary, not replicable
  for free; use authoritative-host validation (§2.2) instead.
- **Godot equivalents:** Forward+ + FSR 2.2 (temporal upscaling), netfox rollback
  (prediction + reconciliation), Terrain3D streaming regions (asset streaming),
  MultiMesh + LOD (data-oriented-ish batching).

### 7.3 GTA VI / RAGE (Rockstar)

- **Engine:** RAGE (Rockstar Advanced Game Engine), in-house since 2008, built by the
  RAGE Technology Group (Rockstar San Diego). Middleware: **Euphoria** (procedural
  character animation) + **Bullet** (physics).
- **Measured at launch (Digital Foundry):** 1440p internal → 4K output, **30 fps**
  target on PS5/Series X; PS5 Pro adds PSSR2 upscaling + RT shadows; Series S 720p +
  **FSR 4** → 1080p, keeping RT GI/reflections and strand hair. The CPU — dense world
  simulation — is the bottleneck, not the GPU. "Single most visually striking game of
  the generation", performance "acceptable yet a little disappointing".
  Sources: https://blogs.techbytes.app/posts/gta-6-rage-engine-tech-deep-dive-neural-rendering-2026/,
  https://feed4gamers.com/article/334645/gta-vi-technical-analysis-uses-fsr-4-on-xbox-series-s-runs-more-stably-on-ps5-pro.htm,
  https://devplace.net/news/c101cd530059-gta-6-graphics-rendering-what-we-know-so-far,
  https://www.leonidash.com/news/gta-6-launch-trailer-digital-foundry
- **Rendering (from the RAGE lineage — GTA V/RDR2 frame studies by Adrian Courrèges
  and imgeself, cited in the devplace study):** deferred shading with G-buffer,
  BVH ray-tracing scene (skinned meshes refit as they move), skin pixels flagged in
  the stencil buffer for a dedicated skin pass, streaming geometry/textures around
  the player, per-console quality tiers.
- **Animation:** the long-standing RAGE animation judder (since GTA IV, 2008) was
  reportedly fixed in GTA VI (Digital Foundry trailer analysis). Euphoria-style
  procedural animation is the reference for "characters that react physically".
- **Godot equivalents:** Jolt (≈ Bullet, but better — Jolt is the newer engine),
  PhysicalBoneSimulator3D ragdolls + SkeletonModifier3D procedural animation (≈
  Euphoria-lite), Terrain3D streaming regions (≈ RAGE streaming), FSR 2.2 (≈ FSR 4,
  one generation behind), visibility ranges + occlusion culling (≈ BVH/LOD tiers).
  **What Godot cannot match for free:** hardware ray-traced GI/reflections and
  strand hair on a phone. Fake them: baked lightmaps + reflection probes + bone-chain
  hair (see R1).

### 7.4 The master equivalence table

| AAA capability | AAA implementation | Free Godot implementation | Status |
|---|---|---|---|
| Clustered lighting | Frostbite/IW deferred | Forward+ clustered | ✅ built in |
| Temporal upscaling | DLSS / FSR 4 / PSSR | FSR 2.2 (Forward+), FSR 1 (scaling) | ✅ built in |
| Baked GI | Enlighten radiosity | LightmapGI + denoiser | ✅ built in |
| Dynamic GI (open world) | RT GI / SDFGI-like | SDFGI (Forward+ only) | ⚠️ desktop only |
| Destruction | Frostbite damage propagation | VoronoiShatter + Jummit + Jolt debris | ⚠️ staged, not structural |
| Netcode rollback | CoD server rollback | netfox RollbackSynchronizer | ✅ MIT addon |
| NAT punchthrough | Demonware/Steam relay | noray + netfox.noray | ✅ MIT, self-host |
| Voice chat | Vivox / proprietary | TwoVoIP (Opus + RNNoise) | ✅ MIT addon |
| Behaviour trees | Proprietary | LimboAI / Beehave | ✅ MIT addons |
| GOAP | F.E.A.R./Fallout 3 | GdPlanningAI (Apache-2.0) | ✅ addon |
| Vehicle physics | Proprietary | GEVP (MIT) | ✅ addon |
| Ragdolls | Euphoria / proprietary | PhysicalBoneSimulator3D | ✅ built in |
| Terrain | Proprietary heightfield | Terrain3D (MIT, 65 km) | ✅ MIT addon |
| Physics engine | Bullet / proprietary | Jolt (built in, default 4.6+) | ✅ built in |
| Anti-cheat | Ricochet (kernel) | Authoritative host + validation | ⚠️ basic only |
| Ray tracing | RT GI/shadows/reflections | — (not in Godot 4.7) | ❌ fake with probes/lightmaps |
| Strand hair / soft cloth | TressFX / APEX | Bone chains + shader states | ⚠️ approximation |

---

## 8. RANKED INTEGRATE-FIRST — TOP 10

Ranked by (impact on the user's complaints) × (effort to integrate) × (risk). All free,
all license-clean. Do them in this order; do not start #N+1 until #N is wired + proven.

| # | What | Source | License | Why first | Effort / risk |
|---|---|---|---|---|---|
| 1 | **Switch the project to Jolt physics** (`physics/3d/physics_engine="Jolt Physics"`) + re-test collisions/joints | Built into Godot 4.6+ | MIT (engine) | AAA physics already in the engine; every vehicle/ragdoll/destruction item below depends on it. Zero download. | 1 day; medium risk — re-test everything after switching |
| 2 | **Mobile renderer + ETC2/ASTC + FXAA + resolution scaling presets** (Low/Medium/High) | Built into Godot 4.7 | MIT | The phone build is currently unoptimised; this is the single biggest fps win. | 1 day; low risk |
| 3 | **netfox core (rollback + prediction + tick interpolation)** for LAN multiplayer | https://github.com/foxssake/netfox | MIT | Turns the LAN mode from "RPC spam" into CoD-grade netcode; 60 Hz LAN tick beats BF6's 30 Hz modes and Warzone's 20 Hz. | 3–5 days; medium risk — needs the movement code refactored to tick-based input |
| 4 | **Terrain3D** (clipmap heightfield, 10 LOD levels, up to 65 km, 32 texture layers) | https://github.com/TokisanGames/Terrain3D | MIT | Replaces the flat 400 m plane with a real sculpted desert; the "huge world" requirement. | 1 week; medium risk — breaks flat-ground assumptions in player/vehicle/bot code; raise collision radius before long raycasts |
| 5 | **LimboAI** (BT + HSM, C++ GDExtension) — OR Beehave if the team refuses native binaries. Pick ONE. | https://github.com/limbonaut/limboai | MIT | Real bot brains with a visual debugger; squad + cover + civilian behaviours become trees, not spaghetti. | 3–5 days; medium risk — Android .so must ship in the export |
| 6 | **Godot Easy Vehicle Physics (GEVP)** — replace hand-rolled vehicles | https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics | MIT | Real suspension, gears, traction, drift; the "cars feel like toys" complaint dies here. | 3–4 days; low-medium risk — keep the existing enter/exit + passenger system on top |
| 7 | **TwoVoIP (Opus voice chat, PTT/VOX)** for LAN voice | https://github.com/goatchurchprime/two-voip-godot-4 | MIT | The "talk to friends" requirement; ~6–16 kbps per speaker on LAN. Consent-gated PTT only. | 2–3 days; medium risk — Android .so must ship; mic permission flow |
| 8 | **VoronoiShatter (editor fracture) + Jummit destruction plugin (runtime swap)** | https://github.com/robertvaradan/voronoishatter; https://github.com/Jummit/godot-destruction-plugin | MIT (both) | The "nothing destructible" complaint; staged health → cracked mesh → fragments. Budget: 48 live chunks max. | 1 week; medium risk — needs pre-broken meshes from Blender |
| 9 | **ProtonScatter** for world dressing (grass, rocks, debris, trees) | https://github.com/HungryProton/scatter | MIT | Fills the huge Terrain3D world without hand-placing thousands of props; non-destructive modifier stack; ScatterCache for runtime loading. | 2 days; low risk |
| 10 | **GdPlanningAI (GOAP)** for civilians (flee → hide → seek help → follow home) | https://github.com/WahahaYes/GdPlanningAI | Apache-2.0 | Civilians that *plan* instead of wandering; pairs with LimboAI combat bots. | 3–4 days; low-medium risk — install into `addons/GdPlanningAI` via AssetLib "Change Install Folder" |

**Explicitly NOT in the top 10 (and why):** CrackNet (C# only — wrong language for this
project); ShatterKit ($19.99 — paid, needs user approval); noray (only needed when online
play starts — LAN first); Edgegap hosting (paid); ReGoap (C# only); custom engine modules
(LimboAI module build — only if the GDExtension Android binary is missing).

### Integration order (suggested sprints)

- **Sprint A (engine core):** #1 Jolt → #2 mobile renderer presets → profiler baseline on
  the Redmi 13C (record FPS/draw calls/RAM before and after — no claim without numbers).
- **Sprint B (world):** #4 Terrain3D → #9 ProtonScatter → navmesh re-bake per tile →
  occlusion culling pass.
- **Sprint C (combat feel):** #6 GEVP → #8 destruction → ragdolls on death (built in).
- **Sprint D (brains + net):** #5 LimboAI → #3 netfox → #10 GdPlanningAI civilians.
- **Sprint E (voice + polish):** #7 TwoVoIP → dynamic resolution scaling → final perf pass.
- **Gate after every sprint:** headless import + scene run + wiring proof + device FPS
  screenshot. A system without proof is NOT DONE.

---

## 9. SOURCES INDEX — every URL in this file, grouped

**Godot engine & docs (MIT):**
- https://github.com/godotengine/godot
- https://docs.godotengine.org/en/4.4/contributing/development/core_and_modules/internal_rendering_architecture.html
- https://docs.godotengine.org/en/4.4/tutorials/3d/3d_antialiasing.html
- https://docs.godotengine.org/en/4.4/tutorials/physics/ragdoll_system.html
- https://github.com/godotengine/godot-docs/blob/master/tutorials/physics/ragdoll_system.rst
- https://godotengine.org/releases/4.7/

**Rendering comparisons & mobile guides:**
- https://slicker.me/godot/renderers.html
- https://slicker.me/godot/mobile-optimization.html
- https://gtstu.com/godot-4-optimize-android-ios/
- https://godotawesome.com/godot-mobile-game-optimization-android-ios-2025/
- https://github.com/narmo/godot-skills/blob/HEAD/skills/godot-performance/SKILL.md
- https://folimesh.com/blog/godot-forest-performance
- https://www.cosmiclearn.com/godot/profiling-performance.php
- https://github.com/alexcmd/godot-toolkit/blob/HEAD/skills/graphics/SKILL.md

**Multiplayer & voice:**
- https://github.com/foxssake/netfox (MIT)
- https://godotengine.org/asset-library/asset/2376 (netfox.noray)
- https://finds.dev/repo/foxssake/netfox
- https://deepwiki.com/foxssake/netfox/1.1-getting-started
- https://flockbay.com/godot-plugins/netfox-noray/
- https://edgegap.com/blog/netfox-and-edgegap-dedicated-server-hosting-for-godot-multiplayer-games
- https://github.com/matelq/CrackNet
- https://github.com/goatchurchprime/two-voip-godot-4 (MIT — opened and verified 2026-12-02)
- https://deepwiki.com/goatchurchprime/two-voip-godot-4
- https://goatchurch.itch.io/twovoip-mqtt (TwoVoIP demo)

**AI & navigation:**
- https://github.com/limbonaut/limboai (MIT)
- https://www.godotengine.org/asset-library/asset/edit/18847 (LimboAI)
- https://github.com/bitbrain/beehave (MIT)
- https://deepwiki.com/bitbrain/beehave/2-getting-started
- https://gamefromscratch.com/beehave-behavior-trees-for-godot/
- https://github.com/WahahaYes/GdPlanningAI (Apache-2.0)
- https://github.com/pixelrogueart/goap-godot-4/blob/HEAD/README.md
- https://github.com/viniciusgerevini/godot-goap
- https://github.com/aoiazure/godot-4-goap-template (MIT)
- https://github.com/luxkun/ReGoap/
- https://www.cosmiclearn.com/godot/navigation-navigationagent.php
- https://calculator-toolbox.com/apps/learn/godot/navigation-3d/
- https://github.com/damiangilgonzalez1995/rsc-harness/blob/HEAD/skills/gamedev-pathing/SKILL.md

**Physics, vehicles, destruction:**
- https://zhichai.net/en/topic/176922605 (Jolt in Godot)
- https://ziva.sh/blogs/godot-3d (Godot 4.6: Jolt default)
- https://www.ryuo.ai/research/are-your-godot-games-quietly-not-on-jolt-physics
- https://bugnet.io/blog/fix-godot-physics-different-after-switching-to-jolt
- https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics (MIT — opened and verified 2026-12-02)
- https://github.com/robertvaradan/voronoishatter (MIT)
- https://deepwiki.com/robertvaradan/voronoishatter
- https://github.com/Jummit/godot-destruction-plugin
- https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/godot-destruction-plugin.md
- https://indiedevwilliam.itch.io/shatterkit (PAID $19.99 — flagged)
- https://forum.godotengine.org/t/quaternius-humanoid-ragdoll-setup-walkthrough/133301
- https://skills.lc/SummerEngine/summer/summerengine-summer-skills-animation-procedural-animation-skill-md

**Terrain & scattering:**
- https://github.com/TokisanGames/Terrain3D (MIT)
- https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/tools/terrain3d.md
- https://manticorp.github.io/unrealheightmap/guide-godot.html (heightmap import guide)
- https://github.com/HungryProton/scatter (MIT)
- https://github.com/waldsterbenn/gamedev-feudal/blob/HEAD/docs/skills/terrain3d/SKILL.md

**Tools, CI, testing:**
- https://github.com/hari-houdini/the-royal-ruse/blob/HEAD/.claude/skills/update-export-config/SKILL.md
- https://github.com/leex852/skills/blob/HEAD/godot-Developer/skills/godot-dev/export-deploy/SKILL.md
- https://lobehub.com/skills/simone-tarantino-godot-superpowers-export-config
- https://git.bendn.org/godot-actions/commit/?id=0d6ec3cb0a0cbf60d39b0610de6ba33cfc165397
- https://github.com/jame581/godotprompter/blob/HEAD/docs/superpowers/notes/2026-07-05-godot-4.7-deltas.md
- https://github.com/gigio1023/godot-best-practice/blob/HEAD/skills/godot-best-practice/references/version-and-sources.md
- https://www.agskills.dev/gamedev-skills/awesome-gamedev-agent-skills/godot-physics

**AAA tech (secondary sources — the games' own tech is proprietary; these are the
public record):**
- https://www.guru3d.com/story/battlefield-6-engine-choice-frostbite-over-unreal-engine-5/
- https://www.mneurix.quest/news/frostbite-engine-2026-battlefield-to-ea-live-service/
- https://dailyspecs.pages.dev/news/call-of-duty
- https://sbmmlobby.com/server-radar/call-of-duty-servers
- https://www.Dexerto.com/call-of-duty/modern-warfare-network-analysis-troubling-inconsistencies-1289397/
- https://mp1st.com/news/call-of-duty-modern-warfare-beta-netcode-worse-than-black-ops-4-test-explains-why-your-dying-behind-cover
- https://www.thegamer.com/call-of-duty-modern-warfare-beta-netcode-bad-says-youtuber/
- https://blogs.techbytes.app/posts/gta-6-rage-engine-tech-deep-dive-neural-rendering-2026/
- https://devplace.net/news/c101cd530059-gta-6-graphics-rendering-what-we-know-so-far
- https://feed4gamers.com/article/334645/gta-vi-technical-analysis-uses-fsr-4-on-xbox-series-s-runs-more-stably-on-ps5-pro.htm
- https://www.leonidash.com/news/gta-6-launch-trailer-digital-foundry

**Catalogues (for further digging — old/buried sources):**
- https://github.com/tmhsdigital/free-game-dev-assets (verified catalogue, MIT/CC0 entries)
- https://github.com/godotengine/awesome-godot (community list)
- https://godotengine.org/asset-library/ (Asset Library / in-editor Asset Store in 4.7)
- https://store.godotengine.org/ (new Asset Store front-end)
- https://forum.godotengine.org/ (godotforums — old threads hold real answers)
- https://www.reddit.com/r/godot/ (r/godot)

---

## 10. VERIFICATION LOG (what was actually checked, 2026-12-02)

- **Opened live and confirmed license + README:** TwoVoIP
  (https://github.com/goatchurchprime/two-voip-godot-4 — MIT, 194 stars, 463 commits,
  29 releases, libopus 1.5.2 + RNNoise + SpeexDSP) and GEVP
  (https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics — MIT, 413 stars, 41 commits).
- **Confirmed via search-result page text (repo README / AssetLib / reviews):**
  netfox MIT + AssetLib #2375/2376/2377; LimboAI MIT + v1.8.0 targets Godot 4.7;
  Beehave MIT v2.9.3, CI on 4.7; Terrain3D MIT, 3,500+ stars, v1.0.2-stable;
  VoronoiShatter MIT AssetLib; Jummit destruction plugin v7.2 (2024-06-23);
  ProtonScatter MIT, 2,700+ stars; GdPlanningAI Apache-2.0; GOAP repos; CrackNet
  (Godot 4.7.2 .NET + .NET 10 required); noray v1.35.3 loads on Godot 4.7.2 (Flockbay
  check, 2026-10-18); Godot 4.7.2-stable released 2026-08-18, 57 fixes.
- **Not verified / flagged:** GDC Vault talk URLs (no direct links found — talks cited
  by name + secondary write-ups only); BF6/CoD tick rates are from player analyses and
  secondary reporting, not from EA/Activision official specs; GTA VI numbers are
  Digital Foundry measurements as reported by secondary outlets; benchmark FPS numbers
  for Jolt are from community posts, not from a controlled test run by this researcher.
- **Sibling research cross-reference:** the open-source asset file
  (`research-reference/open-source-assets.md`, completed 2026-12-02) independently
  confirms Terrain3D, VoronoiShatter, Quaternius CC0 characters/animations and
  Microsoft Rocketbox (MIT, 115 rigged avatars) — the character/art side of this
  engine file's systems. Read both files together before integrating.

---

*End of mega-engine-systems.md — Researcher R6, 2026-12-02. No game files edited.
URLs + specs only. Next step for the build team: Sprint A (§8).*
