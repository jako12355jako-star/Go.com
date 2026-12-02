# Godot 4 addons for a Battle Royale game — research only

Researched 2026-12-02 by web search (Godot Asset Library / new Godot Asset Store, GitHub, forums).
Nothing was downloaded or installed. Only URLs actually returned in search results are listed.
Where a search snippet did not state a licence, this file says so — do not assume MIT.
Godot version in this file is the version in the project's own description at search time;
check the release matching your Godot version before adding any addon to the project.

> Recommendation for the prototype: Terrain3D + Boujie Water Shader + Bounded Buoyancy
> (or godot4-oceanfft) + Godot Easy Vehicle Physics + GDQuest TPS controller +
> built-in ENet (netfox only if rollback/lag compensation is needed later) +
> DynamicMinimap / NAP Map Generator. All of those are MIT except where noted.

---

## 1. Terrain generation / heightmap terrain

### Terrain3D — RECOMMENDED
- What it does: High-performance, editable clipmap terrain system (sculpting, holes, texture painting, up to 32 textures, 10 LODs, foliage instancing); terrains 64×64 m to 65.5×65.5 km.
- Godot 4 compatibility: Yes — Godot 4.4+; v1.1.0 (released 30 Oct 2026) supports Godot 4.5–4.8. C++ GDExtension — use the release binaries matching your exact Godot minor version. Android/mobile needs the platform notes in its docs.
- Licence: MIT
- URL: https://github.com/TokisanGames/Terrain3D
- Source: GitHub repo; also listed in the Godot Asset Library / Asset Store (Tokisan Games).
- Maintenance: Actively maintained in 2025–2026 (v1.1.0, Oct 2026; ~5,000 stars).

### HTerrain (Heightmap terrain)
- What it does: Heightmap-based terrain — collision, texture painting, colouring, holes, LOD, grass.
- Godot 4 compatibility: Yes — Godot 4.1 and later (Asset Library v1.7.2). The Godot 3 version is on the `godot3` branch — do not use it for Godot 4.
- Licence: MIT
- URL: https://godotengine.org/asset-library/asset/1999
- Docs: https://hterrain-plugin.readthedocs.io/en/latest/
- Source: Godot Asset Library addon (also on GitHub as Zylann/godot_heightmap_plugin).
- Maintenance: Mixed — Asset Library release is 1.7.2 (2023-07-31), but the GitHub repo showed a last push of 2026-11-13 in a 2026-11-25 plugin ranking. Prefer Terrain3D for a large BR map; HTerrain is the simpler pure-GDScript fallback.

---

## 2. Water / swimming

### Boujie Water Shader — RECOMMENDED for the ocean surface
- What it does: Godot 4 ocean shader — Gerstner waves, refraction, foam, depth effects, endless camera-following ocean.
- Godot 4 compatibility: Yes — Godot 4.x (described as for Godot 4.1 and later).
- Licence: MIT
- URL: https://github.com/Chrisknyfe/boujie_water_shader
- Source: GitHub repo.
- Maintenance: Updated Apr 16, 2026 (per repo listing); licence re-verified 2026-11-18 in an asset index.
- Note: Visual water only — it has no buoyancy by itself. Pair it with Bounded Buoyancy below, and write the swimming state yourself.

### godot4-oceanfft
- What it does: FFT (Tessendorf) ocean — compute-shader displacement, CDLOD surface, basic buoyancy, basic underwater effect, whitecaps, reflection/refraction.
- Godot 4 compatibility: Yes — requires Godot 4.3+.
- Licence: MIT
- URL: https://github.com/tessarakkt/godot4-oceanfft/blob/devel/README.md
- Source: GitHub repo.
- Maintenance: Early work in progress, by its own description; last repository activity found Nov 2025 (updated Nov 19, 2025). No tagged releases found. Use as a reference/spike first, not as a blind production dependency. Needs compute shaders (Forward+ / desktop GPU) — verify on Android before committing.

### Bounded Buoyancy — RECOMMENDED for floating/swimming physics
- What it does: Stable, accurate buoyancy for Godot — ships/rafts/crates tilt and right themselves, ride waves, flood and sink; works in 2D and 3D, with Godot Physics and Jolt. It is the physics layer, not a water surface — use it with a water shader above.
- Godot 4 compatibility: Yes — Godot 4.4+.
- Licence: MIT
- URL: https://github.com/NPARKYN84/bounded-buoyancy
- Source: GitHub repo; also on the Godot Asset Store.

