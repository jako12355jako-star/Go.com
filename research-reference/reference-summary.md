# Reference Summary — Battle Royale UI/UX Layout (PUBG Mobile / Free Fire / COD Mobile)

> **For the Desert Storm rebuild team. Layout/UX conventions only — never copy
> art, logos, maps, code, sounds or assets from these games. All positions are
> written specs + public URLs; no copyrighted image was downloaded into the
> project.**
>
> Researched 2026-12-02. Detail per game: `pubg-mobile.md`, `free-fire.md`,
> `call-of-duty-mobile.md` in this folder.
>
> **Why this exists:** the user live-tested the Phase 2 APK on a Redmi 13C
> (2026-12-02) and rated it "the worst thing" they had seen — "not even 1 in
> 1,000 of a real game". Complaints, verbatim in substance: (1) game is
> vertical/portrait, not horizontal; (2) menu is among the worst, no
> consistency/design; (3) no adaptation to phone vs tablet / small vs large
> screen; (4) no 3D design at all, only cubes; (5) game starts but the
> character does not move; (6) no icons at all, no consistency/design. They
> also ordered: remove the Godot engine logo/splash from the start of play.
> Confirmed in code (read-only, 2026-12-02): `project.godot` has
> `window/handheld/orientation=1` — in Godot 4 that value is **portrait** —
> so complaint (1) is a real bug, not a matter of taste. Fix that first.

## 1. The six rules all three games agree on

| # | Rule | Evidence |
|---|---|---|
| 1 | **Landscape-only in match.** No portrait match exists in any of the three. | All three HUD guides + every full-match video studied are landscape. |
| 2 | **One huge primary button.** Lobby = one yellow START; match = one big fire button + one big joystick. Everything else is smaller and peripheral. | PUBG: yellow START bottom-left; Free Fire: yellow START bottom-right; CODM: yellow START bottom-left. |
| 3 | **Left thumb moves, right thumb looks.** Joystick bottom-left; camera is a drag on the empty right half of the screen. The right-centre must stay clear of buttons. | All three official guides state this verbatim. |
| 4 | **Minimap top corner + compass top-centre + alive/kills + zone timer always visible.** The player never has to open a menu to know where the zone is. | PUBG minimap top-right; Free Fire top-left (HUD 1); CODM top-right. Compass top-centre in all three. |
| 5 | **Health + ammo bottom-centre, largest numbers on screen.** The two things a player checks 100× per match sit together, centred, unmissable. | PUBG 100 HP / "30/180"; Free Fire HP 200/200 / "20/100"; CODM HP 100 + Armour 150 / "20/226". |
| 6 | **Context buttons appear only when relevant.** Door / vehicle / revive / pick-up prompts pop up in the centre; they do not occupy permanent screen space. | CODM door/vehicle/revive/knife; PUBG pick-up prompt; Free Fire "Use" prompt. |

## 2. Side-by-side layout table

### 2a. Lobby / main menu

