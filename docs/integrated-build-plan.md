## U1 TOP 10 — READ + DISPATCHED (2026-12-02 21:40 EET)
research-reference/ue5-unity-tech.md — 53,668 bytes, 365 lines,
read in full by the coordinator. USER PAYMENT COMMITMENT
(recorded): use all technologies — licenses will not harm anyone;
terms say after $1M revenue payment is due and the team/company
WILL pay when revenue reaches $1M (global partnerships). No asset
skipped on license grounds unless its own current license text
forbids it — then show the exact text.
Top 10 (ranked) + owner + proof gate:
#1 Megascans (Fab Standard) — PBR surfaces/rocks/props — INT2
  (glTF straight from Fab into Godot 4.7, no UE editor; start:
  desert sand, rocks, cliffs, dry bushes, mud-brick walls,
  interior props; proof: one rock + one sand PBR set imported,
  test-scene screenshot, tri count + texture memory recorded)
#2 MetaHuman (UE EULA, Non-Engine) — hero characters + FACS —
  INT1 (pipeline to be proven: UE workstation → FBX/glTF;
  pre-made UE 5.6+ MetaHumans from Fab (.mhpkg); MetaHuman for
  Maya → FBX; Blender bridges e.g. MetaReForge → GLB; OpenRigLogic
  MIT for runtime facial animation; fallback Rocketbox — do not
  block the character pass on MetaHuman; proof: one MetaHuman (or
  Rocketbox fallback) imported/rigged/animated, close-up vs 01/02)
#3 Phantom Camera (MIT, v0.11.0.4) — Cinemachine for Godot — F2
  (addons/phantom_camera/, enable plugin; follow/aim/killcam/
  victory/menu/plane-drop cams; proof: shots vs 02/04/12)
#4 Juicee (MIT) — game-feel (Unity FEEL equivalent) — F2
  (addons/juicee/, 117 effects + 12 presets; proof: hit +
  explosion + damage numbers vs 02/13)
#5 Terrain3D (MIT) — INT2 (re-verify release matches 4.7.2 —
  R2's Asset Library entry was GD 4.3; week-1 Redmi phone test
  FIRST; proof: Terrain3D on Redmi at 60 fps before Dust Valley v2)
#6 FSR 2.2 (built-in, MIT) + DLSS addon — INT4b/PERF1b (FSR2 =
  viewport scaling, PC Quality, mobile dynamic resolution + FXAA;
  DLSS addon license UNVERIFIED — read LICENSE before ANY use;
  NVIDIA runtime separate, PC/NVIDIA only; proof: PC FSR2 Quality
  FPS measured; mobile 60 fps dynamic resolution)
#7 LightmapGI + SDFGI dual GI (built-in, MIT) — INT4b (PC SDFGI +
  VoxelGI interiors; mobile baked LightmapGI + probes; proof:
  interior 07 baked GI vs target; night 08 lamp lights)
#8 VoronoiShatter (MIT, AssetLib v0.3) + Jummit (MIT, v7.2,
  GitHub releases NOT Asset Library) — INT2/INT3b (fracture in
  Blender Cell Fracture, import both versions; test small scenes
  first; pair with Jolt; proof: wall + TV + sofa destroyed, debris
  + rubble, vs image 13)
#9 GEVP (MIT) — INT3b (Pacejka tyres via Dechode Advanced Vehicle
  MIT; keep CharacterBody3D enter/exit + passengers; proof: SUV +
  tank driving, steering/roll/crash, vs 03/11)
#10 netfox + TwoVoIP (both MIT) — INT4b (rollback over ENet;
  Opus PTT/VOX 6–16 kbps; noray only if internet ever added;
  proof: 2-device LAN match on real hotspot, rollback + voice,
  no desync — device test needs user phones, do not claim it early)
Next 5: #11 Rocketbox + UAL + OpenFaceFX (license VERIFY in repo)
— INT1; #12 TressFX-Godot (MIT) — INT1; #13 Sky3D (MIT) — INT2;
#14 LimboAI/Beehave — DECIDED: Beehave 2.9.3 (INT4, 8/8 PASS);
#15 ProtonScatter (MIT) — INT4b/INT2.
6 UNVERIFIED FLAGS (check before use): DLSS addon license, NRR
license, OpenFaceFX license, Motion Matching addon (NO verified
addon exists — gap, do not claim one), Godex staleness, Megascans
tree-pack detail. Honest gaps: no Nanite/Lumen/VSM/MegaLights/
Substrate/Motion Matching/GPU Resident Drawer/APV/TSR in Godot;
achievable target 70–80% look on phone, higher on PC.
U1 recommended start: Megascans + Phantom Camera + Juicee +
Terrain3D in parallel with the MetaHuman pipeline proof.