### NOT suitable / not yet usable — water
- **OceanPro 1.0** — GPU FFT ocean for Godot 4.7, with buoyancy. **Paid, US$25, closed-source sale** — excluded from the open-source list. Forum post: https://forum.godotengine.org/t/oceanpro-1-0-gpu-fft-ocean-system-for-godot-4-7/144004
- **Swell** — free water system (open ocean, foam, shores, boats/buoyancy) for Godot 4.7.2+, Forward+ only. **Not released yet** at research time — preview only, release expected late 2026 / Q1 2027. Forum post: https://forum.godotengine.org/t/swell-a-free-water-system-for-godot-4-7-2-some-4-8-features/146916 — watch it, do not plan on it.

---

## 3. Vehicle physics

### Godot Easy Vehicle Physics — RECOMMENDED (arcade/simcade)
- What it does: Raycast rigid-body car controller in one script with tooltips — steering/countersteer assists, traction control, ABS, stability and in-air assists, automatic gearbox, diff locks; 4 example vehicles (arcade, simcade, monster truck, drift).
- Godot 4 compatibility: Yes — Godot 4.2+ (Asset Library listing is for 4.3).
- Licence: MIT
- URL: https://godotengine.org/asset-library/asset/2558
- Source: Godot Asset Library addon (GitHub: DAShoe1/Godot-Easy-Vehicle-Physics).
- Maintenance: v1.0.9, 2025-06-23; GitHub updated Aug 17, 2025.

### Shift: Advanced Vehicle Physics
- What it does: Advanced vehicle simulator/physics plugin — customisable physics Hz (1–1000 Hz), 100+ tuning parameters, modular functions, raycast wheels, curve-based engine torque, clutch/differential models. Aimed at simulation, not arcade.
- Godot 4 compatibility: Yes — Godot 4 (listed in the Asset Store; changelog v1.0.0 dated 2026-11-24).
- Licence: MIT
- URL: https://store.godotengine.org/asset/kakoii-hito/shift-advanced-vehicle-physics/
- Source: Godot Asset Store addon; issues at https://github.com/kakoiihito/Shift/issues
- Maintenance: Active in late 2026. More complex than Easy Vehicle Physics — use only if realistic handling is a priority.

