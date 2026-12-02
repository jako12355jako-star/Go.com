# World & Models Rebuild Brief — READ FIRST when the rebuild batch starts

Status 2026-12-02: the rebuild batch (R1 terrain, R2 houses/interiors,
R3 destruction, R4 characters) starts AFTER F1's audit table lands.
This brief overrides any earlier "honest limit" language.

## CORRECTION — NO EXCUSES (user order, 2026-12-02)

The line "true AAA scanned/sculpted characters need licensed high-end
assets or a human 3D artist" was declared BEFORE searching and is
WITHDRAWN. From now on: any problem you hit, SEARCH for a solution —
do not stop, do not complain, do not declare it impossible.
If an asset needs conversion (fbx -> glb, rig retarget), DO the
conversion — do not report it as a blocker.

## Open-source asset research (pending — check before starting)

`~/workspace/battle-royale/research-reference/open-source-assets.md`
— NOT on disk yet as of 2026-12-02 20:58 EET (researcher still running).
When it lands, READ IT FIRST. It lists verified real downloadable
license-clean assets with URL + exact license + format + Godot import
notes, expected to cover:

- Rigged animated human characters (MakeHuman / MB-Lab, Mixamo,
  Quaternius, Blender open-movie rigs)
- Animations (Mixamo, Quaternius Universal Animation Library CC0)
- Houses / interiors / furniture (Kenney, Quaternius, Poly Haven, KayKit)
- Real sand/dune textures with normal maps (Poly Haven CC0)
- Terrain3D, sculpted rocks/mountains
- CC0 vehicles and weapons
- Godot destruction/fracture addons
- OFL fonts (Rajdhani / Orbitron) and CC0 icon packs

## Rebuild rule

Integrate the BEST assets from that file and REPLACE the primitive
assemblies — characters, houses, furniture, terrain textures, weapons,
vehicles. Verify EACH license yourself before use, and record
attribution (asset name, author/source, license, URL) in the README.
Prove integration with screenshots of the assets in the game
(under screenshots/) — if it still looks like boxes on a flat plane,
the pass FAILED.

## What the rebuild replaces (verified facts, 2026-12-02)

- `assets/models/src/build_models.py` uses only 6 primitive ops
  (cube/cylinder/cone/sphere/torus/plane); character .glb files are
  441–475 KB of assembled primitives.
- One `_build_house()` in `scripts/map.gd:714`; 12 copies varying
  only in position/size/colours. Zero furniture in the project
  (grep for table/chair/kitchen/bed/sofa/lamp/furniture/TV: nothing).
- `map.gd` has zero destruct/destroy references; only vehicles +
  crates/barrels can break.
- Sand is a flat plane with flat Color() values (0.85, 0.75, 0.6).

## Rebuild batch (disjoint ownership)

- R1 Terrain + world scale: displaced heightfield (noise dunes,
  ripples, wadi channels), real desert palette + detail/normal
  texture (Poly Haven CC0 sand), displaced mountains/rocks;
  MAP_SIZE/PLAY_RADIUS actually enlarged, zone scales with them.
- R2 Houses + interiors: 4+ distinct archetypes, real furnished
  interiors (tables, chairs, beds, kitchen, sofas, lamps with real
  light, TVs, rugs, shelves) as .glb props, preferably open-source
  (Kenney/Quaternius/KayKit) with attribution.
- R3 Destruction: walls/furniture/TVs/crates/barrels/vehicles/weapons
  get health + debris + explosion response (Godot fracture addon
  if the research file recommends one that installs cleanly).
- R4 Characters: replace primitive assemblies with real rigged
  open-source characters (MakeHuman/MB-Lab/Mixamo/Quaternius rigs),
  retargeted as needed; keep Falcon/Viper/Titan + civilian
  man/woman/elder roles.

## MEGA RESEARCH (6 files — supersedes the single file above; use BOTH)

Six parallel researchers (R1–R6) launched 2026-12-02, target: exceed
Battlefield 6, Call of Duty: Modern Warfare and GTA VI. Files landing
in `~/workspace/battle-royale/research-reference/` (NONE on disk yet
as of 2026-12-02 21:00 EET — check the folder before starting):

- `mega-characters-animation.md` — rigged humans, faces, mocap,
  hair/cloth
- `mega-world-terrain.md` — Terrain3D, heightmaps, sand, rocks,
  water, vegetation, sky/lighting
