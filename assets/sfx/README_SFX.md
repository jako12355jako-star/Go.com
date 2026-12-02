# SFX library — phase 2 status (2026-12-02)

This folder now holds 45 WAVs, all 44.1 kHz mono 16-bit PCM.
Phase 1 had two sets (a 22.05 kHz set from `generate_sfx.py` and a
44.1 kHz set from `../build_sfx.py`). Phase 2 (`improve_sfx.py`,
numpy + scipy, original synthesis only) re-synthesised every weak
22.05 kHz primary at 44.1 kHz with layered bodies — gunshots
(crack + body + low boom + tail), explosion (crack + deep boom +
sub + rumble + debris crackle), footsteps (two-step thumps),
reload (3 mechanical stages), loops (wind/car/plane/wheel, seamless)
and one-shots (brake, whoosh, parachute, door, rocket, teammate) —
and added `plane_jump.wav` (freefall whoosh) and `bomb.wav`
(deeper/longer boom with delayed secondary thump, distinct from
`explosion.wav`). `water.wav` is now wired as event `water_ambience`.

NPC voice callouts (`npc_*.wav`) are synthetic machine speech via
Google Text-to-Speech (gTTS) — a machine voice, no human was
recorded. NOTE: the phase-1 NPC files were valid WAVs of the right
duration but contained only digital silence (all samples zero);
phase 2 regenerated them with gTTS + ffmpeg to 44.1 kHz WAV and
verified non-zero audio (peak 0.57–0.80, RMS ~0.11–0.15).

Both sets are **procedural synthesis / synthetic TTS — no recorded
or copyrighted audio**. No music in this folder by design.

Authoritative inventory: `../ASSETS.md` and `../SFX_LIST.md`.

`scripts/sfx.gd` loads sounds by event name, trying the primary
filename first and then alternate filenames (e.g. `gun_rifle.wav`
for the rifle shot), so either set plays. If a file is deleted, the
game falls back to the procedural sounds in `scripts/weapons.gd`
(gunshots/explosions) or stays silent for that event; the build never
breaks over a missing file. A later assets pass may replace any file
with a real generated/recorded WAV of the same name — no code change
is needed.

Regenerate the local set: `python3 generate_sfx.py` (in this folder).