### dot-vehicle — use with caution
- What it does: Modular Godot 4 vehicle asset — vehicle definitions, handling as layered config, seats, enter/exit placement queries, server-authoritative replication (driver's client interpolates the replicated transform).
- Godot 4 compatibility: Yes — Godot 4.
- Licence: MIT
- URL: https://github.com/modcommunity/dot-vehicle/blob/HEAD/README.md
- Source: GitHub repo.
- Maintenance / caution: Maintainer states it was built with Claude Code, is "partially tested", and "very little of this has been in front of real players yet". Interesting for multiplayer vehicles, but not a proven first choice.

### NOT suitable — vehicles
- **RVCE: Car Physics 3** — appeared in an Asset Store `#physics` search (MIT, 3 car models) but no direct asset URL was returned in search results, so it is **not verified here**. Search page: https://store.godotengine.org/search/?query=%23physics
- **Godot's built-in `VehicleBody3D`** — not an addon; it exists in the engine but is widely considered hard to tune for a BR. The raycast addons above are the usual replacement.

---

## 4. Third-person shooter controller

### GDQuest — godot-4-3d-third-person-controller (TPS Demo / RoboBlast) — RECOMMENDED
- What it does: Plug-and-play 3D third-person shooter character — run, jump, melee, aim, shoot, throw grenades; includes flying and ground enemies as examples. Copy the `Player` (+ `shared`) folders into your project.
- Godot 4 compatibility: Yes — Godot 4.
- Licence: MIT for code; assets CC-BY 4.0 (GDQuest).
- URL: https://github.com/gdquest-demos/godot-4-3d-third-person-controller
- Demo/docs: https://gdquest-demos.github.io/godot-4-3d-third-person-controller/
- Source: GitHub repo (demo project, not an Asset Library addon).
- Maintenance: Updated Aug 15, 2026 (repo listing) / Mar 23, 2026 (starred-list crawl). Well-known, actively maintained demo.

### State Machine Third Person Controller
- What it does: Finite-state-machine third-person controller + camera (default/free camera, aim/shooter/over-shoulder camera left/right, zoom), walk/run/jump with buffering and coyote time, ragdoll, animated test character, HUD.
- Godot 4 compatibility: Yes — Godot 4.4–4.7 fully supported; Godot 4.0–4.3 "should work, but you will need to delete the .uid files".
- Licence: **Not stated in the Asset Library snippet found** — check the repo's LICENCE file before use.
- URL: https://github.com/Jeh3no/Godot-State-Machine-Third-Person-Controller/tree/main
- Also: https://github.com/Jeh3no/Godot-Third-Person-Controller
- Source: GitHub repo; also a Godot Asset Library addon (fork of Gtibo's Godot-Plush-Character).
- Note: This is a movement + aim camera controller, not a full weapon/shooting system — combine it with your own weapons, or start from the GDQuest TPS demo above.

---

## 5. Multiplayer / LAN

### Built-in ENet (Godot 4 high-level multiplayer) — RECOMMENDED, no addon needed
- What it does: The engine's own `ENetMultiplayerPeer` (`create_server` / `create_client`), `@rpc`, `MultiplayerSpawner` and `MultiplayerSynchronizer`. This is exactly what the planned LAN-via-Wi-Fi-hotspot design needs: one phone hosts, others join the same hotspot by IP.
- Godot 4 compatibility: Yes — built into Godot 4.x.
- Licence: MIT (Godot engine itself).
- URL: No addon URL — it is in the engine. A verified 2026 guide: https://www.agskills.dev/gamedev-skills/awesome-gamedev-agent-skills/godot-multiplayer (verified 2026-11-11 against Godot 4.7.2).
- Note: No lobby browser, relay or NAT punch-through in the built-in API — players join by IP, which matches the hotspot plan.

### netfox — RECOMMENDED only if rollback / lag compensation is needed
- What it does: Suite of addons for responsive online games — consistent timing across machines, client-server architecture, interpolation, lag compensation / rollback. Packages: `netfox` (core), `netfox.noray` (NAT punch-through/relay), `netfox.extras` (networked weapons, rollback-aware input).
- Godot 4 compatibility: Yes — Godot 4.x.
- Licence: MIT
- URL: https://github.com/foxssake/netfox
- Asset Library: https://godotengine.org/asset-library/asset/2375
- Source: GitHub repo + Godot Asset Library addon.
- Note: Powerful but heavier than the BR prototype needs at first. For LAN on one hotspot, start with built-in ENet; add netfox later for online play / shooting feel.

### Mimic — lightweight helper, licence unverified
- What it does: Small connection/configuration addon — `Mimic` autoload, project settings for connection defaults, starts ENet and WebSocket peers, `MimicSync` (subclass of `MultiplayerSynchronizer`). Explicitly *not* prediction, rollback, interpolation or a relay.
- Godot 4 compatibility: Yes — requires Godot 4.6 or newer.
- Licence: **Not stated in the search results found** — verify in the repo before use.
- URL: https://github.com/Shilo/mimic
- Source: GitHub repo. Created 2026-06-02; very new/small.

### Godot Multiplayer Starter (Coding Quests) — template, not an addon
- What it does: Free starter project — host/join/headless dedicated server for up to 4 players over built-in ENet, ready-up lobby, chat, server-authoritative movement with client-side prediction.
- Godot 4 compatibility: Yes — Godot 4.7 (tested on 4.7.2 stable, Windows).
- Licence: MIT
- URL: https://codingquests.io/resources/godot-multiplayer-starter
- Source: Website + GitHub project (download from that page).
- Limits: **2D and desktop only** in v1.0.0 (2026-10-03); no lobby browser, relay or NAT punch-through; players join by IP. Useful as a reference for the host/join/lobby flow, not a drop-in 3D BR netcode layer.

### NOT suitable / not ready — multiplayer
- **godot_multiplayer_networking_workbench** (goatchurchprime) — wraps ENet/WebSocket/WebRTC into a plugin, but is optimised for VR/XR avatars and its own README says the reusable component is "not yet ready to be released as an addon in its own right". Not a first choice for a BR. Project page: https://awesome.ecosyste.ms/projects/github.com%2Fgoatchurchprime%2Fgodot_multiplayer_networking_workbench

---

## 6. Minimap

### DynamicMinimap — RECOMMENDED (2D & 3D)
- What it does: Real-time circular minimap — 2D & 3D world tracking, player rotation alignment, edge clamping, icon system (colour or Texture2D resources), auto-registration via groups, default icon presets. For RPG/FPS/top-down games.
- Godot 4 compatibility: Yes — Godot 4.6.
- Licence: MIT
- URL: Godot Asset Library — search "DynamicMinimap" in the editor AssetLib (SkooGamer, v1.1, 2026-04-04). No public asset-ID URL was returned in search results (only an edit-page URL), so no direct link is given here — do not guess one.
- Source: Godot Asset Library addon.
- Maintenance: v1.1, 2026-04-04 — recent.

### NAP Map Generator
- What it does: Scans your 3D world and generates a top-down image of it, for use as a map view or minimap/radar.
- Godot 4 compatibility: Yes — Godot 4.4.
- Licence: MIT
- URL: Godot Asset Library — search "NAP Map Generator" in the editor AssetLib (NAPSoftworks, v0.1, 2025-04-05). No public asset-ID URL was returned in search results, so no direct link is given here.
- Source: Godot Asset Library addon.
- Note: Only v0.1 (2025-04-05) — early. It generates a static map image; pair it with a live minimap (e.g. DynamicMinimap) for moving player/enemy/zone markers.

### godotrecipes — Minimap/radar (DIY reference)
- What it does: Tutorial + example project for a minimap/radar UI showing objects outside the player's view (CanvasLayer, markers).
- Godot 4 compatibility: Yes — Godot 4.x recipe.
- Licence: **Not stated in the search results found** — check the repo before copying code.
- URL: https://kidscancode.org/godot_recipes/4.x/ui/minimap/index.html
- Code: https://github.com/godotrecipes/minimap
- Source: Tutorial site + GitHub repo. Good if you prefer to build the minimap yourself (recommended for a BR: zone circle + players + vehicles as markers).

### NOT suitable — minimap
- **"Mini Map" (Asset Library, asset 4983)** — https://godotengine.org/asset-library/asset/4983 — **2D only**. Drop-in MiniMap node for 2D games; not for a 3D BR.
- **Pixel Minimap** — https://pixelnori.itch.io/pixel-minimap — **paid (US$4.19) and 2D/TileMapLayer only**.
- **Godot 4 Minimap & Exploration System** — https://mtw1man2.itch.io/godot-4-minimap-exploration-system — **paid (US$5.99), 2D only**, single bounded 2D map, no 3D or multiplayer sync.

---

## Gaps / things no good open-source addon was found for

- **Swimming itself** (not just floating): no verified open-source Godot 4 "swimming controller" addon was found. Buoyancy addons float rigid bodies; a character swimming state (enter water, swim strokes, dive, exit) will need to be written on top of the TPS controller.
- **Shrinking zone / BR game mode, loot, parachute drop, lobby/matchmaking**: no verified open-source Godot 4 BR-specific addon was found — these are game logic to build in the prototype, not addons to install.
- **LAN discovery on a hotspot**: built-in ENet needs the host IP typed in. No verified open-source Godot 4 LAN-discovery addon was found in this search; if auto-discovery is wanted later, search specifically for UDP broadcast / `PacketPeerUDP` discovery examples.

## Verification notes / limits

- `browser.open` failed with a tool error during this research, so pages were verified from search-result text only (Asset Library listings, GitHub READMEs, forum posts, asset indexes). Licences marked "not stated" above were not stated in those snippets.
- Two Asset Library items (DynamicMinimap, NAP Map Generator) were confirmed by name, licence, version and date in Asset Library listings, but no public asset-ID URL was returned — their direct links are deliberately omitted rather than guessed.
- "Actively maintained in 2025–2026" was judged from version dates / last-push dates in the search results, not from a full commit history.
