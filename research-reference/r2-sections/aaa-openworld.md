# R2-E — AAA Open-World Tech: Battlefield 6 / CoD: Modern Warfare / GTA VI
## Free Godot 4.7 equivalents for "Desert Storm" (Godot 4.7.2, Android / Redmi 13C target)

- **Researcher:** R2-E — AAA Open-World Tech
- **Date:** 2026-12-02
- **Project:** Desert Storm — Battle Royale, Godot 4.7.2
- **Scope:** URLs + written specs only. **Nothing was downloaded into the project. No game files were edited.**
- **How to use this file:** each AAA technique is explained, then mapped to the closest *free* Godot equivalent. The final table (§10) is the integrate-first summary. The honest limits are in §9 — read them before promising BF6/GTA VI parity on a phone.

## ⚠️ Verification method — read this first

- Every URL in this file was **returned verbatim by the web-search tool** (its "Full URLs for search results" list, or quoted inside a search-result snippet) together with a content snippet matching the claim cited. **No URL was invented, guessed, shortened, expanded or reconstructed from a domain.**
- **Direct page opening was NOT completed in this session.** A batch of `browser.open` calls failed with upstream HTTP **429 (rate limit)** and the runtime instructed me not to repeat those calls. I did not retry them.
- Per the brief's strict rule, **every URL below is therefore labelled `UNVERIFIED-BY-DIRECT-OPEN`** — i.e. not confirmed by opening the page in this session — even though it is search-verified (search engine returned the exact URL + a matching snippet). Treat "search-verified" as: the page exists in the search index with that URL and that content. Click / open each link before depending on it in code, and re-check licences on the repo itself before integrating.
- **Free / paywall flags:** "Free to read" below means the search snippet was readable without a login. GDC Vault is mixed: many older talks are free, newer ones are members-only / paywalled — flagged per entry. YouTube / Digital Foundry videos are free to watch (ads); Eurogamer's DF articles are free to read. itch.io ShatterKit is **PAID ($19.99)** — flagged, do not buy without approval.
- **Rumour labelling (§4):** anything about GTA VI internals that Rockstar has not confirmed is labelled **RUMOUR / ANALYSIS / PATENT-INFERENCE**, never as fact. "RAGE 9" is a fan name, not Rockstar's name.

---

## 1. Battlefield 6 — Frostbite: worlds, streaming, destruction, terrain, level design

### 1.1 What BF6 is (confirmed facts)

- **Game:** *Battlefield 6*, released **10 October 2025** (PC, PS5, Xbox Series X|S), developed by Battlefield Studios (DICE, Criterion, Motive, Ripple Effect), published by EA. Engine: **Frostbite**. Tone deliberately returns to *Battlefield 3/4*. Nine maps at launch; locations include Cairo, Brooklyn, Gibraltar, Tajikistan, New York; *Operation Firestorm* (BF3) rebuilt.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://en.wikipedia.org/wiki/Battlefield_6
  - https://www.ea.com/games/battlefield/battlefield-6/features
  - https://games.gg/ur/news/everything-we-know-battlefield-6/

### 1.2 Frostbite — why DICE says it fits Battlefield (and why UE5 would not, in their view)

- Technical Director **Christian Buhl** (interview, TweakTown): "Frostbite was originally built for Battlefield, and Battlefield was Frostbite… Frostbite was built to manage these big open worlds, huge maps with huge numbers of players. And, destruction." The engine was built for large-scale combat + destruction from the start, not retrofitted.
- Lead Producer **David Sirland** (via 3djuegos, reported by Tech4Gamers / PCGuide): BF6's destruction "wouldn't be possible in a generic engine like UE5" — Frostbite is tailor-made for it; the five studios share Frostbite experience, so no retraining cost.
- **The "magic trick" is mostly a raised hardware floor.** Buhl (PC Gamer interview): "Maybe the only magic trick is that we're not on the PS4 or Xbox One any more… we've kind of raised the floor of what we have in terms of memory and CPU speed." The rest is "a lot of testing, a lot of iteration, a lot of work" — testing destruction, optimising areas. No secret algorithm; dropping last-gen freed memory/CPU for destruction + 60 fps.
- **Performance result (Digital Foundry):** PS5 balanced mode ~60 fps at ~1440p dynamic with AMD FSR; 120 Hz performance mode ~1080p, 90–95 fps average (needs VRR — tearing without it); Xbox Series X balanced 1296p–1440p at 60 fps, Series S 864p–1008p at 60 fps; PS5 Pro adds enhanced ray tracing (reflections + GI). DF verdict quoted: "visually conservative in some ways, but performance is basically flawless for a big budget title."
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://www.tweaktown.com/news/107400/battlefield-6s-technical-director-tells-us-why-frostbite-is-the-perfect-engine-for-the-game/index.html — free to read
  - https://www.pcgamer.com/games/fps/battlefield-6-dev-says-its-destruction-tech-is-so-delicious-for-one-simple-reason-the-only-magic-trick-is-that-were-not-on-the-ps4-or-xbox-one-any-more/ — free to read
  - https://gamingbolt.com/battlefield-6s-developers-say-not-targeting-ps4-xbox-one-helped-raise-the-floor-for-destruction — free to read
  - https://tech4gamers.com/battlefield-6-destruction-wont-be-possible-ue5/ — free to read
  - https://www.pcguide.com/news/battlefield-6-producers-explain-why-theyre-sticking-with-frostbite-instead-of-something-generic-like-unreal-engine/ — free to read
  - https://www.purexbox.com/news/2025/10/digital-foundry-delivers-its-verdict-on-the-xbox-versions-of-battlefield-6 — free to read; DF video itself is on YouTube (free to watch, ads)
  - https://youtubetotranscript.com/transcript?v=NNKCMEguaRQ — transcript of a DF BF6 performance review (free to read; video ID NNKCMEguaRQ as returned by search)
  - https://nerdschalk.com/wp-json/wp/v2/posts/436987 — DF BF6 beta analysis summary (free to read)

### 1.3 Tactical Destruction — BF6's destruction system (the signature system)

EA's own account (EA News, 10 Nov 2025, "Breaking new ground: How Battlefield 6 reimagines destruction") — the single best primary source:

- **Design goal, in DICE's words:** "We wanted the players to create a war-torn battlefield, not a moon landscape… We wanted the result of destruction to stay, creating interesting ruins and level-designed debris piles that reshape the player space." (Rickard Antroia, Principal Game Designer, DICE.) Destruction is **persistent** — ruins stay and become new cover / block routes, they do not despawn into a flat wasteland.
- **"Tactical Destruction":** destruction is **predictable / learnable**, not fully procedural chaos. Screen Rant hands-on: "if you shoot a specific spot on a wall with an RPG, the hole you blast in it will be the same across BF6 matches. It's a sort of organized chaos." Players can learn it and use it strategically — breach a wall for a new entry, blow a ceiling/floor instead of using stairs, collapse a building onto an enemy position.
- **What changed technically vs BF2042 (per EA):**
  - **Part-based destruction + debris spawning made more extensible** — the team could integrate destruction with other systems: damage to players beneath destroyed buildings, debris that falls away more realistically. (Johan Le Geyt, Frostbite team, quoted by EA.)
  - **Health-transition system reworked in Frostbite** — game teams can customise what happens on a health transition: custom processes to alter a state, modify gameplay, or spawn new assets. (Johan Leijon, quoted by EA.)
  - **Physics fidelity revisited across every system:** debris behaviour, terrain deformation, vehicle behaviour. "We let players and assets in the world affect the destruction systems as chaos agents" — soldier impulse damage, ragdoll impulse, vehicle dynamics integrated into the world's ecosystem; crashes and destruction remain persistent.
  - **Close Frostbite ↔ Battlefield co-development since BF2042:** engine team and game team worked together, not engine-first then game.
