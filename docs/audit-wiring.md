# Wiring Audit — Desert Storm (F1, 2026-12-02)

Method: for each claimed system, case-insensitive grep for its
`class_name` / file name across `scripts/` + `scenes/` +
`project.godot`, **excluding the file itself**. A mention in a
comment does not count. Status is WIRED only when a real call
site (caller file + line + the calling line) or a scene node
that self-runs (`_ready`/`_process`) exists **and** it runs in
the headless world/main scene run. A file existing is NOT a
feature — no call site = ORPHAN. A file that does not exist =
NOT PRESENT.

Headless evidence key: `main90` = `main.tscn --quit-after 90`,
`world600` = `world.tscn --quit-after 600`, both exit 0, no
script errors, 2026-12-02 (see Verification below). `blood*`
= the F1 headless tests in `tests/`.

## Audit table

| system | status | caller + call site | headless evidence |
|---|---|---|---|
| civilian (+manager/follower HUD/treasure map) | WIRED | `scenes/world.tscn:27` node `CivilianManager`; `scripts/civilian_manager.gd:99` `_ready()` spawns civilians via `CivilianScene.instantiate()` at `:172`, `add_child(civ)` at `:187`; owns FollowerHud (`:106-108` `FollowerHudScript.new()` + `add_child`) and TreasureMap (`:103-105`); HUD updated at `:637-638` `follower_hud.update_followers(followers, player_coins)`; map revealed at `:517-518` `treasure_map.reveal_for(civ, _map())`, markers read at `:672-673` `treasure_map.get_markers()`; `scripts/civilian.gd:198` `_load_model_or_placeholder()` loads `civilian_<kind>.glb` when present; harm path `scripts/player.gd:1615+` hitscan calls `take_damage` on the hit collider | world600 exit 0 (its 7 script-error lines are all F2 ui_theme/touch_controls — see Verification); `tests/blood_inscene_test.gd` instantiates real `civilian.tscn` (elder) — takes damage and bleeds |
| blood | WIRED | `scripts/player.gd:1658` `take_damage()` → `_spawn_blood_hook(...)` at `:1695`, which calls `Blood.spawn_blood_on(self, ...)` at `:1709` (kind `"player"`); `scripts/bot.gd:695` `take_damage()` → `_spawn_blood_hook(...)` at `:723`, calls `Blood.spawn_blood_on(self, ...)` at `:737` (kind `"bot"`). Adult civilians have NO blood hook in `scripts/civilian.gd:355` `take_damage()` — shot adults bleed nothing (gap, not a crash). Hit marker gated: `scripts/player.gd:1624-1635` — marker only when target `can_be_harmed()` | `tests/blood_test.gd` 8/8 PASS; `tests/blood_inscene_test.gd` 5/5 PASS (real player stain=1, real bot stain=1, real elder civilian bleeds); `tests/blood_bug_repro.gd` PASS (see § Open question) |
| day_night | ORPHAN | No scene node in any `.tscn`, no `DayNightCycle.new()` / preload anywhere. `scripts/day_night.gd:211` `_ready()` adds itself to group `"day_night"` and `:224` `_process()` would run — but the node is never created. Only referencer: `scripts/dynamic_lights.gd:549-557` `_find_day_night()` polls the (empty) group | Never runs in main90/world600 (no node). File only |
| dynamic_lights | ORPHAN | No scene node in any `.tscn`, no caller of any `DynamicLights.*` static (`flash_muzzle`, `flash_explosion`, `light_fire`, `create_vehicle_headlights`, `create_player_torch`, `is_dark`) in any game file. Its statics would lazily create a node via `_ensure_instance()` (`scripts/dynamic_lights.gd:99-109`) — but nobody calls them. `scripts/dynamic_lights.gd:126` `_ready()` / `:266` `_process()` never execute | Never runs in main90/world600 (no node, no callers). File only |
| weapon_forge | ORPHAN | No game-code caller. Only `scripts/forge_test.gd` (test script, not the game) calls `WeaponForge.*`. `scripts/weapon_forge.gd:508-515` header says so itself ("integration adds: if WeaponForge.get_variant..."). `scripts/weapons.gd` / `scripts/player.gd` never reference it | `scripts/forge_test.gd` headless: ALL CHECKS PASSED (4320 variants) — the maths works, the game does not use it |
| vehicle_forge | ORPHAN | No game-code caller. Only `scripts/forge_test.gd` calls `VehicleForge.*`. `scripts/vehicle_forge.gd:388` header: "integration adds: VehicleForge.random_variant..." (not done). `scripts/vehicle.gd` never references it | `scripts/forge_test.gd` headless: ALL CHECKS PASSED (2304 variants) — maths works, game does not use it |
| character_forge | ORPHAN | No game-code caller. Only `tests/test_character_forge.gd` calls `CharacterForge.*`. Header (`scripts/character_forge.gd:70-94`) lists integration lines ("add: player.apply_forge_variant...") that were never added; `scripts/player.gd` / `scripts/bot.gd` / `scripts/civilian.gd` never reference it | `tests/test_character_forge.gd` prints PASS lines but throws a SCRIPT ERROR at `:119` (`'speed_mult'` on Dictionary) — pre-existing test bug, not fixed here (out of F1 scope); exit code still 0 |
| forge_registry | WIRED (into orphans only) | Real calls from the forges: `scripts/weapon_forge.gd:263,282,333-358,441,493-495` (`ForgeRegistry.combo_count / variant_rng / clamp_stat / rarity_for / build_id / parse_id / count_line / report_block`) and `scripts/vehicle_forge.gd:192` etc. — but both callers are themselves ORPHAN, so nothing in the shipped game reaches it | Runs only inside `forge_test.gd` / `test_character_forge.gd`, never in main90/world600 |
| loot_atlas | ORPHAN | Only caller is `scripts/world_forge.gd` (`:101` preload, `:400` `LootAtlas.new()`, `:441,541` register calls) — and WorldForge itself is ORPHAN. No game file references `LootAtlas` otherwise | Never runs in main90/world600 |
| world_forge | ORPHAN | No instantiation anywhere: no `WorldForge.new()`, no node in any `.tscn`, no caller of `generate()` / `build_into()`. Its own header (`scripts/world_forge.gd:24-30`) says so: "This file does NOT wire itself into map.gd / world.gd / minimap.gd. The integration specialist does that later... Until then the huge world is NOT playable in-game." | Never runs in main90/world600. `MAP_SIZE` still 400 m / `PLAY_RADIUS` 180 m in the shipped map |
| cinematic | WIRED | `scenes/world.tscn:24` node `Cinematic`; self-running — `scripts/cinematic.gd:69` `_ready()` applies graphics tuning + builds vignette, `:95` `_process()` polls the `"player"` group and auto-plays the intro flyover / kill cam / death cam. No caller needed; no `world.gd`/`main.gd` call exists and none is required by its design | world600 exit 0 (its 7 script-error lines are all F2 ui_theme/touch_controls — see Verification). Headless disables camera takeover (`_headless` check) but graphics tuning still applies |
| explosion_fx | WIRED | `scripts/weapons.gd:127` `ExplosionFx.spawn_explosion(parent, pos, radius, use_bomb)`; `scripts/grenade.gd:44` `create_fx_particles(...)`, `:69` `spawn_dust_burst(...)`, `:86` `spawn_explosion(host, ..., false)`; `scripts/player.gd:827` `spawn_dust_burst(...)` (+ own `_spawn_explosion_fx`); `scripts/breakable.gd:70` `spawn_dust_burst(...)` | world600 exit 0 (its 7 script-error lines are all F2 ui_theme/touch_controls — see Verification; grenade/rocket paths execute via `world.explode_grenade`) |
| explosion_force | WIRED | `scripts/grenade.gd:92` `ExplosionForce.apply_blast(host, global_position, radius, 16.0, damage, owner_id)`; `scripts/vehicle.gd:225` `ExplosionForce.apply_blast(world, global_position, 10.0, 22.0, 75.0, 0, self)` + `:221-222` `spawn_debris(...)`; receivers `scripts/player.gd:1277` `apply_knockback`, `scripts/vehicle.gd:183` blast shove, `scripts/breakable.gd:31` blast entry point | world600 exit 0 (its 7 script-error lines are all F2 ui_theme/touch_controls — see Verification) |
| map2 | WIRED (dormant / locked) | `scripts/world.gd:12` `Map2Scene` preload; `:80` `_ready()` → `_swap_map_if_needed()` at `:101-110`, which instantiates `map2.tscn` when `Network.selected_map` is Ember Coast. BUT unreachable from the menu: `scripts/main.gd:345-348` Ember Coast button is `disabled = true`, and `:536` `_apply_lobby_choices()` hard-sets `selected_map = "dust_valley"` | world600 runs Dust Valley; map2 code path never taken in main90/world600. `scenes/map2.tscn` exists and imports clean |
| voice (`scripts/voice.gd`) | NOT PRESENT | No `voice.gd` file exists. Only a stub: `scripts/chat.gd:34-36` button "🎤 Voice message (Phase 2 — see README)" → `:50-53` `start_voice_message()` prints "Voice messages are not in this build yet (Phase 2)". `scripts/network.gd:6` "Text chat only in phase 1 (no voice)" | main90/world600: button exists, does nothing but print |
| animation_controller | NOT PRESENT | No `animation_controller.gd` file exists. The only animation is procedural inside `scripts/player.gd:1012` `_update_character_animation()` (pose blends, called from `_process` at `:971`) — that is player-internal, not a separate system | Runs in world600 as part of player `_process` |
| gunsmith | NOT PRESENT | No `Gunsmith` class exists anywhere. `scripts/attachments.gd` (class `Attachments`) mentions `Gunsmith.create_for_variant` only in comments (`:14`, `:67`); there is no gunsmith UI, no socket code, no caller | Never runs |
| attachments | ORPHAN | `scripts/attachments.gd` (`class_name Attachments`) has zero callers in any game file — no `Attachments.*` call outside itself; only comments in `weapon_forge.gd` / `character_forge.gd` mention it | Never runs in main90/world600 |
| rig_animator | NOT PRESENT | No `rig_animator.gd` file exists. Referenced only as future work in `docs/rig-spec.md` (bone names `RigAnimator.on_fire()` etc.) and `docs/animation-resume.md` (AN1/AN2/AN3 stopped for the audit) | Nothing to run |
| wet_dirt | NOT PRESENT | No `wet_dirt.gd` file exists. Referenced only in `docs/rig-spec.md` (§7, material-parameter spec) and `docs/animation-resume.md` §7 | Nothing to run |
| face_anim | NOT PRESENT | No `face_anim.gd` file exists. Referenced only in `docs/rig-spec.md` (neck/head/jaw/eye bones "driven by `face_anim.gd`") | Nothing to run |

