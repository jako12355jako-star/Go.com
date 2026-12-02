# MEGA RESEARCH R5 — UI/HUD, FONTS, ICONS, AUDIO & CINEMATIC
## Desert Storm (Godot 4.7.2) — researched 2026-12-02

**Purpose:** UI/HUD, fonts, icons, sound and cinematic quality able to rival — within what free/open tech allows — Battlefield 6, Call of Duty: Modern Warfare / CoD Mobile and GTA VI. This is a research file only: **URLs + written specs. Nothing was downloaded into the project.**

**Method:** 20+ search rounds across GitHub, Godot Asset Library / store.godotengine.org, Google Fonts, freesound.org, Sonniss, BBC, Kenney, itch.io, OpenGameArt, archive.org, Reddit-adjacent gamedev guides, GDC-adjacent audio bundles, Digital Foundry breakdowns, official Activision/CoD guides, Godot docs and forums. Old/buried sources were deliberately included (BBC 2018 archive, archive.org field recordings, 2020 Godot CTL reports, old forum threads).

**Honesty notes:**
- "Free" ≠ "no conditions". Every entry states its exact licence and catch. BBC Sound Effects is **NOT commercial** — it is listed here only so nobody mistakes it for a usable source.
- Battlefield 6 / GTA VI run on Frostbite / RAGE with hundreds of developers and ray tracing on console GPUs. Godot on a mid-range Android phone cannot match their raw rendering. What free tech *can* match is: layout discipline, typography, icon consistency, sound quality, post-processing stack (ACES + bloom + DoF + grain + LUT), camera language, and adaptive audio. This file targets exactly those.
- No CoD: Modern Warfare-specific technical source was fetched in this round; the CoD coverage below is the official Activision CoD Mobile / Warzone Mobile controls guides (same HUD DNA, same studio language).

---

# 1. FONTS

## 1.1 The licence that matters
- **SIL Open Font License 1.1 (OFL)** — use, embed, modify and redistribute in a commercial game; no credit required; you may NOT sell the font file by itself; a modified version must stay OFL and must not reuse a Reserved Font Name. Ship each font's `OFL.txt` with the game (put a copy in `assets/fonts/` and list it in the README credits).
- **Apache 2.0** — also fine for commercial use (some Google Fonts families, Material Symbols).
- Source of truth for every Google Fonts family: the `google/fonts` GitHub repository — each family folder contains its `OFL.txt` next to the font files.
  - Verified via: https://github.com/mortefix/warframe-toolbox/blob/HEAD/app/assets/licenses/README.md (lists Orbitron, Rajdhani, Chakra Petch, Exo 2 as OFL 1.1 with copyright lines) and https://www.exodeui.com/best-fonts-for-game-ui/ ("every one on this list is free for commercial games under the SIL Open Font License").

