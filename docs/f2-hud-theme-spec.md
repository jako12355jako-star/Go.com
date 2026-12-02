# F2 HUD / theme / cinematic spec — handoff for Stage 2 and the owners of world.gd, cinematic.gd, map.gd, ExplosionFx

Owner: F2. Written 2026-12-02. Stage 1 building blocks are done
(fonts, icons, theme, env, LUT, shaders, Juicee, Phantom Camera);
this file tells the next specialists exactly where to apply them.
Nothing in this file is a layout rebuild — the menu/HUD layout
rebuild is Stage 2 and waits for Stage 1 proof.

## 1. Shared theme — what exists now

- `assets/theme/desert_storm_theme.tres` — default font Rajdhani
  SemiBold 18, gold accent (0.95, 0.78, 0.35), translucent panel
  styleboxes, gradient textures (`panel_gradient.png`,
  `gold_gradient.png`, `gold_bar.png`), button kinds
  primary/secondary/ghost/option/room (min height 48 px touch floor),
  hover scale 1.03 / press 0.97 tweens (`UiTheme.animate_button`),
  `fade_in()` / `animate_panel_show()`.
- `scripts/ui_theme.gd` — `UiTheme`: font loaders (Rajdhani ×4,
  Orbitron Bold/Black, Cairo, Tajawal, Almarai, Chakra Petch) with the
  Arabic fallback chain; `fs(design_px, h)` height-scaled sizes;
  `icon(name)` / `game_icon(name)` / `has_icon(name)`;
  `desert_dusk_lut()` (33³ Texture3D, runtime-built);
  `style_button()` / `set_selected()` / `section_label()` /
  `field_label()` / `build_theme()`.
- `assets/theme/desert_dusk_environment.tres` — ACES (tonemap_mode 3),
  exposure 1.05, ambient 0.55, volumetric fog (density 0.008, albedo
  warm), adjustment grade contrast 1.06 / saturation 1.08, glow bloom
  0.35 / intensity 0.9 / strength 1.2, fog_sky_affect 0.5. Base values
  match `map.gd` `_build_environment()`; the `.tres` is the single
  source of truth going forward.
- `assets/theme/cinematic_overlay.gdshader` — canvas_item shader:
  vignette (0.35), grain (0.05, hash12 + TIME), red damage flash,
  gold kill flash. A ColorRect shader can only ADD colour — the warm
  grade lives in the Environment, not here. Menu use: full-screen
  ColorRect after Dim (vignette + grain only, below panels). HUD use:
  full-screen ColorRect in touch_controls (last child, mouse ignore),
  flash driven by HP-drop polling + low-HP pulse < 30, kill flash on
  kills increase.
- `assets/theme/desert_dusk_lut.png` — 1089x33, 33³ HaldCLUT strip,
  green-down, warm Desert Dusk grade (see §4 for wiring).
- `assets/theme/vfx_particles.gdshader` — particle PROCESS shader
  (see §5 for wiring).

## 2. HUD theme application (world.gd — next specialist, NOT F2)