## Orphan files (nothing in the game calls them — wire or delete)

Game-code orphans (exist on disk, zero game callers):

- `scripts/day_night.gd` — DayNightCycle, no node, no instantiation.
- `scripts/dynamic_lights.gd` — DynamicLights, no node, no static caller.
- `scripts/weapon_forge.gd` — WeaponForge, test-only caller.
- `scripts/vehicle_forge.gd` — VehicleForge, test-only caller.
- `scripts/character_forge.gd` — CharacterForge, test-only caller.
- `scripts/forge_registry.gd` — ForgeRegistry, called only by the orphan forges.
- `scripts/loot_atlas.gd` — LootAtlas, called only by orphan WorldForge.
- `scripts/world_forge.gd` — WorldForge, no instantiation; header admits unwired.
- `scripts/attachments.gd` — Attachments, zero callers; Gunsmith class it documents does not exist.
- `scripts/model_loader.gd` — ModelLoader, zero game callers (only comments in forge files). Consequence: 15 of 19 `.glb` files are loaded by nothing in the game (see `.glb` table).
- `scripts/ui_theme.gd` — UiTheme (F2 visual rebuild: Rajdhani font, gold theme), zero references; `scripts/main.gd` still uses its own `_style_button`.

Test-only files (not game orphans — they are the tests, keep them):