## 1.2 Latin military / game-UI fonts (OFL) — the Desert Storm type system
Download from Google Fonts (`https://fonts.google.com/specimen/<Name>`) or the `google/fonts` repo. Prefer **.ttf** (Godot's dynamic font importer also accepts .otf/.woff/.woff2).

| Font | Role in Desert Storm | Weights | Notes |
|---|---|---|---|
| **Rajdhani** | **Primary HUD + menu font** — condensed, squared, readable at small sizes | 300–700 | Best all-round game-UI font (ExodeUI, 2026). Indian Type Foundry. |
| **Orbitron** | Titles, logo, "DESERT STORM" wordmark, big numbers | 400–900 + variable | Geometric sci-fi; The League of Moveable Type. Use for display only — poor for long text. |
| **Chakra Petch** | Secondary headings, timers, countdowns | 300–700 | Angular, cut corners, mech style (Cadson Demak). Latin+Thai. |
| **Oxanium** | Long descriptions, tooltips, settings text | variable weight | Squared, sci-fi, readable for paragraphs. |
| **Teko** | Huge scores, kill counts, zone timer | 300–700 | Condensed bold, sports/scoreboard feel. |
| **Saira** | Body text alternative | variable | Clean condensed sans; pairs with Rajdhani. |
| **Share Tech Mono** | Terminal/code readouts, coordinates, debug, kill-feed timestamps | 400 | Monospace; terminal look. |
| **Black Ops One** | Stencil military display — use SPARINGLY (logo accents, "VICTORY" stamp) | 400 | Military stencil; heavy and hard to read in bulk. |
| **Audiowide** | Rounded retro-futuristic display | 400 | Titles/banners alternative. |
| **Michroma** | Wide, calm, technical display | 400 | Wide titles; good for "DUST VALLEY" headers. |
| **Quantico** | Military sci-fi, small labels | 400/700 | Good HUD micro-labels. |
| **Exo 2** | Readable sci-fi sans (body) | variable | Good all-rounder. |

Recommended pairing for Desert Storm: **Orbitron (display) + Rajdhani (HUD/menu) + Share Tech Mono (numbers/coords)**. All OFL, all in the `google/fonts` repo.
- Also verified: https://github.com/ahmadshehada-bit/desktopclockwidget/blob/HEAD/THIRD_PARTY_NOTICES.md lists Audiowide, Orbitron, Oxanium, Exo 2, Chakra Petch, Rajdhani, Michroma, Quantico, Share Tech, Black Ops One as OFL 1.1; https://creativeaspirant.com/tools/science-fiction-font-generator confirms the same 25 sci-fi OFL fonts and that "OFL fonts may be used for logos, posters, video titling".

## 1.3 Arabic-capable OFL fonts (for Arabic UI / subtitles / future Arabic menu)
All on Google Fonts under OFL. **Critical:** Cairo, Tajawal, Almarai, Readex Pro and Rubik include Latin glyphs, so one family can render both scripts with matching weight/tone.

| Font | Style | Weights | Best for |
|---|---|---|---|
| **Cairo** | Modern Kufi-based sans (Mohamed Gaber; extends Titillium Web) | 200–1000 variable | **Headlines + UI** — best bilingual pick; variable = one file for all weights |
| **Tajawal** | Low-contrast modern geometric (Boutros) | 200–900 (7 weights) | Clean app interfaces, body text |
| **Almarai** | Geometric on calligraphic structure (Boutros) | 300, 400, 700, 800 | Screen reading, simple body text |
| **IBM Plex Sans Arabic** | Neutral friendly grotesque (IBM Plex family) | 100–700 (7 weights) | **Safest for dashboards/settings**; Latin partner built in |
| **Readex Pro** | Modern sans, readability-first (Thomas Jockin, Nadine Chahine) | 6 weights | Long text, subtitles |
| **Noto Kufi Arabic** | Kufi (Google) | 9 weights | Interfaces and headings |
| **Noto Naskh Arabic** | Naskh (Google) | 4 weights | Long articles, lore text |
| **Amiri** | Classical naskh (Khaled Hosny) | 2 + italics | Formal/editorial text only |
| **Changa / El Messiri / Reem Kufi / Alexandria** | Display variants | varies | Display accents; Alexandria = Arabic companion of Montserrat |

Sources: https://urbanfonts.com/blog/2026/11/modern-arabic-geometric-fonts-branding/ · https://www.mohamedmetwally.art/en/blog/free-arabic-fonts (checked Oct 2026: "Every family in the list below is under the OFL") · https://freefont.io/best-free-arabic-fonts-for-websites/ · https://middleeastecom.com/localization/arabic-fonts/ · https://www.lilachbullock.com/where-to-get-free-arabic-fonts/ (58 Google Fonts families include Arabic; all open source).
- **Catch:** Google Fonts has 58 Arabic-subset families; do NOT download "Cairo" from aggregator sites — a Latin-only font also called Cairo exists on FreeFont.io (Viswell Studio, personal use only). Always download from Google Fonts or `google/fonts`.

## 1.4 Godot 4.7 font import — how to use them
- Formats: dynamic fonts **.ttf / .ttc / .otf / .otc / .woff / .woff2**; bitmap fonts BMFont `.fnt`. Source: https://docs.godotengine.org/en/4.0/tutorials/ui/gui_using_fonts.html and https://docs.godotengine.org/en/4.3/classes/class_resourceimporterdynamicfont.html.
- Drop the .ttf into `res://assets/fonts/`, set it as **Theme → Default Font** (or per-node Theme Overrides → Fonts). Font sizes are set on the node, not in the font (Godot 4).
- **Fallback chain (critical for Arabic + Latin in one UI):** `FontFile.fallbacks` — list fonts in order; TextServer tries script+language match first. Set Rajdhani as primary, Cairo as fallback (or vice versa) so mixed Arabic/Latin strings render without tofu boxes. `allow_system_fallback = true` lets Android system fonts cover missing glyphs (Android/iOS supported), but do NOT rely on it — ship Cairo.
- **Variable fonts:** use `FontVariation` to pick weight/width/italic from a variable .ttf (Cairo, Orbitron-VF, Saira). This replaces shipping 6 static files.
- **SystemFont** (https://docs.godotengine.org/en/4.2/classes/class_systemfont.html) loads a named system font — implemented on Android/iOS/Windows/macOS/Linux; falls back to the default theme font elsewhere. Use only as a last-resort fallback, never as the primary font (appearance varies per device).
- **RTL:** Godot 4 TextServer supports complex text layout and UI mirroring (see https://godotengine.org/article/complex-text-layouts-progress-report-2/ — 2020 progress report, the system it describes is what shipped in Godot 4). For an Arabic menu, mirror the layout (anchors/containers flip) and test with Cairo at 3 sizes.
- **Sizing rule:** never hard-code px sizes. Font sizes must scale with viewport height (`% of height`), same as the HUD spec in §3.

---

# 2. ICONS

## 2.1 game-icons.net — the single biggest free game-icon source
- **4,000+ icons** (4,133 names, 4,180 files), SVG + 512×512 PNG, **CC BY 3.0 — attribution required**: `Icons made by {author}. Available on https://game-icons.net` (credit line in the game's credits screen is enough).
- Repo: `https://github.com/game-icons/icons` (`license.txt`: "CC 3.0 BY or CC0 if mentioned below" — a few authors, e.g. Viscious Speed, Zeromancer, are CC0; check the author folder).
- Direct URL pattern (verified in multiple sources): `https://game-icons.net/icons/{fg_color}/{bg_color}/1x1/{author}/{icon-slug}.{svg|png}` — e.g. `https://game-icons.net/icons/ffffff/000000/1x1/lorc/crossed-swords.svg`. Use `ffffff/transparent` for white-on-transparent.
- Search: `https://game-icons.net/search.html?q={query}` or browse by tag `https://game-icons.net/tags/{tag}.html`. Algolia search API with public search-only credentials (see the skill doc below).
- Sources: https://game-icons.net/faq.html · https://github.com/clarence-g/tablecraft/blob/HEAD/skill_data/game-icons/SKILL.md (search + download scripts, URL pattern, licence) · https://tmhsdigital.github.io/Free-Game-Dev-Assets/entry/game-icons-net/ (licence spot-checked 2026-11-18) · https://allsvgicons.com/pack/game-icons/ · https://proicons.com/icon-collections/game-icons/?page=16.
- **Godot note:** Godot does NOT import SVG as vector at runtime by default — import SVG via the editor (it rasterises on import) or convert to PNG first (ImageMagick `convert`, or Inkscape). Ship PNGs at 256×256 for HUD use; keep the SVG originals in the repo for re-rasterising.

## 2.2 Kenney — CC0 icon/UI packs (no attribution needed)
- **Kenney UI Pack** (flagship): 870 PNG + 434 SVG, 6 colour variants (Blue/Green/Grey/Red/Yellow/Extra) × 2 densities, 2 .ttf fonts, 6 .ogg UI sounds. Page: https://kenney.nl/assets/ui-pack — direct zip (hash changes on reissue; re-resolve from the page): `https://kenney.nl/media/pages/assets/ui-pack/f651646eab-1718203990/kenney_ui-pack.zip`. Buttons (30 variants), checkboxes, sliders, arrows, panels — all 9-slice-friendly.
- **Kenney Game Icons**: 105 icons, PNG+SVG. Page: https://kenney.nl/assets/game-icons — zip: `https://kenney.nl/media/pages/assets/game-icons/1ebf9c14af-1677661579/kenney_game-icons.zip`.
- **Kenney Game Icons Expansion**: https://kenney.nl/assets/game-icons-expansion.
- **Kenney UI Pack — Adventure**: 128 sprites, PNG+SVG. Zip: `https://kenney.nl/media/pages/assets/ui-pack-adventure/9a877376bc-1723597274/kenney_ui-pack-adventure.zip`.
- **Kenney Pixel UI Pack**: 750 UI elements. Page: https://kenney.nl/assets/pixel-ui-pack.
- **Kenney All-in-1**: ~60,000 assets, ~500 MB. Page: https://kenney.nl/assets/kenney-game-assets.
- **Kenney's UI Theme for Godot** (community-made, CC0, pay-what-you-want — free is a valid price): a ready Godot `Theme` `.tres` built from the UI Pack, with StyleBoxTexture/9-slice wiring already done. Page: https://azagaya.itch.io/kenneys-ui-theme — **catch:** itch.io has no stable direct zip URL; download once by hand (no account needed) or via browser automation.
- All Kenney assets are **CC0 1.0** (public domain, no attribution). Source: https://github.com/blackdogii/physmaker-skill/blob/HEAD/UI-quick/references/kenney-ui-packs.md (verified 2026-08-23, full vocabulary catalogued) · https://github.com/victoryeovil/jungle-escape/blob/HEAD/ASSET_LICENSES.md · https://neonroof.com/software/game-assets/kenney-ui-pack.

## 2.3 Other icon sets (general UI)
| Set | Count | Licence | Notes |
|---|---|---|---|
| **Material Symbols** (Google) | ~3,940 names × Outlined/Rounded/Sharp × fill/weight/grade/size axes | **Apache 2.0** | Variable font; repo `google/material-design-icons`, still updated Oct 2026; get at `fonts.google.com/icons`. Best for app-style UI (settings, mic, chat, pause). |
| **Font Awesome Free 7.3.1** | 1,992 (1,422 solid, 169 regular, 572 brands) | Icons **CC BY 4.0** (attribution in file comments suffices), fonts OFL, code MIT | Bold solid look, reads well at small sizes on busy backgrounds. Pro styles are paid. |
| **Lucide** | 2,051 | **ISC** | Clean open-source set. |
| **Bootstrap Icons** | 2,078 | **MIT** | |
| **Feather** | — | **MIT** | Minimal line icons. |
Sources: https://www.picbolt.co/blogs/material-icons-vs-font-awesome · https://www.allsvgicons.com/compare/font-awesome-vs-material-icons/ (checked 2026-11-30 against FA 7.3.1, material-symbols 0.49.0) · https://wbcomdesigns.com/best-icon-libraries/ (checked 12 Nov 2026).

## 2.4 Building the Desert Storm 54+ icon set (consistent style)
Rules (from the reference research + these sources):
1. **One style only.** Pick ONE source style for the whole game (recommendation: game-icons.net silhouettes re-coloured to the Desert Storm palette — warm off-white `#F2E8D5` strokes + amber `#FF9F1C` accents — OR Kenney's flat style). Never mix game-icons silhouettes with Kenney flat icons with Material outlines in the same screen.
2. **One grid:** all icons drawn on the same square grid, same stroke weight, same padding (game-icons are already 1:1 silhouettes; Kenney icons are 1:1 too).
3. **Colour = meaning:** white = neutral, amber = active/selected, red = danger/health-critical, teal = team/friendly. Never use colour as decoration.
4. **Sizes:** export at 256×256 PNG (HUD) and 128×128 (small buttons); Godot scales down cleanly.
5. **The 54-icon checklist** (from `research-reference/reference-summary.md`): 16 lobby (play, settings, map, character, team, host, join, solo, bot, home, back, close, plus, search, mic, chat) + 30 HUD (fire, aim, jump, reload, grenade, crouch, prone, run, use, weapon ×5, health, shield, ammo, zone, minimap, compass, kill, revive, vehicle, parachute, scope, melee, throw, emote, voice, mute) + 8 match-flow (victory, defeat, zone warning, airdrop, revive, kill feed skull, timer, alive count).
6. **Where to get each:** weapons/grenade/health/map/zone from game-icons.net (search: `rifle`, `pistol`, `grenade`, `shield`, `health`, `map`, `crosshair`, `bullet`, `explosion`, `parachute`, `car`, `knife`); generic UI (settings, mic, chat, pause, home, search) from Material Symbols (Apache 2.0, no attribution); panels/buttons from Kenney UI Pack (CC0).
7. **Attribution file:** keep `assets/ATTRIBUTION.md` listing every icon's author (game-icons) — one line per author is enough.

---

# 3. UI / HUD DESIGN

## 3.1 Godot 4.7 UI rules (the ones that decide whether it looks professional)
From: https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/game-ui-ux/SKILL.md · https://www.skillhub.club/skills/gamedev-skills-awesome-gamedev-agent-skills-game-ui-ux · https://skillsafe.ai/skill/@scenario-labs/scenario-godot-ui/ (Godot 4.7.2) · https://github.com/varalix-digitech-solutions/game-build-team-skill/blob/HEAD/skills/game-build-team/vendor/godot-prompter/skills/responsive-ui/SKILL.md
1. **Anchors + containers, never absolute pixels.** A hard-coded `(x, y)` is correct at one resolution only.
2. **One scaling policy:** `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, base 1920×1080 for landscape games. Expert note (scenario-godot-ui): a square base (720×720) gives one scale for portrait+landscape; for a landscape-only shooter, 1920×1080 base is correct. **Desert Storm is landscape-only — use 1920×1080 base + expand.**
3. **Safe area:** inset critical UI (health, timer, prompts) from edges for notches/rounded corners; re-apply on resize/orientation change. Decorative art may bleed.
4. **One Theme resource built in code** with type variations — never per-node overrides (shared StyleBox resources: an override reused on two nodes changes both). Theme holds: default font, button styles (normal/hover/pressed/disabled/focus), panel StyleBoxFlat/StyleBoxTexture, colours, font sizes.
5. **Focus is explicit:** nothing has focus at scene start; call `grab_focus()` on the first button. Menu stack: push/pop screens, disable covered panels, return focus to the opener.
6. **HUD driven by events, not per-frame polling** (signals: `health_changed`, `ammo_changed`, `zone_changed`).
7. **Verify with a size sweep:** launch at 1280×720, 2560×1080, 1080×2340 and screenshot each (Godot `--resolution WxH`; needs a display or `xvfb-run` — headless renders nothing).

## 3.2 HUD layout — what PUBG Mobile / Free Fire / CoD Mobile all agree on
- **Six rules all three games agree on** (from the project's own reference research + sources below): landscape-only matches; one huge START / one big fire button + joystick; left thumb moves, right thumb drags camera; minimap top corner + compass top-centre + alive/kills + zone timer always visible; health + ammo bottom-centre as the largest numbers; context buttons appear only when relevant.
- **PUBG Mobile 4-finger claw (2026):** left thumb = joystick (bottom-left, 110–120% size); right thumb = camera/aim; left index = fire (upper-left area); right index = scope/ADS (upper-right). Fire button ~two-thirds up the right side; scope directly above fire (vertical roll of the same finger). Minimap top-right at 120%; zone timer bottom-centre, bold; fire button 150% for clutch sprays; button transparency 70–80%; max 3 controls per cluster. Sources: https://github.com/bytecascade11/astrobyte/blob/HEAD/src/data/pubgmobile/best-4-finger-hud-layout-pubgmobile-2026.md · https://lootbar.gg/blog/en/best-hud-layout-guide-2-3-4-finger-setup-pubgm.html · https://bittopup.com/article/PUBG-Mobile-42-Best-HUD-Codes-1520-KD-Boost-Migration-Guide · https://game.cloudo3.com/en/pubg-mobile/%F0%9F%94%A5-ultimate-guide-best-settings-for-pubg-mobile-zone-scouting-to-crush-every-match/11101543 · https://play.google.com/store/apps/editorial?id=mc_games_editorialevergreen_postinstall_controls_pubg_mobile_gamehub_fcp&hl=en_US (official Google Play editorial: default controls + drag-and-drop button editor).
- **Free Fire MAX:** 4 ready-made layouts + full custom editor (move/resize/fade every button, HUD share codes, Smart Adjust). All layouts keep joystick bottom-left; HUD 1 = big fire bottom-right + second fire top-left + minimap top-left; HUD 4 = minimap top-right, weapon panel bottom-centre. Button sizes: fire/gloo/jump 85–110%, joystick 90–120%, secondary 60–75%; after memorising positions, lower transparency to 25–40% to reduce clutter. Sources: https://gamingkhabar.com/free-fire-max-hud-settings/ (verified in their own account, 9 Oct 2026) · https://www.ffkipaas.com/guides/custom-control-layout · https://esportzone.in/best-free-fire-custom-hud-settings-2025/ · https://freefiremaxin.com/blog/free-fire-max-hud-layout.
- **CoD Mobile (official Activision guide):** numbered HUD breakdown — 1. faction/score/timer top-left (tap = scoreboard); 2. grenade cancel; 3. hip-fire; 4. control stick bottom-left; 5. scorestreak icons; 6. weapons (primary left, stowed right, ammo counts on each); 8. score (yellow) + health (white) bottom-centre; 9. grenade; 10. reload; 11. crouch/prone/stand/slide (tap = crouch, hold = prone, tap while sprinting = slide); 12. fire; 13. jump/climb; 14. aim; 15. knife/throw-back-grenade (context pop-up); 16. operator skill; 17. chat; 18. autorun; 19. voice toggle; 20. mute; 21. settings. Simple Mode = auto-fire when crosshair is on target; Advanced Mode = manual fire button. Source: https://blog.activision.com/content/atvi/activision/atvi-touchui/web/en_gb/blog/call-of-duty/2019-10/Getting-a-Grip-on-the-Call-of-Duty-Mobile-Controls · also https://outsidergaming.com/call-of-duty-mobile-complete-controls-guide/ · https://gurugamer.com/mobile-games/advanced-guide-for-every-control-options-in-call-of-duty-mobile-7557/amp.
- **Warzone Mobile (official):** same DNA + deep customisation (HUD editor with per-button size/opacity, controller support, auto hip-fire). Source: https://www.callofduty.com/uk/en/blog/2024/03/call-of-duty-warzone-mobile-complete-control-plus-customization-controller-options.
- **Desert Storm target spec (from reference-summary.md):** joystick centre 10%/78%, fire 88%/70%, minimap 86–98%/2–16%, HP+ammo bottom-centre 40–60%/90–95%; sizes by % of height with caps; min touch target 48×48 dp, ≥8 dp separation; joystick base Ø150 px, fire Ø130 px, secondary Ø72 px, top-cluster Ø56 px, START 256×80 at 1280×720.

## 3.3 Menu / lobby design (what makes BF6/CoD lobbies feel premium)
- One full-screen background (in-engine 3D scene or high-quality key art) with a dark gradient scrim behind the menu column — never a flat colour.
- Left column: logo + big PLAY button (gold/amber, 256×80 at 720p) + mode/map/character/team selectors; right column: player card, missions, news. Bottom bar: settings, friends, credits.
- Transitions: 150–250 ms fades/slides between screens (Tween, not instant `visible = true`); button hover = scale 1.03 + brightness lift; press = scale 0.97 + sound.
- Settings screen must include: graphics quality (Low/Medium/High/Ultra), resolution scale, FPS cap, sound volumes per bus, sensitivity sliders, HUD layout editor (drag buttons, resize, opacity — copy Free Fire's editor), language, credits/attribution.
- Kill feed top-right, damage indicator (red arc from damage direction), hit marker (white X, red = kill), low-health vignette pulse, zone warning banner + timer, compass strip top-centre with N/E/S/W + markers.

## 3.4 Godot UI addons (free / MIT — verify licence on the repo before use)
| Addon | What it is | Licence / cost | Source |
|---|---|---|---|
| **gohud** | Full GUI/HUD/UI kit for Godot 4.7: widgets, dialogs, sheets, HUD, 14 presets, JSON themes, icon set, i18n, accessibility; pure GDScript, no autoload; AI-skill installable | Check repo licence (not stated on store page) | https://store.godotengine.org/asset/withcenter/gohud/ · repo `https://github.com/thruthesky/gohud` (clone URL from store page) · docs `https://thruthesky.github.io/gohud/` |
| **Menu System** (CodingQuests) | Main + pause + options menus, settings saved to disk (per-bus volume, fullscreen, vsync), fade transitions, keyboard/mouse/gamepad; one theme file; **tested on Godot 4.7.2** | **MIT** (code); font Pixel Operator 8 CC0; art Kenney CC0 | https://store.godotengine.org/asset/codingquests/menu-system/ · https://github.com/CodingQuests/godot-menu-system |
| **Reusable UI Components** (Davide Cortellucci) | StatefulButton, ListDisplay, ToggleableDisplay, TextureRepeater, Node2DWrapper + demos | **MIT**, Godot 4.5+ | https://jettelly.com/blog/a-reusable-ui-addon-for-godot (links to GitHub + Asset Library) |
| **Juicee** | 99 game-feel effects incl. screen/camera juice (see §6) | **MIT**, Godot 4.3+ | https://github.com/antzgames/juicee/blob/HEAD/README.md |
| NeoForge UI | 34 theme resources, motion buttons, toast stack | **MIT licence but $4.99 purchase** — paid, flag before buying | https://flunch1314.itch.io/neoforge-ui |
| Orbit Menu Kit | Desktop menu starter, MIT source | **$5 paid** — desktop only, no mobile | https://ipnoir.itch.io/orbit-menu-kit/devlog/1770722/orbit-menu-kit-is-available-a-small-godot-desktop-starter |
| Clean Slate UI Kit | 58 widgets, 9-slice pixel+HD themes | Price not stated on page — check before use | https://csaf.itch.io/clean-slate-modern-minimal-ui-kit/devlog/1811802/how-to-style-godot-4-menus-with-a-9-slice-ui-kit-and-keep-pixel-art-sharp |

---

# 4. AUDIO — SFX

## 4.1 The big free libraries (ranked by usefulness for a shooter)
| Source | Size | Licence | Account? | Format | Catch |
|---|---|---|---|---|---|
| **Sonniss GDC bundles** | 2026: 7.47 GB, 347+ files; 2015–2024 archive: **200+ GB** | **Sonniss GDC bundle licence v2.0 (eff. 27 Aug 2026): royalty-free, commercial, no attribution, unlimited projects for life** | No | WAV | **No resale as SFX; no AI/ML training.** Huge downloads — download once, curate locally. |
| **Freesound.org** | **744,499 sounds** (1 Dec 2026) | **Per file: CC0 / CC BY / CC BY-NC** — filter before downloading | Yes (free) | WAV/FLAC/MP3/OGG/AIFF | CC BY-NC files are NOT commercial. Always read the file page. |
| **Kenney audio packs** | Interface 100, Impact 132, Sci-fi 73, Digital 62, RPG 51, UI Audio 50 | **CC0 1.0** | No | OGG | Small packs; great for UI/footsteps/impacts, not for realistic gunshots. |
| **Pixabay** | 130,000+ SFX | Pixabay Content Licence: commercial, **no attribution**, MP3 | No | MP3 | Not CC0 (post-2019 content); no standalone resale; some tracks Content-ID registered — keep download receipts. |
| **Mixkit** (Envato) | Curated, smaller | Mixkit Sound Effects Free Licence: commercial, **no attribution** | No | WAV + MP3 | Must be 18+; no bots/scraping; music licence is DIFFERENT (no games) — SFX licence only. |
| **ZapSplat** | 160,000+ | Standard Licence: commercial OK; **free tier = attribution required** ("Sound effects from zapsplat.com"), MP3 only, 4 downloads/hour | Yes (free) | MP3 free / WAV paid | Gold/Premium removes attribution. |
| **OpenGameArt** | Large, mixed | Per asset: CC0 / CC BY / OGA-BY / GPL — filter CC0 | No | varies | Check each asset page. RPG Sound Pack: https://opengameart.org/content/rpg-sound-pack |
| **SoundBible** | 2,000+ | Public Domain / CC BY | No | WAV/MP3 | Small, old, but instant downloads. |
| **BBC Sound Effects** | 33,000+ | **RemArc — personal / educational / research ONLY** | No | WAV/MP3 | **DO NOT SHIP in a commercial game.** Reference/placeholder only. |

Sources: https://sonniss.com/gameaudiogdc/ · https://gdc.sonniss.com/ · https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/audio/sonniss-gdc.md · https://www.linraw.com/best-free-sound-effects-websites/ · https://savedelete.com/article/download-free-sound-effects/ (licences read 1 Dec 2026) · https://sonilo.com/blog/comparisons/best-free-sound-effects-sites-2026 · https://seothemes.net/free-sound-effects-sites/ · https://www.zapsplat.com/license-type/standard-license/ (updated 8 May 2026) · https://gamineai.com/blog/12-best-free-sound-effect-libraries-game-developers · https://www.tmgfoundry.com/free-sound-effects · https://thequietus.com/news/bbc-expands-free-to-access-sound-archive/?ref=onemanandhisblog.com (BBC now 33,000+, RemArc non-commercial) · https://reverb.com/news/bbc-releases-16000-wav-files-of-sound-effects-and-field-recordings.

## 4.2 Kenney audio packs — exact pages (all CC0, direct download from kenney.nl)
- Interface Sounds (100 OGG — clicks, confirmations, ticks): https://kenney.nl/assets/interface-sounds
- Impact Sounds (132 OGG — footsteps on 5 surfaces, bell/glass/metal/wood/plate/punch impacts): https://kenney.nl/assets/impact-sounds
- Sci-fi Sounds (73 OGG): https://kenney.nl/assets/sci-fi-sounds
- RPG Audio (51 OGG — footsteps, doors, coins, books, knives, cloth, creaks, metal): https://kenney.nl/assets/rpg-audio
- UI Audio (50 OGG): https://kenney.nl/assets/ui-audio
- Direct zip pattern: `https://kenney.nl/media/pages/assets/<slug>/<hash>/kenney_<slug>.zip` — the hash changes on reissue; re-resolve from the asset page (e.g. interface-sounds zip hash `fa43c1dd4d-1677589452`, impact-sounds `87b4ddecda-1677589768`, sci-fi `6b296f9ecf-1677589334`, rpg-audio `8e99002d76-1677590336` as recorded 2026). Sources: https://github.com/williamsharkey/aus101/blob/HEAD/docs/sfx-catalog.md · https://github.com/tkneeland/pickfight/blob/HEAD/CREDITS.md · https://tonalux.org/free-sfx.

## 4.3 What to fetch for Desert Storm (shopping list)
- **Gunshots:** Sonniss GDC bundles (weapons libraries inside) — layered: crack + body + tail/reverb. Never use a single flat sample. Vary pitch ±10% and pick from 3–5 variants per weapon (`AudioStreamRandomizer`).
- **Explosions:** Sonniss (large booms, debris) + Freesound CC0 "explosion" (filter CC0).
- **Engines/vehicles:** Sonniss vehicle libraries; Freesound CC0 "car engine", "motorcycle".
- **Footsteps on sand:** the hardest one — search Freesound `footsteps sand` (CC0 filter) + Kenney Impact Sounds (5 surfaces) as a base; layer a soft noise burst under each step. Surface detection: raycast ground material → pick bank (sand/grass/wood/metal).
- **Desert ambience:** archive.org **The Designer's Choice UCS Collection — AMBIENCES** (https://archive.org/details/Designers-Choice-Collection-Ambiences) — real desert ambiences (Mojave, Sonoran, Sand Dunes, Chihuahuan, Great Victoria Desert, Simpson Desert), royalty-free, credit optional. Also "Desert Wind" (https://archive.org/details/acidplanet-audio-00733722, OGG). **Catch:** archive.org items have per-item licences — verify the item page; the Designer's Choice collection states royalty-free commercial use.
- **Wind:** Freesound CC0 "desert wind" / "wind dunes"; loop with slow volume LFO so it breathes.
- **Water/river:** Freesound CC0 "river", "water splash"; Kenney RPG Audio has water-adjacent foley.
- **UI sounds:** Kenney Interface Sounds (100) + UI Audio (50) — the whole menu sound set in one CC0 download.
- **Zone warning / airdrop / plane:** Sonniss (aircraft, alarms, sirens); Freesound CC0 "airplane flyover", "siren".
- **Voice/callouts:** scripted synthetic callouts only (no recorded human voices without a licence). See the project's NPC rules — no live-mic learning.

## 4.4 Godot 4.7 audio architecture (how the pros structure it)
Sources: https://github.com/alexcmd/godot-toolkit/blob/HEAD/skills/audio/SKILL.md · https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/HEAD/skills/godot/godot-audio/references/buses-and-effects.md · https://github.com/bgrenat/godot-game-dev-studio/blob/HEAD/skills/godot-audio-systems/SKILL.md · https://www.skillsdirectory.com/skills/el4cteo-godot-audio (scanned 1 Dec 2026).
- **Bus tree** (`default_bus_layout.tres`): `Master` ← `Music`, `SFX` (← `UI`, `Footsteps`), `Voice`, `Ambience`. Never route directly to Master. Per-bus volume sliders in settings.
- **Players:** `AudioStreamPlayer` (UI/music), `AudioStreamPlayer3D` (positional: gunshots, explosions, vehicles — set `unit_size`, `max_distance`, `attenuation_model`, `doppler_tracking` on player AND camera listener, `panning_strength`). **4.7 breaking change:** `AudioStreamPlayer2D/3D.area_mask` now defaults to **0** — Area reverb-bus overrides stop working unless you set the mask.
- **One-shots:** `AudioStreamRandomizer` (random stream + `random_pitch_semitones` in 4.7 + random volume) — the anti-"machine-gun effect" tool. Raise `max_polyphony` on one player instead of spawning nodes per shot (spawning nodes per 0.5 s sound causes frame spikes — use a pool).
- **Layered sounds:** `AudioStreamPolyphonic` (Godot 4.3+) for concurrent layers.
- **3D audio:** HRTF optional; `attenuation_filter_cutoff_hz` muffles distant sounds (crucial for desert: far gunfire should be dull, not just quiet).
- **Occlusion:** raycast from listener to source → low-pass filter + volume cut when a wall is between. (Godot has no built-in occlusion; implement with `AudioEffectLowPass` on a dedicated bus.)
- **Reverb:** `AudioEffectReverb` on an Ambience bus; indoor areas (houses) get a short reverb via Area bus override; open desert gets almost none.

## 4.5 Procedural audio (when no recording exists)
- **`AudioStreamGenerator` + `push_frame(Vector2)`** in `_process` — synthesise tones/noise live (engine hums, UI beeps, alarms). Keep the buffer filled or it underruns. Pattern + full code: https://github.com/alexcmd/godot-toolkit/blob/HEAD/skills/audio/SKILL.md (Pattern 4) and https://github.com/bgrenat/godot-game-dev-studio/blob/HEAD/skills/godot-audio-systems/SKILL.md.
- **Bake WAVs in GDScript:** build an `AudioStreamWAV` (16-bit PCM) in code and save with `ResourceSaver.save()` — **there is NO `AudioStreamWAV.save_to_file()`** (a known trap; a session burned 4 script errors on it). Recipe: https://github.com/mcanevet/mythic-quest/blob/HEAD/plugins/engine/godot/skills/apply-audio/SKILL.md (Recipe A/B, incl. Python `wave`/`struct` generation without numpy).
- **Python synthesis:** `numpy + wave` — the project already synthesises SFX this way (`assets/sfx/`). Keep it: noise bursts + envelopes + filtering = footsteps, impacts, whooshes, UI ticks. Real recordings (Sonniss/Freesound) should replace synthesis for gunshots/explosions/engines first — synthesis is the fallback, not the target.

---

# 5. MUSIC

## 5.1 Free music sources (commercial-safe)
| Source | Licence | Best for |
|---|---|---|
| **Kenney Music Jingles** (85 short jingles) | **CC0** | Win/lose/level-up stings. Page: https://kenney.nl/assets/music-jingles |
| **OpenGameArt** (filter by licence) | Per track: CC0 / CC BY / OGA-BY | Loops made for games: ambient, action, boss themes. Filter CC0 if you don't want credits. |
| **Incompetech** (Kevin MacLeod) | **CC BY 4.0** (credit: `"Title" — Kevin MacLeod (incompetech.com), CC BY 4.0`) | Huge film-score-style catalogue; instantly recognisable — use sparingly. Paid no-attribution licence available. |
| **Pixabay Music** | Pixabay Content Licence (no attribution) | Mood/genre search; big library. |
| **Free Music Archive** | Per track (CC variants) | Less familiar tracks; **skip NC tracks** for a sold game. |
| **Soundimage.org** (Eric Matyas) | Free with credit in the game (or pay) | Looping themes by mood: Fantasy, Sci-Fi, Horror, Action. |
| **itch.io CC0 + Music tag** | CC0 | Packs like Tallbeard Studios FREE Music Loop Bundle. Tag: `itch.io/game-assets/assets-cc0/tag-music`. |
| **IndieGuild free library** | **CC0** | Human-made commercial-safe tracks. |
| **Freesound** (CC0 tag) | CC0 | Loops: `freesound.org/browse/tags/cc0`. |
| **YouTube Audio Library** | YouTube licence (some CC-BY) | Safe for videos; check per-track terms for games. |
Sources: https://indieguild.dev/guides/how-to-find-music-for-your-indie-game/ · https://gtstu.com/free-royalty-free-music-indie-games/ · https://oryn.dev/blog/royalty-free-game-music (terms read 3 Nov 2026) · https://github.com/skyzhao1223/free-for-creators/blob/HEAD/README.md (226 resources, link-checked weekly).

## 5.2 Adaptive music in Godot 4.7 (the BF6/CoD technique, free)
- **AudioStreamInteractive** (Godot 4.3+): several clips + a transition table; transitions wait for beat/bar, with fades and optional filler stingers. Switch at runtime: `(player.get_stream_playback() as AudioStreamPlaybackInteractive).switch_to_clip_by_name(&"combat")`. **4.7 addition:** `TRANSITION_TO_TIME_PREVIOUS_POSITION` — explore↔combat resumes where it left off. Guide: https://bgm.cotorano.com/blog/godot-audiostreaminteractive-music/.
- **AudioStreamSynchronized**: layered stems played in sync — vertical layering. Fade layers with `set_sync_stream_volume(i, db)`. States: menu (pads only) → explore (pads+bass) → combat (add drums+melody) → victory (full + stinger).
- **AudioStreamPlaylist**: sequential/shuffled tracks with fades (menu music rotation).
- **Pattern (intensity 0–1):** drums always audible; bass fades in ≥0.33; melody ≥0.66 — code in https://github.com/bgrenat/godot-game-dev-studio/blob/HEAD/skills/godot-audio-systems/SKILL.md (Layered Music section).
- **Mowjera** (https://www.mowjera.com/blog/adaptive-music-godot-tutorial): adaptive scores with a Godot bundle export (`Mowjera.gd` autoload + stems per state, `transition_to("Combat")`, bar-synced crossfades). **Catch:** marketplace — check pricing per score before committing; the technique itself is free to re-implement with CC0 stems.
- **Practical rule:** music states = `menu / explore / combat / zone-danger / victory / defeat`. Never hard-cut; always beat/bar-synced or 0.5–2 s crossfade. Import music as **Ogg Vorbis (streamed)**; WAV for short SFX only. Set Loop Mode = Forward on import for looping stems.

---

# 6. CINEMATIC

## 6.1 What makes BF6 / CoD MW / GTA VI look cinematic (and the free Godot equivalent)
**Battlefield 6 (Frostbite):** settings tiers Overkill/Ultra/High/Medium/Low for textures, mesh quality, landscape detail, lighting; dynamic weather, heavy vehicle effects, layered destruction, smoke volumes, light shafts timed to missions; campaign is "highly cinematic, curated… DICE time destruction, smoke volumes and light shafts to the beat of the mission". 60 fps performance preset at 1440p–1800p dynamic res on PS5; no ray-traced lighting/reflections in BF6 per reviews; facial animation noted as stiff. Sources: https://en.gamegpu.com/test-gpu/action-fps-tps/Battlefield-6-review-and-comparison-of-graphics-settings-and-their-impact-on-performance · https://www.digit.in/features/gaming/battlefield-6-pc-performance-deep-dive-on-the-rtx-5090.html/amp/ · https://gstylemag.com/2025/10/28/battlefield-6-review/.
**GTA VI (RAGE):** 1440p internal → 4K reconstruction, **30 fps cap on all consoles**, ray-traced global illumination + ray-traced reflections (cannot be switched off — "the lighting is the look"), PS5 Pro adds ray-traced shadows + PSSR, Xbox Series S uses AMD FSR 4 from 720p and keeps RTGI/reflections + strand-level hair simulation; dense world simulation is the CPU bottleneck; no loading screens between streets and interiors; neon reflecting off cars, vegetation reacting to weather/player movement. Sources: https://feed4gamers.com/article/334645/gta-vi-technical-analysis-uses-fsr-4-on-xbox-series-s-runs-more-stably-on-ps5-pro.htm · https://blogs.techbytes.app/posts/gta-6-rage-engine-tech-deep-dive-neural-rendering-2026/ · https://devplace.net/news/c101cd530059-gta-6-graphics-rendering-what-we-know-so-far · https://gtasnaps.com/gta-6-graphics-and-ray-tracing/.
**Godot equivalents (free, on a phone):** you cannot do RTGI on a Redmi 13C. You CAN do: ACES tonemapping + LUT colour grade (the "look"), bloom, volumetric fog/light shafts, SSAO, DoF, film grain, vignette, chromatic aberration, letterbox bars, camera shake/FOV kick, and a scripted camera language. That stack is ~80% of the perceived cinematic quality at 10% of the cost.

## 6.2 Godot 4 Environment post stack (built-in, free)
Source: https://www.cosmiclearn.com/godot/post-processing.php
- **WorldEnvironment → Environment:** Tonemap **ACES** (industry-standard cinematic curve; the single biggest "film look" switch), Glow/Bloom (threshold + intensity + blend), **Volumetric Fog** (god-rays/atmosphere), **SSAO / SSIL / SSR** (screen-space AO/reflections — expensive on mobile; use SSAO Low or off on Low quality), **Depth of Field** far + near blur via `CameraAttributesPractical` (`dof_blur_far_enabled`), Auto Exposure, Fog, Sky (ProceduralSkyMaterial with sun angle/colour).
- **Colour grading via LUT:** `adjustment_enabled = true`, `adjustment_color_correction = <256×16 LUT texture>`, `adjustment_saturation/contrast/brightness`. One LUT per mood: Desert Dusk (warm golden-hour), Night (cold blue), Storm (desaturated). Swap LUTs on day/night transitions.
- **CameraAttributes:** `CameraAttributesPractical` for DoF + exposure; `CameraAttributesPhysical` for aperture/shutter-style control (f-stop → DoF depth).
- **Quality tiers (must exist):** Low = no SSAO/SSR, bloom off, fog low; Medium = SSAO low, bloom low; High = SSAO + bloom + volumetric fog. Mobile renderer (Compatibility) lacks some Forward+ features — test each effect on the actual export preset.

## 6.3 Free / MIT Godot cinematic addons
| Addon | What it is | Licence / cost | Source |
|---|---|---|---|
| **Juicee** | **99 game-feel effects**, 8 categories + 12 presets, one-line API: `Juicee.shake_camera(self, 12.0, 0.3)`, `Juicee.damage_number(...)`, `Juicee.bloom(self, 1.5)`; Screen (chromatic, vignette, blur, glitch, color grade, screen tint/wipe, bloom, tonemap, shockwave, cinematic bars, film grain, radial blur, lens distortion, DoF), Camera (shake, zoom, FOV, follow, bob, Dutch tilt). Works Forward+/Mobile/Compatibility. | **MIT**, Godot 4.3+ | https://github.com/antzgames/juicee/blob/HEAD/README.md |
| **Godot Screen FX Mega Pack** (REEBOO Labs) | 60 full-screen post shaders, 177 presets: anamorphic streaks, chromatic aberration, color grade (lift/gamma/gain, split toning, no LUT files), film grain (24 fps steps), glow bloom, halation, lens distortion, **letterbox** (2.39/1.85/4:3), light leak, old film, vignette, night vision, thermal. | Price not stated on page — **check before use**; Godot 4.4, tested on RTX 3060 Ti + Intel iGPU; Android/iOS NOT tested | https://reeboolabs.itch.io/godot-screen-fx-mega |
| **HD-2D Look Kit** | Single CanvasLayer: tilt-shift DoF + bloom + storybook grading + LUT + vignette + grain; 3 presets incl. **Desert Dusk** (golden-hour LUT); quality tiers 4/8/12 taps with measured costs | **$2.50 — paid**, Godot 4.3–4.7.2 tested | https://lkailin72-web.itch.io/hd2d-look-kit |

## 6.4 Cutscenes, killcams, victory cameras (Godot patterns)
- **Cutscene = AnimationPlayer + cameras.** One AnimationPlayer drives camera transforms, character animations (via Animation Playback Track), and method calls (dialogue, SFX, VFX). Disable player input during the cutscene; return control at the end. Use **multiple cameras** (one per shot) and animate each camera's `current` property — far easier than keyframing one camera through every shot. Reuse the gameplay character model (same rig/animations) in cutscenes. Sources: https://forum.godotengine.org/t/how-to-make-cutscenes-in-godot/124353/2 · https://forum.godotengine.org/t/whats-the-best-way-to-make-cutscenes/78096 · https://forum.godotengine.org/t/making-cinematic-3d-cutscenes-the-proper-way/123957 (and /2) · https://www.shadow-link.nl/the-trilogy-godot-edition-part-9-cutscene-camera/ (camera path data → AnimationPlayer conversion, incl. FOV-as-zoom).
- **Killcam:** on death, record the last ~5 s of killer/victim transforms (ring buffer, 10 Hz is enough) → replay from a third camera with slow-mo (Engine.time_scale 0.35) + letterbox + "ELIMINATED BY X" card. Keep it cheap: replay transforms only, no full state re-simulation.
- **Victory camera:** slow orbit around the winner (dolly + FOV 50→35), ACES + warm LUT, confetti/dust particles, "WINNER WINNER" card with Orbitron. Plane/parachute intro = the same system (dolly shot of the plane + FOV kick on jump).
- **Letterbox:** two black bars (top/bottom) sliding in with a Tween (Juicee has Cinematic Bars; Screen FX Mega Pack has a Letterbox shader). 2.39:1 for cutscenes, 1.85:1 for killcam.
- **Camera feel (the CoD/BF secret):** FOV kick on sprint (+6°) and on ADS (−12° with DoF near-blur), trauma-based shake (explosions 0.6, gunfire 0.08), landing dip, head-bob (subtle, 0.02 m), Dutch tilt on damage (2–3°). All of these exist in Juicee's Camera category.

## 6.5 The Desert Storm cinematic spec (what to build)
1. Environment: ACES tonemap, ProceduralSkyMaterial, sun −32° late-afternoon warm, fog warm, bloom 0.15, volumetric fog ON (High) / OFF (Low), SSAO Low (High only).
2. Three LUTs: Desert Dusk (default), Night (cold), Victory (warm saturated). Swap on day/night + win.
3. Juicee (MIT) for all screen/camera juice — one dependency instead of five.
4. Cutscene system: `scripts/cinematic.gd` + AnimationPlayer, shots = separate cameras, letterbox 2.39:1, skip button (hold 1 s).
5. Killcam (replay ring buffer) + victory orbit camera + plane intro dolly.
6. Damage feedback: red vignette pulse + directional arc + shake; low health = heartbeat + desaturated grade.
7. Proof: screenshots at 1280×720 + 1920×1080 of (a) menu, (b) HUD mid-fight, (c) killcam frame, (d) victory screen — graded with the Desert Dusk LUT. If a screenshot looks flat/default-font, the pass fails.

---

# 7. LICENSE CHEAT SHEET (pin this in the README)
| Licence | Commercial game? | Credit? | Notes |
|---|---|---|---|
| CC0 1.0 | Yes | No (appreciated) | Safest. Kenney, some Freesound/OpenGameArt. |
| OFL 1.1 | Yes (incl. logos) | No | Fonts. Ship OFL.txt. Don't sell font alone. |
| CC BY 3.0 / 4.0 | Yes | **Yes** | game-icons.net, Freesound CC-BY, Incompetech. Keep a credits screen. |
| Apache 2.0 | Yes | Keep notice if redistributing files | Material Symbols, some Google Fonts. |
| MIT / ISC | Yes | Keep notice | Code, addons (Juicee, Menu System, Bootstrap/Lucide icons). |
| Sonniss GDC licence v2.0 | Yes | No | No resale as SFX; no AI training. |
| Pixabay / Mixkit SFX licence | Yes | No | No standalone resale; Mixkit music licence is different. |
| ZapSplat Standard (free) | Yes | **Yes** ("Sound effects from zapsplat.com") | MP3 only, 4/hr. |
| BBC RemArc | **NO — personal/edu/research only** | — | Do not ship. |
| CC BY-NC | **NO for a sold game** | — | Skip on Freesound/FMA. |

---

# 8. RANKED "INTEGRATE FIRST" — TOP 10
1. **Sonniss GDC bundles** (https://sonniss.com/gameaudiogdc/) — replace ALL synthesised gunshots/explosions/engines with professional recordings. Biggest single quality jump in the game. Free, no attribution.
2. **Rajdhani + Orbitron + Cairo (OFL)** — one real type system; kill the default font everywhere (menu + HUD + kill feed). One afternoon of work, transforms the whole look.
3. **game-icons.net 54-icon set (CC BY)** — wire icons into every button/HUD element; credit line in settings. Replaces the invisible-icons problem.
4. **Kenney UI Pack + Kenney's UI Theme for Godot (CC0)** — real Theme resource, 9-slice panels/buttons, 6 colour variants; stop hand-rolling StyleBoxFlat in code.
5. **Juicee (MIT)** — 99 effects incl. cinematic bars, film grain, DoF, shake, FOV kick, damage numbers. One addon, all the game-feel.
6. **ACES + Desert Dusk LUT + volumetric fog (built-in Environment)** — the "film look" switch; zero new dependencies.
7. **Kenney Interface + Impact + RPG audio (CC0)** — complete UI sounds + footsteps on 5 surfaces + impacts in one download.
8. **AudioStreamInteractive + AudioStreamSynchronized adaptive music (built-in)** — menu/explore/combat/zone/victory states with CC0 stems from OpenGameArt / Kenney jingles.
9. **gohud (Godot 4.7 UI kit)** — evaluate first: if its presets + HUD widgets fit, adopt it as the UI framework instead of rebuilding menus by hand. Verify licence on the repo before adopting.
10. **Archive.org Designer's Choice desert ambiences (royalty-free)** — real Mojave/Sonoran/sand-dune ambience loops; the desert must SOUND like a desert, not like silence.

## Also-ran (do after the top 10)
- Menu System addon (MIT, tested 4.7.2) as the menu scaffold if gohud doesn't fit.
- Material Symbols (Apache 2.0) for generic app icons (mic/chat/settings) where game-icons.net has no match.
- Freesound CC0 deep search for footsteps-on-sand + plane + zone siren (account needed; per-file licence check).
- Pixabay/Mixkit as gap-fillers when Sonniss/Freesound lack a specific sound.
- Mowjera adaptive scores — only if a score's price/licence fits; the technique is re-implementable for free.
- HD-2D Look Kit ($2.50) / Screen FX Mega Pack (price TBD) — only if Juicee + built-in Environment prove insufficient.

---
*Researcher R5 — 2026-12-02. All URLs above were returned by search results or source pages during this research; licences were read from the sources cited. Re-verify each licence on the source's own page on the day of download — licences change.*