## UE5 + UNITY TECHNIQUES — STAGE 1 ENGINE WORK (user order 2026-12-02 21:34 EET)
User wants Unreal Engine 5 (and newer) + Unity technology for
cinematic quality, realism and design.
HONEST BOUNDARY (tell the team, do not hide it): the game STAYS
in Godot 4.7.2. UE5 and Unity editors cannot run on this VM (no
GPU, 1.5 CPUs, ~6 GB RAM) and rebuilding the whole game in
another engine is not feasible — the game will NOT be ported.
What we DO: adopt their newest TECHNIQUES as Godot equivalents
+ open-source implementations. Researcher U1 is writing
research-reference/ue5-unity-tech.md (UE5.5/5.6: Nanite, Lumen,
Virtual Shadow Maps, MetaHuman Animator, MegaLights, Substrate,
Chaos, World Partition/HLOD, TSR; Unity 6: GPU Resident Drawer,
Adaptive Probe Volumes, HDRP/URP, Cinemachine, VFX Graph) mapped
to Godot 4.7 equivalents with an integrate-first top 10. When it
lands, read it and integrate its top 10 into the engine batch.
MAPPING (pre-U1, per owner):
- Lumen-like GI → SDFGI (PC) / LightmapGI + probes (mobile) — INT4b
- Nanite-like LOD/HLOD → chunked MultiMesh + visibility-range
  HLOD + LOD bands — INT2 / PERF1b (Rocketbox 4 LODs — INT1)
- MetaHuman-like faces → Rocketbox 48-FACS + ARKit blendshapes;
  MetaHuman Animator → OpenFaceFX lip-sync — INT1
- Virtual Shadow Maps → PCSS shadows — INT4b
- MegaLights → many-lights handling (document limits) — INT4b
- TSR → FSR/TAA equivalents — INT4b / PERF1b (dynamic resolution)
- World Partition → chunked streamer — INT2 / INT4b
- Substrate → material layering via shaders — INT4b
- Chaos-like destruction → VoronoiShatter + Jummit + Cell
  Fracture — INT2 / INT3b; Chaos Vehicles → GEVP — INT3b
- Cinemachine → killcam/victory cameras — F2
- VFX Graph → GPUParticles3D + shader effects — F2 / INT3b
- GPU Resident Drawer → MultiMesh + occlusion/distance culling
  (document honestly: Godot has no GPU-resident drawer) — PERF1b
- Adaptive Probe Volumes → LightmapGI probes / VoxelGI — INT4b
LICENSE RULES — CORRECTED 2026-12-02 (user was right, parent was
wrong — verified fresh by web search; old "Unreal-only" claims
WITHDRAWN):
- QUIXEL MEGASCANS: full library (~23,000 photoscanned assets)
  FREE on Fab since 5 November 2026 under the Fab Standard
  License, usable in ANY engine or tool including Godot.
  INTEGRATE Megascans PBR materials (sand, rock, mud-brick,
  metal, fabric) into Dust Valley — fastest path to the
  photorealism ordered (INT2 owns; INT3b reuses the same sets
  for vehicles/weapons; PERF1b budgets them: 1K–2K phone, 4K max
  PC Ultra, never 8K/16K mobile). Cautions: tree packs + scenes
  are Unreal-only; NO standalone redistribution; check EACH
  listing's license text; revenue tiers at $100k; AI training
  now allowed (per the 2026-12-02 verification).
- METAHUMAN: from UE 5.6, MetaHuman characters + animation may
  be used in ANY engine (official metahuman.com/license), free
  under $1M revenue, no royalties outside Unreal. INTEGRATE
  MetaHuman-grade faces/bodies via the export pipeline
  (MetaHuman for Maya is free on Fab; find the Blender/GLB
  route — authoring needs UE 5.6+ which this VM cannot run, so
  SOLVE the export path, do not just report it blocked — INT1
  owns; Rocketbox FACS remains the delivery vehicle only if the
  export proves impossible AFTER attempted routes + documented
  blocker). Cautions: NO AI training on MetaHumans; older
  addendum content may be UE-only.
- STILL IN FORCE: Unity Asset Store assets are for Unity
  projects — NEVER import into Godot. Only MIT/Apache/CC0/OFL/
  Fab-Standard tech with a license that permits Godot use,
  verified from the repo's/listing's own LICENSE text. Record
  the corrected licenses + the Fab license text + the
  metahuman.com/license text in the README attribution list
  (INT4b owns the notes doc; INT1/INT2/INT3b record per asset).
- LESSON (recorded 2026-12-02): re-verify every license from
  the vendor's CURRENT page before calling it restricted.
  Researcher U1 has been corrected with the same facts.

