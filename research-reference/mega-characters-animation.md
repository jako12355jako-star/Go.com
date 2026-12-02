# MEGA RESEARCH — Characters, Faces & Animation
## Battle Royale "Desert Storm" — Godot 4.7.2

**Researcher:** R1 — Characters, Faces & Animation
**Date:** 2026-12-02
**Scope:** rigged realistic human characters, faces, animation libraries, mocap, hair/cloth — free/open tech that can rival or exceed Battlefield 6 / Call of Duty: Modern Warfare / GTA VI character quality *within what free tech allows*.
**Method:** deep search across GitHub, Godot Asset Library, Blender communities, old forums, archive.org mirrors, OpenGameArt, itch.io, Sketchfab, ArtStation free sections, Reddit/gamedev threads, GDC talks, Digital Foundry. Buried/old sites included (CMU 2000s archive, cgspeed BVH conversions, MakeWalk docs, HDM05, Trailer's Park, Blender Anarchive).
**Rules followed:** no game files edited; nothing downloaded into the project; URLs + written specs only.

### Verification legend
- **● OPENED LIVE 2026-12-02** — page/repo opened and license + download path confirmed in this pass.
- **◐ SEARCH-VERIFIED** — found in search results with a verbatim URL; license stated on the source page. Re-check the license on the original page before shipping.
- **○ CITED, NOT RE-OPENED** — mentioned inside a cited source in this pass; treat as a lead, verify before use.

### Honest framing — what free tech can and cannot do
What BF6 / CoD MW / GTA VI actually use (verified in §9): Light Stage actor scans, DI4D 4D facial capture (9× 12 MP cameras), FACS rigs built from ~100 scanned poses per actor, strand-based hair, ray-traced global illumination, and art teams of hundreds. **No free download replaces a Light Stage scan of a real actor.** Anyone promising "GTA VI quality for free" is lying.
What free tech CAN do: parametric humans with real proportions (MakeHuman/MPFB2), 115 MIT-licensed realistic rigged avatars with full FACS/ARKit faces (Microsoft Rocketbox), photogrammetry-scanned rigged people (Renderpeople free samples), ~2,500 Mixamo mocap clips, 250 CC0 retargetable clips (Quaternius UAL 1+2), 2,605 CMU mocap trials, real GPU strand hair in Godot 4.7 (TressFX-Godot, MIT), and a proven BoneMap retargeting pipeline. Assembled well, that is a **70–80% look** on a phone screen — the gap is polish, variety and art direction, not the absence of assets. The bottleneck in this project was never "no assets exist"; it was that the team built characters from cubes instead of using these libraries.

---

## §1 — Character generators (parametric humans: build ANY body/face, then export)

### 1.1 MPFB2 — MakeHuman Plugin for Blender 2 ★ TOP PICK
- **URL:** https://github.com/makehumancommunity/mpfb2 ● OPENED LIVE
- **Also:** Blender extension page https://extensions.blender.org/add-ons/mpfb/ ◐; nightly zip https://files.makehumancommunity.org/plugins/mpfb2-latest.zip ◐; CC0 system-assets pack (skins/eyes/teeth/clothes, 267 MB) https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip ◐
- **License:** addon code **GPL-3.0**; **core assets CC0** (separate LICENSE.ASSETS.md — characters built from the standard assets are CC0 and can ship in a closed-source commercial game). Verify per-asset: community asset packs vary (CC0/CC-BY).
- **What it is:** free parametric human generator *inside Blender* (Blender ≥ 4.2). Sliders for age, gender, height, weight, ethnicity, face shape, muscles; procedural eyes, skin, clothes, hair; Rigify rig support; exports **.glb (glTF)** directly. A documented headless script generates a ~22k-vertex human with a 53-bone rig, real skin texture and a walk, and exports glTF — see the vsim guide: https://github.com/kunalkushwaha/vsim/blob/HEAD/docs/guides/blender-characters.md ◐
- **Why it matters for Desert Storm:** this is the Character Forge base. One parametric base → hundreds of variants (soldiers, civilians, elders, children — scale the rig down for children, civilian clothes) by varying sliders + skin + clothes + hair. No cubes anywhere.
- **Godot 4.7 import:** export .glb from Blender → drop into `res://assets/models/` → Godot imports as a scene with Skeleton3D + mesh + materials. Rig is standard humanoid → retarget Mixamo/UAL clips with BoneMap (§6).
- **Catch:** GPL-3.0 covers the *addon code*, not your exported characters — but do NOT vendor the addon itself into a closed repo without reading LICENSE.md. Asset packs from the community site must be checked one by one. Needs Blender 4.2+ (project has Blender 4.0.2 — upgrade Blender or use MakeHuman 1.3.0 standalone, §1.2).

### 1.2 MakeHuman (standalone) 1.3.0
- **URL:** https://github.com/makehumancommunity/makehuman ◐ (repo shown in docs); Wikipedia: https://en.wikipedia.org/wiki/MakeHuman ◐
- **License:** program **AGPL-3.0**; bundled assets **CC0** — "characters you export with the standard assets are yours to use, including commercially" (LinuxLinks/Animux summaries). Stable release 1.3.0 (15 May 2024).
- **What it is:** the classic standalone parametric human creator (sliders for age/gender/weight/height/face). Exports OBJ, FBX, DAE, STL, glTF/GLB (via MPFB path), BVH poses. Community asset downloader gives thousands of free clothes/hair/skins (CC0/CC-BY).
- **Godot import:** export FBX or OBJ → Blender → .glb, or direct FBX import in Godot 4.3+.
- **Catch:** 1.x is in maintenance; the active development is MPFB2 (§1.1). Use this only if MPFB2's Blender-version requirement blocks you.

### 1.3 MB-Lab (ManuelbastioniLAB community fork) — USE WITH CARE
- **URL:** https://github.com/animate1978/MB-Lab ◐; Wikipedia: https://en.wikipedia.org/wiki/MB-Lab ◐
- **License:** **AGPL/GPL-3.0** (all Python files GPL-3; models generated from MB-Lab bases are AGPL-encumbered — see CharMorph §1.4 for the trap).
- **What it is:** Blender addon for parametric photorealistic humanoids; v1.8.0 (6 Mar 2024) supports Blender 4.0+. Realistic proportions, skin, hair, clothes.
- **Verdict:** **DO NOT use as the base for a closed-source commercial game** — AGPL output encumbrance. Prefer MPFB2 (CC0 assets). MB-Lab is only useful as a *reference* for proportions or for renders, not for shipped character meshes.

### 1.4 CharMorph — modern MB-Lab rewrite — LICENSE TRAP, READ FIRST
- **URL:** https://github.com/Upliner/CharMorph ◐; site: https://blendercharacterproject.org/ ◐ (from Blender Artists thread); thread: https://blenderartists.org/t/charmorph-character-creation-tool-mb-lab-based/1252543?page=3 ◐; license audit: https://tmhsdigital.github.io/Free-Game-Dev-Assets/entry/charmorph/ ◐
- **License:** addon code **GPL-3**; **per-base licenses — THIS IS THE TRAP:** `mb_female` / `mb_male` bases are **AGPL-3.0** (a model made from them "must be distributed under AGPL-3" — cannot ship in a closed-source game); `Antonia` = **CC-BY-3.0**; `Reom` = **CC-BY**; newer `Vitruvian` base = **CC0** (per the gi7b FOSS evaluation: https://git.gi7b.org/gi7b/gi7b-godot/src/commit/dfdd2466eb54369da800c4f52fe8e86f317a22fe/gi7b-3d-character-generator/docs/02-tool-research.md ◐).
- **What it is:** fast morph-based character creator for Blender, Rigify support, real-time clothing fitting, in-Blender character downloader, realistic skin/proportions.
- **Verdict:** usable ONLY with the **Vitruvian (CC0)** or **Antonia/Reom (CC-BY, with credit)** bases. Never export from the `mb_*` bases for this game. MPFB2 is simpler and safer; CharMorph is the backup if MPFB2's look is not enough.

### 1.5 Daz3D — free base figures (NOT open source, read the license)
- **Status:** ○ cited in the Rocketbox paper as a major ecosystem (free Genesis base figures + huge paid store). Daz Studio is free; Genesis 8/9 base figures are free; exported characters can be used in games under the Daz 3D EULA, but **redistribution of the raw assets is restricted** and the license is NOT CC0/MIT.
- **Verdict:** only as a *reference* for proportions or for renders. Do NOT build the game's character pipeline on Daz — license friction + no clean .glb export path to Godot (needs FBX export + cleanup). Prefer MPFB2/Rocketbox.

### 1.6 VRoid Studio (anime/stylised only)
- **Status:** ○ free character creator (pixiv). VRM export. Great for stylised characters; **wrong art direction for a realistic battle royale**. Listed only so the team does not waste time on it.

---

## §2 — Ready-made rigged character libraries (download → retarget → play)

### 2.1 Microsoft Rocketbox — 115 realistic rigged avatars, MIT ★ TOP PICK
- **URL:** https://github.com/microsoft/Microsoft-Rocketbox ● OPENED LIVE 2026-12-02 (repo archived/read-only, downloads still available; LICENSE.md = MIT, 661 stars, 172 forks)
- **Paper:** https://www.frontiersin.org/journals/virtual-reality/articles/10.3389/frvir.2020.561558/full ◐; announcement: https://www.microsoft.com/en-us/research/blog/microsoft-rocketbox-avatar-library-now-available-for-research-and-academic-use/ ◐; catalog audit: https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/characters/microsoft-rocketbox.md ◐
- **License:** **MIT** (since Dec 2020) — use, modify, sell, redistribute freely; keep the copyright notice. Animations in the repo are also MIT (confirmed by first author Mar Gonzalez-Franco, Nov 2026 — cited in https://blog.javierledesma.com.ar/en/115-avatares-gratis-que-microsoft-dejo-de-cuidar/ ◐).
- **What you get:** **115 rigged avatars** — diverse adults, children, professions (73 professions), men/women, many ethnicities. **4 LODs per avatar** (hipoly/midpoly/lowpoly/ultralowpoly — use lowpoly/ultralowpoly on phones). **417 animations** (added 4/2022, in `Assets/Animations`). **Facial blendshapes: 15 visemes, 48 FACS, 30 Vive tracker shapes, ARKit-compatible sets** (6/2022). 4K textures (downscale to 2K/1K for mobile). FBX format, Biped skeleton.
- **Why it matters:** this is the single biggest free realistic-human haul on the internet. Soldiers = "profession" avatars in military/police gear (Fire/Medical/Military folders); civilians = adults + **children** (children use a different skeleton, Bip02 — retarget carefully); elders included. Faces already have FACS blendshapes → lip-sync + expressions work out of the box (§3).
- **Godot 4.7 import:** FBX → Godot 4.3+ imports FBX directly, or convert FBX→.glb headless with FBX2glTF/Blender. **Known gotcha (verified in the field):** textures reference the original artist's temp folder (`..\temp\Humans\...`) — relink textures by hand in Blender before export. Skeleton is Biped, not Mixamo — build a BoneMap (§6) or retarget UAL/Mixamo clips onto it. Related tools in-repo: **MoveBox** (https://github.com/microsoft/MoveBox-for-Microsoft-Rocketbox ◐ — Kinect→Rocketbox mocap) and **Headbox** (https://github.com/openVRlab/Headbox ◐ — facial blendshape transfer between avatars).
- **Catch:** repo archived Oct 2022 — no fixes coming; some zips/issues unresolved (14 open issues). Meshes are 2010–2015 era (good, not 2025 AAA). Still the best free realistic cast available.

### 2.2 Quaternius characters — CC0, rigged + animated
- **URL:** https://quaternius.com/packs/rpgcharacters.html ◐ (RPG Characters Pack: 6 characters — Wizard, Warrior, Rogue, Monk, Ranger — FBX/OBJ/Blend/glTF, CC0, rigged + animated, ~12.9 MB); knight: https://quaternius.itch.io/lowpoly-animated-knight ◐; platformer pack: https://quaternius.itch.io/ultimate-platformer-pack ◐ (100+ models, animated character with 18 animations, CC0); full index: https://assethoard.com/free-game-assets/characters ◐
- **License:** **CC0** — no attribution, commercial OK, no account needed.
- **What you get:** low-poly stylised characters (not realistic) with real rigs + animation clips. Best use: **bots/enemies at distance, background NPCs, placeholder rigs**, and the **Universal Base Characters** as retarget mannequins. Also: "Background Posed Humans Pack" (~20 statically posed people, 8 hairstyles) — perfect civilian crowd filler.
- **Catch:** low-poly stylised art style — does NOT match a realistic shooter up close. Do not make these the hero characters.

### 2.3 Renderpeople — photogrammetry-scanned REAL people, free samples
- **URL:** https://renderpeople.artstation.com/projects/A93OqV ◐ (9 free models); https://www.3dart.it/en/free-scanned-3d-people-from-renderpeople-2/ ◐; https://www.cgchannel.com/2017/11/download-four-free-renderpeople-rigged-3d-characters/ ◐
- **License:** free models carry the **same terms as paid models — free commercial use** (visualisation/games), no registration. (Recheck the terms page before shipping; "same terms as paid" is their stated position.)
- **What you get:** 9 free scanned humans: **3 Posed** (static, 100k/30k tris, 8K diffuse+normal+alpha), **3 Rigged** (10–15k retopologised quads, skinned skeleton + facial rig, 8K maps, FBX/Blender), **3 Animated** (10–15k, with animation). These are REAL scanned people — the closest thing to a CoD-style digital double available free.
- **Godot import:** FBX/OBJ → Blender → .glb. 8K textures MUST be downscaled (2K max, ideally 1K) for a phone. 30k version for gameplay, 100k never in-game.
- **Catch:** only 9 free models; the full library (3,500+ people) is paid (~$45–90 each). Use the 9 as hero/civilian references and for texture/lighting benchmarks — prove the pipeline on them, then generate the rest with MPFB2/Rocketbox.

### 2.4 KayKit — CC0 adventurers + 100+ animations
- **Status:** ◐ cited across multiple indexes (assethoard, tmhsdigital, tyrbo). KayKit Adventurers Pack (CC0), KayKit Character Animations — **100+ humanoid animations**: movement, melee, ranged, magic, emotes, tool use; retargets to other humanoids.
- **License:** **CC0**.
- **Verdict:** low-poly stylised again — best as animation *source* (the clips retarget onto realistic rigs) and as civilian/background characters. Get the packs from kaykit.com (search "KayKit Adventurers") and verify license on the pack page.

### 2.5 Polygonal Mind — 100 Avatars (CC0) + Cinevva GLB mirror
- **URL:** https://app.cinevva.com/game-assets/free-3d-character-models ◐ — CC0 characters as **direct .glb downloads** with verified rigs: e.g. "Soldier (Quaternius) — 15,864 verts, skinned skeleton, 24 animation clips", "Character Soldier (Kenney) — 25 clips", "Knight (Kay Lousberg) — 76 clips". Each file checked in Blender.
- **Also:** https://shapeweld.com/free-vrm-models ◐ — 1,200+ free VRM avatars: Polygonal Mind **100 Avatars** (CC0, 3k–12k tris, VRM 0.x, 52-bone skeleton, lip-sync vowels/blink/emotions), ToxSam Grifters Squaddies (CC0), and Rocketbox as VRM (MIT, 2K textures).
- **Godot import:** Cinevva GLBs drop straight into Godot. VRM needs a VRM importer (Godot has community VRM addons — verify before relying on it).
- **Verdict:** Cinevva is the fastest "download a rigged animated soldier as .glb in 30 seconds" source found in this pass. Use it for pipeline testing and background characters.

### 2.6 Sketchfab / OpenGameArt / itch.io — CC-licensed characters (search, don't browse blindly)
- **Sketchfab:** filter by **"Downloadable" + CC0 / CC-BY**; search "rigged soldier", "rigged character". Hundreds of rigged humans; quality varies wildly; every file must be license-checked on its own page. FBX/glTF/Blend.
- **OpenGameArt:** https://opengameart.org/sites/default/files/rpg_characters_-_nov_2020.zip ◐ (Quaternius RPG mirror). Search "character" + CC0.
- **itch.io:** Quaternius + KayKit + Kenney all mirror packs there (name-your-own-price, $0 works).
- **Kenney:** Blocky Characters (CC0) — blocky/stylised; useful only for testing the retarget pipeline, never as final art.

### 2.7 Mixamo built-in characters (XBot / YBot + library)
- **Status:** ◐ via https://layerbench.design/blog/mixamo-what-works-costs-nothing-breaks-most-often/ ◐ and https://voyager.so/blog/mixamo-alternative ◐ — Mixamo (Adobe) is **free with an Adobe ID, no Creative Cloud subscription**; characters + animations **royalty-free for personal, commercial and non-profit projects, including games**; the built-in library includes realistic/cartoon/fantasy/sci-fi characters and the **XBot/YBot robot mannequins** (the standard test rigs). Upload FBX/OBJ/ZIP (no GLB upload), auto-rig, download FBX.
- **Catches (read before shipping):** (1) **no standalone redistribution** — you may embed Mixamo content in a finished game, not sell/give away the raw files; (2) **no AI training** — Mixamo Additional Terms (23 Jun 2021) forbid using Mixamo content to create/train/test/improve AI systems; (3) humanoids only; (4) Mixamo stores only your last character — save every download locally; (5) free account needed.
- **Godot import:** FBX imports natively in Godot 4.3+; or FBX→.glb via Blender/FBX2glTF. Mixamo rig = `mixamorig:*` bones — the best-documented retarget path in Godot (§6).

### 2.8 What NOT to use — MetaHuman, Synty, Daz (and why)
- **MetaHuman (Unreal):** the highest-quality free character system in existence — and **unusable for this game**: MetaHumans live inside Unreal Engine, no .glb/FBX export path to Godot, license tied to Unreal. Study its *techniques* (scan-based skin, strand hair, wrinkle maps — §9), do not plan a pipeline on it.
- **Synty (Polygon series):** excellent stylised packs, but **paid** (occasional free sample packs — verify license per pack; low-poly stylised, wrong art direction for realism anyway).
- **Daz3D:** see §1.5 — license friction, no clean Godot path.


---

## §3 — Faces (FACS / blendshapes / lip-sync / gaze)

### 3.1 The standards you must build to
- **FACS (Facial Action Coding System):** 44 Action Units — the universal language of facial rigs. CoD MWII built its rigs from ~100 scanned FACS poses per actor (§9). Any face rig you build or buy should expose FACS-named blendshapes.
- **ARKit 52 blendshapes:** the de-facto mobile standard (Apple ARKit). Rocketbox ships ARKit-compatible sets (§2.1); Godot reads them as blendshapes on import. If a character has the 52 ARKit shapes, lip-sync + expressions + eye look-at all "just work" with standard tooling.

### 3.2 Rocketbox facial blendshapes (already in the library)
- **What:** 15 visemes + **48 FACS** + 30 Vive tracker shapes + ARKit sets, per avatar (added 2/2022 + 6/2022). Source: https://github.com/microsoft/Microsoft-Rocketbox ● OPENED LIVE.
- **Tool:** **Headbox** — https://github.com/openVRlab/Headbox ◐ — transfers blendshapes procedurally between Rocketbox avatars. Use it to put one good FACS set onto every soldier/civilian.

### 3.3 Blender open-movie face rigs (learn from the best free rigs)
- **Spring rig** (Blender Studio, CC-BY): https://studio.blender.org/characters/spring/v1/ ◐ — full production face rig (BlenRig), 406.5 MB, Blender 2.8–3.6. Study how a film-quality face rig is built: controllers, corrective shapes, eye rig. **Not a game rig** (too heavy, no game LOD) — use as a *school*, not as a shipped asset. Credit: "Spring Rig (CC-BY) Blender Foundation | studio.blender.org".
- **Autumn / Alpha rigs** (same film): https://studio.blender.org/characters/alpha/v1/ ◐ and the Anarchive mirror https://blender.anarchive.earth/view/welcome-visitors/view/spring-rig ◐ — the Anarchive catalogues nearly all Blender Foundation open content under CC-BY.
- **Agent 327 / Big Buck Bunny / Cosmos Laundromat / Sintel:** all production files are on Blender Studio / blender.org demo files: https://www.blender.org/download/demo-files/?ref=blog.golem.network ◐ — same deal: study the rigs, don't ship film rigs in a phone game.

### 3.4 JALI (the lip-sync science) + OpenFaceFX (the free tool)
- **JALI paper (SIGGRAPH 2016):** "JALI: An Animator-Centric Viseme Model for Expressive Lip Synchronization" — FACS-based visemes, bilabial closure dominance, coarticulation. Reviewed in https://arxiv.org/pdf/2407.17430 ◐ (audio-visual sync taxonomy — also covers GAN speech-driven faces; good background reading for the team).
- **JALI the company:** commercial (Maya/Unreal plugins, Unity plugin in beta Aug 2026, Blender plugin next) — https://www.animationmagazine.net/2026/06/solutions-for-all-seasons/ ◐. **Not free. Do not buy it — implement its *ideas* instead** (see OpenFaceFX).
- **OpenFaceFX — FREE, open source, the JALI ideas as code:** https://pypi.org/project/openfacefx/0.23.1/ ◐ — `pip install openfacefx`; source https://github.com/OpenFaceFX/OpenFaceFX ◐. "Open-source lip-sync in the spirit of FaceFX: voice recording + transcript → animation curves that drive a character's face." No ML, deterministic phoneme→viseme math; 15 visemes (Oculus/Meta convention); Cohen–Massaro dominance blending (coarticulation); Montreal Forced Aligner wrapper; exports `track.json` keyframes; has a web Studio. **This is the lip-sync pipeline for Desert Storm**: run it offline on dialogue lines → bake viseme curves → drive the ARKit/FACS blendshapes on Rocketbox/MPFB2 faces in Godot.
- **Practical lip-sync in Godot (no extra tools):** drive blendshapes from audio amplitude (jaw) + scripted viseme tracks from OpenFaceFX + blink timer + look-at (eyes track the player/enemy). One developer built exactly this on a Vulkan engine with an ARKit glTF face (51 morph targets) and documented the JALI + gaze-state-machine approach: https://www.adrianyip.dev/devlog/2026-09-21-htn-living-npc.html ◐ — steal the architecture (morph blending + procedural lip-sync + gaze state machine with microsaccades).

### 3.5 Eye shaders / gaze (what makes a face alive)
- Eyes are 80% of "alive": (1) **look-at** — eyes + head track the nearest enemy/talking NPC with saccades (small random jumps, not smooth tracking); (2) **blink** — every 2–6 s, faster when stressed; (3) **eye shader** — cornea bulge + specular highlight + iris parallax. In Godot: a small sphere with a fresnel/specular shader + a dark pupil disc is enough at phone distance. Rocketbox faces already have eye bones/shapes.
- **Wrinkle maps:** CoD/GTA use wrinkle normal maps that fade in with expressions. Free approximation: 2–3 wrinkle normal textures blended by blendshape weight in the skin shader (§9 table).

---

## §4 — Animation libraries (the motion: thousands of clips, mostly free)

### 4.1 Mixamo — ~2,500 clips, royalty-free ★ TOP PICK
- **Sources:** https://layerbench.design/blog/mixamo-what-works-costs-nothing-breaks-most-often/ ◐; https://voyager.so/blog/mixamo-alternative ◐; https://eztoolset.com/is-mixamo-completely-free-pricing-commercial-use-features-and-limits/ ◐; workflow guide https://www.meshy.ai/tutorials/how-to-use-mixamo-with-meshy ◐
- **License:** free with Adobe ID; royalty-free for personal/commercial/non-profit **including games**; no standalone redistribution; no AI training use.
- **What:** ~2,500 motion-captured clips (locomotion, combat, dance, sport, action), polished by keyframe animators. Download as FBX (with/without skin, 30 fps, in-place or with root motion). Auto-rigger for your own characters.
- **Desert Storm shopping list:** walk/run/sprint/crouch/prone/crawl, jump/land, climb, swim, rifle idle/aim/fire/reload (per weapon), pistol, shotgun, grenade throw, knife slash/stab, death falls (front/back/side), hit reactions, emotes, civilian walks/idles (non-combat), driving poses.
- **Godot import:** FBX direct import (4.3+) or FBX→.glb; retarget via BoneMap (§6) or MixaBridge (§6.2). Download animations **"without skin"** to keep files light when stacking many clips on one character.

### 4.2 Quaternius Universal Animation Library 1 & 2 — 250+ clips, CC0 ★ TOP PICK
- **URL:** https://quaternius.com/packs/universalanimationlibrary.html ● OPENED LIVE (120+ animations, universal humanoid rig, "custom exported versions that work perfectly and were tested in Godot, Unity and Unreal Engine", **CC0**, free portion + paid full kit); itch: https://quaternius.itch.io/universal-animation-library ◐
- **UAL2:** 130+ more clips (combat combos, parkour, farming, fishing, zombie movement) — https://jettelly.com/blog/universal-animation-library-2-a-cross-engine-animation-pack-with-a-universal-humanoid-rig/ ◐; index: https://assethoard.com/free-game-assets/characters ◐
- **License:** **CC0** — no conditions, no credit. Note: a *portion* of each kit is completely free; the full kit (all 120+/130+ + .blend source) is a paid tier — the free Standard export still gives 43 clips (UAL1, per the foxspellcaster CREDITS: https://git.foxspellcaster.com/foxspellcaster/project-meanwhile/src/branch/master/CREDITS.md ◐ — a real Godot 4.7.2 project vendoring UAL1+2 as CC0). **Read the price/contents on the pack page before downloading — free portion vs full kit.**
- **What:** locomotion in 8 directions, jog, sprint, push, crawling, swimming, sitting, death, combat + gun, emotes. Root-motion AND in-place versions. .BLEND source file with rig.
- **Godot import:** Godot-tested GLB exports ship with the kit; retarget with BoneMap. UAL1+2 together ≈ 250 clips on ONE rig — the backbone of the game's AnimationPlayer library.
- **Browser preview/export:** https://kinemiq.app/free-game-animations/ ◐ — **460 free clips** (175 CC0 Quaternius + 285 CC-BY mocap: 100STYLE, ACCAD) previewed in-browser on a 3D character, export FBX/GLB/BVH, root motion or in place. First export needs no account. **Best "try before you download" tool in this whole file.**
- **Also:** https://3dvalley.com/3d-animations ◐ — 79 CC0 Quaternius clips, drop your rigged humanoid in the browser and get one GLB back.

### 4.3 CMU Graphics Lab Motion Capture Database — 2,605 trials, free
- **URL:** http://mocap.cs.cmu.edu/ ◐; FAQ/license: http://mocap.cs.cmu.edu/faqs.php ◐
- **License (from the FAQ):** "This dataset of motions is free for all uses… The motion capture data may be copied, modified, or redistributed without permission. You may include this data in commercially-sold products, **but you may not resell this data directly, even in converted form**." Credit: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **What:** 2,605 trials in 6 categories / 23 subcategories, 144 subjects, Vicon 12-camera 120 Hz capture — walks, runs, martial arts, sports, everyday actions. Formats: ASF/AMC, C3D (+ full-database zips, ~4 GB+).
- **Godot path:** CMU is ASF/AMC, not BVH — convert with the **cgspeed BVH conversions** (http://sites.google.com/a/cgspeed.com/cgspeed/motion-capture ◐ — B. Hahne's converted CMU BVH set) or **ACCAD** re-exports (§4.4), then BVH → Blender (MakeWalk/BVH import) → retarget → .glb. Do NOT crawl the CMU site (their FAQ asks you not to) — use the full-database zips.
- **Catch:** academic data — needs cleanup (foot sliding, retarget tuning). Best for filling gaps (climbing, crawling, unusual locomotion) that Mixamo/UAL lack.

### 4.4 ACCAD (Ohio State) — CMU re-exported as BVH + more
- **URL:** https://accad.osu.edu/research/mocap/mocap_data.htm ◐ (cited in the MakeHuman MakeWalk docs: https://static.makehumancommunity.org/oldsite/documentation/makewalk.html ◐)
- **License:** free; ACCAD Open Motion Project clips are **CC BY 3.0** (credited in Hadukis packs).
- **What:** BVH exports of CMU data with improved retargeting, plus original captures. BVH is the lingua franca — Blender imports it directly.

### 4.5 100STYLE — 100 locomotion styles, CC BY 4.0
- **Status:** ◐ cited in Hadukis pack credits ("Motion adapted from 100STYLE (CC BY 4.0)") and KinemIQ (285 CC-BY clips include 100STYLE). 100 walking/running styles (drunk, tired, sneaky, injured…) — **exactly what makes bots feel human instead of identical**.
- **License:** **CC BY 4.0** — free commercial use with credit (credit travels with the files).
- **Godot path:** via KinemIQ exports (§4.2) or Hadukis packs (§4.7) that already adapted it.

### 4.6 SFU Motion Capture Database + HDM05 + Eyes Japan + Trailer's Park (the buried ones)
- **SFU:** mocap.cs.sfu.ca — 30 subjects × 12 action categories (locomotion, warm-up, jumps, activities). Cited in https://mocaponline.com/blogs/mocap-news/free-motion-capture-animations-guide ◐. Free.
- **HDM05:** http://www.mpi-inf.mpg.de/resources/HDM05/ ◐ (Univ. Bonn / Max Planck) — large labelled mocap set, free for research; **check license before commercial use**.
- **Eyes Japan (mocapdata.com):** 4,197 free motions (+744 premium); registration required. Cited in MakeWalk docs.
- **The Trailer's Park:** thetrailerspark.com — old free mocap mirror (verify it still resolves before relying on it).
- **OpenMoCap:** community hub, **CC0** uploads (BVH + CSV joint data) — cited in https://blackibexstudio.com/how-to-get-free-open-source-motion-capture-data ◐.

### 4.7 Hadukis — Survival / Medieval / Medieval NPC packs (paid, cheap, Mixamo-ready)
- **URL:** https://hadukis.itch.io/survival-animation-pack ◐ (138 clips, v2.3, 476 MB); https://hadukis.itch.io/medieval-npc-animation-pack ◐ (138 clips — townsfolk, conversation, work/trades, guards, tavern, brawl, court/church, magic, undead); free samples: https://hadukis.itch.io/medieval-npc-animation-pack-free ◐ (goblin_scurry, troll_stomp, harpy_flap) + 6-clip Survival free sample (idle, walk, punch + 3 bonus).
- **License:** commercial + non-commercial use; **no reselling/redistribution as an asset**; mocap credit must stay with files. Motion adapted from 100STYLE (CC BY 4.0) + ACCAD (CC BY 3.0); mannequins by Quaternius (CC0).
- **Price:** Survival/Medieval packs are **paid** (~$20 each class); free samples are genuinely free. **Verdict:** buy the Survival pack if the budget allows — 138 clips incl. sitting, lying, push-ups, crawling, lockpicking, digging, fishing, bench work, item use; root-motion + in-place; FBX + **GLB** + .blend source; Godot 4 (BoneMap) compatible; Mixamo bone names. The **Medieval NPC pack is the civilian-life goldmine** (conversation gestures, work, tavern, festival) — civilians must feel alive, not stand still.
- **Catch:** paid — but the free samples prove the rig before any money moves.

### 4.8 Cosindra MotionSmith — 1,216 AI-generated motions, best-take-free
- **URL:** https://cosindra.ai/motionsmith/free-animations/swords-melee-weapons ◐ (67 sword/melee motions); https://cosindra.ai/motionsmith/free-animations/guns-bows ◐ (12 gun/bow motions: pistol draw/aim/fire, rifle aim walk/idle/fire, kneeling rifle aim, bow shot); https://cosindra.ai/motionsmith/free-animations/unity ◐ (full gallery); overview: https://assetsifter.com/best/best-free-ue5-animations/ ◐
- **License:** free for commercial use in games, **no attribution needed**; motions AI-generated (NVIDIA Kimodo), released under NVIDIA Open Model License. **Free account required; best take of every motion downloads free (FBX/GLB/BVH); 10 motions free in every take; other takes are paid.**
- **What:** 1,216 motions on the UE5 Manny skeleton with root motion; **GLB for Blender and Godot**; 10 shelves incl. combat, guns, locomotion. Also 139 free 3D props (barrels, crates, furniture, rocks) as GLB.
- **Godot import:** GLB drops in; Manny skeleton → BoneMap retarget to your hero rig (or rig your hero ON the Manny skeleton via their RigMaster — then zero retargeting).
- **Catch:** UE5 Manny skeleton is NOT Mixamo/UAL — one extra retarget step. AI-generated motion can have foot-slide/weight issues — preview every clip in the browser (free, no account) before downloading.

### 4.9 KayKit Character Animations — 100+ clips, CC0
- **Status:** ◐ cited in assethoard + Hadukis credits (clips from KayKit Character Animations, CC0). 100+ humanoid animations: movement, melee, ranged, magic, emotes, tool use. Retargets to other humanoids.
- **Verdict:** grab the set; it fills emote/tool-use gaps cheaply (free).

### 4.10 Rokoko Motion Library — 150 free mocap moves
- **URL:** https://www.cgchannel.com/2020/03/get-150-free-mocap-moves-from-rokokos-motion-library/ ◐
- **License:** free moves licensed for **commercial projects**.
- **What:** 150 high-quality mocap moves, browsable inside Rokoko Studio (free software, §5.3), export FBX/BVH/CSV. Plus a free 16-clip walk/run pack (FBX, Mixamo skeleton, 30 fps — https://www.animationshopee.com/post/free-running-animations-games-mixamo-rokoko ◐).
- **Catch:** needs Rokoko Studio installed to browse/download; bulk of the library is $3–6 per move.

### 4.11 MoCap Online free pack + Limes730 PSX library (leads)
- **MoCap Online:** free sampler pack (FBX/BIP/BVH) built for game engines; full packs from $12.99. Guide: https://mocaponline.com/blogs/mocap-news/free-motion-capture-animations-guide ◐ — also the best single *overview* of every free mocap source in 2026; read it before downloading anything else.
- **Limes730 PSX Library:** ○ from earlier project research — free 30-clip edition, Godot 4.7.2-tested, PSX-style animations. **Not re-verified in this pass — verify URL/license before use.**
- **Epic Game Animation Sample:** ○ free from Epic (UE5) — reference only; UE-only, not a Godot asset. Study its locomotion state-machine design, don't import it.

---

## §5 — Animation TOOLS (make your own motion when no library has it)

### 5.1 Cascadeur — physics-based keyframe animation ★ best free animator
- **URL:** https://www.thegeeksclub.com/platforms/cascadeur/ ◐ (2026 pricing/plans roundup); official site: cascadeur.com (plans page cited in sources).
- **License/pricing:** **Free plan = full animation + rigging + physics tools, forever — BUT non-commercial use only and exports ONLY to proprietary .CASC format.** Indie ~$19/mo (commercial use, revenue < $100k/yr, FBX/DAE export); Pro ~$49/mo.
- **What:** physics-based character animation without mocap: AutoPhysics (balance, momentum, ground contact), AutoPosing/AI inbetweening, ragdoll, trajectories, FK/IK. AI Root Motion Tool (2026.1) transfers motion style from reference animation. Windows/macOS/Linux/iOS.
- **Verdict for Desert Storm:** **use Free to *design* and *prototype* animations (reloads, melee, climbing), then re-create/export the winners another way** — Free cannot export FBX, so it cannot feed the game directly. If the team buys one tool, Indie Cascadeur is the one: it is how you get per-weapon reload/fire animations that feel like CoD instead of Mixamo-generic. **Do not plan a pipeline that depends on the Free tier's exports — there are none.**

### 5.2 DeepMotion Animate 3D — phone video → 3D animation
- **Sources:** https://www.aichatdaily.com/tools/deepmotion ◐; https://thetoolsverse.com/tools/deepmotion ◐; https://www.indevai.com/tool/deepmotion ◐
- **Pricing:** **Free tier = 60 seconds/month, no card, PERSONAL NON-COMMERCIAL ONLY.** Paid from ~$9/mo (Starter) with commercial license. 1 credit = 1 second; face/hand tracking +0.5 cr/s.
- **What:** upload MP4/MOV/AVI of a person moving → AI markerless mocap → rigged animation, export FBX/BVH/GLB/MP4. SayMotion: text prompt → motion. No suit, no studio — a phone camera is the mocap stage.
- **Verdict:** **film your own reloads, knife strikes, climbing, crawling with a phone, convert the best 60 seconds/month free for prototyping**; pay Starter for the shipped clips (commercial license required). Cleanup needed for fingers, foot contact, occlusions. This is how a tiny team gets *custom* per-weapon motion no library has.

### 5.3 Rokoko Studio — free mocap software + Vision AI
- **URL:** https://www.rokoko.com/products/studio ◐; download: https://www.rokoko.com/products/studio/download ◐
- **Pricing:** **Starter = free forever**: record & export mocap, cleanup filters, FBX export, 30 s/month Vision AI video processing, 5 Studio imports/month, 1 month cloud storage. Basic $10/mo (annual). Windows/macOS.
- **What:** capture/edit/live-stream/export hub for Smartsuit Pro II (body), Smartgloves (fingers), Face Capture app, and **Vision** (video-to-animation AI, no suit). Motion Library: 150 free moves (§4.10).
- **Verdict:** the free *software* is genuinely free; the *hardware* is not. Use Starter + Vision's 30 s/month for custom clips, same pattern as DeepMotion. If the team ever buys one suit, this is the ecosystem.

### 5.4 AccuRIG (Reallusion) — free auto-rigger, Windows
- **URL:** https://actorcore.reallusion.com/static-page/auto-rig/pre_page/accurig/accurig.html?471181 ◐; https://www.reallusion.com/auto-rig/accurig/ ◐; comparison: https://magazine.reallusion.com/2025/06/30/free-accurig-versus-cc-advanced-accurig/ ◐; https://www.cgchannel.com/2025/07/rig-and-animate-3d-characters-for-free-with-accurig-2-0/ ◐
- **License/pricing:** **FREE for personal and commercial use** (v2.1.1, Sep 2026); Windows 8/10/11 only; Reallusion account login on first use.
- **What:** 5-step auto-rig (A/T pose, low→high poly, multi-mesh, finger rigs with knuckles, twist bones, volume preservation, joint masking). Exports FBX/USD. Built-in browser for **4,500+ ActorCore motions** (33 free; up to 10 free downloads/day for signed-up users) — preview clips on your rig inside the tool.
- **Catch:** rigging **strips morph targets**; **no facial bones**. Windows-only. ActorCore motions are mostly paid.
- **Verdict:** best free *desktop* auto-rigger when Mixamo's web rigger fails on a character (scans, Renderpeople, sculpts). Mixamo first (no install), AccuRIG second.

### 5.5 Mesh2Motion — free open-source auto-rigger (browser/offline, incl. animals)
- **Status:** ◐ via https://voyager.so/blog/mixamo-alternative ◐ — "free, open-source app that also rigs animals and runs in the browser or offline". The Mixamo alternative for non-humanoids and offline use.
- **Verdict:** lead only — verify repo/license before use. Useful if the team ever rigs the camel (Hilal) or animals.

### 5.6 Blender-native animation tools (already installed — Blender 4.0.2)
- **Rigify (built into Blender, free):** production human rig with IK/FK, face rig; MPFB2 and CharMorph both support Rigify output. **This is the rig the game should standardise on** for any character built in Blender.
- **Auto-Rig Pro (paid Blender addon):** the professional Blender auto-rigger; NOT free — buy only if Mixamo/AccuRIG fail.
- **MakeWalk (MakeHuman, free):** Blender addon for retargeting .bvh mocap onto an armature — docs: https://static.makehumancommunity.org/oldsite/documentation/makewalk.html ◐. The bridge from CMU/ACCAD BVH files into Blender.
- **Blender hair curves + TressFX exporter:** §7.

---

## §6 — Godot 4.7 retargeting pipeline (how all of this actually plays in the game)

### 6.1 BoneMap — the core mechanism (built into Godot 4)
- **Tutorial (tested on Godot 4.7):** https://uhiyama-lab.com/en/notes/godot/3d-model-import-gltf-retarget/ ◐ — "Bring in glTF, fix scale/facing, and move another model's walk onto it": import .glb/.fbx → Advanced Import → Skeleton3D → Retarget → New BoneMap → **SkeletonProfileHumanoid** → map bones (green = assigned, magenta = required bone empty, red = duplicate/parent mismatch) → Reimport. Make a BoneMap for BOTH source and target; use Bone Renamer + Rest Fixer on the same screen; set Skeleton Name to `GeneralSkeleton` on both models.
- **Key rules:** animations match by **bone name** — that is the whole game. Mixamo imports as `mixamorig_Hips` etc.; build the BoneMap from the *imported* names. One AnimationLibrary per character, shared across bodies with the same BoneMap.
- **Godot 4.7 notes:** `retarget/rest_fixer/retarget_method` (0 None / 1 Overwrite Axis default / 2 Use Retarget Modifier); RetargetModifier3D exists for runtime retargeting.

### 6.2 MixaBridge — Mixamo→Godot in 3 clicks (AssetLib addon)
- **URL:** https://mixabridge.uzair.ct.ws/ ◐
- **What:** automates the 8-step manual Mixamo import (BoneMap creation, SkeletonProfileHumanoid, per-file import settings, reimport, AnimationLibrary assembly) into: select model → link AnimationPlayer → add animation files → Process. Godot 4.4+. Install from **AssetLib** (search "MixaBridge") or copy `addons/mixabridge/`.
- **Needs:** Mixamo model .fbx + animations exported **without skin** (.fbx).
- **Verdict:** install this FIRST. It removes the most error-prone manual step in the whole pipeline.

### 6.3 Procedure reference (Godot 4.7.2, run live)
- **Skill:** https://skillsafe.ai/skill/@scenario-labs/scenario-godot-animation/ ◐ — AnimationPlayer clips + RESET, AnimationTree state machines, Mixamo/glTF import, loop settings, BoneMap retargeting, shared libraries, root motion, foot IK (TwoBoneIK3D / SkeletonModifier3D). Procedures run live in 4.7.2 (2026-10-02). **Gates that matter:** every cycle loops; RESET exists; 0 unresolved tracks; sampled poses within 2 mm of source.
- **Gotcha (from that skill):** a BoneMap built with `mixamorig:` names matches nothing after import (Godot renames to `mixamorig_Hips`) — build the map from imported names; the audit flags a GeneralSkeleton with no Hips.
- **Real-world proof it works:** the Bossraid project (Godot 4.6) retargets Mixamo clips across characters with a small `AnimUtil.gd` (copies rotation tracks onto the target skeleton) and converts FBX→.glb headless with FBX2glTF — documented in https://github.com/alison-crypto/bossraid/blob/HEAD/godot/CLAUDE.md ◐. Copy that pattern, don't reinvent it.

### 6.4 Pipeline the team should standardise on
1. **Hero rig:** MPFB2 human (or Rocketbox avatar) → Blender → Rigify or Mixamo-compatible skeleton → export .glb.
2. **Motion:** Mixamo (~2,500) + UAL 1+2 (~250 CC0) + KinemIQ exports; fill gaps with CMU/ACCAD BVH via MakeWalk, Cosindra GLB, or DeepMotion phone captures.
3. **Retarget:** BoneMap + SkeletonProfileHumanoid (+ MixaBridge for Mixamo batches); ONE AnimationLibrary per character; AnimationTree state machine (idle ↔ walk ↔ run ↔ crouch ↔ prone ↔ swim ↔ climb ↔ aim ↔ fire ↔ reload ↔ melee ↔ death).
4. **Root motion:** use root-motion versions for locomotion (feet plant correctly); in-place versions for aim/fire blends.
5. **Fingers:** Mixamo rigs have no finger bones — add finger bones in Blender (MPFB2/Rigify have them) for trigger/grip/magazine work; finger poses are what sell "per-weapon" animation.
6. **Budget (phone):** hero 15–25k tris, bots 8–15k, civilians 5–10k; one 2K texture set per hero, 1K per bot; LODs via Rocketbox's 4 levels or Blender Decimate.

---

## §7 — Hair & cloth (the difference between "doll" and "person")

### 7.1 TressFX for Godot — REAL GPU strand hair, MIT ★ TOP PICK
- **URL:** https://github.com/ismailivanov/TressFX-Godot ● OPENED LIVE 2026-12-02 (MIT, created 2026-09-14, 22 commits, 4 releases; Godot Asset Store listed)
- **Upstream:** AMD TressFX 4.1, MIT — https://github.com/GPUOpen-Effects/TressFX ◐ (releases: https://github.com/GPUOpen-Effects/TressFX/releases ◐); Wikipedia: https://en.wikipedia.org/wiki/TressFX ◐
- **What:** native GDExtension port of AMD TressFX 4.1 for Godot 4: strands simulated **on the GPU with compute shaders** (velocity shock propagation, shape/length constraints, gravity, gusting wind, per-frame distance-field collision), skinned to your animated Skeleton3D, drawn as thin ribbons with Kajiya-Kay + Marschner highlights. 3 nodes: `TressFXHair`, `TressFXCollisionMesh`, `TressFXStats`. Runs in the editor. Blender exporter for hair curves included (`addons/tressfx/tools`); demo scenes (ponytail, RatBoy with 82,000 fur strands) ship in the addon.
- **Install:** download latest release → copy `addons/tressfx` → open project once (compute shaders import). Needs **Godot 4.7 + Forward+ or Mobile renderer**; Linux/Windows/macOS binaries included.
- **Limits (read before planning):** no order-independent transparency (strand edges can layer slightly wrong); no deep shadow map (root-darkening instead; hair shadows cost a re-render per cascade); ~140 bytes GPU memory per hair vertex (45 MB for a 20k-strand hairstyle); 20k strands ≈ 600k triangles — **this is how strand hair works everywhere** (TressFX shipped at ~20k strands); **Android needs a build from source + Mobile renderer (untested upstream)** — test on the Redmi 13C early; if it fails, fall back to §7.2. One parameter set per node.
- **Verdict:** the hair system for hero characters on PC/high-end; **test on the actual phone before committing**; keep a bone-chain fallback ready.

### 7.2 Bone-chain hair + cloth (the phone-safe approximation)
- **Technique:** hair as 3–6 bone chains (ponytail, fringe locks) with spring physics in GDScript (or SpringBone-style); cloth (sleeves, scarves, ghutra/shemagh) as 2-bone flaps + wind shader. This is what every mobile game actually ships. TressFX is the aspiration; bone chains are the shipping solution.
- **Wet/dry/sand states (RDR2 method, free version):** 0–1 values for wetness/dirt/blood driving shader uniforms — wet = darker albedo + higher specular + drip particles; drying ~45 s in sun (heat); dirt rises on falls in sand, washed off by water. RDR2 reference: snow melts on clothes, mud hardens and flakes off, blood dries, hats get knocked off and appear on the minimap, rain drips from hat brims — see §9. Implement as **material/shader states + particles**, never as soft-body simulation on a phone.

### 7.3 Cloth physics — honest scope
- True soft-body cloth (APEX/TressFX-cloth) is PC/console tech. In Godot on mobile: bone-chain + shader sway + wet/dry states (§7.2) is the correct scope. Label it honestly in the README; do not claim "real cloth simulation".

---

## §8 — Combat & per-weapon animation (what makes shooting FEEL like CoD)

### 8.1 What to download
- **Cosindra gun/bow shelf** (§4.8): pistol draw/aim/fire, rifle aim-walk/idle/fire, kneeling rifle aim, bow shot — GLB for Godot, best take free.
- **Mixamo combat set:** rifle/pistol/shotgun idle-aim-fire-reload, grenade throw, knife attacks, hit reactions, death falls. Download every weapon variant — the *same* clip does not fit a rifle and a pistol.
- **UAL combat + gun sets** (§4.2): combat and gun clips on the universal rig.
- **Hadukis Survival** (§4.7): zombie/survival combat + item-use clips; paid, worth it for melee + survival idles.
- **Dual-Blade Combat Essentials Sampler** (Triều Nguyễn Việt, free — cited in https://assetsifter.com/best/best-free-ue5-animations/ ◐): combat idle, cross slash, aerial strike, dodge roll, sheathe/unsheathe, root-motion + in-place, + low-poly shortsword.
- **Cosindra melee shelf** (§4.8): 67 sword/melee motions — slash, overhead strike, combo, spear thrust, dual-sword combo.

### 8.2 How to build per-weapon sets (the craft, not the clips)
- **One animation set per weapon family** — stance, grip, aim, fire, recoil, reload (step-by-step, with finger work: trigger finger, mag-release thumb, charging-handle pinch), switch, melee (butt strike / pistol whip / knife slash-stab-throw), grenade pin-pull/throw. Never share one generic "shoot" across weapons.
- **Reload craft (the animator's rule):** Ranon "Hyper" Sarono (Titanfall 2 / CoD: Modern Warfare) — "feel the weight, not realism": exaggerated, readable, heavy. Witchfire mocap used a heavy prop gun so the actor's body sold the weight. Star Citizen's animation director: "cheat the reload into first-person view" — the gun comes to the camera, not the camera to the gun. (Craft notes from earlier project research — verify against the GDC/YouTube sources before quoting.)
- **Fingers:** the difference between amateur and pro. Trigger finger on the trigger, support hand on the grip, thumb hits the mag release, fingers wrap the charging handle. Mixamo has no finger bones — add them in Blender (Rigify/MPFB2) and hand-key the finger poses per weapon.
- **Recoil:** procedural (camera kick + gun kick + arm spring) layered ON TOP of the mocap fire clip — never bake recoil into the clip alone.

---

## §9 — How BF6 / CoD MW / GTA VI do characters (and the free Godot equivalent)

### 9.1 Call of Duty: Modern Warfare II — the facial pipeline (GDC 2023)
- **Sources:** https://www.gameanim.com/2023/07/30/the-facial-animation-pipeline-of-call-of-duty-modern-warfare-ii/ ◐; https://www.fxguide.com/fxfeatured/ai-aided-facial-animation-for-call-of-duty-modern-warfare-ii/ ◐; https://www.inverse.com/article/58506-call-of-duty-modern-warfare-gun-bench-scanning-captain-price-sound ◐
- **What they do:** characters are **digital doubles of the actors**. (1) **Light Stage scan** — one session per actor, neutral + up to 100 FACS poses, retopologised; FaceGEN infers an initial FACS rig. (2) **DI4D PRO 4D capture** — 9× 12 MP cameras at 30 fps, dynamic expressions + phonetic pangrams; DI4D's PURE4D processed **4+ hours** of facial performance for cinematics + in-game (MWII; 25 min for MW2019). (3) **HMC performance capture** — 8 head-mounted cameras over Wi-Fi, body + face + voice recorded simultaneously, no face dots needed. Result: 14 main cast members as digital doubles.
- **Also:** Activision's 2013 "Digital Ira" demo (Jorge Jimenez) — real-time face with subsurface scattering, per-pore detail — the ancestor of this pipeline.
- **Free equivalent:** Renderpeople scans (§2.3) + Rocketbox FACS blendshapes (§3.2) + OpenFaceFX lip-sync (§3.4). No Light Stage, no DI4D — but the *architecture* (scan → FACS rig → viseme curves → blendshapes) is exactly replicable at small scale.

### 9.2 Battlefield 6 — Frostbite, destruction, and the optimisation lesson
- **Sources:** https://ixbt.games/en/news/2025/10/10/battlefield-6-vyzala-maksimum-iz-ps5-razbor-ot-digital-foundry.html ◐; https://www.allkeyshop.com/blog/battlefield-6-pc-settings-boost-fps-news-r/ ◐; https://screenrant.com/battlefield-6-settings-performance-digital-foundry/ ◐; https://www.notebookcheck.net/Battlefield-6-review-Laptop-gamers-get-their-money-s-worth-too.1138007.0.html ◐
- **What DF found:** Frostbite in top form — 60 fps balanced mode at ~1440p dynamic (FSR), 120 Hz mode at 1080p/90–95 fps; **no ray tracing** (a deliberate cut); detailed character models, huge draw distances, signature destruction, "soldiers' footprints in the sand"; Sun Shadow Quality + SSAO/GI are the two settings that cost 5–14 fps each for minimal visual return (DF's +72% FPS guide); Series S holds 60 fps at 1080p because DICE re-engineered Frostbite memory management under its tight budget — "the whole game better and more stable".
- **Lesson for Desert Storm:** (1) **you do not need ray tracing to look AAA** — BF6 ships without it; (2) the optimisation lesson is the point: build to a *fixed* phone budget (Redmi 13C) the way DICE built to Series S; (3) small details sell realism — **footprints in sand** is a cheap decal system, do it.

### 9.3 GTA VI — RAGE, strand hair, ray-traced GI (Digital Foundry)
- **Sources:** https://www.digitalfoundry.net/features/how-gta-6s-graphics-evolved-from-pre-release-trailers-to-the-final-game ◐; https://gtasnaps.com/gta-6-graphics-and-ray-tracing/ ◐; https://www.gta6hype.com/blog/gta6-trailer-2-analysis/ ◐
- **What DF found:** ray-traced global illumination throughout ("can't get rid of it — inherent to the way the game works"), ray-traced reflections (characters appear in mirrors — impossible with screen-space reflections), **strand-based hair lighting** (refined across trailers), improved character self-shadowing and skin shading, ~1440p internal upscaled to 4K at 30 fps on base PS5, no graphics downgrade from the 2023 trailer to retail.
- **Free equivalent table:**

| AAA technique | What it is | Free Godot equivalent for Desert Storm |
|---|---|---|
| Light Stage scan + FACS rig | Actor scanned, ~100 poses → FACS blendshapes | Renderpeople scans (§2.3) + Rocketbox 48-FACS blendshapes (§3.2) |
| DI4D 4D facial capture | 9-camera 4D performance | OpenFaceFX viseme curves (§3.4) + hand-keyed FACS poses |
| Strand-based hair | Per-strand simulated hair | **TressFX-Godot** (§7.1, MIT) on heroes; bone chains on phones |
| Ray-traced GI | Bounced light everywhere | Godot SDFGI (desktop) / baked lightmaps + SSAO + fog on mobile; warm desert sun + ACES tonemapping |
| Ray-traced reflections | True mirror reflections | ReflectionProbes + screen-space reflections (mobile: probes only, sparingly) |
| Skin SSS | Light scattering in skin | Godot skin shader: wrap lighting + subsurface colour ramp + wrinkle normal maps |
| Wet/mud/snow states | Persistent material states | Shader uniforms 0–1 (§7.2) — wet darkens + specular up; dirt flakes off; blood dries |
| Footprints in sand | Deforming ground | Decal/footprint system (cheap, high payoff — BF6 does it) |
| Digital doubles | Real actors as characters | Renderpeople scanned people; MPFB2 parametric look-alikes |

### 9.4 Red Dead Redemption 2 — the state-system masterclass
- **Sources:** https://zainraza14.github.io/videoGames/rdr2.html ◐; https://www.prosyscom.tech/gaming-news/79-amazing-little-details-in-red-dead-redemption-2-gaming-news/ ◐; https://wccftech.com/red-dead-redemption-2-first-person/ ◐; https://totalgamingnetwork.com/3483035-red-dead-redemption-2-features-weapon-degradation-first-person-mode-beard-growth-and-more ◐
- **What RDR2 does:** systemic density — beard grows in real time, weight changes with food, **snow on clothes melts, mud hardens and wipes away, blood dries**, horse gets muddy and slows, weapons get dirty/clogged and need cleaning, hats get knocked off and return on the horse, NPCs have schedules and remember you.
- **Steal the *systems*, not the budget:** implement 4 persistent states per character (wet 0–1, dirt 0–1, blood 0–1, heat) + beard/hair growth is out of scope — but **mud/dirt/blood/wet states are in scope** and cheap (§7.2). A character who walks out of the river *looking* wet is worth more than 10 extra polygons.

---

## §10 — Civilians & non-combat cast (they must feel alive, never be targets for cruelty)
- **Rocketbox children + elders + professions** (§2.1) — the only free library with a real child skeleton (Bip02) and elderly/profession variants. Children are **non-combat, non-harmable by design** (project rule) — they walk, idle, talk, get escorted; their animations come from Hadukis Medieval NPC (§4.7: conversation, work, tavern) + Mixamo civilian idles.
- **Quaternius Background Posed Humans** (~20 posed people, 8 hairstyles) + **KayKit villagers** — crowd filler in towns/markets.
- **Renderpeople free rigged people** (§2.3) — hero civilians (shopkeeper, elder) with real scanned faces.
- **Civilian animation shopping list:** walk (tired, hurried, relaxed — 100STYLE), idle look-around, talk gestures, sitting, working (sweeping, carrying, cooking), scared crouch, wave hello, escorted-follow. **No combat animations on civilians, ever.**

---

## §11 — Buried / old sources (the ones page-1 search never shows)
- **MakeWalk docs + BVH source list** (MakeHuman community, old site): https://static.makehumancommunity.org/oldsite/documentation/makewalk.html ◐ — the single best *list* of free BVH sources ever compiled: CMU, ACCAD, Eyes Japan (4,197 free), Trailer's Park, HDM05.
- **cgspeed CMU→BVH conversions:** http://sites.google.com/a/cgspeed.com/cgspeed/motion-capture ◐ (B. Hahne) — the only usable CMU-in-BVH mirror.
- **HDM05:** http://www.mpi-inf.mpg.de/resources/HDM05/ ◐ — Max Planck / Univ. Bonn labelled mocap.
- **Blender Anarchive:** https://blender.anarchive.earth/view/welcome-visitors/view/spring-rig ◐ — federated-wiki catalogue of Blender open movies, rigs, demo scenes, training — nearly all CC-BY.
- **Blender Artists threads:** https://blenderartists.org/t/charmorph-character-creation-tool-mb-lab-based/1252543?page=3 ◐ — where CharMorph/Reom/Vitruvian were actually discussed by their authors.
- **MoCap Online guide:** https://mocaponline.com/blogs/mocap-news/free-motion-capture-animations-guide ◐ — the 2026 overview of every free mocap source; read first.
- **Free-Game-Dev-Assets catalog (GitHub):** https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/characters/microsoft-rocketbox.md ◐ — a *verified* catalog (license + maintenance + formats per asset, with dates). Use it as the second opinion on every asset in this file.
- **gi7b FOSS tool evaluation:** https://git.gi7b.org/gi7b/gi7b-godot/src/commit/dfdd2466eb54369da800c4f52fe8e86f317a22fe/gi7b-3d-character-generator/docs/02-tool-research.md ◐ — an independent FOSS-only evaluation (MPFB2 vs CharMorph vs MB-Lab, licenses per output) done 2026-09-29. Its verdict matches this file: **MPFB2 primary, CharMorph only on CC0/CC-BY bases, MB-Lab rejected (archived 2024-07, AGPL)**.
- **Polycount / Blender Artists / Reddit r/gamedev:** search "free rigged character", "Mixamo alternative", "CC0 character" — old threads (2015–2022) still surface assets Google's first page has forgotten (e.g. the original Rocketbox release thread, the first Quaternius packs).

---

## §12 — License safety table (read before ANY asset ships)

| Asset | License | Commercial game? | Trap / condition |
|---|---|---|---|
| MPFB2 core assets | CC0 | ✅ Yes | Community packs vary — check each |
| MPFB2 addon code | GPL-3.0 | — | Code license only; don't vendor addon into closed repo unread |
| MakeHuman 1.3 assets | CC0 | ✅ Yes | Program is AGPL — assets are CC0 |
| MB-Lab / MB bases | AGPL/GPL-3 | ❌ No (closed game) | Output encumbered — DO NOT USE |
| CharMorph mb_* bases | AGPL-3.0 | ❌ No | Output must be AGPL — DO NOT USE |
| CharMorph Vitruvian | CC0 | ✅ Yes | Safe base |
| CharMorph Antonia/Reom | CC-BY | ✅ Yes, with credit | Credit authors in README |
| Rocketbox | MIT | ✅ Yes | Keep copyright notice; repo archived |
| Quaternius UAL 1+2 / characters | CC0 | ✅ Yes | Free portion vs paid full kit — read pack page |
| Renderpeople free 9 | Commercial-use terms | ✅ Yes (per terms) | Re-check terms page; only 9 free |
| Mixamo | Adobe royalty-free | ✅ Yes, embedded only | NO standalone redistribution; NO AI training use; Adobe ID needed |
| CMU mocap | Free for all uses | ✅ Yes, embedded only | May NOT resell data directly, even converted |
| ACCAD | CC BY 3.0 | ✅ Yes, with credit | Credit travels with files |
| 100STYLE | CC BY 4.0 | ✅ Yes, with credit | Credit travels with files |
| KinemIQ (175 CC0 / 285 CC-BY) | CC0 / CC-BY | ✅ Yes | CC-BY clips need credit (embedded in export) |
| Cosindra MotionSmith | Free commercial, no attribution | ✅ Yes | Free account; best take free; other takes paid |
| Hadukis packs | Commercial OK | ✅ Yes | Paid; no resale/redistribution as asset; keep mocap credit |
| Rokoko free 150 | Commercial | ✅ Yes | Via Rokoko Studio |
| TressFX / TressFX-Godot | MIT | ✅ Yes | Keep notices |
| OpenFaceFX | Open source (MIT-style, check repo) | ✅ Yes | Verify LICENSE in repo |
| Cascadeur Free | Free, NON-commercial | ❌ No (ship) | Free exports CASC only — cannot feed the game |
| DeepMotion Free | Free, NON-commercial | ❌ No (ship) | 60 s/month; paid tier for commercial |
| Daz3D | EULA (not CC0/MIT) | ⚠️ Friction | Do not build pipeline on it |
| MetaHuman | Unreal-only | ❌ N/A for Godot | No export path — study only |
| JALI (company) | Commercial | ❌ Not free | Implement its ideas via OpenFaceFX |

**Standing rule:** every shipped asset gets one line in the README (source, license, URL). No line = no ship.

---

## §13 — INTEGRATE FIRST: ranked Top 10

1. **Microsoft Rocketbox (MIT)** — 115 realistic rigged avatars + 417 animations + 48-FACS/ARKit faces. The cast. Start here: import 3 soldiers + 2 civilians + 1 child, lowpoly LOD, BoneMap, prove they walk in-game.
2. **Mixamo (~2,500 clips, royalty-free)** — the motion library. Download the full locomotion + combat + civilian sets; MixaBridge import; build the shared AnimationLibrary.
3. **Quaternius UAL 1+2 (CC0)** — 250 retargetable clips, Godot-tested GLB. The fallback/secondary library; fills swimming/crawling/emotes Mixamo lacks.
4. **MPFB2 (CC0 assets)** — the Character Forge base. Parametric variants (bodies/faces/clothes/hair) so the cast is not "the same 115 people". Upgrade Blender to 4.2+ for it.
5. **TressFX-Godot (MIT)** — real strand hair on heroes; test on the Redmi 13C immediately; bone-chain fallback ready.
6. **OpenFaceFX (open source)** — lip-sync pipeline: dialogue → viseme curves → FACS/ARKit blendshapes. Bake offline, play in Godot.
7. **Renderpeople free 9 (commercial terms)** — scanned hero civilians + lighting/skin benchmark. Downscale 8K→2K.
8. **Cosindra MotionSmith (free best-takes)** — per-weapon gun/bow + melee GLBs for Godot; the combat feel layer.
9. **Hadukis Survival + Medieval NPC (paid, ~$20 each)** — the only cheap source of civilian *life* (conversation, work, tavern) + survival idles. Buy after the free pipeline proves itself.
10. **KinemIQ (CC0/CC-BY)** — browser preview + GLB export for CMU/100STYLE/ACCAD clips; the gap-filler for unusual locomotion (injured, sneaky, tired walks that make bots feel human).

## §14 — Quick-start pipeline for the team (copy this into the build plan)
1. Install **MixaBridge** from AssetLib; import one Mixamo character + 5 clips; prove walk/run/idle in a test scene. (Half a day.)
2. Import **3 Rocketbox avatars** (lowpoly), relink textures in Blender, export .glb, BoneMap, play Mixamo walk on them. Prove FACS blendshapes move. (1 day.)
3. Import **UAL1 free Standard export** (43 clips); build the shared AnimationLibrary + AnimationTree state machine. (1 day.)
4. **MPFB2**: generate 6 variants (2 soldiers, 2 civilians, 1 elder, 1 child-scaled) → .glb → same AnimationLibrary. Character Forge v1. (2 days.)
5. **TressFX-Godot** on ONE hero; test on the Redmi 13C; decide ship vs bone-chain fallback. (1 day.)
6. **OpenFaceFX**: bake viseme tracks for 3 dialogue lines; drive Rocketbox faces. (1 day.)
7. **Cosindra gun/bow + melee** GLBs → per-weapon animation sets (rifle/pistol first). (2 days.)
8. **Wet/dirt/blood shader states** on heroes (0–1 uniforms + particles). (1 day.)
9. Screenshots: hero close-up, squad of 5 distinct characters, civilian street, hair in motion. **If it still looks like cubes, the pass failed.**

---

## Sources / verification log (2026-12-02, this pass)
- 24 search rounds (MakeHuman, MB-Lab, Mixamo, Quaternius, Blender Studio, UAL, CMU, Cascadeur, BoneMap, GDC/CoD, Digital Foundry/GTA VI, JALI, Rocketbox, Renderpeople, Hadukis, Cosindra, TressFX, DeepMotion, Rokoko, AccuRIG, CharMorph, MPFB2, BF6, RDR2).
- 4 pages opened live and verified: quaternius.com UAL page (CC0, Godot-tested), github.com/microsoft/Microsoft-Rocketbox (MIT, 115 avatars, 417 anims, FACS/ARKit), github.com/ismailivanov/TressFX-Godot (MIT, Godot 4.7, GDExtension), github.com/makehumancommunity/mpfb2 (GPL-3 code / CC0 assets, Blender ≥4.2).
- Everything else is search-verified with verbatim URLs above, or flagged ○ as a lead. No URL in this file was invented.
- Overlaps with the sibling file `open-source-assets.md` (Rocketbox, UAL, MPFB2) are intentional — two researchers independently converged on the same top 3, which strengthens the recommendation.
