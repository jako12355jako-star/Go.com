# Desert Storm — original 3D models + icons

Built 2026-12-02 by Fix Specialist A3. **All original**: Blender 4.0.2
headless scripting (`src/build_models.py`), no branded cars, no logos, no
copied PUBG / Free Fire / Call of Duty / Battlefield art, no downloaded
meshes. Design targets: `../concept-art/` (main-menu, gameplay, shooting,
game-start, logo) — desert-camo soldiers with tactical vests/backpacks/
helmets, adobe houses with wooden doors + blue awnings, gold-on-navy
palette. Icons: `../icons/build_icons.py` (PIL, vector-style).

## Rebuild the models

```bash
blender --background --python assets/models/src/build_models.py -- [name ...]
# no args = rebuild all 18. Previews land in /tmp/ds_previews/*.png
```

## Model inventory (18 .glb)

| File | What | Size | Height/length | Guides |
|---|---|---|---|---|
| `character_falcon.glb` | Soldier, tall/slim 1.95 m, headband, green shirt | ~440 KB | 1.95 m | main-menu, shooting |
| `character_viper.glb` | Soldier, medium 1.80 m, cap, orange shirt | ~455 KB | 1.80 m | main-menu, shooting |
| `character_titan.glb` | Soldier, heavy 1.75 m, helmet+goggles, blue shirt | ~476 KB | 1.75 m | main-menu, shooting |
| `civilian_man.glb` | Villager, white thobe + ghutra + beard | ~269 KB | 1.78 m | gameplay |
| `civilian_woman.glb` | Villager, dark abaya + mauve hijab | ~245 KB | 1.65 m | gameplay |
| `civilian_elder.glb` | Villager, beige thobe, white beard, cane, stooped | ~274 KB | 1.70 m | gameplay |
| `vehicle_suv.glb` | SUV, dusty red, roof rack + spare tire | ~294 KB | 4.2 m long | game-start |
| `vehicle_pickup.glb` | Pickup, desert sand, open bed + roll bar | ~319 KB | 4.2 m long | game-start |
| `house.glb` | Adobe house, pitched terracotta roof, chimney, porch + blue awning, real door opening | ~154 KB | 8×7 m, walls 3 m | gameplay, game-start |
| `weapon_rifle.glb` | Rifle, scope, handguard, magazine | ~81 KB | 0.85 m | shooting |
| `weapon_pistol.glb` | Pistol, slide + grip | ~47 KB | 0.26 m | shooting |
| `weapon_shotgun.glb` | Shotgun, pump, wood stock | ~74 KB | 0.90 m | shooting |
| `weapon_smg.glb` | SMG, suppressor, long magazine | ~48 KB | 0.70 m | shooting |
| `weapon_rocket.glb` | Rocket launcher, tube + warhead | ~60 KB | 0.95 m | shooting |
| `tree_round.glb` | Round-canopy tree | ~47 KB | ~4.5 m | gameplay |
| `tree_pine.glb` | Pine, 3 stacked cones | ~14 KB | ~5.5 m | gameplay |
| `crate.glb` | Planked wooden crate | ~41 KB | 0.9 m | gameplay |
| `barrel.glb` | Ribbed steel barrel | ~38 KB | 0.9 m | gameplay |

Poly counts (source faces, pre-bevel; exported GLB has more): characters
~4,700–5,100, civilians ~3,200–3,600, vehicles ~3,000, house ~315,
weapons 73–765, trees 75–871, props 109–693. All well within a
mid-range phone budget; trees/houses are the instancing candidates for
MultiMesh if the frame-rate pass needs it.

## Orientation + scale (read before integrating)

* 1 unit = 1 metre. Origin = ground centre (feet / wheel contact / floor).
* Characters face **+Z** (eyes, vest pouches, gun mount at +Z) — matches
  `player.gd` (eyes/gun at +Z). Civilians face +Z too.
* Vehicles nose toward **−Z** (headlights at −Z) — matches `vehicle.gd`
  (`forward = -basis.z`). Wheel pivots at (±0.95, ±1.35, 0.36), radius 0.36.
* Weapons muzzle toward **+Z**; `Muzzle` Empty sits at the barrel tip.
* House door toward **+Z** (matches `map.gd`, door at +depth/2). Footprint
  8×7 m, wall height 3 m, door gap 1.2 m — same numbers as `_build_house`.
* The house Root node carries a 180° Y rotation baked in (the build
  script rotates it so the door lands on +Z). Do not "fix" it away.

## Integration spec (for the next specialist)

Loader: `scripts/model_loader.gd` (`class_name ModelLoader`, static API).
It returns an instanced `Node3D` or **null** — callers keep their existing
primitive builder as the fallback when it returns null. Never crashes.

```gdscript
var body: Node3D = ModelLoader.load_character("viper")   # falcon/viper/titan
var car: Node3D  = ModelLoader.load_vehicle("suv")       # suv/pickup
var gun: Node3D  = ModelLoader.load_weapon("rifle")      # rifle/pistol/shotgun/smg/rocket
var house: Node3D = ModelLoader.load_house()
var tree: Node3D = ModelLoader.load_tree("round")        # round/pine
var prop: Node3D = ModelLoader.load_prop("crate")        # crate/barrel
var civ: Node3D  = ModelLoader.load_civilian("man")     # man/woman/elder
```

What each model replaces (exact mapping):

