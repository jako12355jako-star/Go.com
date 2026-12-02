# Free Fire / Free Fire MAX — UI/UX Layout Reference (study only)

> **Purpose:** layout / UX conventions only. Do NOT copy Free Fire art, logos,
> maps, code, sounds or assets. Written description of publicly visible layout
> + public URLs. Researched 2026-12-02 from public guides and real-player
> full-match videos.
>
> Developer: Garena. Platform: Android / iOS, free-to-play. Match: 50 players
> (not 100), ~10–12 min — shorter, faster, and visually louder than PUBG
> Mobile. Default target device is a low/mid-range phone, so buttons are
> bigger and fewer than PUBG Mobile's.

## 1. Orientation — landscape only in match

- **Matches are landscape-only.** Lobby is landscape too. Same rule as PUBG
  Mobile and COD Mobile: a portrait match is not a thing in this genre.
- Free Fire is explicitly built for small phones: the default HUD uses
  **fewer, larger buttons** and a bigger fire button than PUBG Mobile, because
  the audience is largely on low-end Android devices (the user's Redmi 13C
  class). This is the closest of the three games to Desert Storm's target
  hardware — copy its *sizing philosophy*, not its art.
- HUD is fully customisable: Settings → In-Match → HUD, 4 ready-made layouts
  (HUD 1–4), each button movable/resizable/fadeable, plus shareable HUD codes
  and a MORE HUD library (filters: ALL / THREE-FINGER / RUSHER / SNIPER /
  EASY TO USE / HIGH-LEVEL).

## 2. Lobby / main menu — structure

Layout (landscape). Sources: 2026 lobby screenshots (OB54 redesign, June
2026; April–Nov 2026 posts).

| Zone | Contents |
|---|---|
| Top-left | Player name, level, rank badge, currency (gold, diamonds). |
| Left edge (vertical menu) | STORE, LUCK ROYALE, BOOYAH PASS, MISSIONS, EVENTS. One column, text + small icon each, ~5 items. |
| Centre | Full-body 3D character on a stage/arena (themed per season — e.g. neon arena, underwater, stadium). Character is the anchor; UI stays at the edges. |
| Right edge | Friends list (vertical player cards, online status). Below it: mode selector — e.g. "BR-RANKED Bermuda", "CS-RANKED Bermuda" — and team size SOLO / DUO / SQUAD. |
| Bottom-right | **START button — large, yellow, dominant** (~16–20% of screen width). Mode text sits directly above it ("BATTLE ROYALE Bermuda"). |
| Bottom bar | VAULT, WEAPON, PRESET, LAB (and in older builds: CHARACTER, WEAPON, VAULT, CONTROLS, SETTINGS, EXIT). |
| Top-right | Settings gear, mail, FREE FIRE MAX logo. |

**First-run flow:** character select → short tutorial match vs bots →
lobby. Free Fire's onboarding is the shortest of the three: one bot match,
then the player is in ranked. Desert Storm should copy this: **solo-vs-bots
as the default first match**, not a settings maze.

**What makes the lobby work:** even simpler than PUBG Mobile — left menu
(5 items), right friends + mode + START, bottom bar (4 items). A new player
can find START in under 2 seconds. The 2026 OB54 lobby adds a walkable
3D lobby room, but the button positions above do not move.

## 3. In-match HUD — default (HUD 1)

Coordinates are % of screen width (x) / height (y), landscape phone.
Source: GamingKhabar Free Fire MAX HUD guide (verified in-game 9 Oct 2026,
updated 7 Nov 2026) + Esports.net / Codashop HUD screenshots.