world.gd owns the HUD nodes; apply the theme to them (do not rebuild
the node tree, do not move the touch buttons — A2's layout is fixed):

| Node (world.gd) | Theme application |
|---|---|
| `_health_label` "Health 100", `_armour_label` "Shield 0" | Rajdhani Bold; restyle as HP 85/100 green bar + ARMOR 40/40 blue bar with numbers (bars are new ProgressBar/TextureProgress nodes in world.gd, gold-bordered, translucent dark backing) |
| `_ammo_label` "Ammo 30 / 90", `_weapon_label` | Orbitron/Rajdhani Bold, big numbers bottom-right (30/120 + weapon name AKM); backing panel translucent (0.04,0.05,0.08,0.55), white border 0.12 |
| `_zone_label` "Zone shrinks in 40s" | Chakra Petch SemiBold; top-centre red/gold banner "CIRCLE CLOSING IN — MM:SS" (world.gd should change the TEXT; touch_controls only restyles it today) |
| `_timer_label` "0:00" | Chakra Petch SemiBold |
| `_alive_label` "Alive: -" | Own pill top-centre "SURVIVORS: N/60" (world.gd must expose match size; /60 is not available today) |
| `_kill_feed` VBox | Gold (1, 0.9, 0.6) 16 px Rajdhani, max 5, bottom-centre; restyle new children on poll |
| `_minimap` | Detailed: buildings, zone circle, player arrow, N compass; PING from the network layer (no ping API exists today — network.gd must expose RTT first; do not fake a value) |
| `_winner_panel` "WINNER!" | Match image 12: gold-bordered dark panel, RANK #1/50 trophy, KILLS / DAMAGE / SURVIVAL TIME / ACCURACY, REWARDS XP + BP, LOBBY + REMATCH buttons, MVP medal, LEVEL UP chip |
| `_crosshair` "+" | Keep small; muzzle flash + smoke come from the weapon system (§5) |

touch_controls.gd (F2, icons only) already: icon-only touch buttons
(fire/jump/crosshair/crouch/reload/grenade/pickup/sprint/pause),
Rajdhani Bold on HUD labels via `_layout_hud`, Chakra Petch on timer
+ zone labels, translucent backing panels. Do NOT change button
positions/sizes.

## 3. Cinematic cameras — Phantom Camera wiring (coordinator / cinematic.gd owner)

cinematic.gd is READ-ONLY for F2. The game already has: intro flyover
7.0 s, kill cam 1.4 s (slow-mo 0.35, push-in), death cam 3.5 s
(rising orbit), trauma shake, `_apply_graphics()` quality scaler,
vignette quad (CanvasLayer 4, Medium/High). What is missing and how
to add it:

- **Phantom Camera setup (real game, Stage 2):** one Camera3D +
  `PhantomCameraHost` as its CHILD (the host errors otherwise) +
  `PhantomCameraManager` autoload (registered). Pcams, by priority:
  follow (10, SIMPLE follow + look-at on the player, offset
  (0, 2.0, 5.5)); aim (0, same follow, offset (0, 1.8, 3.8) + FOV
  70→55 — ADS is an FOV kick, not a new camera); killcam (20 on kill,
  fixed low 3/4, look-at victim, `cinematic_bars` 0.1 height);
  victory (20 on win, slow orbit + push-in, 1.85:1 letterbox, gold
  grade — matches image 12); menu (Stage 2, soldier on dunes);
  plane-drop (image 04, high wide + slow push-in). Priority switching
  tweens automatically (PhantomCameraTween, default ~1 s).
- **VICTORY state (cinematic.gd hook — add, do not rewrite):** new
  state next to the kill/death states, public `play_victory_cam()`,
  triggered by the win condition; slow orbit radius 6→10, height
  3→8, 1.85:1 letterbox via `Juicee.cinematic_bars`, gold grade via
  `Juicee.color_grade` + the desert-dusk LUT. Kill cam already
  matches image 02 framing reasonably; victory cam is the gap.
- **FOV kick hooks:** sprint +6°, ADS −12° + near-blur. DoF is NOT
  available on Environment in 4.7.2 (verified) — use Juicee's DoF
  screen effect for the ADS near-blur.
- **Shake routing (learned from the proof):** `ExplosionFx` and
  `Juicee.preset_explosion` shake the Camera3D directly, which fights
  the host's per-frame transform. Route shake through the host:
  `PhantomCameraNoiseEmitter3D` on the active pcam (trauma-based,
  same values as cinematic.gd: explosions 0.6, gunfire 0.08), or
  `Juicee.shake_camera_3d` on the pcam instead of the Camera3D.
- **Movie Maker mode** (Godot built-in, `--write-movie`): use it for
  the intro/victory cutscenes and for deterministic S1 scene-match
  screenshots (fixed fps, higher-than-screen resolution).

## 4. Post stack wiring

- **Environment (map.gd, INT2's file):** in `_build_environment()`,
  replace the `Environment.new()` + sky/property block with
  `load("res://assets/theme/desert_dusk_environment.tres")`.
  Then, after the load, set the LUT:
  `env.adjustment_enabled = true` and
  `env.adjustment_color_correction = UiTheme.desert_dusk_lut()`.
  `cinematic.gd` `_apply_graphics()` keeps re-tuning glow/exposure/
  fog/adjustment per quality on top — that is the quality scaler,
  working as designed; it does not touch ACES, volumetric fog or the
  sky.
- **Juicee (enablement done; call sites for the owners):**
  `Juicee.shake_camera_3d(ctx, 0.1, 0.3)` on explosions (via the
  pcam — see §3); `Juicee.preset_explosion(ctx)` on blast;
  `Juicee.damage_number(anchor2d, dmg, is_crit)` on hits (needs a
  Node2D anchor — the proof uses a CanvasLayer Node2D);
  `Juicee.preset_damage_taken(ctx)` + `Juicee.preset_low_health_pulse`
  on damage/low HP; `Juicee.hit_stop(ctx, 0.08)` on kill;
  `Juicee.slow_mo(ctx, 0.2, 0.4)` on killcam (note: slow-mo scales
  tree Tweens too — call it AFTER the host tween finishes);
  `Juicee.cinematic_bars(ctx, 0.1, 0.3, hold, 0.3)` for killcam/
  victory; `Juicee.bloom(ctx, 1.5, 0.6)` + `Juicee.tonemap_punch(ctx,
  3.0, 0.4)` on big explosions; `Juicee.film_grain` / `Juicee.vignette`
  / `Juicee.chromatic` / `Juicee.color_grade` for the menu + victory
  grade. Full API: `addons/juicee/core/juicee.gd`.
- **Grade tuning gap (from the proof screenshots):** the desert
  renders washed-out white (sand + sky + fog + bloom 0.35). Before
  Stage 2 screenshots, tune against image 02's richer desert tones:
  lower glow strength, reduce volumetric fog density, deepen the sky
  horizon colour. Do not retune blind — screenshot after each change.

## 5. VFX wiring (ExplosionFx / Sfx owners — do not duplicate)

`scripts/explosion_fx.gd` is THE shared blast system (flash sphere +
additive muzzle quad + OmniLight + fire 48 + smoke 32 + debris 18 +
shockwave ring 28, quality-scaled; textures
`assets/particles/{dust,smoke,muzzle}.png`). Particles today are
**CPUParticles3D** (mobile-safe); **GPUParticles3D** is the GPU
equivalent for Forward+. To adopt the shader:
assign `assets/theme/vfx_particles.gdshader` as the
`process_material` (ShaderMaterial) of the particles created in
`ExplosionFx.create_fx_particles()` and `Sfx.create_dust_particles()`
— one place, all callers inherit it. Uniform presets per mode are in
the shader header (flash / fire / smoke / debris). Muzzle flash stays
a mesh/light scaled by `weapons.gd` `muzzle_scale` (not particles).

## 6. Blood visuals (F3 owns blood.gd — coordinate, do not edit)

Blood VISUALS must match the explosion image (13): spray, decals,
stains on sand. F3's `blood.gd` owns the spawn logic; F2's surface is
the shared HUD/scene + the overlay shader's red edge flash. If a
blood visual needs a theme change (colour, decal texture, stain
persistence), it goes through this spec, not through an edit to
`blood.gd`.

## 7. Icon inventory (Stage 2 needs)

- PIL set: 82 icons (`assets/icons/`, `build_icons.py`). Game-icons:
  29 (`assets/icons/game-icons/`). Helper: `UiTheme.icon()`.
- Still missing for the Stage 2 menu: a **gem** icon and a **cart/
  shop** icon (top bar, image 01) — generate in the PIL style in
  Stage 2, or use `game-icons.net` `gem` / `shopping-cart` equivalents
  with the same CC-BY credit.
- Menu soldier for the Stage 2 3D viewport:
  `assets/models/characters/menu_soldier.glb` (INT1, delivered, with
  sm005 textures; verified rendering in the proof shots).
- No-children rule (2026-12-02): no children in the game at all —
  adult men and women only. F2 files contain zero child-NPC
  references (verified by grep); nothing to remove here.

## 8. Honest gaps (do NOT fake these in Stage 2)

- No coins/gems economy in `progression.gd` — show real (0) values.
- No mail system — no badge 3; no squad member names (no friends
  list); no per-variant character stats (image 05 numbers 85/72/68
  have no source in code); no bandage/medkit inventory count
  (`player.heal()` exists as the hook); no Network ping API (network.gd
  must expose RTT first); no map aerial thumbnails; match size /60 not
  exposed by `world.gd` yet.
