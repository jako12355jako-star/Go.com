# Call of Duty: Mobile — UI/UX Layout Reference (study only)

> **Purpose:** layout / UX conventions only. Do NOT copy Call of Duty art,
> logos, maps, code, sounds or assets. Written description of publicly visible
> layout + public URLs. Researched 2026-12-02, anchored on Activision's own
> official controls guide (Oct 2019, still the canonical HUD breakdown) plus
> 2025–2026 real-player BR gameplay.
>
> Developer: Activision / TiMi Studio Group. Platform: Android / iOS,
> free-to-play. Battle Royale: 100 players on "Isolated" (also "Rebirth
> Island" / Resurgence in later seasons). Match ~15–25 min. Also has
> Multiplayer (5v5) — BR HUD below is the relevant one.

## 1. Orientation — landscape only in match

- **Matches are landscape-only** (Multiplayer and Battle Royale). Lobby is
  landscape. Same genre rule as the other two.
- CODM's distinguishing feature is **two fire modes**: Simple Mode (auto-fire
  when the crosshair is over a target — the default for new players) and
  Advanced Mode (manual fire button). For Desert Storm's audience (new
  players, mid-range phone), Simple/auto-fire as the *default* with an
  Advanced toggle in settings is the right lesson: the user complained "the
  game starts but does not move" — a new player must be able to shoot
  *something* in the first 30 seconds without mastering claw grip.
- First launch: **Boot Camp tutorial** — a guided training mode that walks
  through movement, shooting, looting and the zone before the first real
  match. This is the best onboarding of the three games and the model Desert
  Storm should copy (a 60-second "Training Ground" vs bots, launched from the
  lobby, before the first ranked/solo match).

## 2. Lobby / main menu — structure

Layout (landscape). Sources: Activision Boot Camp Part 3; Player.One main-menu
guide; 2026 lobby screenshots.

| Zone | Contents |
|---|---|
| Top-left | Profile (avatar, name, level) + Player Level reward stream. Below it: Battle Pass widget (current tier) → tap for the full pass stream. |
| Top-centre-left | Help (?) icon, Mail icon, Settings gear. |
| Top-right | Currencies (Credits, CoD Points). |
| Left edge, below profile | Rotating event ticker / promo tiles (STORE, SALES, EVENTS), chat function. |
| Centre | Full-body 3D operator in tactical gear, holding a rifle, in a military environment. |
| Right edge | **Mode list (vertical, the clearest of the three games):** RANKED, MULTIPLAYER, BATTLE ROYALE (Isolated / Rebirth Island), DMZ: RECON, TOURNAMENT. Each row shows the mode name + map + a small "XP UP" timer. Tap a row to select it. |
| Bottom-left | **START / Play button (large, yellow)** — "Quick Play" into the selected mode. Below/near it: LOADOUT button. |
| Bottom row | LOADOUT (4 tabs: Multiplayer loadouts, Battle Royale loadout, Gestures/Sprays, Backpack), CLAN, LEADERBOARDS, RANK MATCH LOBBY. |
| Bottom-centre | Chat messages from world chat. |

**BR lobby (after tapping BATTLE ROYALE):** a dedicated pre-match screen —
"BR MATCHMAKING" at top-left, mode line "BATTLE ROYALE – ISOLATED
DOUBLE-TPP", camera choice **FPP / TPP** (must choose), team size 1 / 2 / 4
(single / duo / squad), "FILL THE SQUAD" toggle (auto-fill with strangers)
vs Squad Fill off, class selection (6 classes: Defender/Transform Shield,
and others — each a piece of equipment + perk), invite panel (friends,
offline list) on the left, daily challenges on the right, LOADOUT + large
yellow **START** at the bottom. The 2026 lobby redesign adds a "Quick Menu"
(right side: Settings, Mail, Leaderboard, Private matches, Practice Range,
Tutorial, Help) and a rank panel (e.g. "S1 – ROOKIE I, 1/200").

**What makes the lobby work:** the mode list on the right is a *menu*, not
a hidden dropdown — the player always sees all modes. START is always in
the same place (bottom-left/centre). Desert Storm's menu should do the same:
a visible list (Solo vs Bots / Host LAN / Join LAN / Map 1 / Map 2), not a
single screen of equal buttons.

## 3. In-match HUD — Battle Royale (official Activision breakdown)

