# Weapons, Bombs, Knives & Combat Animation — Reference Research
## Desert Storm / Dust Valley Royale — for the animation team

**Scope & rules.** Public sources only: real games (PUBG Mobile, Call of Duty Mobile, Modern Warfare, Halo, CS2, Arena Breakout), films, guides, animation breakdowns, YouTube reels. **Nothing was downloaded or copied into the project — no art, no models, no code, no game assets.** This file contains URLs + written specs only. Where a guide gives numbers (damage, fuse times), treat them as that guide's measurements, not official data — PUBG Mobile, for example, does not publish official per-attachment percentages. Weapon names below are the real-world / game names used by the sources; Desert Storm must use **original names and original models** (same shapes families, different branding, no copied art).

**How to use this file.** §1–§3 are the design catalogue (what each weapon looks like and how it works). §4 is the gunsmith/attachment system spec. §5 is the per-weapon animation table — the core deliverable. §6 is the full-body animation checklist (fingers, legs, face, hair). §7 is the wet/dry/sand state spec. §8 lists free/licensed animation sources the Blender/Godot pipeline may legally use. §9–§10 are video and image references.

---

## 1. Weapons — real and fictional designs

### 1.1 Families, shape, parts, hold, fire

| Family | Real/game examples | Shape & parts | How it is held | How it fires |
|---|---|---|---|---|
| Assault rifle (AR) | M416, AKM, SCAR-L, Beryl M762, Groza, AUG (PUBG Mobile); M4, Kastov 762, Cronen Squall (COD MW) | Long body, barrel + muzzle, handguard, pistol grip, trigger, magazine well, buttstock, top rail for sight | Two hands: right hand on pistol grip (index finger on trigger), left hand on handguard/foregrip, buttstock against shoulder | Full-auto or single/burst; muzzle flash, climb + horizontal shake; ~30-round mag |
| Sniper / bolt-action | Kar98k, AWM, M24, Mosin-Nagant, DL Q33, Arctic.50 (CODM) | Very long barrel, large scope on top rail, bolt handle on right side, heavy stock, bipod option | Two hands, cheek welded to stock, eye to scope; bolt worked by right hand after each shot | Single shot, huge recoil, long rechamber (bolt pull/push); one-shot headshot potential |
| DMR / marksman | SKS, SLR, Mini 14, Mk14, MAR-9, Oris 8.6 | Rifle body, medium scope (4x–6x), longer barrel than AR | Like AR, but slower, aimed shots; often supported on a surface | Semi-auto, one aimed shot at a time, moderate recoil |
| SMG | Vector, UMP45, MP5K, Micro UZI, PP-19 Bizon, VEL 46, PPSH-41 | Short body, short barrel, folding/collapsible stock, large mag (or drum) | Two hands close together, or one hand in very close range; held low, fast point-shooting | Very fast full-auto, high spread, low damage per bullet, fast reload |
| Shotgun | S1897, S686, S12K, Rezi 12, Warlord | Wide barrel, pump or semi-auto action, tube magazine under barrel | Two hands, pump hand works the fore-end between shots (pump models) | One shell = spread of pellets, huge close-range damage, slow follow-up, shell-by-shell reload on pump models |
| LMG | M249, MG3, DP-28, FINN LMG, Type 73, APOC-338 | Long heavy barrel, box/drum magazine or belt, bipod, carrying handle | Two hands, usually braced/prone or on bipod; slow to raise | Sustained full-auto, big mag (75–100+), heavy recoil, very slow reload |
| Pistol / handgun | P1911, P92, P18C, .50GS, Mojave .357, Krait P68 | Short slide, grip, trigger, small magazine in grip | One hand (or two for aim), arm extended | Semi-auto, fast draw, low damage, last-resort weapon |
| Rocket launcher | RPG-8, Pila, JOKR, PM-40 Anvil, MIRI 40mm | Long tube, warhead at front, shoulder rest, sight | Shoulder-fired, two hands, body turned sideways, clear backblast area | One rocket, big explosion, long reload, slow movement while carried |
| Crossbow | PUBG crossbow | Limbs + string, bolt on a rail, stirrup at front | Two hands, cocked by foot in stirrup (slow) | One bolt, silent, very slow reload (3.8 s) |

### 1.2 Fictional / film weapons (for the "fantasy" tier of the Forge)
- **Halo Energy Sword / Needler** — glowing blade / crystal-needle gun; reference for melee energy weapons and for assassination animations (see §3).
- **Modern Warfare "Whizzbanger" (Hyper)** — a meme weapon whose reload is a full comedy routine; proof that a reload can be a personality moment, not just a timer.
- **Arena Breakout / sci-fi launchers** — NA-45 (CODM): fires two rounds, second detonates the first — a fictional mechanic worth copying as an *idea* (two-stage explosive round), with original art.
- **Film references (IMFDB — Internet Movie Firearms Database, imfdb.org):** the best public catalogue of which real firearm appears in which film/game, with photos. Use it to pick a *shape family* and then design an original Desert Storm variant.

