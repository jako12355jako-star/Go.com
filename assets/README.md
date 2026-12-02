# Assets

Original assets only. No PUBG / Free Fire names, maps, or copied assets.

## Layout

- `images/` — generated images: `logo.png` (main-menu logo),
  `menu_background.png` (main-menu background). **Pending** — the
  assets pass has not delivered them yet; the menu falls back to a
  plain dark background + text title, and `scripts/main.gd` loads
  them automatically with `FileAccess.file_exists()` when they appear.
- `textures/` — `ground_sand.png` (terrain texture). **Pending** —
  `scripts/map.gd` applies it to the ground when present, flat sand
  colour until then.
- `particles/` — `dust.png` (dust-puff billboard texture). **Pending** —
  `scripts/sfx.gd` (`create_dust_particles`) uses it when present,
  small sphere puffs until then.
- `sfx/` — 25 procedural placeholder WAVs, wired to in-game events
  (see `sfx/README_SFX.md` and the SFX table in `../../README.md`).
  Replaceable file-for-file by real generated WAVs.

## Video

Generated video is **reference / montage only** (movement and
destruction timing). No video clips are embedded as in-game assets.
