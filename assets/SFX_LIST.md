# Dust Valley Royale — SFX List

Updated 2026-12-02 (Phase 2). All 45 WAVs verified on disk: **44.1 kHz mono
16-bit PCM**, durations as listed below. All sounds are original synthesis
(numpy + Python `wave`, generator `assets/sfx/improve_sfx.py`) except the
4 NPC callouts, which are synthetic machine TTS (gTTS) — no human recorded.
No copyrighted audio, no recordings from other games. No music.

Events are defined in `scripts/sfx.gd` (33 events). Files marked "alias" are
alternate filenames the manager falls back to.

| File | Duration | In-game event / trigger |
|---|---|---|
| `sfx/gunshot_rifle.wav` | 0.30 s | Rifle shot (primary) |
| `sfx/gunshot_pistol.wav` | 0.20 s | Pistol shot (primary) |
| `sfx/gunshot_shotgun.wav` | 0.55 s | Shotgun blast (primary) |
| `sfx/gunshot_smg.wav` | 0.40 s | SMG shot (primary) |
| `sfx/gun_rifle.wav` | 0.25 s | Rifle shot (alias) |
| `sfx/gun_pistol.wav` | 0.16 s | Pistol shot (alias) |
| `sfx/gun_shotgun.wav` | 0.50 s | Shotgun blast (alias) |
| `sfx/gun_smg.wav` | 0.40 s | SMG shot (alias) |
| `sfx/rocket_launch.wav` | 1.00 s | Rocket launch |
| `sfx/explosion.wav` | 2.00 s | Explosion — grenade / car |
| `sfx/bomb.wav` | 2.20 s | Bomb — rocket-launcher impact (new in Phase 2) |
| `sfx/water_splash.wav` | 0.80 s | Swimming / entering water |
| `sfx/water.wav` | 3.00 s | Water ambience loop near the river (new event in Phase 2) |
| `sfx/wind_loop.wav` | 3.00 s | Wind loop — parachute descent |
| `sfx/wind.wav` | 3.00 s | Wind ambience (alias) |
| `sfx/crash.wav` | 1.00 s | Vehicle crash / accident |
| `sfx/car_engine_loop.wav` | 2.00 s | Car engine loop while driving (primary) |
| `sfx/car_engine.wav` | 2.00 s | Car engine loop (alias) |
| `sfx/wheel_roll.wav` | 1.50 s | Wheel roll loop while driving |
| `sfx/wheels_dust.wav` | 1.00 s | Wheels kicking up dust |
| `sfx/brake_screech.wav` | 0.70 s | Hard braking / stopping (primary) |
| `sfx/braking.wav` | 0.80 s | Braking (alias) |
| `sfx/speed_whoosh.wav` | 0.80 s | Speed whoosh at high speed |
| `sfx/door_open.wav` | 0.70 s | Entering a house — door (primary) |
| `sfx/door.wav` | 0.70 s | Door (alias) |
| `sfx/footstep_walk.wav` | 0.45 s | Walking footsteps (2 steps) |
| `sfx/footstep_run.wav` | 0.50 s | Running footsteps (2 harder steps) |
| `sfx/footsteps_run.wav` | 0.60 s | Running footsteps (alias) |
| `sfx/ui_click.wav` | 0.08 s | Menu button press |
| `sfx/game_start.wav` | 1.50 s | Match start |
| `sfx/parachute_open.wav` | 1.00 s | Parachute deploy (primary) |
| `sfx/parachute.wav` | 2.00 s | Parachute descent (alias) |
| `sfx/plane_jump.wav` | 1.20 s | Jumping from the plane (new in Phase 2) |
| `sfx/plane_engine_loop.wav` | 3.00 s | Plane engine loop at match start (primary) |
| `sfx/plane_engine.wav` | 3.00 s | Plane engine (alias) |
| `sfx/zone_warning.wav` | 1.00 s | Shrinking-zone warning |
| `sfx/teammate_join.wav` | 0.60 s | Teammate joins the room |
| `sfx/teammate_ping.wav` | 0.50 s | Teammate ping |
| `sfx/reload.wav` | 0.70 s | Reloading (3 mechanical stages) |
| `sfx/pickup.wav` | 0.25 s | Collecting loot |
| `sfx/landing_dust.wav` | 0.50 s | Landing from a fall / parachute |
| `sfx/npc_enemy_spotted.wav` | 1.39 s | NPC callout "Enemy spotted!" |
| `sfx/npc_reloading.wav` | 1.10 s | NPC callout "Reloading!" |
| `sfx/npc_cover_me.wav` | 1.03 s | NPC callout "Cover me!" |
| `sfx/npc_need_help.wav` | 1.06 s | NPC callout "Need help!" |

## Phase 2 notes

- The 4 NPC callout WAVs were found to contain **only digital silence**
  (valid files, zero samples) and were regenerated with the same synthetic
  machine-TTS source; verified non-silent (peaks 0.57–0.80).
- New in Phase 2: `bomb.wav`, `plane_jump.wav`, and the `water_ambience`
  event. All 23 re-synthesised files are peak-normalised to 0.95; the older
  alias files peak at 0.9999 (clipped at full scale) and were left untouched.
- Wiring status (Phase 2): `plane_jump` fires on parachute deploy
  (`player.gd`); `wheel_roll` / `wheel_dust` / `speed` fire from
  `vehicle.gd`; `water_ambience` fires from the river Area3D in `map.gd`
  for the local player only; `bomb` fires on rocket impact (`player.gd`).
  No sound has been listening-tested on a device — headless verification
  only.