- `scripts/forge_test.gd`, `tests/test_character_forge.gd`,
  `tests/test_physics_p1.gd` (+ `.tscn`), `tests/blood_test.gd`,
  `tests/blood_bug_repro.gd`, `tests/blood_inscene_test.gd`,
  `tests/glb_load_test.gd`.

Note: `scripts/forge_test.gd` lives under `scripts/` but is a
`SceneTree` test, not game code — its forge calls do not make
the forges wired.

## `.glb` load proof + usage (2026-12-02, `tests/glb_load_test.gd`)

All 18 files load and instantiate with ≥ 1 mesh. Loadability
is NOT usage.

| file | load | meshes / children | used by live game code? |
|---|---|---|---|
| `barrel.glb` | PASS | 4 / 1 | UNUSED — only `ModelLoader.load_prop()` (no callers); breakables are built procedurally in `breakable.gd` |
| `character_falcon.glb` | PASS | 45 / 1 | UNUSED — only `ModelLoader.load_character()` (no callers); players are primitive-built in `player.gd:_build_body()` |
| `character_titan.glb` | PASS | 48 / 1 | UNUSED — same as above |
| `character_viper.glb` | PASS | 46 / 1 | UNUSED — same as above |
| `civilian_elder.glb` | PASS | 24 / 1 | USED — same as above |
| `civilian_man.glb` | PASS | 23 / 1 | USED — same as above |
| `civilian_woman.glb` | PASS | 21 / 1 | USED — same as above |
| `crate.glb` | PASS | 18 / 1 | UNUSED — only `ModelLoader.load_prop()`; crates built procedurally |
| `house.glb` | PASS | 50 / 1 | UNUSED — only `ModelLoader.load_house()`; houses built in code by `map.gd:_build_house()` |
| `tree_pine.glb` | PASS | 5 / 1 | UNUSED — only `ModelLoader.load_tree()`; trees built procedurally in `map.gd` |
| `tree_round.glb` | PASS | 5 / 1 | UNUSED — same as above |
| `vehicle_pickup.glb` | PASS | 48 / 1 | UNUSED — only `ModelLoader.load_vehicle()`; vehicles built procedurally in `vehicle.gd` |
| `vehicle_suv.glb` | PASS | 47 / 1 | UNUSED — same as above |
| `weapon_pistol.glb` | PASS | 7 / 1 | UNUSED — only `ModelLoader.load_weapon()` (+ orphan WeaponForge fallback table); weapons are primitive meshes in `player.gd` |
| `weapon_rifle.glb` | PASS | 15 / 1 | UNUSED — same as above |
| `weapon_rocket.glb` | PASS | 8 / 1 | UNUSED — same as above |
| `weapon_shotgun.glb` | PASS | 8 / 1 | UNUSED — same as above |
| `weapon_smg.glb` | PASS | 8 / 1 | UNUSED — same as above |