| Element | PUBG Mobile | Free Fire | COD Mobile | Desert Storm target |
|---|---|---|---|---|
| Orientation | Landscape | Landscape | Landscape | **Landscape, forced** |
| Player identity | Top-left (avatar, name, level) | Top-left (name, level, rank, currencies) | Top-left (avatar, name, level) | Top-left |
| START button | Bottom-left, large yellow, ~18–22% W | Bottom-right, large yellow, ~16–20% W | Bottom-left, large yellow | **Bottom-right, large yellow, 20% W × 11% H** (Free Fire position — right thumb's natural rest; PUBG's bottom-left is the older convention) |
| Mode / map selector | Box above START (Classic–Ranked \| Erangel; Solo/Duo/Squad; TPP/FPP) | Text above START ("BR-RANKED Bermuda"); SOLO/DUO/SQUAD on right edge | Right-edge vertical mode list (RANKED / MULTIPLAYER / BATTLE ROYALE / …) | **Visible list, never a hidden dropdown:** Solo vs Bots / Host LAN / Join LAN; map Dust Valley / Ember Coast; TPP; bot count 4/6/8 |
| Character | Centre, full-body 3D, themed scene | Centre, full-body 3D on a stage | Centre, full-body 3D operator | Centre, full-body 3D character (real .glb model, not a cube) |
| Currencies / shop | Top-right | Top-left (with name) | Top-right | Top-right (coins only; no real-money shop in v1) |
| Left menu | Friends below profile; missions/inventory bottom-right | Vertical: STORE, LUCK ROYALE, BOOYAH PASS, MISSIONS, EVENTS | Battle Pass + event ticker, left | Left vertical, max 5 items: Missions, Inventory, Characters, Settings, Help |
| Bottom bar | THEME / SEASON / WORKSHOP / CARDS / INVENTORY | VAULT / WEAPON / PRESET / LAB | LOADOUT / CLAN / LEADERBOARDS / RANK | Bottom bar, max 5 tabs: Characters, Weapons, Missions, Settings, Inventory |
| Settings | Gear, bottom-right "more" menu | Gear, top-right | Gear, top-centre-left | **Gear, top-right, always visible** |
| First-run flow | Login → character create → experience question → bot-padded matches | Character → 1 tutorial bot match → lobby | Boot Camp tutorial → lobby | **Boot Camp (60 s, vs bots, from lobby) → Solo vs Bots default first match** |
| Match length / players | 100 players, ~25–30 min | 50 players, ~10–12 min | 100 players, ~15–25 min | 16 max (LAN) / 6 bots solo; target match ~10 min |

### 2b. In-match HUD (default 2-thumb layout)

Positions are % of screen: x = % of width from left, y = % of height from top.
Reference canvas: landscape phone 1280×720 (16:9). Tablet columns are in §4.

| Element | PUBG Mobile | Free Fire | COD Mobile | Desert Storm target (phone) |
|---|---|---|---|---|
| Minimap | Top-right (86–98%, 2–16%) | **Top-left** (2–14%, 2–18%) | Top-right (86–98%, 2–16%) | **Top-right (86–98%, 2–16%)** — PUBG/CODM convention; Free Fire's top-left is the outlier |
| Alive / kills | Top-left (2–12%, 2–6%) | Top-right (86–98%, 2–6%) | Top-left (2–14%, 2–8%) | **Top-left (2–14%, 2–6%)** + squad list beneath |
| Compass | Top-centre (35–65%, 0–5%) | Top-centre strip (0–4%) | Top-centre (35–65%, 0–5%) | **Top-centre (35–65%, 0–5%)** |
| Zone timer | Below minimap | Top-centre banner | Below minimap (timer + distance m) | **Below minimap + centre-top banner when < 30 s** |
| Health bar | Bottom-centre (42–58%, 88–94%) | Bottom-centre (40–60%, 90–95%), HP 200 | Bottom-centre (42–58%, 90–95%), HP 100 + Armour 150 | **Bottom-centre (40–60%, 90–95%), HP 100 + shield bar above it** |
| Weapon slots | Bottom-centre (38–62%, 78–88%), ammo 30/180 | Top-right (HUD 1) / bottom-centre (HUD 4) | Bottom-centre (36–64%, 78–88%), ammo 20/226 | **Bottom-centre (36–64%, 78–88%), 2 slots, ammo mag/reserve** |
| Joystick | Bottom-left (centre 10%, 78%), Ø 11–13% W | Bottom-left (10%, 78%), Ø 13–15% W, Dynamic | Bottom-left (10%, 78%), Ø 11–13% W | **Bottom-left (centre 10%, 78%), base Ø 150 px @1280×720** |
| Fire button | Bottom-right (88%, 72%), Ø 9–11% W | Bottom-right (88%, 70%), Ø 11–13% W, red | Bottom-right (88%, 70%), Ø 10–12% W | **Bottom-right (88%, 70%), Ø 130 px, brightest button on screen** |
| Scope / ADS | Right (82%, 55%), Ø 6–7% | Right (80%, 52%), Ø 7% | Right (80%, 55%), Ø 6–7% | Right (80%, 55%), Ø 72 px |
| Jump | Right (90%, 52%) | Right (90%, 50%) | Right (90%, 50%) | Right (90%, 50%), Ø 72 px |
| Crouch | Right (82%, 68%) | Right (80%, 66%) | Right (80%, 68%) — tap crouch / hold prone / sprint-tap slide | Right (82%, 68%), Ø 72 px; **hold = prone** (CODM pattern, one button) |
| Prone | Separate, right (75%, 72%) | Right (73%, 72%) | (merged into crouch) | Merged into crouch (hold) — do not add a second button |
| Reload | Right (78%, 58%) | Right (76%, 58%) | Right (76%, 58%) | Right (76%, 58%), Ø 64 px |
| Grenade | Top-centre-right / right (70%, 30%) | Right/centre-bottom (68%, 78%) | Right (70%, 40%) | Right (70%, 40%), Ø 64 px |
| Heal / medkit | Top-right shortcut area | Bottom-centre (62–70%, 88%) | Right, above weapon panel (72%, 72%) | **Right (72%, 72%), Ø 64 px** (CODM position — reachable without leaving fire) |
| Backpack | Bottom-left (20%, 88%) | Bottom-centre (36%, 88%) | Bottom-centre (64–70%, 88%) | Bottom-centre-left (34%, 88%), Ø 56 px |
| Kill feed | Left edge (2%, 18–30%) | **Bottom-centre (35–65%, 82–86%)** | Left edge (2%, 18–28%) | **Left edge (2%, 18–30%)** |
| Voice mic / speaker | Top-right cluster, left of minimap | Top-right cluster | Top-right cluster | Top-right cluster, left of minimap (mic muted by default; push-to-talk) |
| Settings / pause | Top-right cluster | Top-right gear | Top-right cluster | Top-right cluster, gear, Ø 48 px min |
| Chat / quick message | Left edge, mid-height | Left edge, mid-height | Top-right cluster | Left edge (2%, 45%), Ø 56 px |
| Crosshair | Screen centre | Screen centre | Screen centre | **Screen centre (50%, 50%), expands with spread** |
| Interaction prompt | Centre, above weapon panel | Centre, above HP bar | Centre pop-up pill | **Centre (50%, 68%), pill, context-only** |
| Camera / look | Drag right half of screen | Drag right half | Drag right side | **Drag right half — keep x 55–85%, y 20–60% free of buttons** |