### 1.3 Weapon parts (the Forge's part list)
Every gun is built from the same part slots: **receiver/body, barrel, muzzle, handguard/foregrip, magazine, stock, rear grip, sight/optic, laser, side rail**. A part changes (a) silhouette, (b) stats, (c) animation (e.g. a drum mag changes the reload hand path; a bipod changes the prone pose).

---

## 2. Bombs & grenades — real and fictional designs

### 2.1 Throwables table (fuse = time from fuse start to detonation)

| Type | Shape & look | How it works | Fuse / timing | Throw / use animation |
|---|---|---|---|---|
| Frag grenade (M67 / MK2) | Round/oval ribbed metal body, lever ("spoon") + pull ring | Pull pin → lever flies off → fuse burns → shrapnel explosion | ~5 s from pin pull; **cooking** = hold 2–3 s after pin pull so it explodes just after landing (hold too long = it explodes in your hand) | Overhand (long high arc), underhand (short soft toss), roll (along the ground under vehicles / into stairwells) |
| Smoke grenade (M18) | Cylinder, coloured top, ring + lever | Burns and pours thick smoke, blocks vision | ~2–2.5 s to start, smoke lasts ~25–30 s | Overhand to a sightline, or at feet for a retreat/revive screen |
| Flashbang / stun (M84, Z3) | Small cylinder, bright white | Blinds + deafens anyone looking toward it | ~2–2.5 s; "pop flash" = throw so it pops the instant it rounds a corner | Overhand over a wall, never through a door at your own team |
| Molotov cocktail | Glass bottle, burning rag wick | Shatters on impact, burning patch of ground | On impact; fire burns ~10–15 s, ~12.5 dmg/s inside | Overhand at a doorway/corner to flush campers |
| Incendiary / gas (GLI-F4) | Cylinder with vents | Gas cloud: coughing, blurred vision, stamina drain | ~2–2.5 s; cloud lasts ~80 s | Seal a flank / choke point |
| Decoy (X5) | Small puck | Mimics footsteps/gunfire to draw enemies | Instant on landing; lasts ~80 s | Throw toward a fake position |
| C4 / satchel charge | Rectangular block (tan/black), wires + blinking light | Sticks to walls/vehicles; **remote** detonation by "clacker" (M57 firing device) | Player-controlled (0.83 s delay after pressing detonator in COD) | Throw/place it, move to safe distance, press detonator; double-tap reload can also detonate while the rifle is out |
| Claymore (M18A1) | Curved green box on scissor legs, "FRONT TOWARD ENEMY" face, iron sight on top | Directional: 700 steel balls in a 60° arc, ~50 m effective range | Command-detonated (clacker) or tripwire/proximity | Crouch, place facing the approach, aim the sight at the kill zone; it only kills in front of it |
| Anti-tank mine | Flat round disc, pressure plate on top | Explodes when a vehicle drives over it | On pressure | Toss onto a road where a vehicle will pass; invisible-ish to drivers |
| Rocket (RPG warhead) | Cone warhead on a tube | Explodes on impact | On impact | Shoulder-fired, backblast behind the shooter |

### 2.2 Grenade design notes for the Forge
- Every throwable needs **three** visible states: in-hand (pin in), pin pulled (lever held down by the hand — fingers visibly clamp the spoon), thrown (spoon flying off, spinning in the air).
- Fuse UI: a small circular timer appears while cooking; the hand starts shaking slightly at 4 s as a warning.
- Fictional variants for the Forge: "Mirage" hologram grenade (projects a copy of the player), explosive golf ball (long-range lobbed explosive), sticky grenade (sticks to a surface/vehicle, beeps faster as it nears detonation).

---

## 3. Knives & melee