| Element | Position (x%, y%) | Size | Notes |
|---|---|---|---|
| Minimap | **Top-left**, x ~2–14%, y ~2–18% | ~12% of width | **This is the big difference from PUBG/CODM: Free Fire puts the minimap top-LEFT by default** (HUD 4 moves it top-right; weapon panel then moves bottom-centre). Shows "Bermuda – Clock Tower" area name, player arrow, zone. Tap → full map. |
| Team list | Top-left, below minimap, x ~2–10%, y ~20–32% | Text rows | PLAYER1–PLAYER4 with health bars. |
| Alive / kills | Top-right, x ~86–98%, y ~2–6% | Text | "Alive 36 · Kill 1" (in screenshots also "Alive 47"). |
| Safe-zone warning | Top-centre, x ~38–62%, y ~4–8% | Banner text | "Safe zone will appear in: 00:24" / zone timer. |
| Compass | Top-centre strip, y ~0–4% | Thin strip | Cardinal directions + coordinates. |
| HP bar | **Bottom-centre**, x ~40–60%, y ~90–95% | Bar ~20% wide | "HP 200/200" (Free Fire uses 200 HP, not 100). Above it: EP (energy) bar "EP 114/200". Numbers are large and always visible. |
| Weapon panel | Top-right or bottom-centre (HUD 4), x ~78–98%, y ~8–20% | Two slots | Weapon icon + ammo "20/100" (mag/reserve), "Quick Reload" label; secondary slot below. In HUD 1 it sits top-right; HUD 2 shrinks it; HUD 4 moves it bottom-centre. |
| Movement joystick | Bottom-left, centre x ~10%, y ~78% | Base Ø ~13–15% of width — **bigger than PUBG's** | "Left Wheel Setting: Dynamic / Fixed" (default Dynamic — appears where the thumb lands). Run Mode: Tap / Drag / Mixed. |
| Fire button (right) | Bottom-right, centre x ~88%, y ~70% | Ø ~11–13% of width — **the biggest button on screen** | Red/orange circle with a bullet/flame pictogram. Hold to fire. |
| Second fire button (left) | Top-left, next to team list, x ~14%, y ~22% (HUD 1) — or middle of left edge (HUD 3) | Ø ~8% | "Left Fire Button: Always / Show when scoped". Exists so the left index finger can fire in claw grip. |
| Scope / ADS | Right, x ~80%, y ~52% | Ø ~7% | Aim down sights. |
| Jump | Right, x ~90%, y ~50% | Ø ~7% | |
| Crouch | Right, x ~80%, y ~66% | Ø ~7% | |
| Prone | Right, x ~73%, y ~72% | Ø ~6–7% | |
| Gloo Wall (ability) | Right, x ~86%, y ~38% | Ø ~7% | Free Fire's signature deployable cover — the equivalent of a "build cover" button. Desert Storm has no equivalent; do not invent one, but note the *slot*: a big ability button above the fire cluster. |
| Grenade | Right/centre-bottom, x ~68%, y ~78% | Ø ~6% | Throwable slot: Single / Double slot setting. |
| Medkit / heal | Bottom-centre, x ~62–70%, y ~88% | Ø ~6% | Quick-heal; health potion icons beside it. |
| Backpack | Bottom-centre, x ~36%, y ~88% | Ø ~5–6% | Inventory. |
| Reload | Right, x ~76%, y ~58% | Ø ~6% | "Quick Reload Button" is an optional extra button (off by default). |
| Free-look (eye) | Left, x ~20%, y ~30% | Ø ~5% | "Free Camera Button" on/off in settings; sensitivity slider "Free Camera 150" in the cited pro setup. |
| Voice / mic | Top-right cluster, left of alive count | Ø ~4–5% | Mic + speaker toggles. |
| Chat | Left edge, mid-height | Ø ~4–5% | "2 MESSAGE" badges stack here in screenshots. |
| Kill feed | **Bottom-centre**, x ~35–65%, y ~82–86% | Text lines | "PlayerA Eliminated PlayerB" — Free Fire puts the kill feed at the **bottom-centre**, not the left edge (PUBG) — it sits just above the HP bar. |
| Interaction prompt | Centre, above HP bar | Pill button | "Pick up", "Use", "Get in vehicle". |
| Crosshair | Exact screen centre | Dot/cross, expands with spread | Red-dot / scope overlay when ADS. |

**HUD editor numbers (from the verified guide):** each button has an
Opacity slider (0–100%; the right fire button in the guide was at 100%
opacity, 78% size) and a Size slider; "Smart Adjust" checkbox subtly moves
primary buttons to reduce mis-taps. Pro sensitivity reference in the same
guide: General 92, Red Dot 135, 2× Scope 150, 4× Scope 110, Sniper Scope 21,
Free Camera 150 — i.e. scope sensitivity is *higher* than general, the
opposite of PUBG Mobile's defaults; do not copy the numbers, copy the fact
that per-scope sensitivity is exposed.

**Camera / look:** drag on the right half of the screen (same as PUBG).
Left thumb = joystick only; right thumb = camera + fire cluster.