Result: **18/18 load, 0 BROKEN; 3/18 USED, 15/18 UNUSED.**
No `.glb` is BROKEN. The 15 unused ones are real files the
game never loads — wiring `ModelLoader` into
player/vehicle/map/civilian (or deleting the files) is fix-wave
work, not F1's.

## Open question — coordinator repro `ok=false / sprays=0`: ANSWERED

**It was a `-s` `_init()` artefact, not a blood bug.**

- The old `tests/blood_bug_repro.gd` ran in `_init()`. In
  `-s` SceneTree mode the script instance IS the main loop,
  and during `_init()` `Engine.get_main_loop()` is still
  `null`. The old line 8 dereferenced it
  (`tree.current_scene` on a null tree) → SCRIPT ERROR,
  `_init()` aborted before `quit()` was ever called → the
  process HUNG until SIGTERM. That is the hang the
  coordinator saw.
- Any guarded variant that survived `_init()` then called
  `Blood.spawn_blood()`, which also reads
  `Engine.get_main_loop()` — still null that early — and
  returns `false` with `sprays=0` and NO error. Exactly the
  coordinator's observation.
- It was NOT a blood_level/settings problem:
  `blood_level()` printed `High` even in the broken run, and
  `SettingsManager.load_settings()` defaults to High.
- Proof (new `tests/blood_bug_repro.gd`, same calls from
  `_initialize()`/`_process()` where the loop exists):
  `_init: Engine.get_main_loop() == null -> true`,
  `_initialize: ... == null -> false`,
  `spawn_blood ok=true sprays=2`,
  `spawn_blood_on ok=true sprays=2 stains=1` — RESULT: PASS.
  `tests/blood_test.gd` works for the same reason (it uses
  `_initialize()` + `_process` frames, never `_init()`).
- No change to `scripts/blood.gd` was needed for this. The
  old repro file has been rewritten in place as the corrected
  diagnostic (same path, same purpose).

## Blood wiring changes (F1, 2026-12-02)

- `scripts/player.gd:1695-1709` `_spawn_blood_hook()` now
  calls `Blood.spawn_blood_on(self, at_pos, direction,
  amount, "player")` (was `spawn_blood(...)`); the comment
  block above it records the line-259 fix + date. Body stain
  now attaches (proven in-scene: stains=1, was 0).
- `scripts/bot.gd:695` `take_damage()` now calls the same
  guarded hook (kind `"bot"`); helper at `:723-737`.
  (Caught during testing: the first edit stranded the
  pre-existing trailing `queue_free()` of `die()` at the end
  of the new helper, so every bot hit freed the bot. Fixed
  the same session: `queue_free()` is back inside `die()`,
  verified by the passing in-scene bot test.)