- `mega-vehicles-weapons.md` — CC0 vehicles/weapons, gunsmith,
  destruction/fracture
- `mega-houses-interiors.md` — house archetypes, furnished interiors,
  destructible interiors, towns
- `mega-ui-audio.md` — OFL fonts incl. Arabic, icons, UI/HUD, SFX,
  music, cinematic
- `mega-engine-systems.md` — rendering, multiplayer/netcode, NPC AI,
  physics, mobile optimisation

Each file has verified URLs + exact licenses + Godot import notes +
a ranked "integrate first" top 10. WHEN THEY LAND: read ALL SIX (plus
open-source-assets.md), then integrate the top assets — replace
primitive assemblies with real rigged characters, real houses with
furnished destructible interiors, real terrain, real vehicles/weapons,
real fonts/icons/audio. No excuses, no "limits" language — if an asset
needs conversion or retargeting, convert it.

## MEGA RESEARCH — STATUS 2026-12-02 21:05 EET

ALL SIX mega files LANDED except R2 (world/terrain, still running):

- mega-characters-animation.md (R1, 63 KB, 439 lines, 68 URLs) — LANDED
- mega-world-terrain.md (R2) — STILL RUNNING, check folder before starting
- mega-vehicles-weapons.md (R3, 42 KB, 91 URLs) — LANDED
- mega-houses-interiors.md (R4, 64 KB, 394 lines, 87 URLs) — LANDED
- mega-ui-audio.md (R5, 48 KB, 58 URLs) — LANDED
- mega-engine-systems.md (R6, 62 KB, 894 lines) — LANDED
- open-source-assets.md (42 KB, 30+ sources) + SUMMARY — LANDED

R1 headline: Rocketbox (115 avatars, 417 anims, FACS/ARKit), MPFB2
Character Forge base, Renderpeople free 9, TressFX-Godot strand hair,
OpenFaceFX lip-sync, BoneMap/MixaBridge retargeting. Target: 70–80%
look on a phone. Traps: MB-Lab/CharMorph mb_* AGPL DO NOT USE;
Cascadeur/DeepMotion Free non-commercial; Mixamo no redistribution;
MetaHuman Unreal-only.
R3 headline: GEVP, Quaternius vehicles + animated tanks, Kenney Car
Kit + debris, 3DAssets.dev helicopter, Polyy.AI Guns (LOW LOD only),
Mega Weapon Pack 173 GLBs, Ballistic Penetration, VoronoiShatter.
Traps: RETROFLESHED licence unverified (default DO NOT SHIP);
Destruction Core 2D-only; ShatterKit paid $19.99; Sketchfab Free
Standard needs licence check; CC0 models are low-poly stylised.
R4 headline: Quaternius Ultimate House Interior (123), Kenney
Furniture (140) + City Kits, Downtown City MegaKit (315), Atrium (MIT, 4.7.2-tested),
12-archetype spec. Traps: nothing downloaded/tested yet; majlis /
dallah / mashrabiya have NO free pack — build originals.
R5 headline: Rajdhani/Orbitron/Chakra Petch + Arabic Cairo/Tajawal/
Almarai (Google Fonts ONLY for Cairo), game-icons.net CC-BY,
Kenney UI CC0, Sonniss GDC SFX, adaptive music, ACES+LUT+Juicee.
Traps: BBC Sound Effects DO NOT SHIP (RemArc personal/edu only).
R6 headline (top 10 in order): 1) Jolt switch, 2) Mobile renderer +
ETC2/ASTC + FXAA, 3) netfox rollback (evaluate; defer if it does not
fit LAN), 4) Terrain3D (INT2 decides), 5) LimboAI OR Beehave (pick
ONE), 6) GEVP (INT3 decides), 7) TwoVoIP Opus voice PTT, 8)
VoronoiShatter+Jummit (INT2 owns), 9) ProtonScatter, 10) GdPlanningAI
civilians. Honest limits: no HW ray-tracing in Godot 4.7, no kernel
anti-cheat, no true structural collapse for free.

NEW USER ITEM — FLAGS: waving flag cloth physics (bone-chain/vertex
shader), team/country flags, banners, flag poles, desert-race flags —
from Kenney/Quaternius CC0 packs or procedural originals; must wave
in wind and react to explosions. Owned by INT3 (scripts/flags.gd).
Add flags to the README asset list.