Coordinates are % of screen width (x) / height (y), landscape phone.
Source: Activision's official "Getting a Grip on the Call of Duty: Mobile
Controls" — the 23-item Multiplayer list + 11-item BR list, quoted/paraphrased
here as positions, not copied images.

| Element | Position (x%, y%) | Size | Notes |
|---|---|---|---|
| Remaining / kills / team | **Top-left**, x ~2–14%, y ~2–8% | Text + rows | "40/99 · 3 kills (skull)" + teammate names, class and health bars beneath. **CODM puts alive/kills top-LEFT; PUBG puts them top-left too, Free Fire top-right.** |
| Camera mode (FPP/TPP) | Top-left, below team info, or bottom-left yellow switch | Pill button | Tap to switch first/third person mid-match. |
| Compass | Top-centre, x ~35–65%, y ~0–5% | Strip | 360°, ticks every 15°, numbers at 0/45/90/135/180/225/270/315 (N/NE/E/SE/S/SW/W/NW). Used for callouts. |
| Minimap | **Top-right**, x ~86–98%, y ~2–16% | ~12% of width | Player = yellow arrow, teammates = blue arrows, enemies = red dots. Tap → full map. Below it: zone/circle timer ("safe zone shrinks in 00:43", distance to safe area in metres). |
| Zone timer + distance | Top-right, below minimap, x ~84–98%, y ~17–22% | Text | "Circle collapse in 01:17 · 204 m to safe zone". |
| Health + armour | Bottom-centre, x ~42–58%, y ~90–95% | Bar + numbers | "HP 100 · Armour 150" (BR uses health 100 + armour up to 150). |
| Weapon slots (1 + 2) | Bottom-centre, x ~36–64%, y ~78–88% | Two slots | Weapon icon + ammo "20/226" and "35/182" (mag/reserve), fire-mode "Auto". Tap the stowed weapon to swap. Active slot highlighted. |
| Movement joystick | Bottom-left, centre x ~10%, y ~78% | Base Ø ~11–13% of width | "Fixed Joystick" option locks it; otherwise it appears where the thumb lands. Push fully forward = sprint ("Joystick Sprint" option); Auto-Run button also exists. |
| Fire button | Bottom-right, centre x ~88%, y ~70% | Ø ~10–12% of width | Advanced Mode only (Simple Mode auto-fires). "Fixed R-Fire Button" locks it in place. Hip-fire button is a second, smaller fire button (upper-left area) when in Advanced Mode. |
| Aim (ADS) | Right, x ~80%, y ~55% | Ø ~6–7% | "1-tap ADS" option per weapon. |
| Jump / mantle | Right, x ~90%, y ~50% | Ø ~6–7% | Jump; mantles over/onto objects when one is in front. |
| Crouch / prone / slide | Right, x ~80%, y ~68% | Ø ~6–7% | Tap = crouch, hold = prone, tap while sprinting = slide. One button, three behaviours — the most compact stance control of the three games. |
| Reload | Right, x ~76%, y ~58% | Ø ~5–6% | Auto-reload on empty. |
| Grenade | Right, x ~70%, y ~40% | Ø ~6% | Tap to pull, tap the big grenade icon to throw; "Grenade Cancel" button appears to uncook/stow. Small yellow arrow swaps grenade type. |
| Healing items | Right, above weapon panel, x ~72%, y ~72% | Ø ~6% | Tap to use (e.g. Adrenaline); up-arrow cycles types when several are held. |
| Loadout (backpack) | Bottom-centre, x ~64–70%, y ~88% | Ø ~5–6% | Backpack icon — everything the soldier carries. |
| Skill / class ability | Right, x ~86%, y ~38% | Ø ~7%, glows yellow when charged | Charges over time + score; tap when glowing. (Desert Storm has no class skill — the *slot* is the lesson: one big, glowing ability button.) |
| Marker / ping | Right edge, x ~94%, y ~30% | Ø ~5% | Tap-and-drag to mark a spot; teammates see it on their maps. |
| Revive teammate | Centre pop-up, above weapon panel | Large pill button | Appears only above a downed teammate's dog tags; hold to revive. |
| Open door | Centre pop-up | Pill button | Appears in front of a door ("Auto Open Doors" option exists). |
| Get in vehicle | Centre pop-up | Pill button | Steering-wheel icon = driver, seat icon = passenger. |
| Knife / throw-back | Right, x ~84%, y ~62% | Ø ~6% | Big knife icon appears only when an enemy is in melee range; same slot throws back an enemy grenade. Context-only — a good pattern for Desert Storm's context prompts. |
| Chat (quick message) | Top-right cluster, below minimap | Ø ~4–5% | Pre-set + custom messages; "Quick Message" list is customisable in settings. |
| Voice mic | Top-right cluster | Ø ~4–5% | Muted by default; push-to-talk / always-on. |
| Voice mute | Beside mic | Ø ~4–5% | Mute specific/all teammates. |
| Settings (gear) | Top-right cluster | Ø ~4% | Settings / Loadout / Exit / Resume. |
| Emote / spray wheel | Top-right cluster | Ø ~4–5% | Emote + spray wheel. |
| Kill feed | Left edge, x ~2%, y ~18–28% | Text lines | "PlayerA [weapon] PlayerB" + cash/score rewards. |
| Crosshair | Exact screen centre | Dot/cross | FPP: centred on screen; TPP: slightly above centre. |
| Score (MP only) | Bottom-centre, yellow number above HP | Text | Scorestreak progress; BR replaces it with the alive/kills block. |