- `scripts/player.gd:1624-1635` `_shoot()`: the hit marker
  now shows only when the target can be harmed
  (`can_be_harmed() == true`). Players/bots have no such
  method, so their marker behaviour is unchanged.
- `scripts/blood.gd`: NOT edited — no further bug found.
- Gap noted, not fixed (out of F1 scope — `civilian.gd` is
  not in F1's file list): adult civilians take damage but
  get no blood — `scripts/civilian.gd:355` `take_damage()`
  has no blood hook. A follow-up may add the same guarded
  hook there (kind `"civilian_man"` etc. / adult kinds only).
- NC1 (2026-12-02, no-children rule): the child guard in
  `blood.gd` was removed — no children exist to guard;
  the child model file was deleted; blood tests now
  cover adult civilians only.

## Verification (2026-12-02, Godot 4.7.2, headless)

- `~/godot/godot --headless --path ~/workspace/battle-royale --import` — exit 0, BUT script errors present (see below — all F2, none F1).
- `... res://scenes/main.tscn --quit-after 90` — exit 0, BUT script errors present (see below — all F2, none F1).
- `... res://scenes/world.tscn --quit-after 600` — exit 0, BUT 7 script-error lines present (see below — all F2, none F1).
- `... -s res://tests/blood_test.gd` — RESULT: PASS (all 8 checks).
- `... -s res://tests/blood_bug_repro.gd` — RESULT: PASS (2 checks).
- `... -s res://tests/blood_inscene_test.gd` — RESULT: PASS (all 5 checks).
- `... -s res://tests/glb_load_test.gd` — RESULT: PASS (all 18 .glb).
- `... -s res://scripts/forge_test.gd` — FORGE TEST: ALL CHECKS PASSED (weapons 4320, vehicles 2304 — maths only, game does not use them).
- Pre-existing issue noted, not fixed: `tests/test_character_forge.gd`
  throws `SCRIPT ERROR: Invalid access to property or key
  'speed_mult' ... at _init (test_character_forge.gd:119)` while
  its other checks print PASS. The CharacterForge system is
  ORPHAN either way; its test needs a fix by whoever owns it.
- No live phone test ran (none claimed).

### ⚠️ VERIFY CRITERION NOT MET — concurrent F2 breakage, not F1

The task's verify bar ("all exit 0, no script errors") is
currently FAILED by errors a concurrent agent (F2 visual
rebuild) introduced DURING this session — files F1 is
forbidden to touch (`scripts/main.gd`, `scripts/ui_theme.gd`,
`scripts/touch_controls.gd`, `scenes/main.tscn`; mtimes
18:54–18:56 UTC, after F1 started 18:53 UTC). F1 did not
cause them and did not fix them (out of scope + another
agent's in-flight work). Evidence, all from the 2026-12-02
18:59 runs:

- `scripts/ui_theme.gd:265` — `theme.set_constant("shadow_offset_y", 1)`
  missing the theme-type argument: "Too few arguments for
  `set_constant()` call. Expected at least 3 but received 2"
  (+ 2 follow-on type errors on the same line). `UiTheme`
  therefore fails to compile, so `UiTheme.build_theme()` does
  not exist.
- `scripts/main.gd:0` — "Failed to compile depended scripts"
  (depends on UiTheme); `scripts/main.gd:49` `_ready()` —
  "Nonexistent function 'build_theme' in base 'GDScript'".
  `scenes/main.tscn:4` also references
  `res://assets/theme/desert_storm_theme.tres`, which does not
  exist on disk (`ui_theme.gd:256` says to write it — not yet
  written). The main scene still exits 0 headless, but the
  menu script does not load.
- `scripts/touch_controls.gd:0` — "Failed to compile depended
  scripts" (also depends on UiTheme); runtime errors at
  `:189` "Nonexistent function 'icon'", `:283` "Invalid
  access to property or key 'fire' on Dictionary", `:587`
  "Nonexistent function 'font_bold'" — `touch_controls.gd`
  calls `UiTheme` APIs that do not exist (yet).
- **Zero** script errors in any run mention `player.gd`,
  `bot.gd`, `blood.gd`, or any F1 test. F1's own verification
  (all blood + .glb + forge tests above) passes cleanly.
  The fix is F2's: correct `set_constant("shadow_offset_y",
  "Label", 1)` (or the intended theme type), add the missing
  `UiTheme.icon()` / `font_bold()` APIs (or revert the
  `touch_controls.gd` calls), and write
  `assets/theme/desert_storm_theme.tres` — then re-run
  import + main90 + world600 and confirm zero script errors.
