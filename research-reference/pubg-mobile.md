# PUBG Mobile — UI/UX Layout Reference (study only)

> **Purpose:** layout / UX conventions only. Do NOT copy PUBG Mobile art, logos,
> maps, code, sounds or assets. Nothing in this file is an asset — it is a written
> description of publicly visible layout, plus public URLs for the rebuild team
> to look at. Researched 2026-12-02 from public guides, official-adjacent
> documentation and real-player full-match videos.
>
> Developer: Level Infinite / Krafton (Tencent's Lightspeed & Quantum).
> Platform: Android / iOS, free-to-play. Match: up to 100 players, ~25–30 min.

## 1. Orientation — landscape only in match

- **Matches are landscape-only.** The lobby is also presented in landscape on
  phones; the game does not run a portrait match. This is the single most
  important fix for Desert Storm (whose `project.godot` currently has
  `window/handheld/orientation=1` = portrait — confirmed by reading the file
  2026-12-02; that is the bug the user reported).
- Aspect ratios in the wild: 16:9 (1280×720 reference), 19.5:9 / 20:9 modern
  phones (e.g. 2400×1080), tablets 4:3 (iPad 11″, 2360×1640) and 16:10 Android
  tablets (2560×1600).
- Tablet handling (known weakness, do NOT copy it): PUBG Mobile historically
  **stretches** the phone HUD to fill a tablet instead of re-laying it out —
  buttons become abnormally large, the aim area shrinks, and inner buttons are
  hard to reach (Beebom, Galaxy Tab S4, 2018, still cited in 2026 guides).
  The correct target for Desert Storm is the opposite: **scale by % of screen,
  cap button diameter in dp, and widen the camera-drag area on tablets** (see
  `reference-summary.md`).
- Sensitivity is re-scaled per screen size in community guides: moving from a
  6.1″ phone (19.5:9) to an 11″ tablet (4:3), touch ADS sensitivity drops
  ~22–28% and gyro rises ~15% — i.e. the same % layout needs different
  sensitivity, not different button positions.

## 2. Lobby / main menu — structure

Layout (landscape, left → right, top → bottom). Sources: thegamingman.com
guide; GamesRadar guide; 2026 lobby screenshots (Nov 2026, Facebook posts).

| Zone | Contents |
|---|---|
| Top-left | Player profile (avatar, name, level, collection/rank). Below it: friend slots / team invite (+ buttons, up to 3 teammates). |
| Bottom-left | **START button — large, yellow, the single dominant action** (~18–22% of screen width, ~9–11% of height). Directly above/beside it: mode selector box — e.g. "Classic – Ranked \| Erangel", team size Solo / Duo / Squad, TPP / FPP toggle. Tap the mode box to open map + mode selection (Erangel, Miramar, Sanhok, Livik, Random Map; arcade modes unlock at level 10). |
| Centre | Full-body 3D character standing in a themed lobby scene, holding a rifle. Character is the visual anchor; UI does not cover it. |
| Top-right | Currencies (G-coins, UC), Royal Pass, crates, shop/cart icons. |
| Right edge | Vertical stack of event / promo panels (season pass, lucky spin, events). |
| Bottom-right | Missions, Inventory. To their left: a "more" button opening Settings, Mail, Clan, Rank, Security Center. |
| Bottom bar (2026) | Tabs: THEME, SEASON, WORKSHOP, CARDS, INVENTORY. |
| Bottom-centre-left | Chat messages from other players (tap → chat window); smiley/emote button beside it. |

**First-run flow:** privacy policy → login (guest / Facebook / Twitter /
Game Center) → character creation (male/female, face, hairstyle, hair colour,
flag, unique username, no symbols/spaces) → pick a starter set → experience
question (shooter / BR experience — decides whether first matches are padded
with bots) → lobby. New players get bot-heavy warm-up matches — a deliberate
onboarding sandbox for learning buttons, loot and the map.

**What makes the lobby work:** one huge START button; everything else is
small, peripheral, and grouped by function (identity top-left, money top-right,
play bottom-left, systems bottom-right). No wall of equal-sized buttons.

## 3. In-match HUD — default 2-thumb layout (the baseline)

Coordinates below are % of screen width (x, 0 = left) / height (y, 0 = top),
for a landscape phone. "Default" = the layout a new player gets; every button
is movable/resizable in Settings → Controls → Customize, with size in %
(community consensus: joystick 110–120%, fire button 120–140% of default,
scope ~100%, opacity 60–80% for most buttons, 70–80% transparency recommended).

| Element | Position (x%, y%) | Size | Notes |
|---|---|---|---|
| Minimap | Top-right, x ~86–98%, y ~2–16% | ~12% of width, square-ish | Round/square map with terrain, player arrow, teammate dots, enemy fire direction, zone circle. Tap → full map. Below it: zone countdown timer (e.g. 02:45). |
| Alive / kills | Top-left, x ~2–12%, y ~2–6% | Text ~3–4% of height | "96 alive · 0 kills" + squad list (4 names) beneath it. |
| Compass | Top-centre, x ~35–65%, y ~0–5% | Full-width strip | 360° strip, N/NE/E/SE/S/SW/W/NW, heading number, green ping marker. |
| Health bar | Bottom-centre, x ~42–58%, y ~88–94% | Bar ~16% wide, ~2.5% high | White/red bar + number (e.g. 100, 60). Weapon panel sits just above it. |
| Weapon slots (1 + 2) | Bottom-centre, x ~38–62%, y ~78–88% | Two slots side by side | Weapon icon + name + ammo "30/180" (mag/reserve). Active slot highlighted yellow. Fire-mode label (Auto/Burst/Single) on the slot. |
| Movement joystick | Bottom-left, centre x ~10%, y ~78% | Base Ø ~11–13% of width (~140–160 px @1280×720); knob ~55% of base | Fixed by default; "dynamic" option lets it appear where the thumb lands. Push fully forward = sprint. |
| Fire button (right thumb) | Bottom-right, centre x ~88%, y ~72% | Ø ~9–11% of width (~120–140 px) | Largest action button after the joystick. Hold to fire. |
| Aim / scope (ADS) | Right, x ~82%, y ~55% | Ø ~6–7% of width | Tap/hold to aim down sights. In 3/4-finger claw, right index finger owns it (top-right). |
| Jump | Right, x ~90%, y ~52% | Ø ~6% | Hop / mantle over cover. |
| Crouch | Right, x ~82%, y ~68% | Ø ~6% | Tap = crouch; hold = prone (or separate prone button). |
| Prone | Right, x ~75%, y ~72% (or beside crouch) | Ø ~6% | Separate button in default layout. |
| Peek left / peek right | Right edge, x ~92%, y ~35–42% | Ø ~5% each | Lean out without exposing the body. Hold-to-peek. |
| Reload | Right, x ~78%, y ~58% | Ø ~5–6% | Also auto-reloads on empty mag. |
| Grenade / throwable | Top-centre-right or right edge, x ~70%, y ~30% | Ø ~5–6% | Tap to equip, tap again to throw; cancel button appears after pulling the pin. |
| Medkit / heal | Right, above weapon panel or top-right shortcut area | Ø ~5% | Quick-heal shortcut; opens heal wheel if several types. |
| Backpack | Bottom-left, x ~20%, y ~88% | Ø ~5% | Opens inventory/loot. |
| Sprint (auto-run) | Left, above joystick, x ~10%, y ~55% | Ø ~5% | Or push joystick fully forward. |
| Free-look (eye) | Left, x ~18%, y ~30% | Ø ~5% | Look around without turning the character. |
| Voice chat (speaker) | Top-right, left of minimap, x ~80%, y ~4% | Ø ~4–5% | Toggle All / Team / Off. |
| Mic | Beside speaker | Ø ~4–5% | Muted by default; push-to-talk / always-on options. |
| Settings (gear) | Top-right cluster | Ø ~4% | Pause / settings / exit. |
| Chat / quick message | Left edge, mid-height | Ø ~4–5% | Preset callouts ("Enemies ahead", "I need ammo"). |
| Kill feed | Left edge, x ~2%, y ~18–30% | Text lines | "PlayerA [rifle icon] PlayerB", fades after seconds. |
| Interaction prompt | Centre, above weapon panel | Pill button | "Pick up", "Open door", "Get in vehicle" — appears only in context. |
| Crosshair | Exact screen centre | Small dot/cross | Expands with spread (bloom) while firing/moving. |

**Camera / look:** drag anywhere on the **right half** of the screen (empty
space, not on a button) with the right thumb. This is the single most
important touch rule: the right-centre of the screen must be kept clear of
buttons so the thumb can sweep.

**Claw variants (for reference, not the default):**
- **3-finger:** left thumb joystick, left index = fire (moved to upper-left,
  x ~8%, y ~25%), right thumb camera + right-side actions.
- **4-finger:** left index fire (top-left), right index scope/ADS (top-right,
  two-thirds up the right edge), jump/crouch/prone clustered bottom-right,
  peek buttons on the upper edges. Fire button fixed, not floating.
- **6-finger (tablet only):** adds middle fingers for jump/crouch (left) and
  peek/grenade (right).

## 4. Match flow — what the player sees, step by step

1. **Lobby → START** (matchmaking, ~10–30 s, shows map + mode + players joining).
2. **Spawn island / pre-game lobby (~60 s):** all players on a small island,
   can run around, punch, pick up nothing. Timer counts down; HUD shows
   alive count and a "match starts in…" banner.
3. **Plane:** third-person view inside/on a transport plane flying a straight
   line across the map; full map visible with flight path. A "Jump" / parachute
   button appears (large, bottom-right). Player picks a drop point on the map.
4. **Free-fall → parachute:** dive (fast, steerable), parachute auto-opens at
   a set altitude (or on tap); slow steerable descent; landing = small dust
   puff + sound, no damage from a normal landing.
5. **Loot phase:** enter houses (door prompt), pick up weapons/ammo/armour/
   meds — items glow on the floor; tap the item or the prompt; auto-pickup for
   ammo. Weapon panel fills; backpack icon shows capacity.
6. **Mid-game:** compass + minimap show the safe-zone (white circle) and the
   blue zone wall closing in; zone timer counts down ("Zone shrinks in 02:45",
   then "Get to the safe zone"). Damage outside the zone; kill feed and
   alive count fall. Vehicles (cars, buggies, boats) drivable — enter prompt,
   drive with joystick (left) + steer/accelerate buttons (right).
7. **Final circles:** zone shrinks to metres; prone/crouch/peeking matter;
   kill feed accelerates; alive count single digits.
8. **Winner screen:** full-screen gold banner **"#1 WINNER WINNER CHICKEN
   DINNER!"**, placement (#1/100), kills, damage, survival time, rewards/XP,
   buttons: "Return to Lobby" (primary), "Play Again". Losing shows placement
   (#47/100 etc.) + "Continue".

Real-player full matches studied (titles/descriptions — layout visible
throughout, landscape, TPP default):
- "24 KILLS FULL RUSH! Wiping Lobbies in Dino Coexistence Update (Erangel)"
  — https://www.youtube.com/watch?v=L6gcUFCkRmw — iPad Pro 11″, 3-finger claw
  + gyro; timestamps 0:00 hot drop, 2:45 mid-game, 5:30 driving, 7:15 final
  circle 1v4.
- "PUBG MOBILE SQUAD ERANGEL INTENSE GAMEPLAY | 22 TEAM KILLS AND CHICKEN
  DINNER" — https://www.youtube.com/watch?v=Sks6myFVtts — 30-min squad match,
  action from 12:56.
- "PUBG Mobile: 11 KILLS & CHICKEN DINNER! Solo Erangel Gameplay"
  — https://www.youtube.com/watch?v=ELv858lwXEU
- "14 Kills & A Heart-Stopping Final Circle Clutch" (Solo TPP, Erangel)
  — https://www.youtube.com/watch?v=yAFnsYJcP8w

## 5. Colours, contrast, fonts

- **Accent:** bright yellow (#F5C518-ish) for START, active weapon slot,
  important timers. Yellow on dark = highest contrast element on screen.
- **HUD chrome:** semi-transparent dark grey/black panels (opacity ~50–70%)
  with white text and thin white outlines; buttons are translucent circles
  with a white pictogram, ~60–80% opacity, so the game world stays visible
  through them.
- **Health:** white bar → red when low; damage direction shown as a red arc
  on the screen edge.
- **Zone:** safe zone = white circle on minimap; danger = blue wall in-world
  and blue overlay on the map.
- **Kill feed / text:** white text with a black drop-shadow / outline, so it
  reads over any background (bright sky, dark interior).
- **Fonts:** bold condensed sans for numbers (ammo, timer, alive count);
  regular sans for labels. Numbers are always larger than labels
  (ammo ~28–32 sp, labels ~12–14 sp).

## 6. Icons needed (PUBG Mobile set)

Play, map/mode selector, profile/avatar, friends/invite (+), settings gear,
mail, shop/cart, Royal Pass ticket, missions (checklist), inventory
(backpack), clan, rank badge, chat bubble, smiley/emote, joystick (circle +
knob), fire (bullet/crosshair), scope/ADS (crosshair-in-circle), jump
(up-arrow/person), crouch (bent person), prone (lying person), peek left /
peek right (person leaning + arrow), reload (circular arrow + magazine),
grenade (grenade silhouette), medkit (cross in box), bandage, backpack,
sprint (running person), free-look eye, speaker, microphone (muted/unmuted),
minimap, compass, kill-feed skull, vehicle (steering wheel / seat), door,
revive (cross + hand), parachute, plane, zone timer (clock), health bar,
shield/armour (vest), ammo (bullet), weapon slots (rifle/pistol silhouettes),
pick-up (hand), settings, pause, exit, victory trophy/chicken.

## 7. Reference URLs (public — look, do not download art)

- HUD guides:
  - https://lootbar.gg/blog/en/best-hud-layout-guide-2-3-4-finger-setup-pubgm.html
  - https://sports360news.com/en/esports/ultimate-pubg-mobile-3-finger-layout-pro-claw-settings-to-skyrocket-your-kd-ratio-pubgm-esports/11117965
  - https://github.com/bytecascade11/astrobyte/blob/HEAD/src/data/pubgmobile/best-4-finger-hud-layout-pubgmobile-2026.md
  - https://217g.com/en/tools/pubg-claw-layout-generator
- Lobby / menu guides:
  - https://thegamingman.com/what-is-pubg-mobile-how-to-get-it-and-how-to-use-it/
  - https://www.gamesradar.com/pubg-mobile-guide/
  - https://Shuntaktravel.com/pubg-mobile-in-2026-a-first-person-field-guide-to-landing-looting-and-winning
- Tablet scaling problem (what NOT to do):
  - https://beebom.com/pubg-mobile-looks-awfully-weird-galaxy-tab-s4/
  - https://217g.com/en/tools/pubg-gyro-sensitivity-converter
- Screenshots (public pages hosting them; view only):
  - https://www.notebookcheck.nl/fileadmin/_processed_/4/3/csm_Screenshot_2025-08-03-17-21-46-962_com.tencent.ig_e87e27ee5c.jpg (FPP HUD, 87 alive, minimap top-right, compass top-centre)
  - https://www.notebookcheck-tr.com/fileadmin/_processed_/e/1/csm_Screenshot_2023-09-10-13-26-26-559_com.tencent.ig_f34641f262.jpg (TPP squad HUD, minimap top-right, ammo bottom-centre)
  - https://r.res.easebar.com/pic/20250604/1b6f7de6-2358-42c0-905d-b70937cbfbd4.png (tactical map / high-tier zones)
  - https://www.fanbyte.com/wp-content/uploads/2020/09/pubg-mobile-energy-tower-location.jpg (TPP crouched, 35 alive, kill feed left)
  - https://img.pconline.com.cn/images/upload/upc/tx/pc_best/2205/29/c50/315251611_1653800568413_best.jpg (ADS through holo sight, ammo on sight)
- Official store pages (for lobby art direction, not assets):
  - Google Play: search "PUBG Mobile"; App Store: search "PUBG Mobile".