## CORRECTED ORDER (user correction 2026-12-02 21:24 EET)
The STOP EVERYTHING order was WRONG — the user corrected it.
Stopping the engines and integration was a mistake. CORRECT ORDER:
STAGE 1 (NOW, FIRST): INTEGRATE AND MAKE EVERYTHING WORK.
Engines first (Jolt, Terrain3D, GEVP, LimboAI/Behave, netfox +
TwoVoIP, destruction VoronoiShatter + Jummit, shaders/cinematic,
performance budgets) + integrate Rocketbox characters + Mixamo/
UAL animations, Quaternius/Kenney houses + furniture, Poly Haven
sand, real fonts/icons/audio. Everything INSIDE the game and
WORKING — wired, loaded, running headless exit 0, proven by the
audit table. Report Stage 1 completion (audit table updated:
every system WIRED + WORKING) first.
STAGE 2 (ONLY AFTER STAGE 1 WORKS): INTERFACES, DESIGN, 3D,
WORLD. Then rebuild the menu + HUD to match images 01/02, the
3D world, the interiors, the blood polish — same gap list and
same rule (parent compares fresh screenshots against the targets
with their own eyes before anything is shown to the user).
Do not package anything until Stage 2's screenshot proof passes.
RESUMED: INT1 (full character integration), INT2 (full terrain/
houses/destruction), F2 (Stage 1: fonts/icons/theme integration
only — layout rebuild waits), INT3b / INT4b / PERF1b (spawned
successors — INT3/INT4/PERF1 had completed their hold acks).
HELD FOR STAGE 2: S1 (screenshot proof), F3 (blood polish — work
already on disk and tested, keep/stash/revert decision owed to
parent). INT4's Jolt switch already landed + smoke test 3/3 PASS
(verify in place, do not redo blindly). PERF1 baseline (probe
runs): world.tscn headless — 2,791 nodes, 1,935 MeshInstance3D
from 1,752 unique meshes, 0 MultiMesh, est. 2,254,860 tris (70%
spheres), 2 lights, 4 particles; headless draw calls / texture
memory read 0 (dummy renderer, unmeasured).

## STAGE 1 PROGRESS — LANDED BEFORE THE HOLD (INT4 full report, 2026-12-02 21:25 EET)
INT4 DONE and proof-gated: (1) Jolt switch + physics smoke test
(3/3 PASS, P1 numbers identical to baseline); (2) Mobile renderer
+ FXAA + ETC2/ASTC preset flags; (3) dual-platform tiers in
settings.gd (28/28 PASS); (4) Windows Desktop preset + Linux arch
fix (preset parse check passed, editor load clean, NO exports
run); (5) Beehave 2.9.3 installed + bot wiring (8/8 PASS);
(6) headless import/main90/world600 all exit 0, no script errors
after each change. Files touched: project.godot,
export_presets.cfg, scripts/settings.gd, scripts/bot.gd,
scripts/bt_bot_*.gd (new), addons/beehave/ (new), tests/int4_*.gd
(new). NOT done: netfox evaluation, TwoVoIP voice.gd,
Jummit/ProtonScatter/GdPlanningAI evaluations, scatter.gd,
physics stress test, screenshots, docs/engine-notes-int4.md —
INT4b's remaining work (verify the done items first).

