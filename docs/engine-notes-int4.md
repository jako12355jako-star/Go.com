# Engine Notes — INT4 / INT4b (Engine Systems)

**Project:** Battle Royale "Desert Storm", Godot 4.7.2, `~/workspace/battle-royale/`
**Author:** INT4b (Integration Specialist, Engine Systems) — 2026-12-02
**Scope:** Stage 1 = integrate and make everything work. Menu/HUD rebuild is
Stage 2 and waits. No full APK export and no final Windows `.exe` in this pass
(coordinator's Stage 2 step). No live phone test, no 2-device LAN test, and no
voice-on-a-phone claim anywhere in this file — none ran.

**Boundary (non-negotiable): the game STAYS in Godot 4.7.2.** UE5 and Unity
editors cannot run on this VM (no GPU, 1.5 shared CPUs, ~6 GB RAM) and
rebuilding the whole game in another engine is not feasible — there is NO
port. What is adopted is the TECHNIQUE, re-implemented with Godot built-ins +
open-source implementations. UE5/Unity source code is source-available under
their own EULAs: study the technique, never copy the code.

---

## §1 — R6 top 10: status with proof

| # | Item | Status | Proof |
|---|---|---|---|
| 1 | Jolt physics | **INTEGRATED** (verified in place) | `project.godot`: `3d/physics_engine="Jolt Physics"`. `tests/int4_jolt_smoke.gd` re-run: **3/3 PASS** (rest y=0.49 speed=0.000; raycast hits box; Area3D detects CharacterBody). |
| 2 | Mobile renderer + ETC2/ASTC + FXAA | **INTEGRATED** | `rendering_method.mobile="mobile"`, `import_etc2_astc=true`, `screen_space_aa=1` (FXAA), mobile shadow map 1024. Android preset valid (parse check, §1.1). |
| 3 | Forward+ PC + quality tiers | **INTEGRATED (partial, honestly scoped)** | Tiers Ultra/High/Medium/Low in `scripts/settings.gd`, PC auto-detect Ultra, mobile Medium, manual override; `tests/int4_settings_test.gd` **28/28 PASS**. ACES + glow already per-Environment in `map.gd:415` / `map2.gd:342` (verified by grep, not by me). PCSS-equivalent via `cinematic.gd` tiers + project `soft_shadow_filter_quality=2` desktop / 0 mobile. **NOT enabled:** SDFGI / VoxelGI / SSR / volumetric fog — per-Environment properties owned by `map.gd` (INT2) / `cinematic.gd` (F2); `project.godot` cannot set them (probe `tests/int4_probe_env.gd`), and `settings.gd apply_to_tree()` is called only from `main.gd:556` (menu), never in the world scene, while `map.gd` builds a fresh Environment on world load. Open Stage-1 follow-up for INT2/F2 with exact properties in §2.1. Screenshots: `screenshots/scene-01-main-menu.png` 1920×1080 (1,616,417 B) and `screenshots/scene-02-combat.png` 1280×720 (444,037 B) — viewed; menu renders correctly (bottom slightly cut, scrollbar visible — pre-existing Stage-2 issue); combat HUD works (Health 80, Ammo 25/90, Grenades 2, minimap, zone timer, Alive 1) but the 3D view is the known Stage-2 gap (empty beige void, giant "Player" label, capsule character, floating white box). Screenshots prove the Forward+ path renders at both resolutions; they do NOT prove the game matches target images 01/02. |
| 4 | PC export presets | **INTEGRATED (presets only, no exports run)** | Windows Desktop preset (`builds/windows/desert-storm.exe`, x86_64, `.pck` alongside, icon `assets/images/logo.png`) + Linux preset (arch string `"x86_64"` fix). `tests/int4_check_presets.gd` parses clean. **Open Stage-2 item: Android release-signed APK needs a release keystore, which does NOT exist yet — do not invent one.** |
| 5 | netfox rollback | **DEFERRED with evidence (not installed)** | v1.49.12 zip (125,716 B) from GitHub releases loads clean on Godot 4.7.2 in a throwaway project (`/tmp/nf-test`, 12 autoloads registered, `--import` 0 script errors) — it DOES load, contrary to Flockbay's v1.35.3 "did not load" check. Deferral is fit/cost, not loadability: rollback needs tick-based deterministic input + RollbackSynchronizer on player/bot, but `player.gd` is frame-based with direct Input reads and RPC transform sync; that refactor touches `player.gd` / `network.gd` / `world.gd` (outside my files, 3–5 days, high risk mid-Stage-1). LAN stays ENet. Revisit when internet multiplayer starts. noray (MIT) for NAT punchthrough ONLY if internet play is ever added. |
| 6 | LimboAI vs Beehave | **DECIDED — Beehave 2.9.3 (already wired)** | `addons/beehave/` installed + enabled, bot wired (`scripts/bt_bot_*.gd`); `tests/int4_beehave_test.gd` **8/8 PASS** (combat/retreat/patrol). LimboAI v1.8.x verified MIT, GDExtension supports 4.6+, module targets 4.7 — but Beehave is pure GDScript (zero native-binary export risk) and already passing; replacing working trees for HSM + C++ speed the bots don't need is not justified. Do NOT install both. |
| 7 | TwoVoIP voice | **INTEGRATED (code + headless proof; NOT wired into the game)** | TwoVoIP v7.0.2 (2026-11-28, 40 MB) in `addons/twovoip/` (no `simpleexample/` demo), 67 MB on disk; libs for Linux/Windows/macOS/Android (arm64/arm32/x86_64/x86_32, debug+release)/iOS/Web; `.gdextension` `compatibility_minimum="4.6.0"`. Probe: `TwoVoipOpusEncoder`/`TwoVoipConditioner`/`TwoVoipWebRTCConditioner` exist, encoder instantiates, `TwoVoip.VERSION=7.0.2`, `native_version_is_compatible()=true`, input devices `["Default"]`, mix rate 44100. `scripts/voice.gd` (class `VoiceChat`, extends Node): backend detection; mic from `two_voip_mic.tscn`; Opus speech values (48000 Hz, 20 ms, mono, 12 kbps, complexity 5, voice-optimised, WebRTC conditioner backend 1 = RNNoise denoise + AGC); VOX forced OFF; mic OFF by default; `grant_consent()` / `revoke_consent()` / `set_ptt_held()`; PTT only, never transmits without consent+PTT; no recording to disk; live mic NEVER feeds NPC learning (no reference to NpcLearning anywhere in the file); signals `transmitting_changed`, `consent_changed`, `peer_started/stopped_talking`; per-peer positional speakers (`AudioStreamPlayer3D` + `TwoVoipSpeaker`, `AudioStreamOpus`, 60 m max distance); Opus packets + clock-sync control packets via `@rpc("any_peer","call_remote","unreliable")`; `get_stats()`. `tests/int4_voice_test.gd`: **20/20 PASS** (backend, privacy defaults, PTT-without-consent stays closed, grant/revoke, never transmits without mic, speaker create/position/remove, offline packet counted local-only, sent=0). Export presets flipped for TwoVoIP: Android `variant/extensions_support=true`, `permissions/record_audio=true`; Windows + Linux `variant/extensions_support=true`. **NOT wired:** nothing instantiates `voice.gd` yet. Wiring (add node to world scene/autoload + connect `chat.gd`'s voice button to `grant_consent()`/`set_ptt_held()` + `transmitting_changed` to HUD mic icon) is a Stage-2/coordinator step — `chat.gd` / `world.gd` / `.tscn` are outside my files. Snippet in §6. Needs a real phone for: actual voice heard by a second device, Android RECORD_AUDIO permission flow, Opus quality/latency on hotspot. |
| 8 | VoronoiShatter + Jummit | **EVALUATED ONLY — Jummit deferred, do not install** | VoronoiShatter already in `addons/voronoishatter/` (INT2 owns destruction). Jummit (`Jummit/godot-destruction-plugin`, MIT, Godot 4 via Releases): README — "only tested in very small scenes". It does NOT fracture meshes — needs Blender Cell Fracture pre-broken (segmented) meshes, which don't exist in the project. No duplication of INT2. |
| 9 | ProtonScatter | **DEFERRED with evidence (not installed, no `scatter.gd`)** | v4.2.0 (28 July 2026, MIT, 10.2 MB) loads on Godot 4.7.2 per Flockbay check 2026-10-18. It is an editor-time authoring tool (modifier stack + ScatterCache); wiring into map generation needs `map.gd` (INT2-owned, forbidden to me); runtime scatter already exists via `scripts/prop_instancing.gd` (PERF1, chunked MultiMesh) and INT2's own global MultiMesh vegetation (`map.gd:623-720`). No caller I own exists, so per task ("only if used") no `scatter.gd`. ProtonScatter decides WHERE props go (placement); `PropInstancing.scatter()` / INT2's `_make_multimesh()` decide HOW they render — they compose, they don't compete. If INT2 ever replaces the hand-rolled rejection sampling in `map.gd` with ProtonScatter placement, its output (transform/colour arrays) feeds `PropInstancing.scatter()` unchanged. |
| 10 | GdPlanningAI civilians | **DEFERRED with evidence (not installed, `civilian.gd` untouched)** | v1.0.0 zip (2026-11-17, Apache-2.0). Decisive: release zip's Rust planner libs exist ONLY for macOS (`.dylib`), Linux (`.so`), Windows (`.dll`) — **zero Android mentions, no Android entry in `gdplanningai.gdextension`**; the planner cannot run on the Android build (primary delivery) without building the Rust lib for Android from source. Also requires rewriting `civilian.gd`'s working state machine into goals/actions + a `GdPAIAutoload`. Existing civilian state machine stays as-is. Flockbay: v0.2.0 loads on 4.7.2. |

### §1.1 Export presets (after TwoVoIP flip)

`tests/int4_check_presets.gd` re-run: loads err=0, all 3 presets present with
correct values (Android `extensions_support=true` + `record_audio=true`;
Windows + Linux `extensions_support=true`). No exports run (Stage 2).

### §1.2 Transient breakage observed (not mine, owner-fixed)

During the scene-02 run, `scripts/vehicle.gd` (INT3's file, mtime 19:38,
2026-12-02) referenced undeclared constants `COAST_DECEL` / `TURN_RATE` /
`WHEEL_RADIUS` / `MAX_SPEED` — 14 script-error lines, `world.gd:0`
failed-compile follow-on. By final check the file had been fixed by its
owner (those identifiers no longer appear; `vehicle.gd` now also references
`MEGASCANS_DIR` at :184 — INT2/INT3 Megascans work in progress). Current
`world600` / `main90` are 0 script errors (see §10).

---

## §2 — UE5 / Unity 6 techniques as Godot equivalents (user order 2026-12-02)

Source: `research-reference/ue5-unity-tech.md` (U1, 53,668 bytes, 365 lines,
2026-12-02 21:39 EET), read in full. My assigned U1 items are #6, #7, #10,
#14, #15; the rest of the top 10 belongs to INT1/INT2/INT3 (recorded here
only as the mapping, not as my work).

| UE5 / Unity 6 tech | Godot 4.7 equivalent | Status in this project |
|---|---|---|
| Lumen (dynamic GI) | SDFGI on PC (Forward+), VoxelGI interiors; baked LightmapGI + ReflectionProbe on mobile | **Documented, not enabled by me** — see §2.1. PC = SDFGI, mobile = baked LightmapGI + dual-bake day/night blend (APV scenario-blending technique). |
| Virtual Shadow Maps | PCSS soft shadows (`shadow_blur` + atlas tuning) | **Partially in place:** `cinematic.gd` tiers `sun.shadow_blur` 0/0.5/1.0 (Low/Medium/High) + project `directional_shadow soft_shadow_filter_quality=2` desktop / 0 mobile. No VSM exists in Godot. |
| MegaLights (thousands of shadowed lights) | Forward+ clustered renderer: unlimited non-shadow lights, ≤4–8 shadow lights per view; bake the rest | **Documented approach.** Night scene 08: real OmniLights on lamps/fires (no shadows), muzzle flash light shadow OFF, car headlights SpotLight3D. |
| TSR (temporal upscaling) | FSR 2.2 built-in (AMD FSR 2.2.1, MIT) + FSR1 + FXAA + dynamic resolution scaling; DLSS addon on PC only | **FSR integrated** (see §2.2). **DLSS: licence VERIFIED MIT, NOT installed** (see §2.3). No TSR/STP/ML upscaling exists in Godot. |
| World Partition / HLOD | Chunked streamer + visibility-range HLOD bands + MultiMesh + Terrain3D | **Coordinate, not mine:** INT2 owns the map (`map.gd` MultiMesh vegetation live); PERF1 owns the chunked+LOD module (`scripts/prop_instancing.gd`) — coordinator decision pending on which one ships (do NOT wire both). |
| Substrate (layered BSDF) | StandardMaterial3D PBR + custom ShaderMaterial blending 2–3 PBR layers by mask | **Documented approach, not written by me** (shader work belongs to F2). One reusable "layered desert material" shader: dust on top, metal/cloth below. |
| Adaptive Probe Volumes | LightmapGI probe grids + VoxelGI interiors; dual-bake day/night blend on mobile | **Documented, per-tier:** PC SDFGI (true dynamic time-of-day); mobile baked day + night, blend by time. See §2.1. |
| Nanite | NONE — import-time auto-LODs + occlusion culling + MultiMesh + decimation | **Honest gap.** Decimate Megascans rocks/cliffs to phone-safe tri counts; scatter as MultiMesh with LOD bands. |
| Chaos (destruction/cloth/flesh) | Jolt + VoronoiShatter + Jummit (evaluated, §1 #8); cloth/hair = bone-chain + shader approximation | **Honest gap:** no soft-body cloth/flesh on a mid-range phone. TressFX-Godot (MIT) for hair is PC-first, needs Android build-from-source + Redmi test (INT1). |
| Motion Matching | NONE — AnimationTree blend spaces + UAL/Mixamo mocap + foot-IK via script | **Gap, do not claim an addon exists.** No verified motion-matching addon for Godot 4.7 (see §3). |
| GPU Resident Drawer | NONE — MultiMesh + occlusion culling + distance culling | **Honest gap** (PERF1 §11.2): no GPU-driven draw submission in Godot; same outcome (906 per-instance draws → ~9–57 instanced draws) by authoring content as MultiMesh. |
| DOTS / ECS | NONE built-in — data-oriented GDScript (flat arrays) + MultiMesh + compute shaders | **Godex DO NOT ADOPT** (stale, see §3). Pragmatic route only. |
| Iris replication / Unity Netcode | netfox (MIT) + ENet + TwoVoIP (MIT) | netfox **deferred** (§1 #5); TwoVoIP **integrated** (§1 #7). |
| Cinemachine / Sequencer | Phantom Camera (MIT) + Juicee (MIT) + AnimationPlayer + Movie Maker mode | **Not my files** (INT1/INT2/F2 own cameras/FX). Phantom Camera v0.11.0.4 + Juicee verified MIT by U1. |
| MetaHuman | Usable in any engine from UE 5.6 (see §3) — authoring needs UE 5.6+ on a GPU machine | **Not my file** (INT1 owns the export-pipeline proof; Rocketbox MIT is the fallback if the pipeline stalls). |
| Megascans | Fab Standard License, any engine (see §3) | **Not my file** (INT2 integrating PBR materials; `vehicle.gd:184` already references `MEGASCANS_DIR`). Texture budget enforced by PERF1 (§7b): 2K max on phone tiers, 4K Ultra only, never 8K. |

### §2.1 Dual-GI pipeline (U1 #7) — plan for INT2/F2, not set by me

- **PC tier:** SDFGI (Forward+ only) + VoxelGI in interiors. Environment
  properties: `WorldEnvironment.environment.sdfgi_enabled=true`,
  `sdfgi_cascades`, `sdfgi_min_cell_size`, `sdfgi_max_distance`,
  `sdfgi_energy`, plus `volumetric_fog_enabled` for the fog half of the
  Lumen look. VoxelGI node inside house interiors (`voxel_gi` node with
  `subdiv`, `energy`). Day/night via SDFGI on PC (moving sun updates GI
  live — no rebake).
- **Mobile tier:** baked LightmapGI (`LightmapGI` node, bake in editor) +
  `ReflectionProbe` per interior/exterior zone. Day/night = dual-bake:
  bake two LightmapGI sets (day/night) and cross-fade by time of day
  (APV scenario-blending technique). LightmapGI works in ALL renderers
  including Mobile — the shipping choice on Android.
- **Why I did not set it:** these are per-Environment / per-scene-node
  properties owned by `map.gd` (INT2) and `cinematic.gd` (F2). `project.godot`
  exposes only quality knobs, not on/off defaults (probe
  `tests/int4_probe_env.gd`). Adding them to `settings.gd apply_to_tree()`
  would be dead code (called only from the menu; `map.gd` builds a fresh
  Environment on world load).
- **Cost note:** SDFGI on a 400 m open world is expensive — INT2/F2 to
  measure on PC; VoxelGI fits bounded interiors only; SSR and volumetric
  fog are Forward+-only (never on the mobile path). Also: `cinematic.gd`
  has Low/Medium/High branches only — **no Ultra branch**, so PC
  auto-detect Ultra currently keeps map defaults.
- **Proof gates (S1 screenshots, not run by me):** interior screenshot
  (scene 07) with baked GI vs target; night screenshot (scene 08) with
  lamp lights.

### §2.2 FSR 2.2 + dynamic resolution (U1 #6) — integrated, device proof open

- **FSR (built-in, MIT — AMD FSR 2.2.1):** no download. Wired per tier in
  `scripts/settings.gd` (`apply_to_tree()`): Ultra `scaling_3d_mode=2`
  (FSR 2.2) at native res scale 1.0 (FSR2 = best AA); High `mode=0`
  (Bilinear) scale 1.0; Low/Medium `mode=1` (FSR 1.0) scale 0.75/1.0.
  FXAA from `project.godot` (`screen_space_aa=1`) on the phone tiers. TAA
  exists in Godot 4.7 but is Forward+-only and is left OFF everywhere
  (Ultra uses FSR 2.2 instead). Verified by probe (scaling-mode values
  re-checked 2026-12-02); tier behaviour proven by `tests/int4_settings_test.gd`
  28/28 PASS.
- **Dynamic resolution:** `scripts/dynamic_resolution.gd` (PERF1) — FPS
  steps with hysteresis (5 s down-hold / 10 s up-hold / 3 s cooldown /
  2-fps margin band), tier-bounded, proven in simulation by 14 checks in
  `tests/perf_test.gd` (129/129 PASS). **Wired 2026-12-02 by INT4b** (3 lines
  in `world.gd:_ready()`, authorised one-off — see §5.2). It touches ONLY
  `scaling_3d_scale`, never mode/MSAA/TAA/shadows.
- **Proof gate (open, needs hardware):** "PC tier renders at FSR2 Quality
  with FPS measured; mobile holds 60 fps with dynamic resolution" — the
  scaler logic + settings are PROVEN; no FPS numbers exist for any device.
  Headless FPS reads ~1, so the node steps straight down in a headless
  run — expected, not a bug.

### §2.3 DLSS addon (U1 #6) — licence VERIFIED MIT, NOT installed (staged for Windows)

- **Addon:** `godot-latency-upscaling`
  (https://github.com/M-Rocchinotti/godot-latency-upscaling), v0.3.0,
  Phase 3 (Reflex + DLSS Super Resolution/DLAA + Frame Generation / Multi
  Frame Generation up to 6× on RTX 50; verified by its author on an RTX
  5080, driver 591.86). GDExtension for Godot 4.7 Vulkan; refuses other
  versions cleanly; clean fallback with a readable reason on wrong GPU /
  renderer / platform.
- **Licence VERIFIED 2026-12-02** (U1's UNVERIFIED flag is CLOSED): GitHub
  reports "MIT License (MIT)", and the `LICENSE` file read verbatim
  (raw.githubusercontent.com, 2026-12-02) is the standard MIT text:
  "MIT License — Copyright (c) 2026 M-Rocchinotti and contributors —
  Permission is hereby granted, free of charge, to any person obtaining a
  copy of this software and associated documentation files (the
  'Software'), to deal in the Software without restriction, including
  without limitation the rights to use, copy, modify, merge, publish,
  distribute, sublicense, and/or sell copies of the Software…"
  (full text in the repo's `LICENSE` file).
- **NVIDIA runtime is separate and is NOT MIT:** DLSS / Frame Generation
  run on NVIDIA's own binaries (Streamline 2.14.1 + DLSS library) under
  the NVIDIA RTX SDKs licence, which does not allow redistributing them
  stand-alone. They are NEVER part of the addon or its release zip. The
  developer fetches them once per project after accepting NVIDIA's
  licences (editor dialog shows the exact licence texts, SHA-256-checked
  against `nvidia_runtime.lock.json`; or `python
  tools/fetch_nvidia_sdk.py --show-licences`, then `--download
  --accept-nvidia-licences --accepted-by "Name"`). NVIDIA's licence has
  conditions for any game given to others (end-user terms, NVIDIA Marks
  with NVIDIA's approval, notification before a commercial release) —
  read the NVIDIA section of the addon's README before shipping.
- **Platforms: Windows x86_64 ONLY (Vulkan).** No library for Linux,
  macOS, Android, iOS, Web, or Windows on ARM. On those platforms the
  `LatencyUpscaling` singleton does not exist — scripts must reach it
  through `Engine`. Export presets for non-Windows platforms must
  exclude the addon (Resources tab → "Filters to exclude files/folders
  from project": `addons/latency_upscaling/*`); without the filter the
  export still succeeds with a warning and harmless start-up ERROR lines.
- **Why NOT installed in this pass:** the DLLs are Windows-only and this
  VM is Linux with no NVIDIA GPU — the addon cannot load here, so
  installing it now would inject "No GDExtension library found" ERROR
  lines into every headless run and every Linux/Android export, with
  nothing provable in return. The proof gate (Reflex/DLSS active, FPS
  measured on an RTX GPU) needs a real Windows PC. **Install on the
  Windows build machine in Stage 2:** unzip the v0.3.0 release zip so
  `addons/latency_upscaling/` sits at the project root (the zip contains
  both Windows x86_64 DLLs, debug + release; GitHub's green "Download
  ZIP" button is NOT installable — no DLLs), fetch the NVIDIA runtime
  after accepting NVIDIA's licences, add the exclude filter to the
  Android + Linux presets, and prove it on Windows + RTX hardware.
  **Risks recorded:** young project (created 2026-09-24, 5 stars, 117
  commits, single maintainer); not 1.0 (low-severity validation-layer
  messages under Frame Generation on RTX 5080; open Reflex-latency
  question on RTX 5080 — see its `docs/ISSUES.md`). Frame Generation
  needs HAGS on + VSync off; needs a HUD-less source + UI layer handed
  over (`set_hudless_source()` / `set_ui_layer()`) or the HUD ghosts on
  generated frames. DLSS Ray Reconstruction is not planned (Godot 4.7
  has no ray-traced signals to denoise).
- **PC-only, NOT Android — ever.** DLSS never runs on the phone build.

---

## §3 — Licences: corrections + the 6 U1 UNVERIFIED flags (all resolved)

**Standing rule:** a licence is verified by reading the vendor's CURRENT
licence page or the LICENSE file inside the downloaded package — never by
a 2024 article, never by memory. Record licence + source + date in the
README attribution list for every asset shipped. (Lesson 2026-12-02: the
user corrected the assistant on Megascans/MetaHuman and was RIGHT — the
old "Unreal-only" claims were withdrawn after fresh verification.)

### §3.1 Withdrawn claims (struck — do not reintroduce)

- ~~"Quixel Megascans free ONLY for Unreal projects — NEVER import into
  Godot"~~ — **WRONG, withdrawn 2026-12-02.**
- ~~"MetaHuman is Unreal-only — study only"~~ — **WRONG, withdrawn
  2026-12-02.**
- **Still in force (parent standing rule, unchanged): Unity Asset Store
  assets are for Unity projects — NEVER import into Godot.** (Note: U1
  §0.3 softens this to "verify per listing"; the parent's rule governs
  this project and overrides U1 here. If a listing's own text ever
  permits use outside Unity, that is a coordinator decision with the
  exact text recorded — do not act on it unilaterally.)

### §3.2 Quixel Megascans — Fab Standard License, any engine (corrected)

- Full library (~23,000 photoscanned assets) **free on Fab since
  5 November 2026** under the **Fab Standard License**, usable in ANY
  engine or tool including Godot. Epic's line: *"The Fab Standard License
  enables you to use the assets, including Megascans, in any game engine
  or tool you want."* Sources (2026-12-02): venogame.com, twirl.tools,
  evermotion.org, vibestackweekly.com, whatvis.com, interfacewire.com;
  corroborated 2026-12-02 by search: Fab EULA summary at
  www.fab.com/eula — *"Use the assets commercially or privately"*;
  *"Use the assets with any compatible tools (usage is not limited to
  Unreal Engine)"*; *"You may not: Resell or redistribute the asset for
  free on a standalone basis or allow others to do the same"*;
  *"commercially distribute your Projects with the Fab assets
  incorporated into it"*. Personal tier ≤ $100,000 gross revenue in the
  last 12 months; Professional above it; both tiers grant the same
  rights. AI training now allowed on Megascans/Megaplants.
- **Cautions:** **5 tree packs + 11 scenes are Unreal-only** (Epic staff
  forum post 2025-01-02: "Megascans starter content includes a wide
  variety of assets that can be used in any engine or tool, as well as
  tree packs and scenes that can be used in Unreal Engine" — verify on
  EACH Fab listing; the per-listing licence text is binding). **No
  standalone redistribution** (shipping inside the game is fine; selling
  or giving away the raw files is NOT). **Open check for INT2 at import
  time:** confirm the starter content stays under the Fab Standard
  License, not the Megascans Addendum clause limiting free assets to
  internal evaluation (flagged by tmhsdigital, 2026-10-13). The full Fab
  EULA (Standard License, last updated 1 October 2024) is the binding
  text — I did NOT fetch the full EULA text; the summary above is what
  was verified, do not invent EULA wording.
- Import path (no UE editor needed): download glTF (or FBX) from fab.com
  → import into Godot 4.7 → PBR maps into StandardMaterial3D. INT2 is
  integrating Megascans PBR materials now. Texture budget (PERF1 §7b):
  2K max on phone tiers, 4K Ultra only, never 8K.

### §3.3 MetaHuman — usable in any engine from UE 5.6 (corrected)

- Official licence page https://www.metahuman.com/license (opened
  2026-12-02), verbatim: **"MetaHumans can be used with any engine or
  creative software."** Free under $1M USD annual gross revenue under
  standard Unreal Engine terms; MetaHuman characters + animation are
  classed as **Non-Engine Products** under the UE EULA, so no royalties
  for linear media or runtime use in other engines; above $1M/year gross
  revenue, rendering MetaHumans outside Unreal Engine needs an Unreal
  Engine seat licence (currently $1,850/seat/year). MetaHuman for Maya
  and MetaHuman for Houdini are free on Fab under the Standard License.
  MetaHuman Devkit starts with OpenRigLogic — RigLogic + DNA libraries
  under an **MIT licence** (the portable, Godot-relevant piece).
- **Cautions:** authoring needs UE 5.6+ (Creator/Animator inside UE;
  this VM cannot run it) — export pipeline via MetaHuman for Maya /
  Blender bridges is INT1's problem; **NO AI TRAINING on MetaHumans,
  ever** (may use them in workflows incorporating AI, but may NOT use
  MetaHuman characters or animation curves — or rendered output crafted
  to replicate MetaHuman — to build/enhance a database or train/test
  AI/ML/deep learning/neural networks); content acquired under the OLDER
  Content License addendum may still be UE-only — check per asset; only
  characters created with MetaHuman Creator in UE 5.6+ may be sold on
  Fab (old web-Creator characters are UE-only).
- **User commitment 2026-12-02:** use everything; the company WILL pay
  when revenue reaches $1M (MetaHuman seat licence above $1M; Megascans
  Professional tier above $100k). No asset is skipped on licence grounds
  unless its own current licence text forbids it — then show the exact
  text.

### §3.4 The 6 U1 UNVERIFIED flags — resolved 2026-12-02

| Flag | Verdict | Evidence (read 2026-12-02) |
|---|---|---|
| DLSS addon licence | **VERIFIED — MIT** | GitHub "MIT License (MIT)" + raw `LICENSE` file verbatim (see §2.3). NVIDIA runtime separate (RTX SDKs licence, never bundled). |
| NRR licence (Neural Rendering Runtime, https://github.com/SamurAI-Official/NRR) | **DO NOT USE — "All Rights Reserved"** | GitHub reports "Other (NOASSERTION)". Raw `LICENSE` file verbatim: *"All Rights Reserved — Copyright (c) 2026 SamurAI-Official … No permission is granted to use, reproduce, modify, distribute, sublicense, or commercially exploit this software without prior written authorization from the copyright holder, except where otherwise permitted by applicable law."* Only the model weights already published to Hugging Face (SamurAI-Official/NRR) remain MIT. The repo code is proprietary. Not needed for the game anyway (NPC learning is a local profile system, not a neural net). |
| OpenFaceFX licence (https://github.com/OpenFaceFX/OpenFaceFX) | **VERIFIED — MIT** | GitHub "MIT License (MIT)", README "MIT, numpy-only", 29 releases. Python offline lip-sync tool (audio + transcript → viseme curves → Godot 4 `.tres` AnimationPlayer resources, ARKit retarget, Rhubarb/Moho import). INT1's item (dialogue clips 17/20/26), not mine — flag closed, tool cleared for use. |
| Motion Matching addon | **GAP — no verified addon exists** | U1 §1.10 states it and no repo was cited. Do not claim one exists. Closest: AnimationTree blend spaces + UAL/Mixamo mocap + foot-IK via script. |
| Godex staleness | **CONFIRMED STALE — DO NOT ADOPT** | Last commit **18 September 2023** (merge PR #309, verified from the commits page 2026-12-02); MIT licence but Godot 4.0-era, C++ module requiring an engine rebuild, 0 releases/tags. Pragmatic route only: data-oriented GDScript + MultiMesh + compute shaders. |
| Megascans tree-pack detail | **RESOLVED with source** | 5 tree packs + 11 scenes Unreal-only — Epic staff forum post 2025-01-02 + tmhsdigital verification 2026-10-13 (see §3.2). Verify per listing at import time; the listing text binds. |

### §3.5 Licence traps still in force (from U1 §3 + sibling research)

UE5 source (Epic EULA, study only — never copy Nanite/Lumen/TSR/Chaos
code); Unity SRP code (URP/HDRP, same rule); SpeedTree (paid middleware,
DO NOT USE — use Blender Sapling + CC0 trees); Unity Muse (proprietary,
DO NOT USE); MB-Lab / CharMorph `mb_*` bases (AGPL derivatives, DO NOT
USE); Mixamo (royalty-free for games; no standalone redistribution, no AI
training); BBC Sound Effects (RemArc personal/educational/research only,
DO NOT SHIP); ShatterKit (PAID $19.99 — use VoronoiShatter/Jummit);
Cascadeur / DeepMotion free tiers (non-commercial, cannot ship); Blender
Studio (mostly behind account/subscription wall); Quaternius licence
nuance (read the License.txt inside each zip — a newer "Quaternius Asset
License" appears on some pages); RETROFLESHED Arsenal (licence NOT
confirmed CC0 — verify before shipping).

### §3.6 Honest gaps (U1 §4) — no Godot equivalent

Nanite · Lumen (esp. hardware RT) · Virtual Shadow Maps · MegaLights
(thousands of shadow lights) · Substrate · Motion Matching · GPU Resident
Drawer · Adaptive Probe Volumes · TSR/STP · Chaos Cloth/Flesh (soft-body)
· World Partition (automatic) · DOTS Burst-compiled ECS · MetaHuman
Creator authoring (needs UE 5.6+ on a GPU machine — NOT on this VM) ·
UE6 (announced May 2026, early access late 2027 — nothing usable yet).
**Achievable target: 70–80% look on a phone, higher on PC** (same
conclusion as R1 §14) — coherence, lighting, cameras, destruction and
game-feel carry the image, not raw triangle counts.

---

## §4 — PERF1b items (decided 2026-12-02, INT4b)

### §4.1 Low dynamic-resolution floor 0.50 — CONFIRMED (no change)

PERF1b's open item #1 (`docs/performance-budget.md` §2):
`PerfBudget.DR_MIN_SCALE["Low"] = 0.50` goes below `settings.gd`'s static
Low scale of 0.75 (`scripts/settings.gd:243`). **Decision: CONFIRM 0.50.**
There is no conflict: `DR_MAX_SCALE["Low"] = 0.75` equals the static
scale, so Low's DR range is [0.50, 0.75] — dynamic resolution only ever
scales DOWN from the tier value, and 0.50 is the floor under heavy load.
Rationale: Low is the 30 fps battery-saver tier; the floor engages only
after 5 s sustained below target−2 fps (hysteresis-proven Decider,
`tests/perf_test.gd` 14 simulation checks); 0.50 scale = 25% of pixels
is the last resort before dropping frames. Raising the floor to 0.75
would remove dynamic resolution entirely on Low (min = max) and force
frame drops instead. No change to `settings.gd`; no change to
`perf_budget.gd`. (Other tiers: Medium [0.60, 1.00], High [0.70, 1.00],
Ultra [0.80, 1.00].)

### §4.2 Occlusion culling — APPLIED to project.godot, bake still open

Added under `[rendering]` in `project.godot` (INT4b 2026-12-02, exact
PERF1b §6 lines):
```ini
occlusion_culling/use_occlusion_culling=true
occlusion_culling/bvh_build_quality=2
```
Notes (verified against Godot 4.3/4.7 docs by PERF1b): only
`MeshInstance3D` is baked — `MultiMeshInstance3D`, `GPUParticles3D`
and CSG are silently excluded (converted props are NOT occluders, and
don't need to be — visibility ranges already cull them); occludees are
culled only when their AABB is FULLY covered by occluders; Godot's own
guidance is that large OPEN scenes benefit more from mesh LOD and
visibility ranges than from occlusion culling — Dust Valley is open
desert, so this is a secondary win for the town area only, not the main
perf lever. **Still open (INT2/coordinator):** add an
`OccluderInstance3D` to `scenes/map.tscn` (or `world.tscn`) and **Bake
Occluders** from the houses' `MeshInstance3D`s — that needs a `.tscn`
edit + an editor bake, which INT4b cannot do (`.tscn` files are
forbidden to me). Rebake after moving level geometry; never move an
`OccluderInstance3D` at runtime (rebuilds the BVH over several frames).

### §4.3 Texture mipmaps — FIXED for 3D textures, OFF stays for UI (18 files)

PERF1b's open item #2 (`docs/performance-budget.md` §7): all `.import`
files had `mipmaps/generate=false`. Measured 2026-12-02: **268** `.import`
files with `mipmaps/generate=false` out of 509 total; **26** already
`true` (model textures: menu-soldier PBR maps, Kenney/Quaternius vehicle
atlases — the GLB-pipeline defaults). The decision is per TEXTURE ROLE,
not per tier:
- **Flipped to `mipmaps/generate=true` (18 files, INT4b 2026-12-02,
  re-imported with `--import`):** `assets/terrain/*.import` (9 PBR maps
  for the terrain shader — distant ground shimmered without mipmaps),
  `assets/textures/*.import` (4: road/water/grass/dirt),
  `assets/particles/*.import` (4: dust/muzzle/smoke/blood),
  `assets/models/vehicles/Textures/*.import` (1). All 18 verified `true`
  after the flip (0 remaining `false` in those dirs).
- **Stay `false` (correct — screen-space, mipmaps waste ~33% VRAM and
  can blur):** `assets/icons/` (106) + `assets/icons/game-icons/` (29),
  `assets/images/` (2: logo, menu background), `assets/theme/` (4),
  `concept-art/` (25), `screenshots/` (12), all addon icons/docs
  (`addons/beehave/`, `addons/phantom_camera/`, `addons/juicee/`,
  `addons/voronoishatter/`).
- **Per-tier:** mipmaps cost +33% VRAM on the flipped textures — total
  impact ~+6 MB (terrain 18 MB → 24 MB with mipmaps per PERF1b §7b;
  ground/particles are tiny). Running total texture VRAM ≈ 18 MB with
  mipmaps = 14% of the Low 128 MB budget. Affordable on ALL tiers, so
  there is no per-tier difference: 3D textures get mipmaps on every
  tier; UI never does. Future imports keep Godot's default (mipmaps on);
  Megascans sets import with mipmaps on per PERF1b §7b.

---

## §5 — Jolt collider bug + DynamicResolution wiring

### §5.1 Jolt non-uniform-scale colliders — BUG FOUND, FIXED BY INT2 (gate met)

- **Bug:** `scripts/map.gd:310` `_add_ellipsoid_collider()` sets a
  NON-UNIFORM scale on a `StaticBody3D` carrying a `SphereShape3D`.
  Jolt does not support that: every world build prints 74–81 errors —
  `Failed to correctly scale body ... A scale of (1.02, 0.16, 0.95) is
  not supported by Jolt Physics for this shape/body` — and silently
  substitutes a uniform ~0.7 scale. The dune/bush/boulder colliders
  in-game are WRONG SHAPES (spheres instead of flat ellipsoids).
  Backtrace: `map.gd:310 _add_ellipsoid_collider` ← `_build_dunes` /
  `_build_bushes` / `_add_boulder` (callers at :1190, :1258, :1392).
  Found by PERF1b during measurement (`docs/performance-budget.md` §9);
  the 81-error variant was already in my earlier world600 runs.
  These are physics errors, not script errors — both must be reported
  (world600 is exit 0, 0 script errors AND 74–81 Jolt errors).
- **Fix — LANDED BY INT2 while this patch was being written (same
  approach).** INT2 fixed it directly in `map.gd` (mtime 2026-12-02
  21:48 EET): `_add_ellipsoid_collider()` at :315 now builds a
  `ConvexPolygonShape3D` with `shape.points =
  _ellipsoid_points(radius, mesh_scale)` (:333 — SphereMesh 12
  segments / 6 rings, vertices scaled to the ellipsoid radii) and
  the body carries NO scale; `col.position = Vector3(0, y_off, 0)`.
  The header comment credits PERF1b's finding. INT4b's patch
  (`docs/int4-ellipsoid-collider-fix.patch`) is therefore marked
  **SUPERSEDED — DO NOT APPLY** (kept as a record of the approach;
  its context lines no longer match `map.gd`). INT4b did NOT edit
  `map.gd` at any point.
- **Proof of the approach:** `tests/int4_ellipsoid_test.gd` (new) builds
  the same bodies with the fixed logic — dune (1.02, 0.16, 0.95), bush,
  boulder — and checks shape is ConvexPolygonShape3D, body scale is
  (1,1,1), shape extents match `radius * mesh_scale` within 2%, and a
  rigid body dropped on the dune rests on it. **10/10 PASS, three
  runs, 0 Jolt scale errors** (ball rest y=1.280 vs expected 1.3;
  speed bound 0.5 because the ball rolls slowly down the curved dune
  — observed 0.22 — which is resting, not falling through).
- **Proof gate — MET:** `world.tscn --quit-after 600` now shows
  **ZERO** Jolt "Failed to correctly scale body" errors (two
  consecutive clean runs + a third; see §10). The 74–81 errors are
  gone.

### §5.2 DynamicResolution wiring — DONE (authorised 3 lines)

Added in `scripts/world.gd:_ready()`, immediately after line 122
(`settings.apply_to_tree(get_tree())`), exactly the 3 lines from PERF1b
`docs/performance-budget.md` §8 — the one-off wiring permission, and
the ONLY `world.gd` edit:
```gdscript
var dyn_res := DynamicResolution.new()
dyn_res.setup(settings.quality)
add_child(dyn_res)
```
`setup()` runs before `add_child()` (or the node falls back to the
saved tier in `_ready()`). Verified: world600 still exit 0, 0 script
errors after the wiring (see §10). Headless FPS reads ~1, so the node
steps straight down in a headless run — expected, not a bug.

---

## §6 — Voice wiring (for the coordinator / Stage 2)

`scripts/voice.gd` is a standalone Node; nothing instantiates it yet.
Wiring (needs `chat.gd` / `world.gd` / `.tscn` — outside INT4b's files):
```gdscript
# world.gd _ready() (or an autoload): add the node once.
var voice := VoiceChat.new()
add_child(voice)
# chat.gd voice button (PTT): press-and-hold, never toggle-to-talk.
# On button down: voice.grant_consent() then voice.set_ptt_held(true)
# On button up:   voice.set_ptt_held(false)
# (Consent is a separate explicit grant — the button alone must not
# imply consent; revoke on leaving the room / match end.)
# HUD mic icon: connect voice.transmitting_changed -> icon visible.
# Peer speech bubbles: voice.peer_started_talking(peer_id) /
# voice.peer_stopped_talking(peer_id) -> nameplate indicator.
```
Privacy rules (in the code, not just this doc): mic OFF by default; PTT
only; VOX forced OFF; no recording to disk; live mic NEVER feeds NPC
learning; LAN only. What needs a real phone: voice heard by a second
device, Android RECORD_AUDIO permission flow, Opus quality/latency on a
hotspot, PTT ergonomics on touch controls.

---

## §7 — Security (section G): host-authoritative validation anti-cheat

**Honest limit (write it everywhere): no kernel anti-cheat exists for
Godot — host-authoritative validation is the achievable layer. Do not
claim kernel-level protection.** A modified client can always lie about
its own inputs; the defence is that the HOST never trusts a client's
claims about game state, and validates every state-changing RPC before
applying it. This is the design for the netfox/ENet LAN work (rollback
deferred, §1 #5 — the validation layer is independent of rollback and
applies to the current ENet LAN as well).

### §7.1 Current state (grounded in code read 2026-12-02 — NOT enforced yet)

- `scripts/network.gd` is a thin ENet transport only (host/join,
  discovery, signals). It contains **no gameplay RPC handlers and no
  validation of any kind**.
- `scripts/player.gd:1635` — `take_damage` is
  `@rpc("any_peer", "call_local")`, and `player.gd:1630` /
  `world.gd:451` call `target.take_damage.rpc(dmg, ...)`. **Any peer can
  currently call `take_damage` on any player with arbitrary damage.**
  No range, line-of-sight, ammo, or host check exists on that path.
- `chat.gd:79` — `_receive_message` is `@rpc("any_peer", "call_local")`
  (chat spam possible; out of scope for gameplay validation but note it
  for rate-limiting).
- Movement is client-driven (`player.gd` reads Input directly,
  frame-based); the host does not currently validate positions.
- **So: today, enforced = nothing, logged = nothing. The table in §7.2
  is a SPECIFICATION to implement (owner: network/world — `network.gd` /
  `player.gd` / `world.gd` are not INT4b's files), not a description of
  shipped behaviour. Do not claim otherwise.**

### §7.2 Validation rules (specified — enforced vs logged)

Grounded numbers used below: on-foot speeds from `player.gd:39-41`
(base 6.0, sprint 9.5, crouch 3.0, prone 1.8 m/s);
`scripts/progression.gd:107-108` speed multiplier caps at 1.15
(1.0 + min(0.15, …)) → **max legit on-foot speed 9.5 × 1.15 = 10.925
m/s**; fall damage `(_fall_speed − 16.0) × 4.0` (`player.gd:899`);
health 100 max (`player.gd:31-32`). Civilians are adults only — no
children exist in the game (user order 2026-12-02), so no
child-specific validation is needed.

| Check | Rule (host-side, authoritative) | Enforced (reject + act) | Logged |
|---|---|---|---|
| Position / speed | Host tracks each peer's last validated position + time. Horizontal speed > 10.925 m/s on foot (× vehicle's max speed when mounted — vehicle state is host-tracked) sustained over > 0.5 s, allowing slide momentum (decays from sprint) and knockback impulses. Vertical: fall speed is free (gravity), but upward velocity without jump/parachute/vehicle is not. | Reject the update (snap back to last validated position); 3rd offence in a match → kick peer + log. | Every rejection (peer, time, claimed vs allowed speed). |
| Position / teleport | Single-update displacement inconsistent with elapsed time × max speed + margin (lag allowance: 1 s of movement + 2 m). | Reject + snap back; same 3-strike kick rule. | Every rejection. |
| Damage — range | Shooter→victim distance ≤ the weapon's max range (host owns the weapon table; client-sent damage with no matching weapon/range is dropped). | Drop the damage event entirely. | Dropped event + shooter id. |
| Damage — line of sight | Host raycasts shooter→victim on the host physics state (Jolt). Blocked = no damage. Melee uses a short-range arc check instead of a ray. | Drop the damage event entirely. | Dropped event + shooter id. |
| Damage — ammo / fire rate | Host tracks each shooter's ammo + last-shot time per weapon. Damage with 0 ammo, or shots faster than the weapon's fire interval, is dropped; ammo is host-decremented, never client-reported. | Drop the damage event; ammo desync → host resyncs the shooter's ammo. | Dropped event; repeated (5+/match) → flag for kick review. |
| Damage — amount | Damage ≤ weapon base × progression damage multiplier (host-computed from the shooter's level) × headshot factor (host verifies the hit position is a head hit). Anything above the cap is clamped to the cap, never applied as sent. | Clamp to cap (apply capped damage, don't drop — the shot itself was valid). | Clamp events. |
| Pickups | Host owns loot availability + positions. Pickup RPC valid only if: item still available (not already taken), claimant within 2.5 m of the item, claimant alive and not in a vehicle. | Reject invalid pickup (item stays available). | Rejected pickup attempts. |
| Zone / health | Zone damage and zone position are computed ONLY on the host and pushed to clients; clients never report their own zone damage or health. Health changes (heal, revive, fall damage) are host-applied; a client-reported health value is ignored. | Ignore client-sent health/zone values outright. | Only if a client repeatedly sends them (spam → flag). |
| Chat / RPC rate | Any gameplay RPC above ~10/s sustained from one peer (excluding movement sync) is rate-limited. | Drop excess RPCs. | Rate-limit triggers. |

**Exemptions (validation must know about them or it false-positives):**
parachute drop (high vertical speed, no horizontal cap breach — check
horizontal only while parachuting); vehicle passengers (speed cap =
vehicle's, not on-foot); plane phase (positions are host-scripted);
revive (health change is host-initiated, not client-reported); slide
momentum + explosion knockback (brief speed exceedance, decays).
**Bots are host-side only** — bot actions are never validated (the host
is the bot), and bot damage uses the same host damage path as validated
player damage.

### §7.3 What this does NOT do

No client-side detection, no memory scanning, no kernel driver, no
obfuscation, no ban lists, no protection against a modified client
lying about its own aim (aimbot input is indistinguishable from skilled
input at the RPC layer — the range/LOS/ammo checks bound what an
aimbot can DO, they do not detect it). LAN trust model: the host is a
player's phone/PC, so a malicious HOST cannot be stopped by this layer
— that is inherent to LAN host-authoritative design and must be stated
to players (host migration / dedicated server is a future step, not
Stage 1).

---

## §8 — Honest limits (for the README — do NOT claim these)

- **No hardware ray-tracing in Godot 4.7.** (SDFGI/VoxelGI/LightmapGI
  are the GI stack; DLSS Ray Reconstruction is not planned — no
  ray-traced signals to denoise.)
- **No kernel anti-cheat** (host-authoritative validation only — §7).
- **No true structural collapse for free** (VoronoiShatter/Jummit swap
  pre-fractured pieces; no finite-element structural simulation).
- **Cloth/hair:** bone chains + shader states, NOT true soft-body on
  mobile. (TressFX-Godot is PC-first.)
- **No Nanite / Lumen / VSM / MegaLights / Substrate / Motion Matching /
  GPU Resident Drawer / APV / TSR in Godot** (§3.6) — approximated, not
  matched. Achievable target 70–80% look on a phone, higher on PC.
- **Android release-signed APK needs a release keystore, which does NOT
  exist yet** — open Stage-2 item, do not invent one.
- **No live phone test, no 2-device LAN test, no voice-on-a-phone** in
  this pass — all headless proof + documented device test plans.
- **No phone FPS / draw-call / frame-time numbers exist** — headless
  Godot runs the dummy renderer (all render monitors read 0 by
  construction). Any FPS claim needs a Redmi 13C profiler run.

---

## §9 — What needs a real phone / device (proof gates still open)

1. TwoVoIP voice heard by a second device + Android RECORD_AUDIO flow
   + Opus quality/latency on a hotspot.
2. 2-device LAN match on a real hotspot: rollback sync (when netfox
   lands) + voice, no desync; host-validation rules (§7) under real
   lag/loss.
3. PC tier: FSR2 Quality with FPS measured; DLSS install + Reflex/DLSS
   active on Windows + RTX GPU (§2.3).
4. Mobile: 60 fps with dynamic resolution on Redmi 13C; Low tier
   30 fps battery-saver behaviour (DR floor 0.50 engagement).
5. Terrain3D phone test on Redmi 13C FIRST (hard gate from R2) before
   Dust Valley v2 is built on it (INT2's decision, not mine).
6. Interior screenshot (scene 07) with baked GI; night screenshot
   (scene 08) with lamp lights (S1, after INT2/F2 enable §2.1).
7. Occlusion-culling on-device behaviour per tier (after the INT2 bake,
   §4.2).
8. Jolt world600 with ZERO scale errors after INT2 applies the §5.1 patch.

---

## §10 — Verification log (INT4b final pass, 2026-12-02)

Commands (all from `~/workspace/battle-royale/`, Godot 4.7.2 headless):

```bash
~/godot/godot --headless --path ~/workspace/battle-royale --import
~/godot/godot --headless --path ~/workspace/battle-royale scenes/main.tscn --quit-after 90
~/godot/godot --headless --path ~/workspace/battle-royale scenes/world.tscn --quit-after 600
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_jolt_smoke.gd
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_settings_test.gd
~/godot/godot --headless --path ~/workspace/battle-royale scenes/int4_beehave_test.tscn --quit-after 400
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_check_presets.gd
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_voice_test.gd
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_stress.gd
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_ellipsoid_test.gd
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/perf_test.gd
```

Results — final pass, 2026-12-02 ~21:50 EET (after ALL edits above,
including the occlusion lines, the DynamicResolution wiring, and the
18 mipmap flips + reimport):

| Check | Result |
|---|---|
| `--import` | exit 0, 0 script errors |
| `scenes/main.tscn --quit-after 90` | exit 0, 0 script errors |
| `scenes/world.tscn --quit-after 600` (×3 runs) | exit 0, 0 script errors, **0 Jolt "Failed to correctly scale body" errors** (runs 2+3 fully clean; run 1 caveat below) |
| `tests/int4_jolt_smoke.gd` | **3/3 PASS**, 0 FAIL, exit 0 |
| `tests/int4_settings_test.gd` | **28/28 PASS**, 0 FAIL, exit 0 |
| `tests/int4_beehave_test.tscn --quit-after 400` | **8/8 PASS**, 0 FAIL, exit 0 (path is `tests/`, not `scenes/`) |
| `tests/int4_check_presets.gd` | parse err=0; all 3 presets present with correct values (Android `record_audio=true` + `extensions_support=true`; Windows + Linux `extensions_support=true`; Windows path `builds/windows/desert-storm.exe`, icon `res://assets/images/logo.png`, logo exists=true) |
| `tests/int4_voice_test.gd` | **20/20 PASS**, 0 FAIL, exit 0 |
| `tests/int4_stress.gd` | **6/6 PASS**, 0 FAIL, exit 0 (near=13.06 far=7.39, lifted=24, resettles max_speed=0.000, no tunneling) |
| `tests/int4_ellipsoid_test.gd` | **10/10 PASS**, 0 FAIL, exit 0 (three runs, 0 Jolt scale errors) |
| `tests/perf_test.gd` | **RESULT: PASS** (129/129 per PERF1b), exit 0 |

**Run-1 transient (reported honestly, mechanism not established):**
the FIRST world600 immediately after the `--import` reimport printed
**51 engine ERROR lines** (45× "Can't set instance color on a
Multimesh that isn't using colors", 3× "Instance count must be 0 to
toggle whether colors are used", 1× "SHADER ERROR: Expected valid
type hint after ':'", 1× "Shader compilation failed", 1× beehave
noise) — 0 script errors, exit 0. The next TWO identical world600
runs (no intervening changes) printed only the 1 benign beehave
line. So the 51 lines were a first-load-after-reimport transient, not
steady state — but the mechanism is NOT established. Watch items for
INT2/F2: (a) the MultiMesh colour errors point at `map.gd`'s
MultiMesh vegetation calling `set_instance_color` on a MultiMesh
without `use_colors=true` — if that call is real, instance tints
silently don't apply; (b) the terrain-shader compile error
(`terrain.gd` shader, line 8 `roughness_tex` hint) needs a look even
though it did not reproduce. If either recurs on a clean checkout
(without a preceding reimport), it is real, not a cache artifact.

**Known non-zero lines in the final pass (expected, reported honestly):**
- `ERROR: Capture not registered: 'beehave'` — benign debugger noise
  from the Beehave addon (also in PERF1b's runs).
- Leaked ObjectDB instances on forced exit — headless `--quit-after`
  exit warnings, benign.
- The 74–81 Jolt scale errors from earlier runs are GONE (INT2's
  §5.1 fix — gate met).

---

## Appendix A — Files created / changed by INT4b (this session)

**Created:** `scripts/voice.gd`; `tests/int4_voice_test.gd`;
`tests/int4_stress.gd`; `tests/int4_ellipsoid_test.gd`;
`tests/int4_probe_twovoip.gd`; `tests/int4_probe_env.gd`;
`tests/int4_probe_mp.gd`; `docs/engine-notes-int4.md` (this file);
`docs/int4-ellipsoid-collider-fix.patch` (SUPERSEDED — INT2 fixed it
directly in `map.gd`; do not apply — kept as a record of the approach); `addons/twovoip/` (v7.0.2, no
`simpleexample/`).
**Edited:** `export_presets.cfg` (TwoVoIP: extensions_support +
record_audio flips + comments); `project.godot` (occlusion-culling
lines, §4.2 — physics + rendering settings only); `scripts/world.gd`
(ONLY the 3 DynamicResolution lines in `_ready()`, §5.2 — authorised
one-off); 18 texture `.import` files (mipmaps flip only, §4.3).
**Not created (deliberate):** `scripts/scatter.gd` (ProtonScatter
deferred, §1 #9); DLSS addon not installed (§2.3); `scripts/civilian.gd`
untouched (GdPlanningAI deferred, §1 #10).
**Not edited (forbidden, honoured):** `scripts/player.gd`,
`scripts/main.gd`, `scripts/touch_controls.gd`, `scripts/ui_theme.gd`,
`scripts/map.gd`, `scripts/terrain.gd`, `scripts/destruction.gd`,
`scripts/model_loader.gd`, `scripts/vehicle.gd`, `scripts/network.gd`,
`scripts/chat.gd`, any `.tscn`. (`map.gd` fix delivered as a patch,
§5.1; voice wiring snippet in §6 for the coordinator.)

## Appendix B — OfflineMultiplayerPeer finding (for the network owner)

`Network.is_multiplayer_active()` returns **true even offline** in
Godot 4.7 because `multiplayer_peer` defaults to an
`OfflineMultiplayerPeer` (verified by probe `tests/int4_probe_mp.gd`).
`voice.gd` does NOT use it; its `_multiplayer_active()` checks for a
real ENet peer (`peer != null and not (peer is OfflineMultiplayerPeer)`).
`network.gd` is not my file — flag to parent; harmless there today
because every game RPC uses `call_local`, but any future "are we in a
real match?" check must use the ENet-peer test, not
`is_multiplayer_active()`.

## Appendix C — Jolt gotchas (from the R6 plan, confirmed this session)

- Non-uniform scale on a StaticBody3D with a sphere shape is rejected
  (§5.1) — bake the shape, never scale the body.
- Area3D + static bodies: verified working in the smoke test.
- Joint limits: respect them (no evidence of violation found).
- 4.7 `plane.d` sign flip: noted in the plan; no plane-collider code
  was touched by me.