### 3.1 Knife designs
- **Combat knife (fixed blade):** ~12–18 cm straight blade, fuller groove, textured polymer grip, guard between blade and hand, Kydex sheath on the vest/leg. Grip styles: **hammer grip** (fist around handle, blade up), **ice-pick grip** (blade down, for overhead stab), **fencing grip** (thumb on spine, for thrusts).
- **Karambit:** curved claw blade, finger ring at the pommel; spun in the hand between strikes (showy, fast, short reach).
- **Machete:** long wide blade, two-handed chops; slow, heavy, big arc.
- **Sickle:** curved farming blade; hook-and-pull motion.
- **Crowbar:** bent steel bar; blunt swings, prying animation for doors/crates.
- **Pan (PUBG Mobile's famous one):** flat cooking pan, 80 body / 200 head damage — the strongest melee in PUBG Mobile; worn on the back, it **blocks bullets from behind**. Keep the joke: Desert Storm needs its own iconic "pan-like" item.
- **Punch / fists:** jab, cross, uppercut; fastest, weakest.

### 3.2 Strike animations (per weapon — the animation team must build one set per row)

| Weapon | Strike 1 | Strike 2 (combo) | Special / finisher |
|---|---|---|---|
| Combat knife | Quick horizontal slash right→left (0.25 s), arm across body | Backhand slash left→right | **Stab:** forward thrust, step in with the front foot, blade to the chest; **overhead stab:** raise beside the ear, plunge down |
| Karambit | Fast claw slash, wrist flick | Spin the knife around the finger, slash again | Hook-pull: catch and drag |
| Machete | Wide diagonal chop, both hands | Backhand chop, step through | Overhead two-hand chop (slow, heavy, big damage) |
| Sickle | Hooking pull slash | Low sweep at legs | — |
| Crowbar | Horizontal blunt swing | Overhead smash down | Pry: wedge under a lid/door, lever it open |
| Pan | Flat smack, wrist snap | Backhand smack | Block pose: pan held behind the back |
| Fists | Jab (left), cross (right) | Uppercut | Superman punch (leaping, both feet off ground) |
| Knife throw | Arm winds back, snap forward, knife spins end-over-end in flight | — | Retrievable from the ground/body |
| Assassination (from behind, Halo-style) | Hold melee behind enemy: camera pulls to third person; animation depends on where the first hit lands — right shoulder = spin victim around, punch-stab to chest; centre back = blade-down stab, drag body aside; left back = spin the knife, stab, toss body aside; elevated = arm around neck, stab to gut | — | 40+ unique assassination animations exist in Halo: Reach — the reference for "one animation per situation" |

**Melee rules the animators must respect:** every strike moves the *whole body* (shoulder → hip → front foot steps in), not just the arm; the weapon is never floating — the hand is always visibly gripping it; the recovery (return to guard) is part of the animation, not a snap.

---

## 4. Weapon assembly / modding — the Gunsmith system

### 4.1 Slot system (from PUBG Mobile + COD Mobile Gunsmith)

| Slot | What it changes | Examples |
|---|---|---|
| Muzzle | Recoil, flash, sound, range | Compensator (best recoil control), Flash Hider (hides flash), Suppressor (quiet + hides flash, no recoil help), Choke (shotgun spread) |
| Barrel | Range, ADS speed, control | Long barrel (+range, −mobility), Short/light barrel (+ADS speed, +flinch) |
| Optic / Sight | Zoom, reticle | Red Dot, Holographic, 2x, 3x, 4x ACOG, 6x, 8x CQBSS, 15x PM II (snipers/DMRs only) |
| Foregrip / Underbarrel | Vertical + horizontal recoil, ADS speed, stability | Vertical Foregrip, Angled Grip, Thumb Grip (fastest ADS), Half Grip, Light Grip, Bipod (prone stability) |
| Magazine | Capacity, reload speed | Extended Mag, Quickdraw Mag, Extended Quickdraw (best general), Drum Mag |
| Stock | Shake, recoil recovery, reload speed | Tactical Stock, RTC Steady Stock, Skeleton Stock (+ADS), Heavy Stock |
| Rear Grip | Handling, ADS speed, sprint-to-fire | Stippled Grip Tape |
| Laser | Hip-fire accuracy, ADS speed | OWC Laser – Tactical (beam visible to enemies) |
| Ammunition | Bullet type, mag size, special effect | Stopping Power, High-Explosive / Fragment ammo (NA-45), Extended mags |
| Perk | Unique behaviour | Sleight of Hand (fast reload), Toughness (−60% flinch), FMJ (bullet penetration), Full-Auto Mod, Gun Shield |

**Rules (PUBG Mobile):** an attachment only fits if the weapon has that slot and category (AR muzzle ≠ SMG muzzle; 8x only on snipers/DMRs). **No attachment adds damage** — they change recoil, sound, handling, capacity and zoom only. **COD Mobile Gunsmith:** 9 categories, equip up to 5 attachments; attachments unlock by levelling the weapon (6–10 levels); each attachment shows green/red stat bars in the UI.

### 4.2 The scope-on-sniper flow (the user's example — build this exactly)
1. Player loots a **6x Tactical Scope** (or 8x) from the ground / a crate.
2. Player opens the backpack / Gunsmith; the scope's slot on the sniper rifle highlights (empty optic rail glows).
3. **Attach animation (third person, ~1.2 s):** character lowers the rifle, left hand slides the scope onto the top rail from the front, clicks it into place (audible *click*), right hand tightens the locking lever, character raises the rifle and looks through the scope once (brief scope overlay flash).
4. Stat change shown in UI: zoom 1x → 6x, ADS speed −10%, sway −25% (with bipod), reticle changes to the scope's crosshair.
5. Detach is the reverse: loosen lever, slide scope off, stow it in the backpack.
6. **In-match quick version:** auto-pickup equips compatible attachments into empty slots automatically; a small "Scope attached" toast appears, no full animation (keeps combat flowing).

### 4.3 Gunsmith screen spec (for the UI team)
- Left: 3D weapon model, rotatable by dragging, with each attachment visibly mounted on the correct rail.
- Right: stat bars (damage, range, accuracy, control, mobility, fire rate) that move green/red as attachments are added/removed.
- Bottom: 9 slot icons (muzzle, barrel, optic, stock, perk, laser, underbarrel, ammo, rear grip); tapping a slot shows only attachments that fit *this* weapon.
- The weapon's level and XP progress at the top; locked attachments show their unlock level.

---

## 5. Per-weapon animation table — the core deliverable

**Animation principles (from Ranon "Hyper" Sarono, animator on Titanfall 2 / Call of Duty: Modern Warfare, via GameSpot *Loadout* and notesread.com):** a good reload is not about realism, it is about *feeling* — the player must feel the weight of the weapon. Weight is sold by (a) the gun dipping and the body leaning into the motion, (b) the hands visibly gripping and the fingers doing the work, (c) a small camera dip/bob timed to the mag seating. In first person, reloads must be "cheated" into view (Star Citizen's animation director: in real life you reload by feel; in a game the hands must be brought into frame so the player can see it). The same applies in third person: the hands must never leave the weapon, and the weapon must never float.

| Weapon | Stance & grip | Fire animation (per shot) | Recoil | Reload (steps, with finger work) | Strike / special |
|---|---|---|---|---|---|
| AR (M416-type) | Standing/crouch: right hand pistol grip, index on trigger; left hand on handguard, thumb forward; stock on shoulder | Muzzle flash + tracer, bolt cycles, shell ejects right, slight shoulder dip | Vertical climb + horizontal shake, recovering; per-weapon bloom | 1. Left hand releases handguard, hits mag release with index finger → 2. mag drops (or is pulled out and stowed) → 3. left hand grabs fresh mag from vest, index finger guides it → 4. mag seated with palm slap → 5. right hand racks the charging handle (or bolt release) → 6. back to aim. ~2.2 s (1.6 s with quickdraw mag) | Butt-strike: swing the stock forward with both hands |
| Sniper (Kar98k-type) | Prone/standing: cheek on stock, eye to scope, left hand under handguard, right hand on bolt | Huge flash, slow bolt cycle, long tracer | Heavy kick: whole upper body rocks back, scope blacks out briefly | 1. Right hand lifts bolt handle up → 2. pulls back (spent case ejects) → 3. pushes forward (fresh round chambers) → 4. handle down, *click* → 5. re-acquire through scope. ~2.5 s; **quickscope** = pre-aim at chest level, tap ADS, fire the instant the scope overlay renders, then slide away | Bolt as club (weak), scope-glare warning when aiming |
| DMR (SKS-type) | Like AR, slower cadence | Single aimed shots, moderate flash | Medium kick, scope sway settles between shots | Box mag swap like AR, ~2.0 s | — |
| SMG (Vector-type) | Held low and close, both hands tight, elbows in | Very fast cyclic fire, small flash, shells spray | Fast small shake, big spread growth | Mag swap fast (~1.6 s), left hand pulls mag, slaps new one in | Pistol-whip style butt strike |
| Shotgun (pump) | Two hands wide apart, fore-end hand forward | Big flash + smoke puff, pellets spread | Massive single kick, body rocks | 1. Pump back (shell ejects) → 2. pump forward (chamber) — **between every shot** → reload: shells fed one by one into the tube, thumb pushes each shell in, ~0.8 s per shell | Butt-strike; pump-rack as an intimidation flourish |
| LMG (M249-type) | Braced/prone on bipod, or hip-carried while moving | Sustained fire, belt feeds, barrel heats (glow at long bursts) | Heavy sustained climb, needs bipod or prone to control | Belt/box swap: open feed tray, remove belt, seat new box, close tray, charge handle — ~5 s, the longest reload in the game | — |
| Pistol | One hand extended, or two-hand grip when aiming | Small flash, slide cycles back | Sharp small snap of the wrist | 1. Thumb hits mag release → 2. mag drops free → 3. fresh mag inserted, palm slap → 4. slide racked with left hand over the top (fingers pinch the rear serrations) → ~1.5 s | Pistol whip: backhand with the slide |
| Rocket launcher | Shouldered, body sideways, left hand on front grip | Backblast cone behind shooter, rocket streaks away with smoke trail | Whole body shudders, dust kicked up behind | 1. Tube lowered → 2. old tube discarded / new rocket loaded from the rear → 3. shouldered again, sight flipped up → ~4 s | — |
| Grenade (frag) | Pin in right hand, lever held down by fingers | — | — | **Throw:** 1. right hand pulls pin with left-hand fingers (ring visibly pulled) → 2. arm winds back (cooking: fingers clamp the spoon) → 3. overhand throw, arm follows through, spoon flies off → 4. hand returns to weapon. Underhand = short soft toss; roll = low release along the ground | — |
| Knife | Hammer grip (blade up) or ice-pick grip (blade down) | — | — | — | See §3.2: slash / backhand / thrust / overhead stab / throw (arm snap, knife spins) |
| Pan / melee | One hand on handle | — | — | — | Flat smack, backhand smack, block pose on the back |

### 5.1 Locomotion — how legs and feet move (per weapon state)
- **Rifle run:** weapon held across the chest (muzzle up-right), arms locked to the gun, legs in a full sprint cycle, slight forward lean; support hand never leaves the handguard.
- **Rifle walk/aim:** slow strafe steps, knees bent, feet planted on each step (no sliding), upper body aims independently of leg direction (aim offsets: turn-in-place loops left/right 90°).
- **Crouch walk:** low centre of gravity, knees bent, weapon still aimed; crouch-to-prone transition rolls the body forward.
- **Prone:** elbows on the ground, legs extended behind, crawl = elbows + knees pulling the body forward; bipod deploys automatically when prone with an LMG/sniper.
- **Jump / fall:** legs tuck on take-off, extend on landing with a crouch-dip and dust puff; parachute = legs dangle, arms on risers, steering by pulling left/right riser.
- **Climb:** hands reach up to the next grip, feet find the next foothold, body pulls up — hands and feet must *touch* the rock (no floating).
- **Swim:** weapon held above water in one hand, other arm strokes; legs kick.
- **Hurt / death:** hit reaction from the shot direction (flinch, stumble), knockback on explosions, death fall in the direction of the force (forward/back/left/right variants).

### 5.2 Finger animation (the detail the user asked for most)
- **Trigger finger:** index finger curls to pull the trigger on every shot, returns to the frame (resting on the receiver) when not firing.
- **Reload fingers:** thumb hits the mag release; index + middle fingers guide the fresh mag; palm slaps it home; fingers pinch the charging handle / slide serrations.
- **Grip fingers:** all four fingers wrap the pistol grip / handguard, thumb on the opposite side; on a foregrip the thumb points forward along the handguard.
- **Throw fingers:** fingers clamp the grenade spoon until release, then spread open as the grenade leaves.
- **Climb fingers:** fingers curl around the grip point, then release and reach for the next one.
- **Implementation:** the Blender rig needs **full hand bones** (each finger: 3 joints + thumb 2 joints). Mixamo's standard rig has 65 bones including full hands; the Survival Animation Pack notes "fingers are animated in every clip". Godot 4.7.2 BoneMap can retarget Mixamo rigs — verify per character.

---

## 6. Full-body animation checklist

### 6.1 Face — head, eyes, mouth (blend shapes + bones)
- **Method:** hybrid rig — bone-based rig (jaw, eyelid, brow bones) for cheap real-time work + **blend shapes / shape keys** (Blender calls them shape keys) for exact expressions; organise them around **FACS** (Facial Action Coding System: 44 Action Units; ARKit's 52-shape set is the de-facto standard). AU6+AU12 = smile; AU1+AU4 = worry; AU5 = wide eyes.
- **Head:** turns left/right to look at sounds, enemies, teammates; nods/shakes for yes/no; tilts when listening; looks down at the weapon during reload.
- **Eyes:** look-at targeting (eyes lead the head by ~0.2 s), blinking every 2–6 s (fast double-blink when surprised), squint when aiming into the sun, wide when hurt.
- **Mouth:** opens for callouts ("Enemy spotted!", "Reloading!", "Cover me!"), lip-sync visemes for voice lines (Cyberpunk 2077 used JALI audio-driven lip sync; L.A. Noire used 32-camera MotionScan — both are references, not targets for a mobile game; use a small viseme set: A/E/I/O/U + closed M).
- **Micro-expressions:** brow raise on spotting an enemy, jaw clench when hurt, cheek raise on a smile — staggered, never all at once.
- **Tiers:** hero/close-up characters get full FACS; in-match third-person characters get the cheap set (head look-at + blink + 4 mouth shapes + 3 expressions).

### 6.2 Hair
- **Technique (mobile-safe):** hair as **bone chains** (each lock = a chain of 3–5 bones with spring/damping) + a vertex-shader sway for wind. This is the Godot-feasible version of AMD's **TressFX** (Tomb Raider, 2013): TressFX treats each strand as a chain with dozens of links, simulated on the GPU with gravity, wind, head movement, collision with the head/body, and a gradual pull back to the hairstyle's rest shape. On a phone we do the same idea at 1/10th the strand count: chains of bones, not per-strand simulation.
- **Movement:** hair swings with running, whips on a jump landing, streams back in wind, hangs when the head tilts down.
- **Wet hair:** clumps together, hangs straighter and darker, drips (small particle drips for ~10 s after leaving water).
- **Dry hair:** returns to volume gradually in sun/heat (~30–60 s), lighter colour, more bounce.
- **Sandy/dusty hair:** dusty tint, stiffer movement, visible dust particles when shaking the head.

### 6.3 Cloth (see also §7)
- **Technique:** bone-chain sway for loose parts (coat tails, scarves, sleeves) + vertex-shader wind ripple for the rest. True soft-body (APEX Cloth) is a PC/console solver — not a phone target; say so in the README.

---

## 7. Hair & cloth — wet / dry / sand states

**Reference game: Red Dead Redemption 2** (the benchmark for this system — Rockstar's RAGE engine):
- Clothes get wet **up to the level the character enters the water** (waist-deep = wet to the waist); blood on clothing dries, mud pales as it dries, snow on clothing melts near a fire.
- Weapons get dirty/wet and can jam; hats can be knocked off in a fight and appear on the minimap as a lost item.
- Hair/beard grow in real time; mud sticks to anything that touches it; footprints differ by shoe and ground.
- Rain collects on hat brims and drips off.
- **Technique underneath:** a per-character **wetness value 0–1** (and a **dirt/mud value 0–1**, **blood value**, **snow value**) driving shader uniforms: wet = darker albedo + higher specular (sharp reflections on the wet film) + lower roughness; dry = normal. The values rise on contact (water depth, mud ground, blood hit) and fall over time in sun/heat or near a fire. Water effects in games are built from three layers — surface mesh + shader, body (depth colour, caustics), particles (splash, foam, mist) — and wet surfaces look darker because the water film traps light that rough fabric would scatter.

**Desert Storm state spec (buildable on a phone):**

| State | Trigger | Visual | Drying / recovery |
|---|---|---|---|
| Wet 0→1 | Entering water (depth = wet height), rain | Cloth darkens, specular up, hair clumps + hangs, drip particles, footprints become wet prints | Dries in sun/heat over ~45 s (faster when sprinting / near fire); wetness value decays linearly |
| Sandy / dusty 0→1 | Falling in sand, crawling, explosion nearby, sandstorm | Cloth + hair + skin take a sand tint, movement stiffer, dust puffs on movement | Brushed off by shaking (animation) or by entering water; decays slowly on its own |
| Muddy 0→1 | Swamp ground, rain + dirt | Dark brown tint on lower body/boots, heavier footstep sounds | Washed off in water |
| Bloody | Taking a hit | Blood decal on clothing at the hit point, darkens as it dries | Persists for the match (or until healed + washed) |
| Snow (Ember Coast nights) | Cold zones | White dusting on shoulders/helmet, melts near fire | Melts over ~30 s in heat |

**Helmet rule (user's request):** helmets are separate items — a hard hit can knock the helmet off; it falls to the ground as a pickup with a bounce + dust puff, and appears on the minimap as a lost item (RDR2 does exactly this with hats).

---

## 8. Free / licensed animation & model sources for the Blender → Godot pipeline

| Source | What it gives | Licence | Notes for Desert Storm |
|---|---|---|---|
| **Mixamo (Adobe)** | 1000s of free mocap animations + characters; rifle/pistol/knife/grenade packs, 8-way locomotion, reloads | Adobe Mixamo terms (royalty-free for games) | Standard 65-bone rig with full hands; Godot 4.7.2 BoneMap retargets it — verify per character. Do **not** re-upload Mixamo's own characters as "ours" — use the motions on our own Blender models. |
| **Quaternius — Universal Animation Library 1 & 2** | Third-person pistol/rifle idle/aim, unarmed + crouch locomotion, kneel, hit reactions, grenade throw, plant, knockback | **CC0 1.0** | The safest licence in this list. Use freely, no credit required. |
| **Cosindra — free UE5 melee pack** | 67 sword/melee motions (slash, stab, combo, dagger stab, knife throw, overhead strike) as FBX / **GLB for Blender and Godot** / BVH | Free tier (best take free, check per-motion terms) | GLB delivery fits our pipeline directly. |
| **Hadukis — Survival Animation Pack** | 138 Mixamo-ready clips: locomotion, rifle/pistol/shotgun aim, knife/machete/bat, crawling, digging, lockpicking, deaths, zombie sets; **fingers animated in every clip** | Paid pack (check current price/terms) | Includes .blend source with every clip as an Action + NLA track; tested in Godot. The digging/crawling clips map directly to the bury/dig systems. |
| **Limes730 — PSX Animation Library Vol.1** | 252 clips (locomotion 60, melee 40, ranged 40, horror, everyday, monster) with **Godot 4 AnimationLibrary + BoneMap**, FBX/GLB | Commercial use allowed, no credit required; do not resell the animations | Free 30-clip edition; full ~$5. Godot 4.7.2 tested. |
| **DJMaesen / @bumstrum (Sketchfab)** | Animated first-person arms: pistol, rifle, knife, grenade-throw arms | **CC BY 4.0** (credit required) | Good for first-person view-model reference; credit the author in README/ASSETS.md. |
| **Poly Pizza (Pichuliru)** | CC0 grenade models: frag, flashbang, smoke, incendiary | **CC0 1.0** | Models only — use as *shape reference* for our own Blender grenades, or directly with credit. |
| **3dmodelscc0 — Free CC0 Guns & Explosives Pack (itch.io)** | Shotgun, SMGs, pistols, C4, explosive/flash/smoke grenades | **CC0 1.0** | Same rule: shape reference or direct use with a licence note. |
| **Mocap Online — RIFLE Basic pack** | 123+ rifle mocap animations, 88 anims + 13 aim offsets + 7 split jumps; rifle attaches to the RightHandMiddle1 finger bone | Paid (Unity Asset Store) | The finger-bone attachment note is the key technical detail: attach the weapon to a finger bone, not a hand bone, so the grip stays correct through the animation. |

**Pipeline (Blender 4.0.2 → Godot 4.7.2):** Blender rig (Mixamo-compatible bone names) → animate in Blender (shape keys for face, bone chains for hair/cloth) → export `.glb` with animations → import into Godot → retarget via BoneMap if needed → AnimationLibrary per weapon family. **Never** import another game's ripped animations or models.

---

## 9. Video references (YouTube — watch, do not copy)

| # | Video | What to study | Timestamps / notes |
|---|---|---|---|
| 1 | **Call of Duty: Modern Warfare 4 — All Weapon Reload Animations** | Every weapon family reload, back to back | https://www.youtube.com/watch?v=0vctL0iO15k — Pistols 00:00, SMGs 01:12, ARs 02:39, Snipers 05:28, LMGs 07:04, Shotguns 08:43, Launchers 09:35 |
| 2 | **MW4 — All Weapon Reload Animations in Slow Motion** | Slow motion = the finger work is visible frame by frame | https://www.youtube.com/watch?v=QYVW-ulfxTU — same order, ~19 min; study the mag-release thumb and the charging-handle pinch |
| 3 | **MW4 — All 33 Weapons Inspect & Reload Animations (4K)** | Inspect animations (character turns the weapon, checks it) | https://www.youtube.com/watch?v=TOw8ZNKsPeI — 0:00 Axion … 4:50 Astaroth .57 (sniper), 7:00 Rezi 12 (shotgun), 9:00 JOKR (launcher) |
| 4 | **Hyper (Ranon Sarono) — "The Whizzbanger"** | Comedy reload as personality; weight and feel over realism | https://www.youtube.com/embed/hycrDNiugA0 — 3.7M views; also "Tar21 Reload" (16.9M views) and "Revolver Reload" (31.4M views) on the same channel |
| 5 | **GameSpot Loadout — "How Games Get Reloads Right" (feat. Hyper, Kommander Karl & Jeditobiwan)** | Royal Armouries firearms expert + Hyper on why reloads feel right; weight transfer, finger work, mocap with a heavy prop gun (Witchfire method) | https://www.gamespot.com/videos/how-games-get-reloads-right-feat-hyper-kommander-karl-jeditobiwan-loadout/2300-6463376/ |
| 6 | **Call of Duty: Modern Warfare (2019) — All Weapon Reload Animations (22 min)** | The classic set; empty vs tactical reloads | https://www.youtube.com/watch?v=PcP428lR0XA |
| 7 | **Star Citizen Live: Animation Vocation (Steve Bender)** | First-person hands, takedowns, why reloads must be "cheated" into view, facial animation, mocap vs performance capture | https://starfarer.space/episode/ZQfDQpNVxjc |
| 8 | **Halo: Reach assassination reels** (search "Halo Reach all assassinations") | 40+ assassination animations; one animation per hit location / height situation | Halopedia reference: https://www.halopedia.org/index.php?title=Assassination |

---

## 10. Reference image URLs (public — look, do not download into the game)

| Subject | URL | Source page |
|---|---|---|
| Rifle with mounted telescopic sight, close-up | https://mysticalraven.com/wp-content/uploads/2023/12/12042023_part01_02.jpg | https://mysticalraven.com/author/mayukh-saha/page/5 |
| Sniper rifle scope, orange-tinted objective lens | https://www.wideopenspaces.com/wp-content/uploads/sites/3/2015/08/bigstock-Sniper-rifle-scope-22787462.jpg?w=900 | https://www.wideopenspaces.com/guns-com-summer/ |
| Tactical knives collection (fixed blades) | https://static.tildacdn.com/stor3964-3336-4136-a536-386139356630/19219c52d0ec93b65dc07d95303c9f8a.png | https://zaslontactical.ru/survival/tproduct/1893150841-717634664812-takticheskii-nozh-s-kompasom |
| Fixed-blade tactical knife + Kydex sheath on MOLLE webbing | https://i.pinimg.com/736x/d5/1a/b5/d51ab57aa49c707aec00e5c8ef290798.jpg | https://www.anesis-suites.com/hx-outdoors-tactical-knives-7cr17mov-blade-full-tang-camping-hunting-knives-survival-tourist-knife-hiking-edc-tool-dropshipping-532911.html |
| Frag grenade 3D render (black textured body, spoon + pin) | https://assetstorev1-prd-cdn.unity3d.com/key-image/5a2f0d62-0f7c-4c9f-86b2-a7cd468aeeda.jpg?v=1 | https://assetstore.unity.com/packages/3d/props/weapons/frag-grenade-pbr-64385 |
| PUBG frag grenade (game icon) | https://pubgresource.com/img/weapons/throwable/frag-grenade.webp | https://pubgresource.com/weapons/throwables |

---

## 11. Build order for the animation team (acceptance checklist)

1. **Rig first:** one Blender humanoid rig (Mixamo bone names, full finger bones, face bones + shape keys, hair bone chains) used by every character — soldiers, bots, civilians.
2. **Locomotion set:** idle / walk / run / sprint / crouch-walk / prone-crawl / jump / land / swim / climb, per weapon state (rifle / pistol / knife / unarmed / grenade).
3. **Per-weapon sets from §5:** fire + recoil + reload + draw/holster + inspect, one family at a time (AR → sniper → SMG → shotgun → LMG → pistol → launcher → grenade → knife).
4. **Gunsmith (§4):** attachment slots + the scope-on-sniper attach animation + stat bars.
5. **Face (§6.1):** look-at + blink + 4 mouth shapes + 3 expressions on every character; full FACS only on hero/menu characters.
6. **Hair/cloth + states (§6.2–6.3, §7):** bone-chain sway + wet/dry/sand shader states + helmet knock-off.
7. **Melee (§3):** knife slash/stab/throw + assassination set (from behind).
8. **Verification:** every clip plays on the Godot mannequin without foot sliding, hand detachment, or weapon float; fingers visibly work the trigger/mag in the reload clips; headless import of the `.glb` files succeeds; README lists which clips are mocap-retargeted, which are hand-keyed, and which are approximated (cloth/hair) — never claim a system that is not in the build.

## Sources
- PUBG Mobile attachments: https://manabuy.com/blog/pubg-mobile/pubg-mobile-attachments-guide ; https://217g.com/en/guides/pubg-mobile-best-weapon-attachments-guide ; https://buffbuff.com/blog/pubg-mobile-attachment ; https://gurugamer.com/mobile-games/pubg-mobile-attachments-guide-10227
- COD Mobile Gunsmith: https://www.gamespot.com/articles/call-of-duty-mobile-how-to-use-the-gunsmith/1100-6497253/?ftag=CAD-01-10abi2f/ ; https://www.androidcentral.com/how-upgrade-weapons-call-duty-mobile ; https://thegunzone.com/how-to-use-gunsmith-in-cod-mobile/ ; sniper guide: https://www.aayyy.com/call-of-duty-mobile/duty-sniper-1v1-quickscope-guide/
- Reload animation craft: https://notesread.com/how-to-make-a-pleasant-recharge-in-games/ ; https://starfarer.space/episode/ZQfDQpNVxjc
- Grenades: https://gamertagmythras.com/blog/pubg-battlegrounds/pubg-throwables-utility-guide ; https://Redgame.net/en/guides/arena-breakout-granaty-i-kontry ; https://www.gamecat.it.com/articles/cs2-ultimate-grenade-guide ; C4: https://callofduty.fandom.com/wiki/C4 ; Claymore: https://www.imfdb.org/wiki/M18_Claymore
- Melee: https://www.bluestacks.com/blog/game-guides/pubg-mobile-international-version/pm-melee-weapons-guide-en.html ; https://www.pocketgamer.com/pubg-mobile/pubg-mobile-cheats-and-tips-full-list-of-every-weapon/ ; assassinations: https://www.halopedia.org/index.php?title=Assassination ; free melee motions: https://cosindra.ai/motionsmith/free-animations/swords-melee-weapons
- Facial animation: https://mocaponline.com/blogs/mocap-news/facial-animation-games-guide ; https://kreonit.com/services/facial-expression-animations/ ; https://cada-edu.com/guides/facial-animation-for-games-expressions-lip-sync-and-visemes ; https://animost.com/tutorials/3d-facial-animation-techniques/
- Hair/cloth + wet/dry: https://www.foxngame.com/en/amp/content/game-details-that-will-make-you-say-red-dead-redemption-2-is-no-more ; https://www.prosyscom.tech/gaming-news/79-amazing-little-details-in-red-dead-redemption-2-gaming-news/ ; https://gamerant.com/red-dead-redemption-2-detail-hats-rain-water-gathering-image/ ; TressFX: https://www.tomshardware.com/news/amd-apu-directcompute-bill-bilodeau-tressfx,25112.html ; water VFX principles: https://drmax.artstation.com/blog/1Zrje/creating-water-effects-principles-not-a-tutorial
- Free animation sources: https://mdf.lac.md/credits ; https://hadukis.itch.io/survival-animation-pack ; https://limes730.itch.io/easy-recycled-scroll ; https://assetstore.unity.com/packages/3d/animations/rifle-basic-mocap-animation-pack-26676