### 2c. What differs (and what to copy from whom)

- **Minimap:** PUBG + CODM top-right; Free Fire top-left. Copy top-right.
  Free Fire's top-left only works because its alive count moves top-right.
- **Kill feed:** PUBG + CODM left edge; Free Fire bottom-centre. Copy left edge
  (bottom-centre collides with the HP bar on a 720p screen).
- **Button size:** Free Fire biggest (built for low-end phones) — copy its
  sizing philosophy for the Redmi 13C. PUBG's are the smallest; do not copy.
- **Onboarding:** CODM Boot Camp is the best; Free Fire's 1 bot match is the
  fastest; PUBG's experience question is the simplest. Copy CODM's Boot Camp
  structure + Free Fire's "solo vs bots is the default first match".
- **Fire mode:** CODM Simple (auto-fire) as default for new players, Advanced
  (manual fire) as a setting. Copy this — it directly answers "game starts
  but I can't do anything".
- **Stance:** CODM's one-button crouch/hold-prone/sprint-slide is the most
  compact. Copy it; do not ship three separate stance buttons.
- **Tablet:** all three stretch or under-optimise on tablets (PUBG's Tab S4
  case is the cautionary tale). Copy **none** of their tablet handling; use
  §4 instead.

## 3. Target layout spec for Desert Storm

### 3a. Non-negotiable fixes (from the user's live test)

1. **Orientation — landscape, forced, everywhere.** In `project.godot`:
   `window/handheld/orientation` must be **0 (Landscape)**, not 1 (Portrait).
   Also set the Android export to landscape, lock the activity to landscape,
   and make the menu + HUD lay out from the *actual viewport size* at runtime
   (anchors + % positions, never fixed pixel positions from a 1280×720
   mock-up). Acceptance: install on the Redmi 13C, rotate the phone — the
   game stays landscape; the menu fills the width; no portrait frame, no
   black bars, no squashed HUD.
2. **Remove the Godot splash/logo from game start.** No engine logo on boot
   or before the menu. The first thing the player sees is the Desert Storm
   menu (own title, own art). (In Godot this is the boot splash / project
   setting — disable it; do not just cover it with a menu.)