## MENU + HUD REBUILD — ONLY PRIORITY (user verdict 2026-12-02 21:22 EET)
STOP EVERYTHING. User verdict: menu and HUD screenshots score
0/10 against the 20 final-design images — they do not resemble
them at all. Parent verified with own eyes against inside-01
(main menu) and inside-02 (combat). Leadership failure admitted:
the menu was called "a real improvement" (1–2/10 against the
spec) because it was graded against the previous build, not the
spec. NEW GRADING RULE, NON-NEGOTIABLE: grade ONLY against the
target images, never against the previous build. Report match or
fail, per element — never "improved".
What the parent saw (screenshots/ menu_1280x720.png 811 KB,
hud_1280x720.png 379 KB, 2026-12-02 19:17): menu IS better than
Phase 2 (gold DESERT STORM title, desert background, icons wired
— map, lock, person, refresh — character/team/map selection, XP
bar, Play Solo vs Bots, Create Room LAN) but still has overflow
(bottom text cut, scrollbar visible) and Ember Coast still
locked. HUD is still weak: panels work (Health 80, Ammo 30/90,
Grenades 2, zone timer, minimap with zone circle, Alive 1) but
the 3D view is mostly empty beige fog with one giant white box
and a huge cut-off "Player" label — does NOT match the concept
images yet.
REBUILD (F2, from scratch, targets inside-01 + inside-02):
MENU — full-screen cinematic desert with a REALISTIC SOLDIER in
full gear on dunes (Rocketbox character in the 3D menu scene —
INT1 delivers one soldier .glb); real DESERT STORM logo art
(gold, storm cloud), NOT plain gold text; top bar (coins 12,540,
gems 1,120, LV badge, settings/mail badge 3/shop icons); left
panel angled gold-bordered cards for MAP (Dust Valley, 100
Players), CHARACTER (desert soldier, level, skills), SQUAD (4/4,
member names), each with a real icon; GIANT gold START button
centre-bottom (biggest element); bottom bar daily missions +
battle pass (Tier 27); season banner top-centre; Rajdhani/
Orbitron everywhere; NOTHING cut off, no scrollbar; fits
1280x720 AND 1920x1080.
HUD — REAL DESERT TOWN (mud-brick houses, satellite dishes,
palms, mountains, dust, debris — INT2 fixes spawn/camera so the
first frame already shows the town; NEVER empty beige void or
giant white box); third-person soldier VISIBLE (detailed camo,
backpack, helmet, rifle with muzzle flash + smoke); top: DESERT
STORM logo, SURVIVORS 27/60, CIRCLE CLOSING IN banner + timer;
minimap top-right DETAILED (buildings, zone circle, player arrow,
N compass, PING); bottom-left HP 85/100 + ARMOR 40/40 bars with
numbers, bandages x3; bottom-right BIG ammo 30/120 + AKM,
grenade x1 + medkit x2, BIG red FIRE, crouch/sprint/jump;
joystick bottom-left; kill feed bottom-centre ("You eliminated
Enemy_22, +1 Kill"); no cut-off text, no giant labels, no empty
screen.
PROOF: S1 produces FRESH menu + HUD screenshots at 1280x720
after the rebuild. The PARENT compares them against inside-01
and inside-02 WITH THEIR OWN EYES before anything is shown to
the user. If they do not look like the targets, the rebuild
FAILED and F2 redoes it.
HOLDS (everything else waits): INT3, INT4, F3, PERF1 on hold
(INT3 acknowledged 21:23 EET — no files edited, GEVP notes only).
INT1 redirected to the single menu-soldier .glb. INT2 redirected
to the town/spawn fix. S1 redirected to fresh menu/HUD screenshots
only. F2 interrupted to the rebuild (build-breakage fix FIRST).

## INTEGRATED BUILD PLAN — Desert Storm (Godot 4.7.2)
## Written 2026-12-02 21:09 EET by the Phase 3 coordinator

Sources read (all 8): `research-reference/open-source-assets.md`,
`mega-characters-animation.md` (R1), `mega-world-terrain.md` (R2, +
`r2-sections/` 5 files), `mega-vehicles-weapons.md` (R3),
`mega-houses-interiors.md` (R4), `mega-ui-audio.md` (R5),
`mega-engine-systems.md` (R6), `weapons-animation.md`.
All six mega researchers are DONE. No more research is owed — the
plan below is the execution order. Rule for every sprint: proof
gate (headless import + main90 + world600 exit 0, no script
errors, + the sprint's own evidence) or the sprint is NOT DONE.

## SPRINT 0 — AUDIT GATE (in progress, must pass before any APK)
Owner: F2 (visual) + F1 (done, audit table in `docs/audit-wiring.md`).
- F2 fixes its own breakage: `ui_theme.gd:265` `set_constant`
  missing theme-type arg; missing `assets/theme/desert_storm_theme.tres`;
  `touch_controls.gd` calls to nonexistent `UiTheme.icon` / `font_bold`
  and bad `'fire'` key. Re-run import + main90 + world600 to ZERO
  script errors. (F2 still running 2026-12-02 21:09 EET.)
- Menu/HUD visual proof: real screenshots (PNG) of menu + in-game HUD
  at 1280×720 and 1920×1080 under `screenshots/`, judged against
  `concept-art/` — flat default-font text buttons = FAIL, redo.
- Blood bug fix verified (F1: `blood.gd` victim guard line 259,
  `bool(null)` → `== true`; 8/8 + 5/5 in-scene PASS). NC1 2026-12-02:
  guard removed with the no-children rule.
- `.glb` load proof: 18/18 PASS, 0 broken — but only 3/18 USED
  (civilian `.glb`s). Wiring `ModelLoader` into player/vehicle/map
  is Sprint 3–5 work, not a claim.
- README AUDIT section written from the table below.
- NO new APK until this gate passes.

## SPRINT 1 — ENGINE FOUNDATION (INT4, running)
Jolt switch (with gotchas: Area3D/static bodies, joint limits,
4.7 plane.d sign flip) → Mobile renderer + ETC2/ASTC + FXAA →
quality tiers Ultra/High/Medium/Low in `settings.gd` with
PC-vs-Android auto-detect + manual override → PC export presets
(Windows Desktop, + Linux if clean) + Android preset verified
headless for BOTH → netfox evaluation (defer honestly if it does
not fit LAN) → LimboAI OR Beehave (pick ONE) for bots.
Honest limits to README: no hardware ray-tracing in Godot 4.7,
no kernel anti-cheat, no true structural collapse for free.

## SPRINT 2 — TERRAIN + WORLD (INT2, running)
HARD GATE FIRST: week-1 Terrain3D phone test on the Redmi 13C
(throwaway project, v1.1.0 try / v1.0.2 pin for 4.7.2, max_regions
128, Compatibility renderer, 1 region, 2–4 textures, PNG/TGA not
DDS, ETC2/ASTC) — do NOT build Dust Valley v2 until it passes;
displacement OFF on Android by default. Fallback: HTerrain
(read its LICENSE.md first — sidebar shows NOASSERTION).
Then: Poly Haven sand 1K–2K (NOT 16K) + Liwa palette #D9A86C /
#C98A2A → Heightmap Level Generator + FastNoiseLite + erosion
bake (Werner dune bake, linear/seif dunes, slip face 32°) →
ripple shader + footprint decals → Quaternius MegaKit + Kenney
Nature Kit rocks (three-tier rock strategy) → Sky3D day/night
→ GodotLearning Stylized Water (oasis/river) → Polyy Desert
Plants + Kenney/KayKit scatter → chunked streamer + chunked
MultiMesh + visibility-range HLOD (vegetation budget <10 draw
calls, <150k tris) → ProtonScatter. World bounds ACTUALLY
enlarged (new MAP_SIZE/PLAY_RADIUS stated, minimap updated,
zone scaled, WorldForge wired into map.gd/minimap or marked
NOT DONE). Caves: NO verified CC0 cave kit exists, heightfields
can't do caves — caves are mesh inserts. Re-open every link and
read each repo's own LICENSE before integrating.

## SPRINT 3 — CHARACTERS + ANIMATION (INT1, running; AN1–3 resume after audit)
Rocketbox (MIT, 115 avatars, 4 LODs, 417 anims, 48-FACS + ARKit)
→ Quaternius UAL 1+2 (CC0, ~250 clips) → MPFB2/MakeHuman (CC0)
as Character Forge base → Renderpeople free 9 (hero characters)
→ BoneMap + SkeletonProfileHumanoid retargeting, MixaBridge →
per-weapon animation sets (stance/aim/fire/recoil/step-by-step
reload/finger work, per `weapons-animation.md`) → gunsmith
(10 slots, scope-on-sniper 1.2 s attach flow) → TressFX-Godot
strand hair (Android needs build-from-source + Redmi test;
bone-chain fallback) → OpenFaceFX lip-sync → wet/dirt states
(material/shader, NOT true soft-body — say so in README).
Target: 70–80% look on a phone. No-children rule
(2026-12-02): no children in the game at all. Replaces: primitive-built characters in `player.gd`
and the unused Falcon/Viper/Titan `.glb` assemblies.

## SPRINT 4 — HOUSES + INTERIORS + DESTRUCTION (INT2 cont.)
Quaternius Ultimate House Interior (123, CC0) → Kenney Furniture
Kit (140) + City Kits + Modular Buildings → Quaternius Downtown
City MegaKit (315) → Atrium
(MIT, 4.7.2-tested) multi-floor villas → 12-archetype spec
(3-floor family villa, modern villa, majlis house, farmhouse,
mud-brick, shop, gas kiosk, garage, stable, warehouse, ruin,
construction site) with furnished interiors (tables/chairs/beds/
kitchen/sofas/lamps with real light/TVs/rugs/shelves) →
VoronoiShatter + Jummit + Blender Cell Fracture destruction
(walls/furniture/TVs break; grenade/rocket in a room breaks the
sofa, shatters the TV, knocks the table over). Majlis seating /
dallah / mashrabiya have NO free pack — build as
Blender originals. Replaces: the single `_build_house()` box.

## SPRINT 5 — VEHICLES + WEAPONS + FLAGS (INT3, running)
GEVP (MIT) vehicle physics → Quaternius vehicles + animated
tanks → Kenney Car Kit + debris parts → 3DAssets.dev heavy-lift
helicopter (AI/event + loot drops) → Polyy.AI Guns 1+2 (CC0,
50 guns, LOW LOD zips only) + 3DAssets.dev Mega Weapon Pack
(173 GLBs) → Ballistic Penetration (MIT) → drivable tank
(C1 gap) → missiles (trails + explosion FX) → FLAGS: waving
cloth (bone-chain/vertex shader), team/country flags, banners,
flag poles, desert-race flags — wave in wind, react to
explosions. Replaces: primitive SUV/pickup + primitive weapons.
DEFAULT DO NOT SHIP: RETROFLESHED (licence unverified),
Destruction Core (2D-only), ShatterKit (paid $19.99),
Sketchfab Free Standard without licence check.

## SPRINT 6 — UI / AUDIO / CINEMATIC + VOICE + NPC (F2 cont. + INT4 cont.)
Rajdhani/Orbitron/Chakra Petch + Arabic Cairo/Tajawal/Almarai
(Cairo ONLY from Google Fonts; Latin-only "Cairo" on aggregators
is personal-use only) → Rajdhani + Cairo fallback chain →
game-icons.net 4,000+ icons (CC-BY, credit required) + Kenney
UI CC0 → Sonniss GDC SFX bundles → Kenney audio CC0 → desert
ambience (archive.org) → adaptive music (AudioStreamInteractive)
→ cinematic stack (ACES + LUT + volumetric fog + Juicee MIT) →
TwoVoIP Opus voice (push-to-talk ONLY, mic OFF by default,
consent-gated, LAN only, NEVER secret-record, NEVER feed live
mic to NPC learning) → GdPlanningAI GOAP civilians (evaluate;
wire only if clean). DO NOT SHIP: BBC Sound Effects (RemArc
personal/educational only).

## SPRINT 7 — MAP 2 + PERFORMANCE + DUAL EXPORT
Unlock Ember Coast in the menu (currently `main.gd:345-348`
disabled, `:536` forces dust_valley) → zone scaling for the
bigger map → performance pass (MultiMesh conversion, texture/
particle budgets, tier budgets verified: Low/Medium/High/Ultra
actually change load) → export BOTH: Android debug APK
(`builds/android/battle-royale.apk`, apksigner + aapt verify,
md5/size in README) AND Windows PC build (+ Linux if clean) →
README updated (both builds, tiers, FPS targets, AUDIT section,
attribution) → user phone test round 2 (mobile APK first
delivery; PC build same pass).

## WHAT REPLACES WHAT (summary)
| old (primitive / flat / unused) | replacement (source, licence) | owner |
|---|---|---|
| primitive characters (`player.gd` `_build_body`) | Rocketbox / MPFB2 rigged `.glb` (MIT / CC0) | INT1 |
| primitive vehicles | Quaternius / Kenney `.glb` + GEVP (CC0 / MIT) | INT3 |
| primitive weapons | Polyy.AI / Mega Weapon Pack `.glb` (CC0) | INT3 |
| flat sand plane, flat Color (0.85,0.75,0.6) | Terrain3D heightfield + Poly Haven sand PBR, Liwa palette (MIT / CC0) | INT2 |
| one `_build_house()` box, no interiors | 12 archetypes + Quaternius/Kenney interiors + Atrium (CC0 / MIT) | INT2 |
| default font, flat StyleBoxFlat, zero tweens | Rajdhani/Orbitron + Cairo (OFL), shared Theme, tweens | F2 |
| 187 PIL icons on disk, never shown | wired game-icons.net (CC-BY) / Kenney UI (CC0) icons | F2 |
| Godot default physics | Jolt (built-in) | INT4 |
| text chat only, `voice.gd` NOT PRESENT | TwoVoIP Opus PTT voice (MIT) | INT4 |
| orphan forges (weapon/vehicle/character/loot/world) | wired into player/vehicle/map/civilian, or marked NOT DONE | INT1/2/3 |
| river shader only | GodotLearning Stylized Water + Sky3D (CC0 / MIT) | INT2 |
| no flags | waving cloth flags, poles, banners (CC0 / procedural) | INT3 |

## LICENCE / ATTRIBUTION MASTER LIST (record per asset in README)
SHIP (verify each repo's own LICENSE file before integrating):
Rocketbox MIT · Quaternius UAL/Base/Interior/Vehicles/MegaKit CC0
(read License.txt per zip) · MPFB2/MakeHuman CC0 · Kenney CC0 ·
Poly Haven CC0 · Terrain3D MIT · Sky3D MIT · GodotLearning
Stylized Water CC0 · Polyy.AI CC0 · GEVP MIT · Ballistic
Penetration MIT · VoronoiShatter MIT · ProtonScatter MIT ·
LimboAI MIT · Beehave MIT · TwoVoIP MIT · netfox MIT ·
GdPlanningAI Apache-2.0 · Heightmap Level Generator MIT ·
Roommate MPL-2.0 · Atrium MIT · Rajdhani/Orbitron OFL ·
Cairo/Tajawal/Almarai OFL (Google Fonts only) · game-icons.net
CC-BY (credit required) · Sonniss GDC (check bundle licence) ·
Kenney audio CC0 · 3DAssets.dev CC0 (invented designs, no
calligraphy) · ambientCG CC0.
DO NOT USE: MB-Lab / CharMorph mb_* bases (AGPL) · Mixamo
standalone redistribution / AI-training · Cascadeur Free /
DeepMotion Free (non-commercial) · MetaHuman (Unreal-only) ·
BBC Sound Effects (RemArc personal/educational) · RETROFLESHED
(unverified licence — default DO NOT SHIP) · Godot Destruction
Core (2D-only) · ShatterKit (paid $19.99) · Sketchfab "Free
Standard" without per-model licence check · Latin-only "Cairo"
from aggregator sites (personal-use only) · any PUBG / Free
Fire / Call of Duty / Battlefield asset, logo, map or code ·
any dark-web / pirated source. The claimed "Meta license" is
UNVERIFIED and is NOT authorisation to copy anything.

## DUAL PLATFORM (user order 2026-12-02)
One shared project, platform-detected tiers in `settings.gd`
(Ultra / High / Medium / Low), auto-detect PC vs Android at
startup, manual override in settings. All systems work on both.
- PC: Windows (+ Linux if clean), Forward+ renderer, high-res
  textures, SDFGI/VoxelGI, PCSS shadows, high draw distances,
  dense vegetation/props, TAA/FSR, 120/144 fps target,
  keyboard+mouse primary, larger HUD scaling for monitor.
- Mobile: Android, Mobile renderer, ETC2/ASTC, FXAA, 60 fps
  target on Redmi-class hardware, touch controls, reduced draw
  distances/density, dynamic resolution scaling.
- Mobile APK remains the first delivery for the user's phone
  test; PC build verified in the same pass.
- R2 §14 already covers this (PC: SDFGI/VoxelGI/SSAO/SSR/
  volumetric fog, Terrain3D displacement, volumetric clouds,
  4K–8K textures, 120/144 fps; §10 limits apply to Android only).
- R6 honest limits (README): no hardware ray-tracing in
  Godot 4.7, no kernel anti-cheat, no true structural collapse
  for free. R1 honest limit: no free download replaces a Light
  Stage scan; achievable target 70–80% look on a phone.
  Cloth/hair: bone chains + shader states, NOT true soft-body
  on mobile (say so in README).

## AUDIT TABLE (F1, 2026-12-02 — full detail in docs/audit-wiring.md)
| system | status | evidence |
|---|---|---|
| civilian (+manager/follower HUD/treasure map) | WIRED | world.tscn:27 CivilianManager; civilian_manager.gd:99/172/187 spawn; follower_hud :637-638; treasure_map :517-518/:672-673; civilian.gd:198 loads civilian_*.glb; player.gd:1615+ harm path |
| blood | WIRED | player.gd:1695-1709 _spawn_blood_hook → Blood.spawn_blood_on ("player"); bot.gd:695/:723-737 ("bot"); hit marker gated player.gd:1624-1635 (marker only when the target can be harmed). Tests: blood_test 8/8, blood_inscene 5/5 PASS. GAP: adult civilians have NO blood hook (civilian.gd:355) |
| cinematic | WIRED | world.tscn:24 Cinematic; cinematic.gd:69 _ready, :95 _process (intro flyover/kill/death cam) |
| explosion_fx | WIRED | weapons.gd:127, grenade.gd:44/69/86, player.gd:827, breakable.gd:70 |
| explosion_force | WIRED | grenade.gd:92 apply_blast; vehicle.gd:225; receivers player.gd:1277, vehicle.gd:183, breakable.gd:31 |
| map2 (Ember Coast) | WIRED (dormant/locked) | world.gd:12 preload, :80/:101-110 swap; BUT menu main.gd:345-348 disabled, :536 forces dust_valley |
| forge_registry | WIRED (into orphans only) | called by weapon/vehicle forges only |
| day_night | ORPHAN | no node, no instantiation; only dynamic_lights.gd:549-557 polls empty group |
| dynamic_lights | ORPHAN | no node, no caller of any DynamicLights.* static |
| weapon_forge | ORPHAN | test-only caller (forge_test.gd: 4320 variants — maths works, game does not use it) |
| vehicle_forge | ORPHAN | test-only caller (forge_test.gd: 2304 variants) |
| character_forge | ORPHAN | test-only caller; test_character_forge.gd:119 pre-existing SCRIPT ERROR ('speed_mult') |
| loot_atlas | ORPHAN | called only by orphan world_forge |
| world_forge | ORPHAN | no instantiation; MAP_SIZE still 400 m / PLAY_RADIUS 180 m — "huge world" NOT huge yet |
| attachments | ORPHAN | zero callers; Gunsmith class it documents does not exist |
| model_loader | ORPHAN | zero game callers → 15/18 .glb unused (see below) |
| voice (voice.gd) | NOT PRESENT | only chat.gd:34-36 stub button; network.gd:6 "Text chat only" |
| animation_controller / rig_animator / wet_dirt / face_anim / gunsmith | NOT PRESENT | referenced only in docs/rig-spec.md / docs/animation-resume.md (AN1–3 stopped for audit) |

### .glb load proof (F1, tests/glb_load_test.gd): 18/18 PASS, 0 BROKEN
USED (3/18): civilian_elder (24), civilian_man (23),
civilian_woman (21) — via civilian.gd:198.
UNUSED (15/18): character_falcon (45), character_titan (48),
character_viper (46), vehicle_pickup (48), vehicle_suv (47),
house (50), tree_pine (5), tree_round (5), crate (18),
barrel (4), weapon_pistol (7), weapon_rifle (15),
weapon_rocket (8), weapon_shotgun (8), weapon_smg (8).

### Blood bug (FIXED)
`blood.gd`'s old victim guard (line 259) threw
`Invalid call. Nonexistent 'bool' constructor` on any victim
without the property it read (every player hit via
`spawn_blood_on`). Root cause: `bool(victim.get(...))`
with `get()` returning null. Fix: null-guarded read
(`== true`) + null-guarded `String(victim.get("kind"))`. The
coordinator's `ok=false / sprays=0` repro was a `-s` `_init()`
artefact (Engine.get_main_loop() null during _init), NOT a
blood bug — proven by the corrected repro from _initialize()/
_process (PASS).

### Verify criterion NOT MET (2026-12-02 18:59, F1)
import + main90 + world600 exit 0 BUT 7 script-error lines —
ALL F2 (ui_theme.gd:265 set_constant missing theme-type arg;
main.tscn:4 references nonexistent desert_storm_theme.tres;
touch_controls.gd:189/283/587 UiTheme.icon/font_bold/'fire'
errors). Zero errors in player.gd/bot.gd/blood.gd or any F1
test. Fix is F2's; F2 still running at 21:09 EET.

## NEXT APK CRITERIA (before any re-export)
1. Sprint 0 gate passes (F2 green + menu/HUD screenshots look
   like concept art).
2. Sprints 1–6 proof gates pass (or items deferred with evidence).
3. Both exports build headless (Android APK + Windows PC).
4. README: AUDIT section, attribution, both builds + tiers +
   FPS targets, honest untested list (solo playthrough,
   2-device LAN, phone install/performance, visual tuning on a
   real screen — NEVER claim these as done).

## ENGINE IMPROVEMENT BATCH — TOP PRIORITY (user order 2026-12-02 21:18 EET)
Raise capability, quality, cinematic quality and realism to the
HIGHEST possible degree. If the game is weak because of the
engine, improve the engine very, very much — using ALL
repositories, the internet, and open technologies. No "engine
can't do it" without first searching the repos and proving it.
Proof gate after EVERY item: headless import/run exit 0,
screenshots matching the 20 final-design images, FPS budgets.
1. PHYSICS ENGINE (INT4): switch to Jolt (built into Godot
   4.6+, explicit switch — gotchas: Area3D/static bodies,
   joint limits, 4.7 plane.d sign flip). Verify with headless
   runs + physics stress test (explosions, vehicles, debris).
2. RENDERING ENGINE (INT4): Forward+ on PC (SDFGI/VoxelGI,
   PCSS shadows, SSR, volumetric fog, ACES) + Mobile renderer
   on Android (baked LightmapGI + probes, ETC2/ASTC, FXAA) —
   per-platform quality tiers, screenshots at 1280x720 and
   1920x1080.
3. TERRAIN ENGINE (INT2): Terrain3D (MIT) — week-1 phone test
   on the Redmi 13C FIRST (hard gate), then Dust Valley v2.
   Heightmap + erosion bake (FastNoiseLite), Liwa sand palette,
   dune/ripple shaders.
4. VEHICLE/AI/NETCODE ENGINE (INT4 + INT3): GEVP vehicle
   physics (MIT), LimboAI or Beehave (pick ONE), netfox
   rollback + TwoVoIP voice, GdPlanningAI civilians.
5. DESTRUCTION ENGINE (INT2 + INT3): VoronoiShatter + Jummit +
   Blender Cell Fracture bake — walls/furniture/TVs/vehicles
   with health + debris + persistent rubble.
6. SHADERS & CINEMATIC ENGINE (F2): custom shaders (water,
   sand, sky, hair/cloth approximations), Juicee post FX (MIT),
   ACES + LUT + volumetric fog + DoF + grain + vignette,
   killcam/victory cameras.
7. PERFORMANCE ENGINE (PERF1 + INT4 + INT2): draw-call budgets
   (~100), MultiMesh/LOD/HLOD, occlusion culling, texture
   atlases, dynamic resolution scaling, profiler-verified.
   PERF1 owns NEW files only (scripts/perf_budget.gd,
   prop_instancing.gd, dynamic_resolution.gd,
   docs/performance-budget.md, tests/perf_test.gd); INT4 owns
   tier values (settings.gd/project.godot/export_presets.cfg);
   INT2 wires prop_instancing into map/terrain generation.
   Baseline: node count 2,217 / 1,589 meshes (Phase 2).

## FINAL DESIGN LOCK (user order 2026-12-02 21:16 EET)
The 20 inside images in `concept-art/` are THE FINAL DESIGN.
Verified on disk 2026-12-02 21:16 EET: 20 .webp + 20 .json
sidecars, filenames `media-generation-desert-storm-inside-NN-*`:
01 main menu, 02 combat, 03 driving, 04 plane drop,
05 character select, 06 map select, 07 looting, 08 night,
09 zone, 10 sniper, 11 tank, 12 victory, 13 explosion,
14 river, 15 landing, 16 market, 17 helicopter, 18 melee,
19 revive, 20 final circle. Characters, HUD, icons, blood,
visual interface — all of it.
THE CORE ORDER: implement FOR REAL. The images must not be
one thing and the game another. The images are the acceptance
test:
- Every scene built to match its target image: same
  characters, same HUD layout, same icons, same colours,
  same blood, same lighting.
- PROOF METHOD (S1, `tests/scene_match.gd` + `docs/scene-match.md`):
  for each of the 20 scenes, a real in-game screenshot
  compared side-by-side with the target image, under
  `screenshots/`, pass/fail per scene in the README. A scene
  passes ONLY when the screenshot looks like the target image.
  Any scene still looking like flat boxes or default-font
  text is a FAIL — redo it. Scenes whose system does not exist
  yet (tank/helicopter/victory/revive/market — verify against
  code first) are BLOCKED with the owning system named, never
  faked as passing.
- Improve the REAL in-game icons (wire the 187 icons in,
  consistent style — F2), the REAL visual interface (theme,
  fonts Rajdhani/Orbitron/Cairo, translucency, tweens — F2),
  and the REAL blood (blood.gd — F3: verify the
  victim-guard fix first, then spray/decals/stains
  matching the explosion image 13).
- No new concept images, no new research, no new systems
  until the game matches the 20 images. The images are the
  spec; the game is the deliverable.
STAGE 1 — STRENGTH (this plan, Sprints 0–7): audit table,
integration of the real assets (Rocketbox, Terrain3D,
Quaternius, Kenney, GEVP, fonts/icons/audio), visual rebuild,
world rebuild, dual-platform quality tiers, all proof gates
(screenshots, wiring proof, phone test). Do NOT package a weak
game. Report Stage 1 BEFORE packaging anything.
STAGE 2 — PACKAGING (only after Stage 1 gates pass):
- ANDROID: builds/android/battle-royale.apk — debug first for
  the user's phone test, then release-signed. Preset already
  exists. OPEN ITEM: release signing needs a release keystore,
  which does NOT exist yet — keystore creation is a Stage 2
  decision (do not invent one silently).
- WINDOWS: builds/windows/desert-storm.exe — Windows Desktop
  preset (x86_64 release), .pck alongside, game icon from the
  Desert Storm logo (assets/images/logo.png). Templates ARE
  already installed
  (~/.local/share/godot/export_templates/4.7.2.stable/
  windows_release_x86_64.exe etc.) — no template install
  needed. Verify the .exe launches headless (godot --headless
  run / --quit-after) with no script errors.
- Deliver BOTH files to the user at the end of Stage 2 (APK
  link + Windows .exe link), with the README documenting both
  builds, their quality tiers and FPS targets.