- **What it is NOT (Digital Foundry's corrective):** DF notes BF6 destruction is **not fully physics-based** like some competitors — it is a mix of **pre-defined destructible assets + modular deconstruction** with a dynamic debris layer. "You cannot blow everything up procedurally, but you can at least destroy things within a dynamic level of debris, which can drastically change a map level or route." Floors collapse, building fronts fall off, towers crumble, dwellings reduce to smoke and rubble — but only where the level was authored destructible. This is the honest model to copy: **authored break-points + debris, not true voxel destruction.**
- **History (for context):** Destruction 1.0 (*Bad Company*, Frostbite 1.0) — segments of buildings obliterated, trees felled, ground reshaped. Destruction 2.0 (*Bad Company 2*, Frostbite 1.5) — when enough wall segments are destroyed the whole building collapses, crushing everything inside; ~90% of the environment deformable/destructible, even the ground (Guinness World Records entry). *Battlefield 3* (Frostbite 2) — seven-storey building annihilation, craters in sand/mud. BF6 is the refinement of that lineage, not a new physics paradigm.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://www.ea.com/news/how-battlefield-6-redefined-destruction — **primary source, free to read**
  - https://screenrant.com/battlefield-6-hands-on-preview/ — free to read (tactical destruction = same hole every match)
  - https://battlefield.fandom.com/wiki/Destruction?file=Destruction_2.0.png — fan wiki, free to read (history; treat as secondary)
  - https://www.guinnessworldrecords.com/world-records/98979-most-destructible-environments-in%c2%a0a-military-first-person-shooter — free to read (Bad Company 2, ~90%)
  - https://www.ea.com/en-gb/news/destruction-in-battlefield-3 — free to read (Frostbite 2 era)

### 1.4 Frostbite terrain — the old, public, still-relevant tech papers

BF6's terrain tooling descends directly from these public documents. They are the deepest free Frostbite sources available:

- **"Terrain Rendering in Frostbite Using Procedural Shader Splatting"** — Johan Andersson, SIGGRAPH 2007 course *Advanced Real-Time Rendering in 3D Graphics and Games*, Chapter 5 (PDF, EA/Frostbite site). Key ideas: traditional terrain texturing is **static** — it cannot support destroying terrain geometrically or texture-wise, and baked colour/detail-mask textures are too expensive to update dynamically. Frostbite's answer: **specialised shaders per terrain material, authored as graphs**, with arbitrary dynamic texture compositing per material; tinted detail maps instead of stored colour maps where a material can be approximated that way; procedural splatting so destroyed materials (cracked tarmac, burnt grass) can be expressed without adding more simultaneous detail maps. This is the conceptual ancestor of BF6's terrain deformation + persistent scorch/crater decals.
  - https://media.contentapi.ea.com/content/dam/eacom/frostbite/files/chapter5-andersson-terrain-rendering-in-frostbite.pdf — **free PDF**
- **"Terrain in Battlefield 3: A Modern, Complete and Scalable System"** — GDC Vault. Session summary: three parts — (1) scalability via **consistent use of hierarchies** combining high resolution with high view distances; (2) workflow — **full in-game real-time editing**; (3) runtime — CPU/GPU/memory kept minimal, GPU offloaded by **caching intermediate results in a procedural virtual texture**, work prioritisation / throttling without quality loss, and a **flexible streaming system that works with both FPS and driving games**. That last line is the streaming lesson: one terrain streaming system must serve foot speed *and* vehicle/air speed.
  - https://gdcvault.com/play/1016087/Terrain-in-Battlefield-3-A — **GDC Vault; free-vs-paid status not confirmed from snippet — check before relying on free access; older GDC talks are often free**
- **Frostbite at GDC 2023** (EA Technology news): Julien Keable (Team Lead, Frostbite Terrain Tools) presented the **Frostbite Terrain Procedural Framework** — used by five EA titles including *Battlefield 2042* and *EA Sports PGA Tour*. Interdependent data layers drive material selection + attributes, topology, seamless object-terrain integration, object scattering. Runtime rendering tech + **advanced non-destructive GPU-based layer compositing** with data-driven behaviours that let game entities affect terrain. In plain language: terrain is a stack of GPU-composited layers, not a baked texture; gameplay can write into those layers (destruction, tracks, scorch).
  - https://www.ea.com/technology/news/frostbite-presents-at-gdc-2023 — **free to read; talks themselves are in GDC Vault (access status to check)**
- **Devcom 2025 session** (Gamescom): "'BATTLEFIELD 6': How we Brought the Franchise Vision to Life with our Destruction System" — Battlefield Studios + Frostbite, dual approach: **systemic destruction** (player-driven environmental change) + **pre-simulated event-based destruction** (advanced rendering + pipeline). Focus: unified destruction language across Tech Art / VFX / engineering, rapid iteration, seamless asset integration, performance.
  - https://bizcommunity.gamescom.global/event/devcom-developer-conference-2025/planning/UGxhbm5pbmdfMjc0ODE3NQ== — free listing page; session video availability not confirmed

### 1.5 BF6 level design — what to steal (design, not art)

- **Nine launch maps, Combat Zones system:** each map has **>25 variations** across modes (per VG Times summary) — same geography, different layouts/object placements per mode, so a large Conquest map and a compact infantry map are different authored zones of one map. Lesson for Desert Storm: **one map, several zone layouts per mode** — cheaper than several maps.
- **Named maps (launch):** Siege of Cairo (city centre, skyscrapers + narrow streets, vertical + tank ambushes), New Sobek City (Cairo outskirts, unfinished neighbourhoods partly buried under sand dunes), Iberian Offensive + Saints Quarter (Gibraltar, compact multi-layered urban, narrow streets/alleys, infantry focus), Mirak Valley (Tajikistan, expansive, ground + air vehicles), Operation Firestorm (BF3 oilfield remake), plus Brooklyn / New York campaign and multiplayer.
- **Design rules visible in the maps:** multiple routes to every objective (direct, flank, through buildings, onto streets); verticality from multi-storey buildings, mountain slopes, structures, assault ladders to roofs/balconies; interiors with defined rooms (kitchens, bathrooms, living rooms, corridors) — not empty shells; natural cover (hills, rocks, building remains, vehicles, storage); debris from destruction **becomes new cover**.
- **Kinesthetic Combat System:** drag fallen teammates to safety before reviving; leaning from cover, mounting weapons, combat rolls to reduce fall damage. (Movement feel, not world tech — noted for the animation researcher.)
- **Battlefield Portal (BF6) is powered by Godot** (per Wikipedia's BF6 article, citing sources): the Portal editor — map creation + game logic + scripting — runs on Godot. That is a useful precedent to cite internally: EA itself trusts Godot for a Battlefield-adjacent editor. Do not over-claim: Portal is an editor/mode, not the BF6 runtime.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://vgtimes.com/games/battlefield-6/ — free to read (Combat Zones, map list)
  - https://bleedingcool.com/games/battlefield-6-reveals-new-details-during-special-livestream/ — free to read
  - https://en.wikipedia.org/wiki/Battlefield_6 — Portal/Godot claim

### 1.6 BF6 — what Desert Storm can actually copy (summary)

| BF6 technique | Copy as |
|---|---|
| Part-based, authored destruction + persistent debris | Pre-fractured wall/floor/house pieces (Blender cell fracture) + RigidBody3D debris that stays; debris = cover (see §8) |
| Health-transition states per destructible | 3 states per wall/house: intact → cracked → destroyed/rubble; swap mesh + spawn debris on transition |
| Terrain as GPU-composited layers | Terrain3D (MIT) with painted layers; scorch/crater as a painted layer + decal, not a new texture |
| Procedural virtual texture / cached intermediates | Bake terrain splat once; do not re-upload the whole terrain per frame |
| Combat Zones (one map, many mode layouts) | One Dust Valley map, 2–3 zone/layout presets per mode |
| Raised floor: no last-gen | Target: Mobile renderer, ASTC, 60 fps on Redmi 13C — do not design for a weaker phone |

---

## 2. Call of Duty: Modern Warfare (2019) — IW engine: worlds, streaming, lighting, photogrammetry

### 2.1 What happened (confirmed facts)

- *Call of Duty: Modern Warfare* (2019, Infinity Ward) runs on a **new engine, rebuilt over ~5 years** — not an iteration of the old IW engine. Principal Rendering Engineer **Michal Drobot** (Infinity Ward Poland studio, built specifically for this engine): "we needed to scrap or fundamentally rewrite pretty much everything rendering related." Parts were proven first in *Infinite Warfare* (lighting engine rewrite) and *Modern Warfare Remastered*; MW 2019 was "the first fruit of that revolution." The engine was then shared across studios (Sledgehammer, Raven) as the unified CoD engine (IW 8.0 in MWII).
- Activision's own feature list for the new engine: **physically-based material system allowing state-of-the-art photogrammetry; new hybrid tile-based streaming system; new PBR decal rendering system; world volumetric lighting; 4K HDR; DirectX Raytracing (PC); new GPU geometry pipeline; spectral rendering** (thermal / infrared for night-vision + thermal imaging); cutting-edge animation + blend-shape system; Dolby Atmos audio.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://blog.activision.com/call-of-duty/2019-06/Initial-Intel-Call-of-Duty-Modern-Warfares-game-engine-is-put-through-its-paces — **primary source, free to read**
  - https://www.charlieintel.com/modern-warfare/call-of-duty-modern-warfare-uses-a-new-engine-54447/ — free to read (Activision feature list quoted)
  - https://gameinformer.com/2019/08/26/the-impressive-new-tech-behind-call-of-duty-modern-warfare?amp — free to read (Drobot interview)

### 2.2 Photogrammetry — the core art pipeline (the most copyable CoD idea)

- **What it is:** photograph a real object/room from ~1,000 angles, feed the photos into software, get a 3D mesh "exact to the micron" (Art Director Joel Emslie, Activision blog). Not just shape: the scan captures **material properties — roughness, reflectivity** — so the object reacts to light correctly in the PBR system.
- **Scale of the problem:** field trips "taking photogrammetry images in the Arizona desert, totals more than two TB of data." The hard work was **compression**: "Your console has a couple of gigs of RAM… We spend a lot of time figuring out how to compress that data, to push that through, and to make sure that it actually represents what the data is in the game." (Drobot.)
- **Beyond photos — laser scans:** "We took laser scans… We throw our lasers at the object and figure out from those lasers the actual reflection of the surfaces; how they reflect." Hundreds of cameras capture everything; semi-transparent objects that also serve a gameplay purpose were "pretty damn hard."
- **What they scanned first:** detritus, rubble, garbage — Emslie remembers "bad-ass looking garbage on [State Route] 118" near the studio. The team built its own rigs (poles for multi-angle shots) and a dedicated photogrammetry team. Then a **tiling technique** adds close-up detail: get close to a wall and you see a detailed tiling layer (rotting leather sofa, crumbling wall, London townhouse brickwork) — i.e. scan for the base, tileable detail maps for the close-up.
- **Why it matters for Desert Storm:** you cannot scan 2 TB, but the *principle* scales down: **photograph real sand, rock, concrete, fabric and metal in Egypt/UAE, build PBR textures from those photos** (albedo + normal from photos, roughness estimated) instead of flat colours. Poly Haven CC0 sand sets (see R1 / open-source-assets.md) are the free equivalent; a phone camera + a free tool is the DIY equivalent. Do not generate flat-colour sand — that is exactly what the reviewers criticised.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://blog.activision.com/ca/en/call-of-duty/2019-06/Initial-Intel-How-Photogrammetry-is-Helping-to-Shape-Call-of-Duty-Modern-Warfare-into-a-new-high-watermark-for-graphics-in-gaming — **primary source, free to read**

### 2.3 Geometry, culling, lighting — Digital Foundry's MW 2019 analysis

- **5× geometry:** "Helped by the integration of an advanced culling algorithm, Modern Warfare is capable of delivering over five times the geometry of prior series entries." One crowd scene in the trailer is **>8 million triangles, running in real time on PS4 Pro** — not pre-rendered, not "in-engine" footage. Tessellation boosts character/object/environment detail without the terrain-warping artefacts seen in other titles.
- **Volumetric lighting everywhere:** "Every single light source within the game is volumetric in nature" — developers can adjust atmospheric density to simulate dust, humidity, ground fog, dust motes. God rays are **not post-process**: they are "the actual results of accurately rendering volumetric lights beaming through geometry." Differently coloured lights crossing blend hues accurately. Skybox lighting levels were **sampled from actual locations**.
- **Spectral rendering:** renders non-visible spectra in real time — infrared for night vision, thermal for thermal scopes. A lighting system that is spectral, not just RGB.
- **Performance (DF, launch build):** temporal reconstruction to 2160p (not native 4K), 55–60 fps on PS4 Pro on foot and in vehicles on larger maps; LOD transitions / pop-in "rare on smaller maps and almost non-existent on medium-sized maps"; physics + photogrammetry "over every material in the title."
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://www.playstationlifestyle.net/2019/06/04/digital-foundry-call-of-duty-modern-warfare-trailer-analysis — free to read (DF summary)
  - https://gamegeeksnews.com/modern-warfares-engine-revamp-promises-a-generational-leap-in-fidelity-%e2%80%a2-eurogamer-net/ — free to read (Eurogamer/DF text)
  - https://www.gamepur.com/news/call-of-duty-modern-warfare-analysis-best-series-console — free to read (DF launch analysis summary)

### 2.4 Streaming — "hybrid tile-based streaming system"

- Activision lists a **"new hybrid tile based streaming system"** as a headline engine feature (MW 2019), carried into MWII (IW 8.0) with "a new hybrid tile based streaming system, new PBR water and underwater decal rendering system, world volumetric lighting… and a new GPU geometry pipeline." No public white paper details the tile layout; the name itself is the lesson: **stream by tiles (texture + geometry tiles), hybrid (disk + memory + GPU), not by whole levels.** That is the same idea as Frostbite's procedural virtual texture (§1.4) and GTA's texture tiles (§4): the unit of streaming is a **tile**, not a map.
- **MWII (IW 8.0) additions** (Activision via DapperTux summary): unified engine across studios, PBR water + underwater decals, world volumetric lighting, 4K HDR, GPU geometry pipeline, DXR ray tracing.
  - https://www.dappertux.com/post/call-of-duty-modern-warfare-ll-first-look — free to read

### 2.5 CoD — what Desert Storm can actually copy

| MW technique | Copy as |
|---|---|
| Photogrammetry (scan real materials) | Phone photos of real sand/rock/concrete → PBR textures; Poly Haven CC0 sets as base (see open-source-assets.md) |
| PBR material system, consistent fidelity on every element | StandardMaterial3D, one roughness/metallic convention for all assets; no flat-colour materials |
| Advanced culling → 5× geometry | Frustum (built-in) + occlusion (OccluderInstance3D) + distance culling (visibility_range_end) — §7 |
| Volumetric lighting, sampled skyboxes | Godot WorldEnvironment + fog/volumetric fog (Mobile renderer: use fog + light shafts sparingly; full volumetric fog is expensive on mobile — see §9) |
| Hybrid tile-based streaming | Chunked streaming by grid cell + streamed textures (mip streaming) — §5/§6 |
| Tessellation for close-up detail | Normal + height detail maps on near materials; do not subdivide terrain at runtime on a phone |

---

## 3. GTA VI — Rockstar RAGE: world, streaming, LOD, scale (confirmed vs rumour)

### 3.1 CONFIRMED (Rockstar / Take-Two only)

- **Game:** *Grand Theft Auto VI*, set in **Vice City and the state of Leonida** (fictional Florida). Protagonists **Jason Duval and Lucia Caminos** — "when an easy score goes wrong, they find themselves in the middle of a criminal conspiracy stretching across the state" (Rockstar synopsis).
- **Release:** **19 November 2026**, PlayStation 5 and Xbox Series X|S. **No PC version announced** as of the launch trailer — treat any PC date as unconfirmed.
- **Trailers (all official, Rockstar YouTube + rockstargames.com/VI):** Trailer 1 — 4 Dec 2023 (leaked early; >60M views in ~half a day; 2025 window at the time); Trailer 2 — 6 May 2025 (2:47, **captured on PS5**, 475M views across platforms in its first day per Rockstar — "biggest video launch ever"); *An Extended Look* — 27 Aug 2026 (~26 min gameplay, Netflix first); Launch Trailer — 15 Oct 2026 (~90 sec, captured on PS5). Pre-load opened 10 Nov 2026.
- **What the trailers show (visible, not inferred):** dense Vice City streets, crowded interiors, busy roads, detailed character animation, a very large number of NPCs, beaches / Keys / swamps / city in one state, day/night, rain, neon, water reflections.
- **Engine:** **RAGE (Rockstar Advanced Game Engine)** — Rockstar's proprietary engine, used since *Table Tennis* (2006) / *GTA IV* (2008), *GTA V* (2013), *RDR2* (2018). Rockstar has **never given the GTA VI version a number**.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://www.rockstargames.com/VI/launch-trailer — **official Rockstar page** (URL as quoted in search snippet; open to confirm)
  - https://gtascoop.com/guides/gta-6-trailers/ — free to read (trailer dates)
  - https://sixstarintel.com/news/gta-6-trailers-breakdown — free to read
  - https://80.lv/articles/the-gta-6-launch-trailer-is-now-live-over-a-month-early — free to read
  - https://www.keengamer.com/articles/news/gta-vi-launch-trailer-is-out-now-shows-more-of-jason-and-lucia/ — free to read

### 3.2 RAGE — what is known from RAGE's public history (GTA V / RDR2, not VI-specific)

These are established RAGE facts from GTA V/RDR2 coverage; they are the best available proxy for VI, but they are **not VI confirmations**:

- **Streaming is the engine's core identity.** Dev.to analysis: "RAGE is a city-streaming database with a comedy physics layer on top, not a renderer with a city attached… built… for one job — streaming a living city at 60 mph without a loading screen." IGN (2009, Chris Stead, on RAGE as a top-10 engine): strengths in "large streaming worlds, complex AI arrangements, weather effects, fast network code."
- **How GTA V streams (as described in technical write-ups):** map ~**75 km²** land + sea (GTA V); hierarchical spatial structure — **quad-tree partitioning the world into cells of varying LOD fidelity**; a **priority queue** streaming manager; camera position + velocity feed a **predictor that anticipates which cells will be needed in the next 2–3 seconds**; cells decompressed from a custom archive (RSC) and paged into memory **asynchronously on worker threads**; texture mipmaps generated on the fly (claimed ~40% disk saving in one write-up — treat that number as **unverified analysis, not Rockstar's**). Collision meshes load **separately from visual models**, so the world is physically solid before full-detail graphics finish loading.
- **LOD ladder (GTA's hierarchy, per Denis Iakimenko's streaming analysis):** high-detail models near camera → coarser LOD → several levels of stitched/merged **SLOD clusters** → a **distant silhouette layer with baked lights** standing in for a whole neighbourhood. "Each rung is a separate, much smaller payload. The silhouette layer for the entire map can be a few dozen megabytes and simply stay resident, which is why the skyline never pops even when the buildings under it aren't loaded." Unreal calls the same idea HLOD (§6).
- **The "keyhole" streaming shape:** a small **sphere around the player** + a long narrow **wedge/sector in the direction of travel**. UE5 exposes this directly (streaming sources with sphere/sector shapes); RAGE has run the same idea for years under map-data cells with separate high/low-detail hierarchies. Budget rule: stream ahead in the direction of travel; faster traversal needs a bigger radius.
- **Middleware inside RAGE (public):** **Euphoria** (NaturalMotion, integrated into RAGE source) for character animation/physics reactions; **Bullet** for rigid-body physics; Bink Video for cutscenes.
- **Renderer evolution:** GTA V — deferred rendering, dynamic time-of-day, volumetric clouds, ~5 km draw distance on PS3/Xbox 360 (256 MB RAM); PS4/Xbox One — PBR + HDR; PS5/Xbox Series (2022) — ray-traced shadows/reflections; PC Enhanced (2025) — DX12 ray-traced shadows/reflections/AO. RDR2 (2018) — PBR, volumetric clouds/fog, pre-calculated GI, Vulkan + DX12, overhauled Euphoria, DLSS/FSR later.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://dev.to/wlz/why-gta-bet-on-rage-the-proprietary-streaming-engine-behind-a-230-million-copy-crime-empire-55cg — free to read (analysis, not Rockstar)
  - https://denvermobileappdeveloper.com/trends/il/grand-theft-auto-v-260618 — free to read (analysis; 75 km², quad-tree, predictor — **analysis claims, not Rockstar confirmations**)
  - https://www.denis-iakimenko.com/blog/level-streaming-keyhole-open-world/ — free to read (keyhole + LOD ladder + SLOD — excellent general streaming article)
  - https://vectree.io/pdf/c/rockstar-advanced-game-engine — free to read (RAGE knowledge map; analysis)

### 3.3 GTA VI — RUMOURS, PATENTS AND FAN NAMES (labelled as such)

- **"RAGE 9" is a FAN NAME. RUMOUR.** Rockstar has never used it or published a version number for the GTA VI engine. (GTA6Hype, Nov 2026, after release: "RAGE 9 is a fan name. GTA 6 runs on Rockstar's own RAGE engine… Rockstar has never given the Grand Theft Auto VI version a number.") Do not write "RAGE 9" in any Desert Storm doc as a fact.
- **Patent US20220092989A1 — "dynamically adaptive content streaming system" (2022, Take-Two).** **PATENT-INFERENCE, not a VI confirmation.** The patent describes predicting player movement from velocity + direction and preloading assets ahead of the player's path, with hardware-specific optimisations for AMD RDNA 2 including a direct-storage path bypassing the CPU. It does **not mention GTA VI**. Cited in several VI tech articles as *evidence of direction*, not proof.
- **Patent "System and method for game object and environment generation" (granted April 2021, Take-Two).** **PATENT-INFERENCE.** Describes building many different interiors from a small set of interchangeable parts tagged with words like "old", "rusty", "cheap". This is where the claim "70% of GTA 6's buildings can be entered" came from — **the patent contains no percentage and Rockstar has never given one** (GTA6Hype). Do not repeat the 70% figure.
- **Patent application "System and method for runtime retargeting" (filed Sept 2024).** **APPLICATION, not granted.** Adapting character animation to the world at runtime (e.g. feet landing correctly on each stair). Does not mention GTA VI.
- **Take-Two animation patent (88 pages, reported 2025–26):** automatically generating animations for characters of different height/weight/physique. **PATENT, not a shipped-feature confirmation.**
- **"600,000 procedural animations", "ray-marched neural networks for crowds", "mesh shaders for terrain/vegetation culling", "neural-network NPC behaviour"** — **RUMOUR / SPECULATIVE ANALYSIS** from third-party tech blogs (e.g. Denver Mobile App Developer, NiceDay). No Rockstar source. Do not cite as fact. The only Rockstar-adjacent AI statement found: Take-Two CEO Strauss Zelnick (Feb 2026, via GamesIndustry.biz, quoted by GTA6Hype): "Generative AI has zero part in what Rockstar Games is building" for GTA 6.
- **Frame rate / resolution for VI:** **UNCONFIRMED** as of the sources checked (sixstarintel, Nov 2026: "Frame-rate, resolution and a PC version remain unconfirmed"). Any "1440p/30fps" claim is **RUMOUR** unless Rockstar states it.
- **Sources (search-verified, UNVERIFIED-BY-DIRECT-OPEN):**
  - https://www.gta6hype.com/blog/rage9-vs-genie3-ai-future-gaming/ — free to read (best rumour-vs-fact separator found)
  - https://denvermobileappdeveloper.com/trends/se/grand-theft-auto-vi-260618 — free to read (**speculative analysis — label as such**)
  - https://www.youtube.com/watch?v=1IHcrMWp67U — "GTA 6's Secret Weapon Is a 20-Year-Old Engine" (YouTube, free to watch; video essay, not Rockstar)

### 3.4 GTA VI — what Desert Storm can actually copy

| RAGE / GTA technique | Copy as |
|---|---|
| Quad-tree / grid cells + predictor (2–3 s ahead) | Grid chunk streamer (§5); predict by player velocity, load the wedge ahead, not just a circle |
| LOD → SLOD clusters → resident silhouette layer | HLOD via visibility ranges (§6); keep a cheap whole-map silhouette / skyline mesh resident |
| Collision loads separately from visuals | Load collision (simple boxes/heightfield) first, visuals second per chunk |
| Keyhole streaming (sphere + travel wedge) | Two radii: near sphere (full detail) + far wedge in movement direction (HLOD only) |
| Euphoria-style procedural reactions | Do NOT try to clone Euphoria; use ragdoll + impulse on death/hits only (§9) |
| Procedural interiors from tagged parts | House interior kit: tagged prop sets (old/rusty/cheap) assembled per house — cheap, no patent needed |

---

## 4. World streaming in general — chunked, grid-based, HLOD (GDC + public sources)

### 4.1 The core idea (one paragraph)

No AAA open world fits in memory. Every engine splits the world into **cells/chunks** (usually a grid, 64–256 m per cell), keeps only the cells near the player (plus a look-ahead wedge) loaded at full detail, represents far cells by cheap proxies, and loads/unloads **asynchronously on background threads** so the render loop never stalls. The three budgets are: **memory** (what fits), **I/O** (how fast disk → RAM → VRAM), **time** (how far ahead you must load for the fastest traversal — plane/car vs foot). Faster traversal = bigger radius. Teleports/fast travel break the predictor and need preloading or a loading screen.

### 4.2 GDC Vault talks (free vs paid — check each)

- **"Streaming in Sunset Overdrive's Open World" — Insomniac Games, GDC 2015.** Postmortem of turning an indoor-shooter engine with airlock loading into one that streams entire city blocks while the player grinds at breakneck speed. "Painstaking iteration and a lot of trial and error." The canonical free streaming postmortem.
  - https://www.gdcvault.com/play/1022269/Streaming-in-Sunset-Overdrive-s — **GDC Vault; listed as free in Game Developer coverage — verify access on open**
- **"Terrain in Battlefield 3" — GDC (see §1.4).** Hierarchies for scalability + procedural virtual texture + flexible streaming for FPS *and* driving.
  - https://gdcvault.com/play/1016087/Terrain-in-Battlefield-3-A
- **"Procedural and Automation Techniques for Design and Production of Sunset Overdrive" — GDC 2015.** Much of Sunset City built procedurally: a few curves lay out streets, railroads, ocean; "in minutes, a new area with final assets is playable." Ground + city systems.
  - https://gdcvault.com/play/1022217/Procedural-and-Automation-Techniques-for — **GDC Vault; access to check**
- **"The Ultimate Trim: Texturing Techniques of Sunset Overdrive" — GDC 2015.** Trim-sheet texturing: one trim layout + normal-map structure let a small environment team build a huge open world fast, with low memory + good performance. Directly relevant to Desert Storm houses/interiors (one trim sheet per material family).
  - https://www.gdcvault.com/play/1022324/The-Ultimate-Trim-Texturing-Techniques — **GDC Vault; access to check**
- **"Transitioning from Linear to Open World Design with Sunset Overdrive" / "The Worlds of Sunset Overdrive" (Liz England, Level Design in a Day, GDC 2015)** — design-side companion to the streaming talk (workflow, overlapping systems). Cited via Human Head's GDC picks.
  - https://humanhead.com/human-heads-gdc-vault-picks/ — free to read (link round-up)
- **GDC Vault access rule of thumb:** free users get ~30% of content from the last 2 years; older talks (2015–2017) are frequently free. Anything that asks for a Vault subscription is **account-locked / paid** — flagged in the table as such. Never pay for a Vault subscription without approval.

### 4.3 Non-GDC public streaming references

- **Unreal World Partition deep dive (StraySpark):** grid streaming cells; streaming source (player camera) → required cells → async load → spawn → old cells unload + memory freed. Loading range ≥2× cell size. Data Layers for gameplay-driven sets. HLOD layers 0/1/2 (see §6).
  - https://www.strayspark.studio/blog/ue5-world-partition-deep-dive-streaming-hlod — free to read
- **UE5 World Partition setup (UnrealPilot):** cell sizes — small world 128 m, medium 256 m, large 512 m; streaming sources; HLOD build step.
  - https://www.unrealpilot.com/blog/ue5-world-partition/ — free to read
- **World Partition + PCG (Irurueta):** verified against UE 5.8 docs (Nov 2026); runtime grid + One File Per Actor + Data Layers + HLOD; World Composition deprecated, will be removed.
  - https://www.irurueta.com/graphics-games/unreal-engine/world-partition-and-pcg.html — free to read
- **"Level Streaming Like GTA — The Keyhole, The LOD Ladder, and Why Open Worlds Hitch" (Denis Iakimenko):** the best single general article found — three budgets, cell definition (64–256 m, holding static geometry + collision + nav + audio), keyhole shape, LOD ladder, where hitches come from (I/O vs scheduling), engine comparison table (UE5 / Unity / RAGE).
  - https://www.denis-iakimenko.com/blog/level-streaming-keyhole-open-world/ — **free to read — read this first**
- **Open-world design (Zach Simms):** streaming/LOD/floating-point/saves table; triangle rule (Breath of the Wild, CEDEC 2017); Godot 4.7 notes; references to developers' own talks.
  - https://www.zachsimms.com/game-dev/design/open-world/ — free to read

### 4.4 Godot equivalent — chunked streaming (free, built-in)

- **No addon needed for the core:** `ResourceLoader.load_threaded_request(path)` + `load_threaded_get_status(path, progress)` + `load_threaded_get(path)` — background-thread loading; poll per frame, never block. Instantiate on the main thread with `call_deferred`. This is the documented Godot pattern.
  - https://docs.godotengine.org/en/4.4/tutorials/io/background_loading.html — **official docs, free**
  - https://docs.godotengine.org/en/4.0/classes/class_resourceloader.html — class reference (4.0; API unchanged in 4.7 for these methods)
- **Pattern for Desert Storm (spec, not code):** chunk size **100 m** (matches Dust Valley 400 m today; scale to 128 m if the map grows); render/load radius **2 chunks** on foot, **3–4 in a vehicle** (keyhole: +1 chunk wedge in velocity direction); one `PackedScene` per chunk (terrain patch + props + houses + collision); persistent-state dictionary keyed by chunk id (what was looted/destroyed stays destroyed when the chunk reloads — delta saves, §4.3 Zach Simms table); disable physics/AI for chunks >2 away; pool common objects; time-slice instantiation (max N nodes per frame).
- **Floating origin:** beyond ~5,000 m from origin, 32-bit floats jitter. Desert Storm's map is 400 m today — not a problem yet. If WorldForge grows the map past ~2 km, add origin shifting (shift world so player stays near 0,0) — see the open-world skill summary in search results (godot-genre-open-world) for the pattern; do not build it now.
- **Community reference (not an addon to install):** the "godot-genre-open-world" skill description summarises the same pattern (world_streamer.gd + async_chunk_loader.gd, threaded ResourceLoader, call_deferred, VisibilityRange HLOD, floating origin). Treat as a design reference only.
  - https://www.skillleaderboard.com/skill/thedivergentai/godot-genre-open-world-86510b253854 — free to read (skill listing)

---

## 5. LOD systems — mesh LOD, HLOD, texture / mip streaming

### 5.1 Mesh LOD (per-object)

- **AAA rule:** every mesh ships at 2–4 detail levels; the engine picks by screen-space size / distance. MW 2019: 5× geometry *because* culling + LOD made it affordable. GTA: LOD → SLOD → silhouette.
- **Godot (built-in, free, MIT engine):** automatic mesh LOD generation on import for glTF/.blend/Collada/FBX using the **meshoptimizer** library; switching by screen-space size (point of bounding box closest to camera + pixels of error). Tune via **Rendering → Mesh LOD → LOD Change → Threshold Pixels** (default 1 px, perceptually lossless) and per-node **LOD Bias**. Works for MeshInstance3D, MultiMeshInstance3D, GPUParticles3D/CPUParticles3D. **Does NOT auto-generate for OBJ** unless imported as Scene. Can break skinned meshes — disable per-mesh in Import dock if so. Compare with **Disable Mesh LOD** debug draw mode.
  - https://docs.godotengine.org/en/4.3/tutorials/3d/mesh_lod.html — **official docs, free**
  - https://gist.github.com/Calinou/49aefe52ce8f67ffa3f743932123d14f — Godot 4.0 changelog excerpt (LOD feature list; free to read)
- **Desert Storm numbers (starting point, tune on device):** LOD0 0–30 m, LOD1 30–70 m, LOD2 70–150 m, culled >150 m for trees/props; houses LOD0 0–80 m, LOD1 80–200 m, HLOD beyond. FoliMesh's forest guide gives the same bands with triangle budgets (tree LOD0 ~14,490 tris, LOD1 ~3,984, LOD2 ~1,154) — use as a budgeting example, not a target for a phone (halve it for mobile).
  - https://folimesh.com/blog/godot-forest-performance — free to read

### 5.2 HLOD — Hierarchical LOD (per-group)

- **AAA definition (UE5, the clearest public spec):** HLOD merges many static meshes in a cell into **one simplified proxy mesh + atlas texture**. Layers: LOD0 full detail (near) → HLOD Layer 0 merged meshes, simplified materials (medium) → Layer 1 aggressive simplification, 10–20% triangle count, single atlas (far) → Layer 2 impostors/billboards, single quads (very far). No collision on HLOD layers. Built offline per grid level; cell size 2–4× (L0), 8–16× (L1) the runtime cell.
  - https://www.strayspark.studio/blog/ue5-world-partition-deep-dive-streaming-hlod — free to read
  - https://www.unrealpilot.com/blog/ue5-world-partition/ — free to read
- **Godot equivalent (built-in, free):** **Visibility ranges (HLOD)** on every GeometryInstance3D — `visibility_range_begin` / `visibility_range_end` (distance band, measured to centre of bounding box), `visibility_range_begin_margin` / `end_margin` (hysteresis buffer against flicker), `visibility_range_fade_mode` (Disabled = fastest; Self/Dependencies = alpha fade but forces transparent rendering — avoid on mobile). Docs: "If you need to manually configure LOD with artist-created meshes, use Visibility ranges (HLOD) instead of automatic mesh LOD."
  - https://docs.godotengine.org/en/4.3/tutorials/3d/mesh_lod.html — official docs (same page as §5.1)
  - https://mint.gg/guides/glb-lod-in-godot — free to read; worked example with 4 GLB levels (4,096 / 2,048 / 1,024 / 828 tris) and distance bands 0–6 / 6–12 / 12–24 / 24+ m, verified on Godot 4.7.2
- **Desert Storm HLOD recipe:** per chunk, bake/assemble one merged low-poly mesh for the chunk's houses+rocks (Blender: join + decimate, or Godot: one MeshInstance3D with a merged ArrayMesh), assign it `visibility_range_begin` = full-detail end distance, `end` = silhouette distance; beyond that, only the terrain + skyline silhouette mesh remains. **Do not hand-place HLODs per house** — one per chunk.

### 5.3 Texture streaming / mip streaming

- **AAA:** virtualised textures / procedural virtual textures (Frostbite BF3 — cache intermediates in a procedural virtual texture; throttle work without quality loss); tile-based streaming (CoD MW — hybrid tile-based streaming); GTA V — mipmaps generated on the fly (analysis claim). The unit is a **mip level of a tile**, loaded on demand by render feedback, not by distance guess.
- **Godot (built-in, experimental, free):** **Texture streaming** — keeps only the mipmap levels a texture actually needs in VRAM, loads/unloads the rest at runtime. Driven by **feedback from rendering itself** (fragment shader computes the mip level the material needs, writes to a feedback buffer; an I/O thread reads required mips from the imported `.stex` file). Works for **3D only**, requires **Forward+ or Mobile** renderer (no effect on Compatibility, which warns at startup). Enable **Rendering → Textures → Streaming → Enabled** (restart required), import textures with the **Texture2D Streamed** importer (produces `.stex`, per-mip readable; `StreamedTexture2D`). Per-texture Min/Max LOD Override available. **Experimental — project settings, import options and API may change.**
  - https://docs.godotengine.org/en/latest/tutorials/rendering/texture_streaming.html — **official docs, free**
- **Godot texture import (the non-streamed baseline, free):** VRAM compression — S3TC/BPTC on desktop, **ETC2/ASTC on mobile** (ASTC = high quality on mobile; ETC2 = fast default); mipmaps generate on import (+33% memory, recommended in 3D); normal maps use RGTC; Basis Universal for smallest disk size (3D only).
  - https://docs.godotengine.org/en/4.2/classes/class_resourceimportertexture.html — official class ref, free
  - https://slicker.me/godot/mobile-optimization.html — free to read (mobile texture guide: ASTC, cap 1024² props / 2048² hero, power-of-two)
- **Desert Storm rule:** enable mipmaps on every 3D texture; VRAM Compressed + ASTC on Android; cap terrain textures 2048², props 1024²; enable Godot texture streaming **only after** the Mobile renderer is proven stable — it is experimental, test on the Redmi 13C before relying on it.

---

## 6. Culling — frustum, occlusion, distance (how AAA does it; Godot equivalents)

### 6.1 The three culls, in order

1. **Frustum culling** — drop anything outside the camera's view volume. Every engine does it; Godot does it automatically per GeometryInstance3D (AABB vs frustum). Cost: zero authoring. Limit: it cannot help with what is *inside* the frustum but hidden.
2. **Occlusion culling** — drop what is inside the frustum but hidden behind solid geometry (a building, a dune, a wall). This is where AAA wins in cities/interiors. MW 2019's "advanced culling algorithm" enabling 5× geometry is largely this + frustum + LOD working together.
3. **Distance culling** — drop small things beyond a distance where they are sub-pixel (visibility_range_end / LOD cull). Cheapest, most reliable on open terrain where occlusion is weak.

### 6.2 How AAA does occlusion (public sources)

- **Precomputed / baked occluders + PVS (Potentially Visible Set):** level is baked into cells; each cell stores what can be seen from it. Best indoors / dense cities; weak on open terrain (Zach Simms table: "occlusion culling — works best indoors and in dense cities; weak on open terrain").
- **Raster-based / software occlusion (modern):** render occluders to a low-res depth buffer on CPU, test occludee AABBs against it. This is what Godot does (below).
- **Design for occlusion:** "you may have to adapt your level design to add more occlusion opportunities — add more walls to prevent the player from seeing too far" (Godot 3.x optimisation doc, still true). In Desert Storm terms: **house clusters, dunes and rock ridges are occluders** — a flat open 400 m map has almost no occlusion; a town with walls does.
  - https://docs.godotengine.org/en/3.6/tutorials/performance/optimizing_3d_performance.html — official docs (older, but the culling/occlusion reasoning is still cited)

### 6.3 Godot occlusion culling (built-in, free)

- **How it works:** rasterises occluder geometry to a low-resolution buffer on the **CPU using Embree** (software raytracing lib); tests each occludee's AABB — the AABB must be **fully occluded** to be culled, so smaller objects cull better than large ones.
- **Setup:** (1) enable **Rendering → Occlusion Culling → Use Occlusion Culling**; (2) add an **OccluderInstance3D** and click **Bake Occluders** (recommended) — bakes a simplified Occluder3D from MeshInstance3D nodes; or place occluders manually (Box/Sphere/Quad/Polygon/Array Occluder3D). **Baking limitation:** only MeshInstance3D is baked; **MultiMeshInstance3D, GPUParticles3D, CPUParticles3D and CSG are NOT baked** (CSG from 4.4 if converted to MeshInstance3D first) — for those, create manual occluder shapes roughly matching the geometry. Any GeometryInstance3D can be an *occludee*. Exclude dynamic objects from baking via Bake → Cull Mask.
  - https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html — **official docs, free**
  - https://forum.godotengine.org/t/using-occluderinstance3d-with-multimeshinstance3d/42698 — free to read (MultiMesh + occlusion: the MultiMesh as a whole can be occluded by its overall bounding box, but not per-instance)
- **Desert Storm rule:** bake occluders **per house cluster / town chunk** (walls + large houses as occluders); do not expect occlusion to help on open dunes — there, distance culling + LOD do the work. Verify with the occlusion debug view; misplaced occluders pop visible geometry out.

### 6.4 Distance culling + notifiers (built-in, free)

- `visibility_range_end` on any GeometryInstance3D (see §5.2); `VisibleOnScreenNotifier3D` to stop off-screen enemies/particles processing; keep camera `far` reasonable (do not set far = 10,000 for a 400 m map).

---

## 7. Instancing — GPU instancing / MultiMesh (AAA equivalents)

### 7.1 What AAA does

- **GPU instancing:** one draw call draws thousands of copies of one mesh (grass, trees, rocks, crowds, debris) with per-instance transforms (and optionally per-instance colour/data). Every AAA engine does this; it is the only way crowds / forests / dune grass are affordable. MW 2019's 8M-triangle crowd scene depends on it plus culling.
- **The catch (universal, including Godot):** instanced copies share one LOD and are culled as a group, not individually.

### 7.2 Godot MultiMesh (built-in, free, MIT engine)

- **MultiMeshInstance3D / MultiMesh:** "a single draw primitive that can draw up to millions of objects in one go… extremely efficient because it uses the GPU hardware." One draw call per MultiMesh. `visible_instance_count` lets you vary how many are drawn. Per-instance data via `INSTANCE_ID` / `INSTANCE_CUSTOM` in shaders (e.g. animate thousands of fish/grass).
  - https://docs.godotengine.org/en/4.3/tutorials/performance/using_multimesh.html — **official docs, free**
- **The catch, stated in the docs:** "there is no screen or frustum culling possible for individual instances… millions of objects will be always or never drawn, depending on the visibility of the whole MultiMesh." **Workaround (docs + FoliMesh): create several MultiMeshes for different areas of the world** — i.e. **one MultiMesh per chunk per LOD level**, each with its own visibility range. One MultiMesh for the whole level = no per-tree LOD, no culling (Godot issue #76436, maintainer-confirmed).
  - https://folimesh.com/blog/godot-forest-performance — free to read (chunked MultiMesh + visibility ranges, with code)
- **Terrain3D's instancer** uses MultiMesh for foliage and works with any imported mesh (glTF/GLB) — see §8 / §10.
- **Desert Storm rule:** trees / rocks / grass / dune shrubs / debris piles → **chunked MultiMesh** (chunk = 32–100 m, one MultiMesh per LOD per chunk). Never one global MultiMesh. Never one MeshInstance3D per tree (that is the current cubes problem at scale: N nodes = N draw calls).

## 8. Destruction at scale — Frostbite's signature, and the free Godot equivalents

### 8.1 Frostbite destruction — public tech summary (see §1.3 for detail)

- **Lineage:** Destruction 1.0 (Bad Company, 2008) → 2.0 (Bad Company 2, ~90% destructible, whole-building collapse) → Frostbite 2 (BF3, 7-storey annihilation, terrain craters) → BF2042 → BF6 Tactical Destruction (part-based + persistent debris + health-transition states + integrated physics impulses).
- **The three ideas to copy:** (1) **authored break-points, not voxel simulation** — a wall breaks where it was designed to break, the same way every match; (2) **persistence** — rubble stays and reshapes the map; (3) **debris as gameplay** — debris falls realistically, damages players beneath, becomes cover.
- **What NOT to copy:** true real-time voxel / finite-element building collapse. No public Frostbite source describes it, DF says BF6 does not do it, and it is not feasible on a phone in Godot (see §9).

### 8.2 Free Godot destruction addons (verified repos + licences)

All of these are **free, MIT unless stated**, GDScript (no .NET needed) except where noted. **None was downloaded into the project for this research** — URLs + specs only, per the brief.

| Addon | What it does | Godot | Licence | URL (search-verified, UNVERIFIED-BY-DIRECT-OPEN) |
|---|---|---|---|---|
| **VoronoiShatter** (robertvaradan) | Procedurally fractures 3D meshes with Voronoi tessellation — editor + runtime API; generates RigidBody3D fragments from fractures; convex + concave meshes; seamless Voronoi geometry/materials; C# adapter classes. **Best first choice for Desert Storm walls/houses.** | 4.6 (Asset Library), GDScript native | **MIT** (GitHub API + Asset Library listing) | https://github.com/robertvaradan/voronoishatter |
| **Godot Destruction Plugin** (Jummit) | Replaces an intact mesh with a **pre-broken ("segmented") version** at destruction time; each fragment becomes a RigidBody. Does **not** fracture meshes itself — supply fragments from Blender cell fracture. Pure GDScript. Last release v7.2 (2024-06-23); "only tested in very small scenes" per README. Godot 4: install from GitHub releases, not Asset Library (Asset Library is the Godot 3 version). | 4.2+ | **MIT** | https://github.com/Jummit/godot-destruction-plugin |
| **Destructibles CSharp** (ZachAR3) | Runtime mesh fracture, pre-baked shards, physics debris, partial cuts, destructible 3D objects; `Destroy`/`Hit` from GDScript, signals on completion/failure. **C# / .NET only — Desert Storm is GDScript, so this is a fallback, not first choice.** Targets 4.6+ / .NET 8. Runtime fracture has mesh-snapshot / hull / upload costs, esp. on large assets. | 4.6+ .NET | **MIT** (per RepoRank listing) | http://reporank.net/en/repo/zachar3-destructibles-csharp.html — listing page; GitHub repo name as given there is ZachAR3/Destructibles-CSharp (GitHub URL not in search Full-URL list — open via the listing, do not guess) |
| **Breakable Glass Custom** (Stand43) | Procedural glass fracture extending CSGPolygon3D; radial fracture pattern from impact point; editor preview; physics layer swap on break. Windows/glass only. | 4.x (4.3 and lower need a small `@export_tool_button` fix) | Licence **not stated in search snippet — CHECK the repo LICENSE file before use** | https://github.com/Stand43/godot_breakable_glass_custom |
| **Godot Polygon 2D Fracture** (SoloByte) | 2D only — Delaunay + cut-line fracturing for Polygon2D. **Not for Desert Storm 3D**; listed so nobody mistakes it for a 3D solution. | 3 & 4 (4.2+) | Licence **not stated in snippet — check repo** | https://github.com/SoloByte/godot-polygon2d-fracture — URL as quoted in the AllGodot article snippet (search-verified via snippet, UNVERIFIED-BY-DIRECT-OPEN) |

- **Asset Library entries (for install path, free):**
  - VoronoiShatter — https://www.godotengine.org/asset-library/asset/3918 (Asset Library page; MIT, 3D Tools, 4.6)
  - Terrain3D — https://godotassetlibrary.com/asset/9w8fzH/terrain3d (mirror listing; MIT)
- **PAID — flagged, do not buy without approval:**
  - **ShatterKit — Runtime Destruction Suite for Godot 4** (Indie Dev William / Rippax Labs) — **$19.99 on itch.io**. Seeded Voronoi fracture, progressive damage, structural collapse, full VFX layer; pure GDScript, Godot 4.7+, no dependencies; `destructible.take_hit(point, direction, energy)` → dust → dents → carved holes → full shatter, capped shards as exact convex hulls; in-engine baker + Blender Cell Fracture bridge. "Use in unlimited commercial projects, no royalties; if discontinued, last version relicenses to MIT." The most complete Godot destruction product found — but **paid**, so VoronoiShatter (free) is the integrate-first choice and ShatterKit is the buy-if-free-fails fallback.
  - https://indiedevwilliam.itch.io/shatterkit — **PAID $19.99**

### 8.3 The Blender half of the pipeline (free, already in the project workflow)

- **Blender Cell Fracture** (built into Blender: Object → Quick Effects → Cell Fracture, or the Cell Fracture addon) — fracture a wall/house mesh in Blender, export **two** versions (intact + segmented), import both to Godot, swap on destruction (Jummit plugin pattern). This is the standard free pipeline and the one the Jummit README prescribes.
- **VoronoiShatter** removes the Blender step for simple meshes (fracture at runtime in Godot) — prefer it for walls/crates/barrels; keep Blender pre-fracture for hero houses where the break pattern must be art-directed (same hole every match = BF6 Tactical Destruction).
- **Debris budget (phone rule):** cap live RigidBody debris per explosion (e.g. 12–20 shards, rest as non-physics visual debris that fades); debris that has settled → freeze (`freeze = true` / sleep) and after N seconds convert to a static rubble mesh; never leave 100 live RigidBodies in a chunk.

### 8.4 Destruction recipe for Desert Storm (spec)

1. Every destructible gets **health + 3 states** (intact / cracked / destroyed) — the Frostbite health-transition idea, in GDScript.
2. Walls: VoronoiShatter at runtime (cheap meshes) OR pre-fractured swap (hero walls).
3. Houses: pre-fractured in Blender; collapse = swap intact house → rubble pile (merged low-poly mesh) + 8–15 RigidBody shards + dust GPUParticles3D; rubble pile **stays** and is walkable cover (static collision).
4. Terrain deformation: **do not deform the heightfield at runtime on mobile.** Fake it: crater decal + darkened Terrain3D paint layer + a shallow crater mesh placed on top. (Frostbite deforms real terrain; Godot Terrain3D can sculpt in-editor, but runtime heightfield edits + collision rebuild per explosion will hitch a phone.)
5. Vehicles: already have destruction in the project — keep the same health-state pattern so all destructibles behave consistently.

---

## 9. Honest limits — what Godot 4.7 on a Redmi 13C cannot do like BF6 / CoD MW / GTA VI

Read this before anyone promises parity. These limits were already noted in the project's memory (physics/cloth) and are restated here for world tech:

- **No true voxel / finite-element destruction.** BF6 itself does not do it (DF: pre-defined assets + modular deconstruction). Godot free addons do Voronoi fracture of individual meshes — that is the ceiling. Do not promise "blow up any building anywhere."
- **No 75 km² map on a phone.** GTA V's map is ~75 km² on consoles with 8 GB+ RAM and SSD streaming. Desert Storm's map is 400 m today. A realistic phone target is **1–2 km²** with chunked streaming, aggressive HLOD and distance culling — grow only with profiling on the actual Redmi 13C.
- **No 8M-triangle crowd scenes.** MW 2019 did that on PS4 Pro with a custom culling + GPU geometry pipeline. On mobile, budget **~200–400k triangles visible per frame** as a starting point and profile; use MultiMesh + LOD to stay inside it.
- **Volumetric lighting is expensive on mobile.** CoD's "every light is volumetric" is a desktop/console technique. On Godot Mobile renderer use: fog, light shafts via cheap billboards, baked lightmaps / LightmapGI where possible, and Godot's volumetric fog **sparingly** (test the frame cost; it is a Forward+/Mobile feature with a real GPU cost).
- **Godot texture streaming is experimental.** It may change API/behaviour; test before depending on it (§5.3).
- **MultiMesh has no per-instance culling/LOD.** Chunk it (§7) or pay the cost.
- **Occlusion culling is CPU (Embree) + AABB-must-be-fully-occluded.** It helps in towns/interiors, not on open dunes. Do not expect it to save a flat desert map.
- **GDExtension addons (Terrain3D) need Android export testing.** Terrain3D is C++ GDExtension — it ships prebuilt binaries for Android, but **verify the Android export actually loads it** before building the map on it. Have a fallback: Godot's built-in heightfield terrain (PlaneMesh + shader displacement) if Terrain3D fails on device.
- **Frostbite / IW / RAGE are proprietary, closed engines with 100+ engineer teams and $400M budgets (BF6).** Godot is free and MIT — the gap is team size and budget, not willingness. The correct goal is **the same techniques at phone scale**, not the same fidelity.

---

## 10. FINAL TABLE — AAA technique → free Godot equivalent

**Verification key:** every URL below is **search-verified** (returned verbatim by search with a matching snippet) and **UNVERIFIED-BY-DIRECT-OPEN** (browser_open returned upstream 429 in this session; do not treat as opened). No URL was guessed. Re-open each link and re-check the licence on the repo before integrating. **Paid / account-locked rows are flagged in bold.**

| AAA technique | Game(s) | Free Godot equivalent | URL | Licence |
|---|---|---|---|---|
| Part-based destruction, persistent debris, health-transition states | BF6 (Frostbite) | VoronoiShatter — runtime Voronoi fracture, RigidBody shards | https://github.com/robertvaradan/voronoishatter | MIT |
| Part-based destruction (pre-fractured swap) | BF6 (Frostbite) | Godot Destruction Plugin (Jummit) + Blender Cell Fracture (built into Blender) | https://github.com/Jummit/godot-destruction-plugin | MIT |
| Runtime destruction suite (fallback if free fails) | BF6 | **⚠️ PAID — ShatterKit, $19.99, itch.io — do NOT buy without approval** | https://indiedevwilliam.itch.io/shatterkit | **Paid licence (unlimited commercial, no royalties; MIT if discontinued)** |
| Runtime mesh fracture (C# projects only) | BF6 | Destructibles CSharp — via listing page (open listing to reach GitHub) | http://reporank.net/en/repo/zachar3-destructibles-csharp.html | MIT (per listing) |
| Glass fracture | BF6 / general | Breakable Glass Custom (CSGPolygon3D, radial fracture) — **check LICENSE file first** | https://github.com/Stand43/godot_breakable_glass_custom | **Unconfirmed — check repo** |
| Terrain: procedural shader splatting, GPU layer compositing, virtual texture | BF6 / BF3 (Frostbite) | **Terrain3D** — clipmap terrain, C++ GDExtension, 64 m–65.5 km, 32 textures, 10 LODs, foliage instancing, sculpting/holes/painting, heightmap import | https://github.com/TokisanGames/Terrain3D | MIT |
| Terrain: hierarchical, scalable, streaming (FPS + driving) | BF3 (Frostbite) | Terrain3D clipmap LOD (above) + chunked streaming (§5) | https://gdcvault.com/play/1016087/Terrain-in-Battlefield-3-A | **GDC Vault — access to check (older talks often free)** |
| Terrain tools: procedural framework, data layers, object scattering | BF2042 / BF6 (Frostbite) | Terrain3D + **ProtonScatter** (procedural placement, modifier stack, MIT) | https://github.com/HungryProton/scatter | MIT |
| Terrain texturing paper (splatting) | Frostbite (SIGGRAPH 2007) | Terrain3D painted layers + detail maps (same principle) | https://media.contentapi.ea.com/content/dam/eacom/frostbite/files/chapter5-andersson-terrain-rendering-in-frostbite.pdf | **Free PDF** |
| Photogrammetry (scan real materials, PBR) | CoD MW 2019 (IW engine) | Phone photos → PBR textures; Poly Haven CC0 sets (see open-source-assets.md); Godot StandardMaterial3D | https://blog.activision.com/ca/en/call-of-duty/2019-06/Initial-Intel-How-Photogrammetry-is-Helping-to-Shape-Call-of-Duty-Modern-Warfare-into-a-new-high-watermark-for-graphics-in-gaming | Article free to read |
| PBR material system, consistent fidelity | CoD MW 2019 | StandardMaterial3D (built-in); one roughness/metallic convention | https://blog.activision.com/call-of-duty/2019-06/Initial-Intel-Call-of-Duty-Modern-Warfares-game-engine-is-put-through-its-paces | Article free to read |
| Hybrid tile-based streaming | CoD MW 2019 / MWII (IW 8.0) | Chunked streaming: ResourceLoader threaded loading + grid chunks (§4.4) | https://docs.godotengine.org/en/4.4/tutorials/io/background_loading.html | **MIT (Godot engine/docs)** |
| Volumetric lighting (every light volumetric) | CoD MW 2019 | WorldEnvironment + fog; volumetric fog sparingly on Mobile renderer (test cost — §9) | https://www.playstationlifestyle.net/2019/06/04/digital-foundry-call-of-duty-modern-warfare-trailer-analysis | Article free to read |
| Advanced culling → 5× geometry | CoD MW 2019 | Frustum (built-in) + OccluderInstance3D + distance culling (§6) | https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html | **MIT (Godot)** |
| World streaming: quad-tree cells + 2–3 s predictor + async worker threads | GTA V / VI (RAGE) | Grid chunk streamer + velocity predictor + threaded ResourceLoader (§4.4, §3.4) | https://www.denis-iakimenko.com/blog/level-streaming-keyhole-open-world/ | Article free to read |
| LOD ladder: LOD → SLOD clusters → resident silhouette | GTA V / VI (RAGE) | Visibility-range HLOD per chunk + resident skyline mesh (§5.2) | https://docs.godotengine.org/en/4.3/tutorials/3d/mesh_lod.html | **MIT (Godot)** |
| Keyhole streaming (sphere + travel wedge) | GTA (RAGE) / UE5 | Two-radius streamer: near sphere + velocity wedge (§3.4) | https://www.denis-iakimenko.com/blog/level-streaming-keyhole-open-world/ | Article free to read |
| Open-world streaming postmortem (city blocks at speed) | Sunset Overdrive (Insomniac, GDC 2015) | Same chunk-streamer pattern (§4.4) | https://www.gdcvault.com/play/1022269/Streaming-in-Sunset-Overdrive-s | **GDC Vault — access to check** |
| World Partition: grid cells, loading range ≥2× cell, Data Layers, HLOD | UE5 (reference impl. of the same ideas) | Grid chunk streamer + Data-Layer-style groups + visibility-range HLOD | https://www.strayspark.studio/blog/ue5-world-partition-deep-dive-streaming-hlod | Article free to read |
| HLOD: merged proxy mesh + atlas, layers 0/1/2, no collision | UE5 / GTA SLOD | Visibility ranges (GeometryInstance3D.begin/end/margin/fade) + merged chunk mesh (§5.2) | https://mint.gg/guides/glb-lod-in-godot | Article free to read |
| Mesh LOD (auto, meshoptimizer, screen-size switching) | All AAA | Built-in auto mesh LOD on glTF import (meshoptimizer) | https://docs.godotengine.org/en/4.3/tutorials/3d/mesh_lod.html | **MIT (Godot)** |
| Texture / mip streaming (virtual texture, per-mip on demand) | Frostbite / CoD / GTA | **Texture streaming (experimental)** — StreamedTexture2D / .stex, render-feedback driven | https://docs.godotengine.org/en/latest/tutorials/rendering/texture_streaming.html | **MIT (Godot)** |
| Texture compression + mipmaps (ASTC/ETC2 mobile) | All AAA | ResourceImporterTexture: VRAM Compressed, ASTC mobile, mipmaps generate | https://docs.godotengine.org/en/4.2/classes/class_resourceimportertexture.html | **MIT (Godot)** |
| Occlusion culling (baked occluders, CPU raster, Embree) | All AAA | OccluderInstance3D + Bake Occluders (§6.3) | https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html | **MIT (Godot)** |
| Frustum culling (automatic) | All AAA | Built-in per GeometryInstance3D | https://docs.godotengine.org/en/4.3/tutorials/performance/using_multimesh.html | **MIT (Godot)** |
| GPU instancing (crowds, forests, grass, debris) | All AAA | **MultiMeshInstance3D / MultiMesh** — chunked per LOD (§7) | https://docs.godotengine.org/en/4.3/tutorials/performance/using_multimesh.html | **MIT (Godot)** |
| Chunked MultiMesh + LOD + culling (worked example) | All AAA | FoliMesh forest guide (pattern, not an addon) | https://folimesh.com/blog/godot-forest-performance | Article free to read |
| Procedural placement / scattering (terrain layers, object scatter) | Frostbite terrain tools | **ProtonScatter** — modifier-stack scattering | https://github.com/HungryProton/scatter | MIT |
| Trim-sheet texturing (small team, huge world) | Sunset Overdrive (GDC 2015) | Trim sheets / texture atlases in StandardMaterial3D (technique, no addon) | https://www.gdcvault.com/play/1022324/The-Ultimate-Trim-Texturing-Techniques | **GDC Vault — access to check** |
| Procedural city/world from curves (streets, rails, ocean in minutes) | Sunset Overdrive (GDC 2015) | WorldForge parametric generation (project's own system) + ProtonScatter | https://gdcvault.com/play/1022217/Procedural-and-Automation-Techniques-for | **GDC Vault — access to check** |
| Destruction — BF6 primary source (design + tech) | BF6 (Frostbite) | — (source article; implement via VoronoiShatter / Jummit above) | https://www.ea.com/news/how-battlefield-6-redefined-destruction | Article free to read |
| Frostbite engine fit + raised hardware floor | BF6 (Frostbite) | — (source interview; mobile target = raise the floor, §1.6) | https://www.tweaktown.com/news/107400/battlefield-6s-technical-director-tells-us-why-frostbite-is-the-perfect-engine-for-the-game/index.html | Article free to read |
| Digital Foundry BF6 console verdict | BF6 | — (performance targets: 60 fps, dynamic res, FSR) | https://www.purexbox.com/news/2025/10/digital-foundry-delivers-its-verdict-on-the-xbox-versions-of-battlefield-6 | Article free to read |
| GTA VI — official (setting, leads, date, trailers) | GTA VI (RAGE) | — (confirmed facts only, §3.1) | https://www.rockstargames.com/VI/launch-trailer | **Official, free** |
| GTA VI — rumour vs fact separator ("RAGE 9" is fan-made; 70% interiors false; no PC date) | GTA VI (RAGE) | — (read before citing any VI claim) | https://www.gta6hype.com/blog/rage9-vs-genie3-ai-future-gaming/ | Article free to read |
| RAGE streaming / engine history | GTA V / RDR2 (RAGE) | — (analysis, not Rockstar) | https://dev.to/wlz/why-gta-bet-on-rage-the-proprietary-streaming-engine-behind-a-230-million-copy-crime-empire-55cg | Article free to read |
| Battlefield Portal powered by Godot | BF6 Portal | — (precedent: EA trusts Godot for a BF editor) | https://en.wikipedia.org/wiki/Battlefield_6 | Free to read |

---

## 11. Integrate-first top 10 (for the Phase 3 coordinator)

1. **Terrain3D (MIT)** — replace the flat sand plane. Clipmap LOD + painted layers. Verify Android export first.
2. **VoronoiShatter (MIT)** — walls/crates/barrels destruction; runtime fracture, no Blender step for simple meshes.
3. **Chunked streamer (built-in, no addon)** — 100 m chunks, threaded ResourceLoader, velocity-wedge look-ahead, delta/persistent state per chunk.
4. **Chunked MultiMesh (built-in)** — trees/rocks/grass/debris, one MultiMesh per chunk per LOD. Never one global MultiMesh, never one node per tree.
5. **Visibility-range HLOD (built-in)** — one merged proxy per chunk + resident skyline/silhouette mesh.
6. **Auto mesh LOD (built-in, meshoptimizer)** — on for all glTF imports; Threshold Pixels 1 px default; disable per-mesh if skinned meshes break.
7. **Occlusion culling (built-in)** — bake per town chunk; open dunes rely on distance culling instead.
8. **Texture pipeline (built-in)** — mipmaps on, VRAM Compressed + ASTC on Android, 1024² props / 2048² terrain cap; texture streaming only after Mobile-renderer testing (experimental).
9. **ProtonScatter (MIT)** — dress terrain (rocks, shrubs, props) procedurally instead of hand-placing.
10. **Photogrammetry-lite (technique, no addon)** — phone photos of real sand/rock/concrete → PBR textures; Poly Haven CC0 sand sets as the base. No more flat-colour sand.

## 12. Sources not used / rejected

- **ShatterKit ($19.99)** — best Godot destruction product found, but paid; listed as fallback only.
- **Destructibles CSharp** — MIT but C#/.NET only; Desert Storm is GDScript.
- **Godot Polygon 2D Fracture** — 2D only; not applicable to a 3D battle royale.
- **"RAGE 9", "70% enterable buildings", "600k animations", "1440p/30fps VI", "mesh-shader crowds"** — rumour/speculation; excluded from facts, labelled in §3.3.
- **ResHax / BF6 model-extraction tools** (reshax.com leaderboard) — seen in search results; **rejected**: extracting BF6 models/maps is not a lawful source of assets for Desert Storm. Original / CC0 / MIT assets only.
- **Instagram Reels / TikTok-style explainers** on streaming — seen in search; not cited as sources (no verifiable text, no licence, no depth). The written articles above cover the same ideas with citable text.

*— End of R2-E report. No game files edited. Nothing downloaded. All URLs search-verified, UNVERIFIED-BY-DIRECT-OPEN (browser_open 429 in this session) — re-open links and re-check licences before integrating. —*