**Camera / look:** drag on the right side of the screen (same rule).
**Vehicle controls (driver):** layout *changes* — steering on the right
side of the screen, accelerate/brake on the left, and three buttons on the
far right: get out, honk, change seat. Desert Storm's vehicle mode should
do the same (swap the fire cluster for drive controls) instead of keeping
shoot buttons that do nothing in a car.

**Customisation:** Settings → Controls → Custom Layout — a mock HUD where
every button can be dragged, resized and faded (opacity slider, ~68% in a
2026 player screenshot). Separate layouts for Multiplayer and Battle Royale.
Options include: Simple/Advanced fire mode, 3D Touch Aim, Fixed R-Fire
Button, Fixed Joystick, Joystick Sprint, Gyroscope (off / ADS-only / always),
Camera FOV 51–75 (FPP), Auto Loot, Auto Open Doors, Aim Assist toggle,
per-weapon 1-tap ADS / hip-fire. Graphics: Quality Low/Medium/High/Very
High, Frame Rate Max, Depth of Field, Anti-Aliasing, Bloom, Ragdolls, BR
graphic style (Realistic / Black Ops / Modern Warfare).

## 4. Match flow — what the player sees, step by step

1. **Main menu → BATTLE ROYALE → BR lobby** (camera FPP/TPP, team size,
   class, Squad Fill) → START (matchmaking).
2. **Warm-up (~30–60 s):** players run around a staging area; class skill
   shown; then the plane.
3. **Plane over Isolated:** full map with flight path; tap minimap (top-right)
   to choose a drop point; tap the jump prompt; free-fall (steerable) →
   parachute auto-opens at set altitude → land.
4. **Loot:** weapons/armour/meds/attachments on the floor and in buildings;
   Auto Loot picks up recommended gear; Loadout (backpack) shows everything;
   weapon slots fill bottom-centre.
5. **Zone:** circle appears on the map; "safe zone will shrink in 10 seconds"
   warning; timer + distance under the minimap; damage outside.
6. **Mid-game:** vehicles (cars, helicopters, tanks in later seasons),
   class skills, revives via dog tags, kill feed left, alive count falling
   (100 → 1).