3. **Character must move on first launch.** The joystick must work the moment
   the match starts, with no settings visit, no "enable touch controls"
   toggle, and no dead zone so large the character feels stuck. Acceptance:
   fresh install → Solo vs Bots → joystick up → character walks forward
   within 1 second; drag right half → camera turns; tap FIRE → weapon fires.
   Add a 5-second on-screen hint on first match ("Left stick: move ·
   Drag right side: look · Red button: fire") that fades out.
4. **Every button is an icon + label, not a text box.** No bare text buttons
   in the HUD. §6 is the checklist; a HUD element with no icon fails review.
5. **Real models, not cubes.** Characters, cars, weapons and houses must be
   built from real .glb models (original Blender models) or, at minimum,
   multi-part articulated rigs with distinct silhouettes — a player, a car
   and a house must not be distinguishable only by size. This file does not
   specify the models (separate Phase 3 work); it specifies that the *menu
   and HUD must show them*: the lobby character is a full-body 3D model,
   the weapon slots show weapon silhouettes, the vehicle prompt shows a
   steering-wheel icon.

### 3b. Coordinate system + responsive rules

- **Canvas:** design at 1280×720, but lay out everything with **anchors +
  % of viewport**. No absolute pixel positions in UI code except the minimum
  touch-target sizes in §3c.
- **Safe area:** keep all interactive elements ≥ 3% of width from the left/
  right edges and ≥ 4% of height from the top/bottom, so notches, punch-hole
  cameras and curved edges never cover a button. The Redmi 13C has a
  centred punch-hole camera at the top — the compass strip must sit *below*
  it (y ≥ 4%), not under it.
- **Scaling rule (the tablet fix):** button diameter = `clamp(min_dp,
  % of screen height, max_dp)` — i.e. size buttons as a % of **height**
  (the stable dimension in landscape), not width, and cap them. A fire
  button that is 13% of a phone's width is ~24% of a tablet's width if you
  scale by width — that is exactly PUBG's Tab S4 bug. Scaling by height
  keeps physical size ~constant.
- **Camera-drag area:** the rectangle x 55–85%, y 20–60% must contain no
  buttons. Any button that lands there on a narrow screen moves to the
  right edge column instead.
- **Two breakpoints, one layout:**
  - **Phone** (aspect ≥ 1.7, e.g. 16:9–20:9): the table in §2b, phone column.
  - **Tablet** (aspect < 1.7, e.g. 4:3, 16:10): same % positions, but button
    diameters capped (see §3c), the camera-drag area widened to x 50–85%,
    and the minimap enlarged to 14% of width (there is room — use it for
    the map, not for bigger buttons).

### 3c. Minimum button sizes (dp / px) — the numbers

Android rule (Google Accessibility): every touch target ≥ **48×48 dp**,
separated by ≥ **8 dp**. 48 dp ≈ 9 mm on any screen. iOS: 44×44 pt.
Desert Storm is Android-first, so 48 dp is the floor; the table below is
the *target*, all comfortably above it.

| Control | Visual Ø (dp) | Touch target (dp) | px @1280×720 viewport* | px on a ~400 dpi phone† |
|---|---|---|---|---|
| Joystick base | 96 | 120 | 150 | ~240 |
| Joystick knob | 56 | — (part of base) | 84 | ~140 |
| Fire (primary) | 88 | 96 | 130 | ~220 |
| Jump / crouch / scope / ADS | 56 | 64 | 72 | ~140 |
| Reload / grenade / heal / backpack | 48 | 56 | 64 | ~120 |
| Mic / speaker / settings / chat (top cluster) | 40 | 48 | 56 | ~100 |
| START (lobby) | — | — | 256 × 80 (20% W × 11% H) | — |
| Mode / map rows (lobby list) | — | 56 high | 320 × 56 | — |
| Interaction prompt pill | — | 48 high | 200 × 48 | — |

\* Viewport px assume the 1280×720 design canvas; Godot scales it to the
device. † Physical px at ~400 dpi (xxhdpi, 2.5× baseline): dp × 2.5.
**Rule for the rebuild team:** if a button's touch target is < 48 dp, it is
a bug. If two adjacent touch targets are < 8 dp apart, it is a bug. Test
with Android's Accessibility Scanner on the real APK.

Font sizes (sp, scaled with the UI): numbers (ammo, HP, timer, alive)
**28–32 sp bold**; button labels **14–16 sp bold**; body/menu text
**14 sp**; small captions **12 sp**. Never below 12 sp in-match.

### 3d. Menu structure (target)

```
Boot (no engine logo) → Main menu (landscape, character centre)
  Top-left:    profile (avatar icon, name, level, XP bar)
  Top-right:   coins, settings gear, mail
  Left column: Missions · Inventory · Characters · Help  (max 5, icon + label)
  Right column: MODE LIST (visible, radio-style)
                 ○ Solo vs Bots (bot count 4/6/8)
                 ○ Host LAN Room (shows host IP)
                 ○ Join LAN Room (IP field + discovered rooms)
               MAP (visible, radio-style)
                 ○ Dust Valley   ○ Ember Coast
               [START — large yellow, bottom-right, 20% W]
  Bottom bar:  Characters · Weapons · Missions · Settings · Inventory
  First run:   Boot Camp button (primary, next to START) → 60 s tutorial vs bots
Match flow:  Lobby → plane (map + flight path, JUMP button) → free-fall →
  parachute (auto-open + tap) → loot → zone (timer + distance under minimap)
  → final circle → winner screen
Winner screen: "#1 WINNER" (gold, full-screen) + placement, kills, damage,
  survival time, XP → [Return to Lobby] [Play Again]
Losing:        placement "#12/16" + kills + [Return to Lobby] [Play Again]
Pause (Esc / gear): Resume · Settings · Quit to Lobby — always reachable
```

### 3e. Colour / contrast guidance

- **Accent (action):** bright yellow `#FFC800`–`#FFD400` — START, active
  weapon slot, charged/ready states, winner banner. Yellow is used for
  exactly one meaning: "the thing to press / you won". Never use yellow for
  warnings or enemies.
- **Fire:** red-orange `#FF3B30`–`#FF5722` circle, white bullet pictogram.
  The fire button is the most saturated element in-match; nothing else in
  the HUD uses that red.
- **Danger:** red `#FF3B30` — low HP flash, damage-direction arc, enemy
  markers, zone damage. **Zone:** white circle = safe, blue wall `#2E7DFF`
  in-world and on the minimap.
- **Health:** HP bar white→green at full, red < 30%; shield/armour bar blue
  `#2E7DFF` above HP.
- **HUD chrome:** dark panels `rgba(0,0,0,0.55)` with 1 px white 30%
  outline; text **white `#FFFFFF` with a 1–2 px black outline/drop-shadow**
  so it reads over sky, sand, grass and interiors alike. Never put plain
  white text on a light background, never put dark text on a dark panel.
- **Buttons:** dark translucent circles `rgba(20,20,20,0.65)` + white
  pictogram, **opacity 85–100%** (Free Fire lesson: on a mid-range phone in
  sunlight, 60% "pretty" translucency is unreadable). Selected/active state:
  yellow outline + 100% opacity.
- **Minimap:** dark landmass, light roads, blue river, white safe-zone
  circle, yellow player arrow, blue teammate dots, red enemy dots (only
  when they fire / are marked).
- **Contrast check:** every text element must pass WCAG AA against its
  background (4.5:1 for text). The black outline is what gets you there
  over a variable 3D background — test over sand, sky and dark interiors,
  not just over the menu.
- **Fonts:** one condensed bold sans for numbers, one regular sans for
  labels. All-caps 12–14 sp labels on buttons; numbers always larger than
  their labels.

### 3f. Touch-feel spec (what "the character does not move" must become)

- Joystick: **dynamic by default** (appears where the left thumb lands,
  within the bottom-left quadrant) + fixed option in settings. Dead zone
  ≤ 12% of stick travel; full deflection = sprint (no separate sprint
  button needed, but keep an Auto-Run toggle). Response latency: movement
  starts on the same frame the stick leaves the dead zone.
- Camera: 1:1 drag on the right half; sensitivity slider in settings
  (default 100%); optional gyro (off by default).
- Fire: hold-to-fire; **Simple/auto-fire ON by default** for new players
  (fires when the crosshair is on a target within range), Advanced/manual
  toggle in settings. The first 30 seconds of a first match must contain a
  visible, shootable bot.
- Aim (ADS): hold-to-aim by default, tap-to-toggle as an option; ADS slows
  movement ~35% and tightens spread (show this: crosshair shrinks).
- Jump: tap = jump; near a low obstacle = mantle (show the prompt).
- Reload: auto on empty mag + manual button; reload progress shown as a
  ring on the crosshair (Free Fire "Reload Progress on Crosshair" pattern).
- Pick-up: tap the item **or** the prompt; ammo auto-picks up. Never require
  opening the backpack to pick up a weapon.
- Vehicle: context prompt (steering wheel = drive, seat = passenger);
  driving swaps the fire cluster for drive controls (steer right, accel/
  brake left, exit/honk/seat on the far right — CODM pattern).

## 4. Phone vs tablet — the adaptation table

| Aspect | Phone (Redmi 13C class: ~6.7″, 20:9, ~2400×1080) | Tablet (10–11″, 4:3 or 16:10) |
|---|---|---|
| Layout source | % of viewport (height-based button sizing, §3b) | Same % layout, same anchors |
| Fire button | Ø 130 px @720p canvas | Capped at same physical size (~9–10 mm) — **not** scaled by width |
| Joystick | Base Ø 150 px | Same physical size; centre moves slightly inward (x 12% not 10%) so the thumb reaches it |
| Camera-drag area | x 55–85%, y 20–60% | Widened: x 50–85%, y 15–65% |
| Minimap | 12% of width | 14% of width (use the extra room for the map) |
| Sensitivity | Baseline 100% | Touch ADS −20–25% (larger sweep canvas); gyro +15% if enabled |
| Safe area | ≥ 3% W / 4% H margins | Same, plus account for the wider aspect (more side margin) |
| Test | Redmi 13C, landscape, 60 fps target on Low | 10″ tablet emulator or device, same APK — buttons must not grow |

**Anti-pattern (do not repeat):** PUBG Mobile on the Galaxy Tab S4 —
stretched HUD, giant fire buttons, no room to drag-aim, inner buttons
unreachable. Source: https://beebom.com/pubg-mobile-looks-awfully-weird-galaxy-tab-s4/

## 5. Icon checklist (everything the rebuild needs — original icons only)

Draw these as original vector/SVG-style icons in Desert Storm's own style
(flat, white pictogram on a dark circle). **Do not trace or copy the
reference games' icons** — same *meaning*, different *drawing*.

**Lobby/menu (16):** play/START (▶), profile/avatar (person), friends/invite
(+ person), settings gear, mail (envelope), coins (coin stack), missions
(checklist), inventory/backpack, characters (person + shirt), weapons
(rifle silhouette), map (folded map), LAN/host (wifi + antenna), join
(magnifying glass / signal), help (?), boot camp (target), exit/quit (door).

**In-match HUD (30):** joystick (circle + knob), fire (bullet in circle,
red), scope/ADS (crosshair), jump (up arrow / leaping person), crouch
(bent person), prone (lying person — only if separate; prefer hold-crouch),
reload (circular arrow + magazine), grenade (grenade silhouette), heal/
medkit (cross in rounded square), backpack, sprint/auto-run (running
person), free-look eye, mic (microphone / muted mic with slash), speaker
(speaker / muted), minimap, compass (N/E/S/W), kill-feed skull, vehicle
(steering wheel), passenger seat, door, revive (cross + hand), parachute,
plane, zone timer (clock), HP (heart / bar), shield/armour (shield/vest),
ammo (bullet), weapon slot 1/2 (rifle / pistol silhouettes), pick-up
(open hand), pause (II), settings gear, chat bubble, quick-message
(lightning bubble), marker/ping (diamond + arrow), emote (smiley).

**Match-flow screens (8):** plane, parachute-open, zone warning
(triangle + !), final-circle (shrinking rings), winner trophy + "#1",
placement badge, XP star, play-again (circular arrow).

**Total: 54 icons.** Every HUD element in §2b must have an icon from this
list; any element drawn as text-only fails the checklist.

## 6. Rebuild order (recommended, from this research)

1. **Orientation + splash + movement** (§3a 1–3) — the user's actual
   complaints. Nothing else matters until a fresh install opens in
   landscape, shows no engine logo, and the character moves.
2. **Menu rebuild** (§3d) — visible mode/map list, one yellow START,
   Boot Camp button. Test: a stranger finds START in < 5 s.
3. **HUD rebuild** (§2b target column + §3c sizes) — joystick, fire,
   scope, jump, crouch, reload, grenade, heal, backpack, minimap,
   compass, alive/kills, HP + ammo bottom-centre, kill feed left.
   All icons from §5, all touch targets ≥ 48 dp.
4. **Match flow** — plane → drop → loot → zone → final circle → winner
   screen, with the zone timer + distance always visible.
5. **Phone/tablet pass** (§4) — height-based sizing, caps, sensitivity
   scaling; test on the Redmi 13C and on a tablet-size viewport.
6. **Polish** — streak banners ("Triple Takedown"), reload ring on the
   crosshair, damage-direction arc, low-HP vignette, context prompts.

## 7. Acceptance tests (run on the real APK, Redmi 13C)

- [ ] Fresh install opens **landscape**, no Godot/engine logo, menu fills the screen.
- [ ] START found in < 5 s by someone who has never seen the game.
- [ ] Solo vs Bots → character moves with the joystick in < 1 s; camera drags on the right half; FIRE shoots; a bot is visible and shootable within 30 s.
- [ ] Every HUD button ≥ 48 dp touch target, ≥ 8 dp apart (Accessibility Scanner).
- [ ] Minimap, compass, alive/kills, zone timer, HP, ammo all visible at once, none overlapping, none under the punch-hole camera.
- [ ] Rotate / resize to a tablet viewport: buttons stay the same physical size; camera-drag area stays clear.
- [ ] Full match end-to-end: plane → land → loot → zone shrinks → final circle → winner screen with placement/kills/damage.
- [ ] No text-only buttons in the HUD; every icon from §5 present where its element exists.

## 8. Sources (all public; see per-game files for the full lists)

- PUBG Mobile: lootbar.gg HUD guide; sports360news 3-finger guide; GitHub
  astrobyte 4-finger guide; thegamingman.com + GamesRadar lobby guides;
  Beebom Tab S4 tablet case; YouTube full matches (L6gcUFCkRmw,
  Sks6myFVtts, ELv858lwXEU, yAFnsYJcP8w).
- Free Fire: GamingKhabar Free Fire MAX HUD guide (verified in-game
  9 Oct 2026); olagg.io HUD guide; Esports.net + Codashop HUD screenshots;
  BlueStacks combat/lobby screenshots; YouTube full matches (0GPbsmKwxo8,
  PKoP7TA9Fcc, son7PJh9vqQ, -F7aLQObQTs).
- COD Mobile: Activision official controls guide (23 MP + 11 BR items) and
  Boot Camp Part 3; Player.One menu guide; gurugamer + outsidergaming
  controls guides; YouTube full BR matches (P0GwK18tzqs, fEdJjaiR7rc,
  vYEpr6WXuQs, 6149DaeuyIk).
- Touch targets: Google Android Accessibility, "Touch target size"
  (≥ 48×48 dp, ≥ 8 dp separation, ~9 mm) —
  https://support.google.com/accessibility/android/answer/7101858

## 9. What this research is NOT

- Not art, not assets, not code: no image, model, sound or logo from any of
  these games was downloaded, copied or placed in the project. URLs above
  are for looking.
- Not a clone spec: Desert Storm keeps its own name, maps (Dust Valley /
  Ember Coast), characters (Falcon / Viper / Titan), and LAN-first
  multiplayer. What is copied is *layout grammar* (where things go, how big
  they are, what order the player meets them in) — the part every game in
  the genre shares because human thumbs and phone screens are the same.
- Not a playtest: layout was verified from guides, screenshots and video
  descriptions, not by playing the three games. Positions are the published
  defaults; the rebuild team must still test the Desert Storm HUD on the
  real phone and adjust by feel.