**Finger layouts:** 2-finger (both thumbs; can't jump+shoot at once), 3-finger
claw (left thumb move/sprint/jump/grenade/Gloo, left index crouch/weapon
switch/reload, right thumb aim/shoot/heal/ability — the most popular layout
among Diamond/Heroic players), 4-finger (second index for fire/scope).

## 4. Match flow — what the player sees, step by step

1. **Lobby → START** (mode BR-RANKED, map Bermuda; 50 players).
2. **Plane:** fly over Bermuda; tap to jump. No spawn island — the plane
   *is* the staging. Drop-point selection on the minimap.
3. **Skydive → parachute → land.** Faster than PUBG Mobile: the whole
   drop takes ~20–30 s.
4. **Loot:** weapons/ammo/armour/meds on the floor and in houses; auto-pickup
   is aggressive (recommended gear is picked up automatically). Weapon panel
   fills top-right.
5. **Zone:** "Safe zone will appear in 00:24" banner → white circle on
   minimap → blue wall closes in; damage outside. 50 players → final fights
   in ~10 min total.
6. **Streak announcements:** "Triple Takedown / Quadra / Penta", then
   "Legendary / Monstrous / Rampage / Unstoppable" — big centre-screen text
   on multi-kills. Desert Storm already has a kill feed; a centre-screen
   streak banner is a cheap, high-impact addition.
7. **Winner screen:** full-screen **"BOOYAH!"** in huge yellow letters over
   the character standing on a hill, then a scoreboard (kills, damage,
   survival time — e.g. "11 kills, 5,243 damage, 11:20"). Buttons: return to
   lobby / play again.

Real-player full matches studied:
- "17 KILLS BOOYAH! BR RANKED GAMEPLAY | FREE FIRE BERMUDA"
  — https://www.youtube.com/watch?v=0GPbsmKwxo8 — 17 kills, 7,008 damage.
- "14 KILLS HIGHLIGHTS | FREE FIRE INDIA | SQUAD BOOYAH"
  — https://www.youtube.com/watch?v=PKoP7TA9Fcc — Bermuda, BR Ranked Squad.
- "11 Kills BR Rank Booyah! Bermuda Full Gameplay"
  — https://www.youtube.com/watch?v=son7PJh9vqQ
- "Garena Free Fire Live Stream | Old Peak Return & Classic Map Gameplay"
  — https://www.youtube.com/watch?v=-F7aLQObQTs — hot-drop at Peak, classic Bermuda.

## 5. Colours, contrast, fonts

- **Accent:** bright yellow (#FFD400-ish) for START and BOOYAH, red/orange
  for the fire button — the two most saturated colours on screen, and they
  never compete (yellow = menus/win, red = fire).
- **HUD chrome:** dark semi-transparent rounded panels; white bold text with
  black outline; HP bar is green/white at full, red when low; EP bar is
  yellow/orange.
- **Buttons:** solid, high-opacity circles (often 100% opacity in the
  editor) with a white pictogram — Free Fire buttons are *less* transparent
  than PUBG's, which is why they read better on small/low-brightness screens.
  Lesson for Desert Storm on a Redmi 13C: **prefer 85–100% opacity buttons
  over 60% "pretty" translucency.**
- **Fonts:** chunky bold sans, very large numbers (HP "200/200", ammo
  "20/100" are the largest in-match text after the zone timer). Labels are
  small caps.

## 6. Icons needed (Free Fire set)

Play/START, store (bag), Luck Royale (ticket/wheel), Booyah Pass (badge),
missions (checklist), events (calendar/star), vault (chest), weapon (rifle),
preset (sliders), lab (flask), character, settings gear, mail, friends,
chat bubble, joystick, fire (bullet/flame, red), second fire, scope/ADS,
jump (up arrow), crouch, prone, Gloo Wall (shield/wall), grenade, medkit
(cross), backpack, reload (circular arrow), free-look eye, mic, speaker,
minimap, compass, kill-feed skull, vehicle (steering wheel), door, revive,
parachute, plane, zone timer (clock), HP bar, EP bar, shield/armour,
ammo (bullet), weapon slots, pick-up (hand), pause, exit, BOOYAH trophy.

## 7. Reference URLs (public — look, do not download art)

- HUD guide (verified in-game, Oct 2026):
  - https://gamingkhabar.com/free-fire-max-hud-settings/
  - https://olagg.io/en/novedades/hud-free-fire-configuracion-jugar-mas-rapido
- HUD screenshots (public pages; view only):
  - https://www.esports.net/br/wp-content/uploads/sites/3/2022/10/1-hud-free-fire.webp (HUD editor, PRESET 2, joystick bottom-left, minimap top-left)
  - https://news.codashop.com/br/wp-content/uploads/sites/11/2023/05/Custom-Hud-Free-Fire.jpg (Clash Squad HUD, PRESET 1/2/3, kill feed bottom-centre)
  - https://cdn-www.bluestacks.com/bs-images/Combat-Kill-1024x546.png (combat, minimap top-left, "Safe zone will appear in: 00:24", HP 99/200)
  - https://cdn-www.bluestacks.com/bs-images/Scar-Silahlar.png (lobby-wait, minimap "Shipyard", HP 200/200)
  - https://droid-savvy-feed.lovable.app/__l5e/assets-v1/6a9b0a75-8c69-4e5f-a729-3f6d594e96b6/real-freefire-hud.jpg (elimination, damage numbers 93/93/170, HP 200/200 + EP 114/200)
- Lobby / mode:
  - https://www.touchtapplay.com/what-is-br-mode-in-free-fire-all-you-need-to-know/
- Official store pages (for lobby art direction, not assets):
  - Google Play: search "Free Fire MAX"; App Store: search "Free Fire".