7. **Final circle:** last teams; winner screen: **"#1 WINNER"** + placement
   (#1/100 or #1/25 in squad), kills, MVP badge, damage, then a full-match
   map replay (flight path + kill timeline), post-match progression (rank,
   weapon XP, level, Battle Pass level), "Loading back to lobby".

Real-player BR matches studied:
- "Phantom – Osiris Solo Victory: 7 Kills in Isolated BR!"
  — https://www.youtube.com/watch?v=P0GwK18tzqs — solo vs 99, Misdirection
  class, ASUS ROG 6, Very High graphics / Max frame rate.
- "Call of Duty mobile gameplay 30 November 2026 CODM"
  — https://www.youtube.com/watch?v=fEdJjaiR7rc — full 20-min match with
  timestamps: 00:00 intro & parachute drop at Outpost, 01:00 looting &
  K9 unit, 03:00 Sanitarium gunfights, 19:00 final circle 1v1 (17 kills),
  20:00 post-match map replay, 20:32 progression, 20:36 lobby.
- "CODM Battle Royale: Stadium Hot Drop, Squad Fights & Crazy Moments!"
  — https://www.youtube.com/watch?v=vYEpr6WXuQs — Isolated, Stadium hot drop.
- "[CoD:M] 2025 S1 – Isolated – Solo Battle Royale – MVP Gameplay
  (No Commentary) [60FPS]" — https://www.youtube.com/watch?v=6149DaeuyIk
  — POCO X6 Pro, TPP solo.

## 5. Colours, contrast, fonts

- **Accent:** military yellow (#FFC800-ish) for START, charged skills, and
  important highlights; orange/red for enemies and damage. Yellow = "tap
  me / ready", red = "enemy / danger" — never mixed.
- **HUD chrome:** dark gunmetal panels, thin white/yellow outlines, white
  text with black shadow. Buttons are dark translucent circles with a
  white/yellow pictogram; the fire button is the largest and brightest.
- **Health/armour:** HP white, armour blue; low HP flashes red + vignette.
- **Zone:** white circle (safe), blue/purple wall in-world.
- **Fonts:** condensed military sans, all-caps for labels (FIRE, RELOAD,
  LOADOUT), large numerals for ammo/alive. Numbers ~28–32 sp, labels ~12 sp.

## 6. Icons needed (CODM set)

Play/START, profile/avatar, help (?), mail, settings gear, credits/CP
(coins), Battle Pass (ticket), store (bag), clan (shield), leaderboard
(trophy), loadout (rifle + backpack), chat bubble, joystick, fire (bullet),
hip-fire (bullet, small), scope/ADS (crosshair), jump (up arrow), crouch/
prone/slide (bent person), reload (circular arrow), grenade, grenade-cancel
(X), healing (cross/adrenaline syringe), backpack, skill (star/lightning,
glows), marker/ping (diamond + arrow), revive (cross + hand), door,
vehicle (steering wheel / seat), knife, emote (smiley), spray (paint),
mic, speaker (muted/unmuted), minimap, compass, kill-feed skull,
parachute, plane, zone timer (clock), HP bar, armour (shield), ammo
(bullet), weapon slots, pick-up (hand), pause, exit, winner trophy/MVP star.

## 7. Reference URLs (public — look, do not download art)

- Official controls guide (canonical HUD breakdown, 23 MP + 11 BR items):
  - https://blog.activision.com/content/atvi/activision/atvi-touchui/web/en_gb/blog/call-of-duty/2019-10/Getting-a-Grip-on-the-Call-of-Duty-Mobile-Controls
  - HUD images on that page (view only):
    - https://blog.activision.com/content/dam/atvi/activision/atvi-touchui/blog/callofduty/body/Mobile_Controls_Multiplayer.jpg
    - https://blog.activision.com/content/dam/atvi/activision/atvi-touchui/blog/callofduty/body/Mobile_Controls_BR.jpg
    - https://blog.activision.com/content/dam/atvi/activision/atvi-touchui/blog/callofduty/body/Mobile_Controls_Custom.jpg
    - https://blog.activision.com/content/dam/atvi/activision/atvi-touchui/blog/callofduty/body/Mobile_Controls_Menu.jpg
- BR Boot Camp (flow: camera, team, class, plane, loot, zone, revive):
  - https://blog.activision.com/call-of-duty/2019-10/Call-of-Duty-Mobile-Boot-Camp-Part-3
- Menu guide:
  - https://www.player.one/call-duty-mobile-guide-navigate-way-through-main-menu-130409
- Controls guides (secondary):
  - https://gurugamer.com/mobile-games/advanced-guide-for-every-control-options-in-call-of-duty-mobile-7557/amp
  - https://outsidergaming.com/call-of-duty-mobile-complete-controls-guide/
- BR screenshots (public pages; view only):
  - https://pbs.twimg.com/media/EfYgWCjWkAIbOSw.jpg (BR, FPP, 40/99, 3 kills, compass 213 SW, minimap top-right, weapon wheel 20/226 + 35/182, HP 150)
  - https://www.appgefahren.de/wp-content/uploads/2020/02/call-of-duty-mobile-arctic-50-exotisch.jpg (thermal scope, 24/99, 4 kills, minimap top-right, 00:43)
  - https://www.nairaland.com/attachments/12943643_screenshot20210105201159127com_activision_callofduty_shooter_jpegee876ad524c682d4b2bf6a758b48a9ba (TPP, HP 15/100, ammo 40/482, joystick bottom-left, minimap top-right)
  - https://nb.gagadget.com/media/uploads/screenshot20231011204458call-of-duty.jpg (FPP, ammo 50/200, HP 400, minimap "BACKYARD", score top-left)
- Official site: https://www.callofduty.com/mobile