| Model | Replaces | Where | Notes |
|---|---|---|---|
| `character_*.glb` | `player.gd::_build_body()` (`_rig` + all `_box_part`/`_sphere_part` calls) | `player.gd`, `bot.gd` (same builder) | Add the GLB under the player as `Rig` replacement. Limb pivots `ArmL/ArmR/LegL/LegR` are Empty nodes — re-point `_limb_pivot` lookups at them (`ModelLoader.get_limb_pivot(root, "ArmL")`). Gun: parent `load_weapon()` under `GunMount` (`ModelLoader.get_gun_mount(root)`, Godot (0.35, 1.25, 0.35)). `MuzzleFlash`/`MuzzleLight` stay as Godot nodes, re-parented to the weapon's `Muzzle` node. Head sphere radius differs from the old 0.26 — camera/aim code uses positions, not the head mesh, so no change needed. |
| `vehicle_*.glb` | `vehicle.gd::_build_car()` + `_add_box()` | `vehicle.gd` | Add the GLB as `BodyRoot` replacement (lean/roll/bob still animate `BodyRoot`). Wheels: `ModelLoader.get_wheel_pivots(root)` → `[FL, FR, RL, RR]`; spin each pivot's **child meshes** (not the pivot) on X for rolling, rotate the front pivots on Y for steering — same as the old `_wheel_nodes`/`_front_pivots`. Seats (`_seat_offsets`) and the `BoxShape3D` collider are unchanged (2.0×1.1×4.2 at y 0.7). |
| `house.glb` | `map.gd::_build_house()` | `map.gd` | Instance at the `HOUSE_SPOTS` position, scale 1. Door faces +Z like the old build; loot points (`±width/4, ±depth/4`) are unchanged. Collision: add the same wall/floor `StaticBody3D` boxes as before — the GLB carries **visuals only, no colliders**. Roof has no collision (same as before). |
| `weapon_*.glb` | `player.gd` gun box (`_gun_mesh`) | `player.gd` | Parent under `GunMount`, scale 1, no rotation (muzzle already +Z). Muzzle flash: use `ModelLoader.get_muzzle(weapon_root)`. |
| `tree_*.glb` | `map.gd::_build_trees()` trunk + canopy meshes | `map.gd` | Instance with the same random scale (0.8–1.6) and Y rotation. No colliders (same as before). |
| `crate.glb` / `barrel.glb` | `map.gd` breakable cover meshes | `map.gd` / `breakable.gd` | Visual swap only; HP/collision unchanged. |
| `civilian_*.glb` | — (new) | `scripts/civilian.gd` + `civilian_manager.gd` (separate specialist) | Load via `ModelLoader.load_civilian(kind)`. Limb pivots `ArmL/ArmR/LegL/LegR` exist for walk/escort poses. **No children exist in this game** — civilians are adult men and women only (user order 2026-12-02). |

## Icons

`../icons/` — 73 original icons (93 PNG files: 128×128 + 256×256 for the
20 main-menu ones), RGBA, one style guide (warm off-white stroke, amber
accent, teal secondary, red only for close/fire/danger). Covers all 54
items in `research-reference/reference-summary.md` §5 plus extras
(`crosshair`, `trophy`, `bot`, `solo`, `car`, `loot`, `search`, `home`,
`plus`, `back`, `mic_muted`, `speaker_muted`, …). Regenerate with
`../icons/build_icons.py`. Checklist mapping (54 items → icon file):

* Lobby (16/16): play→`play.png`, profile→`profile.png`,
  friends→`friends.png`, settings→`settings.png`, mail→`mail.png`,
  coins→`coins.png`, missions→`missions.png`, inventory→`backpack.png`,
  characters→`character.png`, weapons→`weapon.png`/`rifle.png`,
  map→`map.png`, LAN/host→`host.png`, join→`join.png`,
  help→`help.png`, boot camp→`bootcamp.png`, exit→`exit.png`.
* HUD (30/30): joystick→`joystick.png`, fire→`fire.png`,
  scope→`crosshair.png`, jump→`jump.png`, crouch→`crouch.png`,
  prone→`prone.png`, reload→`reload.png`, grenade→`grenade.png`,
  heal→`health.png`, backpack→`backpack.png`, sprint→`sprint.png`,
  free-look→`eye.png`, mic→`mic.png` (+`mic_muted.png`),
  speaker→`volume.png` (+`speaker_muted.png`), minimap→`minimap.png`,
  compass→`compass.png`, kill-feed skull→`skull.png`,
  vehicle→`steering.png` (+`car.png`), passenger→`seat.png`,
  door→`door.png`, revive→`revive.png`, parachute→`parachute.png`,
  plane→`plane.png`, zone timer→`clock.png`, HP→`health.png`,
  shield→`shield.png`, ammo→`ammo.png`, weapon slots→`rifle.png`/
  `pistol.png`, pick-up→`pickup.png`, pause→`pause.png`,
  settings→`settings.png`, chat→`chat.png`, quick-message→`quickmsg.png`,
  ping→`ping.png`, emote→`emote.png`.
* Match-flow (8/8): plane→`plane.png`, parachute-open→`parachute_open.png`,
  zone warning→`zone_warning.png`, final circle→`final_circle.png`,
  winner→`winner.png` (+`trophy.png`), placement→`placement.png`,
  XP star→`star.png`, play-again→`play_again.png`.
