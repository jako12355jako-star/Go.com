# Scene Match — Desert Storm (S1)

**STATUS: HELD — resumes in Stage 2.** Order reversed 2026-12-02 21:26 EET:
Stage 1 (engines + integrations) first; the menu/HUD rebuild and its
screenshot proof are Stage 2 and wait until Stage 1 is proven working.
No fresh screenshots are taken under this hold, no game file is edited,
and no verdict is recorded against the old build.

## Harness (ready, verified)

- `tests/scene_match.gd` + `tests/scene_match.tscn` — one scene per
  Xvfb run, real GL viewport PNG at 1280x720. Drives the game only
  through its own public API (teleports with `in_plane=false`,
  `vehicle.enter()`, `player._shoot()` / `throw_grenade()` /
  `deploy_parachute()`, world zone vars, `bot.take_damage()`,
  `main._select_character()` / `_select_map()`). Never edits game code.
- Smoke test passed 2026-12-02 19:22 UTC: scene 01 (main menu),
  exit 0, `screenshots/scene-01-main-menu.png` (1280x720), zero script
  errors (only the benign VM ALSA "no sound card" error). That PNG is
  **pre-hold / stale** — Stage 2 re-captures it after F2's rebuild lands.
- The 20-scene batch started 19:22 UTC was STOPPED on the redirect
  (scene 02 never captured); nothing else was produced.
- Compare builder: `/tmp/make_compare.py <target.webp> <shot.png>
  <out.png> <title>` — stacked target-over-screenshot PNG, 1280 wide.

## Stage 2 runbook (when F2's layout rebuild lands)

```bash
# Menu (target inside-01) and HUD/combat (target inside-02):
./tests/run_scene_match.sh 01 02
# Full 14-scene capturable sweep:
./tests/run_scene_match.sh 01 02 03 04 05 06 07 09 10 12 13 14 15 20
# Comparisons (example):
python3 /tmp/make_compare.py \
  concept-art/media-generation-desert-storm-inside-01-main-me-0-2238be68-f2d4-419f-8636-7e07fda218f1.webp \
  screenshots/scene-01-main-menu.png screenshots/compare-01-main-menu.png "01 main menu"
python3 /tmp/make_compare.py \
  concept-art/media-generation-desert-storm-inside-02-combat-0-5ee81134-ced0-467d-bf25-276375228005.webp \
  screenshots/scene-02-combat.png screenshots/compare-02-combat.png "02 combat"
```

Per-scene verdicts (PASS / FAIL / BLOCKED) and the per-element
match/fail table for 01/02 go in this file in Stage 2. The parent
judges from the raw screenshots + comparisons; "improved" is not a
verdict — only MATCH or FAIL per element.

## Reachability (from code, 2026-12-02 — durable, not build-dependent)

Capturable (14): 01 menu, 02 combat, 03 driving, 04 plane-drop,
05 character-select, 06 map-select, 07 looting, 09 zone, 10 sniper
(aimed rifle from mountain; no sniper weapon/scope in game),
12 victory (winner panel exists, `world.gd:_show_winner`),
13 explosion (real grenade, fuse ~2 s), 14 river (swimmable),
15 landing (parachute), 20 final-circle (zone phase 5, radius 8 m).

BLOCKED — system does not exist in the game, no screenshot is faked:

| scene | missing | owner |
|---|---|---|
| 08 night | `day_night.gd` ORPHAN, no node; `dynamic_lights.gd` ORPHAN | INT2 (Sprint 2 Sky3D day/night) |
| 11 tank | no drivable tank; only `treasure_map.gd` "not drivable yet" markers | INT3 (Sprint 5) |
| 16 market | no market/shops/gas station in map; only orphan `world_forge` "East Market" | INT2 (Sprint 4 archetypes) |
| 17 helicopter | zero references in `scripts/` | INT3 (Sprint 5) |
| 18 melee | zero `melee`/`knife` references in `scripts/` | unassigned (weapons — INT3) |
| 19 revive | zero `revive`/`downed` references in `scripts/` | unassigned (new system) |

## Notes for Stage 2

- World scenes wait out the cinematic intro flyover (~8.2 s) before
  driving/shooting; the plane flies until t=14 s (plane-drop shot
  9.5 s, landing shot 16.0 s).
- HUD shots are taken with touch controls OFF (desktop Xvfb run);
  the targets show touch UI — record that as a per-element difference,
  do not enable the setting in the harness (it would rewrite the
  user's `user://settings.cfg`).
- F2 state at hold time (19:24 UTC): `tools/make_environment.gd`
  (F2's cinematic-environment builder) still running; menu files
  (`main.gd`, `ui_theme.gd`, `touch_controls.gd`, `main.tscn`) last
  saved 19:12–19:13 UTC — no rebuilt menu/HUD had landed yet.
