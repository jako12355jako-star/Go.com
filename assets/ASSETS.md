# Dust Valley Royale — Asset Inventory

## Legal boundary & attribution

Original assets only. No PUBG / Free Fire assets, no copyrighted material, no video clips embedded as game assets.
No dark web / Tor / illegal networks used. Nothing was downloaded, extracted or reused from any commercial game; no pirated games, no asset ripping.
Sources: public internet only; open-source / public-domain / CC-licensed material; Godot Asset Library; and this project's own generated/synthesised assets.
NOTE — claimed Meta licence: the user has said they hold a Meta licence making them 'free to do anything'. That claim is UNVERIFIED — no licence document was provided — and it is NOT treated here as authorisation to copy PUBG/Free Fire or any commercial game assets, download pirated games, or use the dark web. This pack stays original / open-source / licensed / generated only.
Generated images: 4 (image model — the tool allows max 4 calls per response, so road/water textures and all particles were built procedurally in Python instead).
SFX: synthesised with numpy + Python `wave` (44.1 kHz, mono, 16-bit PCM). NPC voice lines: synthetic speech via Google Text-to-Speech (gTTS) — machine voice, no human recorded.
Godot auto-generated `*.import` files are not listed (editor metadata, not assets).

## Verification — 2026-12-02

Every file listed below was checked against disk and verified: `file` on all PNGs (correct format and dimensions), `ffprobe` on all WAVs (valid, non-zero duration). Audit result: 0 missing, 0 unreadable. Logo and menu background were also visually inspected.

## Pending

None. All planned assets for this pack are complete and verified. No placeholders were needed.

| File | Size | Purpose | Method |
|---|---|---|---|
| `README.md` | 1.1 KB | Notes left by a concurrent asset pass (found in tree) | found in tree (concurrent pass) |
| `build_images.py` | 5.7 KB | Build script — resizes generated images, procedurally builds road/water textures + particles | found in tree (concurrent pass) |
| `build_sfx.py` | 6.3 KB | Build script — synthesises the 19 required SFX with numpy + wave | found in tree (concurrent pass) |
| `images/logo.png` | 1.25 MB | Game logo — 'Dust Valley Royale' desert emblem, RGBA with transparent corners (1024x1024) | generated (image model); corners made transparent (PIL) |
| `images/menu_background.png` | 2.38 MB | Main-menu background — cinematic desert battlefield at sunset, no text (1920x1080) | generated (image model) |
| `particles/dust.png` | 4.2 KB | Particle sprite — soft tan dust puff, radial gradient, RGBA (128x128) | procedural (Python/PIL radial gradient) |
| `particles/muzzle.png` | 6.6 KB | Particle sprite — yellow muzzle-flash star, RGBA (128x128) | procedural (Python/PIL radial + star) |
| `particles/smoke.png` | 4.3 KB | Particle sprite — grey smoke puff, radial gradient, RGBA (128x128) | procedural (Python/PIL radial gradient) |
| `sfx/README_SFX.md` | 1.1 KB | Found in tree (concurrent pass) | found in tree (concurrent pass) |
| `sfx/brake_screech.wav` | 21.6 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/braking.wav` | 68.9 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/car_engine.wav` | 172.3 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/car_engine_loop.wav` | 86.2 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/crash.wav` | 86.2 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/door.wav` | 60.3 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/door_open.wav` | 15.1 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/explosion.wav` | 129.2 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/footstep_run.wav` | 3.1 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/footstep_walk.wav` | 3.9 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/footsteps_run.wav` | 51.7 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/game_start.wav` | 129.2 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/generate_sfx.py` | 6.3 KB | Found in tree (concurrent pass) | found in tree (concurrent pass) |
| `sfx/gun_pistol.wav` | 13.8 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/gun_rifle.wav` | 21.6 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/gun_shotgun.wav` | 43.1 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/gun_smg.wav` | 34.5 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/gunshot_pistol.wav` | 5.2 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/gunshot_rifle.wav` | 7.8 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/gunshot_shotgun.wav` | 15.1 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/gunshot_smg.wav` | 3.9 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/landing_dust.wav` | 13.0 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/npc_cover_me.wav` | 89.0 KB | NPC voice callout — 'Cover me!' (synthetic TTS) | generated (Google TTS synthetic voice, 44.1 kHz) |
| `sfx/npc_enemy_spotted.wav` | 120.0 KB | NPC voice callout — 'Enemy spotted!' (synthetic TTS) | generated (Google TTS synthetic voice, 44.1 kHz) |
| `sfx/npc_need_help.wav` | 91.0 KB | NPC voice callout — 'Need help!' (synthetic TTS) | generated (Google TTS synthetic voice, 44.1 kHz) |
| `sfx/npc_reloading.wav` | 95.2 KB | NPC voice callout — 'Reloading!' (synthetic TTS) | generated (Google TTS synthetic voice, 44.1 kHz) |
| `sfx/parachute.wav` | 172.3 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/parachute_open.wav` | 21.6 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/pickup.wav` | 5.2 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/plane_engine.wav` | 258.4 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/plane_engine_loop.wav` | 86.2 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/reload.wav` | 8.5 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/rocket_launch.wav` | 34.5 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/speed_whoosh.wav` | 25.9 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/teammate_join.wav` | 17.6 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/teammate_ping.wav` | 43.1 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/ui_click.wav` | 6.9 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/water.wav` | 258.4 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/water_splash.wav` | 19.4 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/wheel_roll.wav` | 43.1 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/wheels_dust.wav` | 86.2 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/wind.wav` | 258.4 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `sfx/wind_loop.wav` | 86.2 KB | SFX — see SFX_LIST.md | found in tree (concurrent pass, 22.05 kHz) |
| `sfx/zone_warning.wav` | 86.2 KB | SFX — see SFX_LIST.md | synthesised (numpy + wave, 44.1 kHz) |
| `textures/dirt.png` | 611.4 KB | Terrain texture — cracked desert dirt with pebbles, tileable (512x512) | generated (image model) |
| `textures/grass.png` | 605.2 KB | Terrain texture — dry desert grass / sandy ground, tileable (512x512) | generated (image model) |
| `textures/road.png` | 79.3 KB | Terrain texture — asphalt road with edge lines + dashed centre line, tileable (512x512) | procedural (Python/PIL tileable noise) |
| `textures/water.png` | 75.8 KB | Terrain texture — blue water with wave noise, tileable (512x512) | procedural (Python/PIL tileable noise) |

Total files listed: 57
