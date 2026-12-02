# Rig Specification — Desert Storm characters (AN3)

**Author:** Animation Specialist AN3 · **Date:** 2026-12-02 · **Status:** definitive spec for the Blender models specialist (A3). A3 builds the Blender rigs to this document; the rigs do **not** exist yet.

**Purpose.** Every character rig (fighter Falcon / Viper / Titan + civilian man / woman / elder) must carry the bones below so that finger animation, face animation, gait, hair and cloth states are **real, bone-driven animation** — not faked by moving the whole body or the whole mesh. The runtime code (`scripts/rig_animator.gd`, `scripts/face_anim.gd`, `scripts/wet_dirt.gd`) looks bones up **by these exact names** and skips any bone that is missing (never crashes), so a rig with fewer bones still runs — but it only animates fully when every bone here exists.

**Original work only.** These rigs and all animation on them are original. No PUBG / Free Fire / Call of Duty / Battlefield rigs, skeletons or animation clips are copied or referenced. The claimed "Meta license" is unverified and is **not** authorisation to copy anything.

## 0. Global rules

| Rule | Detail |
|---|---|
| Units / origin | 1 unit = 1 metre. Origin at ground centre, under the character. Character faces **+Z** in the GLB (Godot forward is −Z at runtime; `model_loader.gd` contract already states characters face +Z — keep that). |
| Bone type | Real Blender armature bones, exported in the `.glb`. Do **not** use Empty nodes as substitutes for finger / face / hair bones — the runtime drives bone transforms, and Empties cannot be skinned. |
| Naming | Exact names below, case-sensitive. Sides use `_L` / `_R` suffixes (character's left / right). No extra prefixes, no `.001` duplicates. |
| Rest pose | T-pose or A-pose, arms slightly down (≈ 10° from vertical), fingers straight, head level, feet flat on the ground plane (y = 0). |
| Scale | Bones are uniform scale 1 in rest pose. Never bake non-uniform bone scale. |
| Variants | Falcon (1.95 m), Viper (1.80 m), Titan (1.75 m, wider) share the **same bone names and hierarchy**; only bone lengths / proportions differ. Civilians share the same names too. |
| Skinning | Every mesh vertex is weighted to at least one bone. Finger segments, jaw, eyes and hair bones must actually deform their mesh — a bone with no weights does nothing. |
| Performance | One armature per character. Bone count ≈ 75–80 per rig (see §5). This is cheap on a mid-range phone; the cost is in the mesh, not the bones. |

## 1. Core hierarchy

```
root                  # ground-level root, moves with the character (NOT the hips)
└── hips              # pelvis; all locomotion dip / crouch / prone offsets go here
    ├── spine_1       # lower spine
    │   └── spine_2   # upper spine
    │       └── chest
    │           ├── neck
    │           │   └── head
    │           │       ├── jaw
    │           │       ├── eye_L
    │           │       ├── eye_R
    │           │       ├── hair_1 … hair_5   (see §4)
    │           │       └── (head mesh, helmet / cap / headband as children of head)
    │           ├── shoulder_L ── upper_arm_L ── forearm_L ── hand_L ── fingers_L (see §2)
    │           └── shoulder_R ── upper_arm_R ── forearm_R ── hand_R ── fingers_R
    ├── thigh_L ── shin_L ── foot_L ── toes_L
    └── thigh_R ── shin_R ── foot_R ── toes_R
```

Notes:

- `root` stays at ground level: the runtime never rotates `root` for poses; it translates `hips` (crouch dip, landing dip, prone drop, breathing) and rotates `spine_1/2` + `chest` (lean, twist, aim).
- `hips` is the **only** bone the runtime translates vertically for locomotion poses. Everything else is rotation-only, so foot placement stays predictable.
- `neck` + `head` are driven by `face_anim.gd` (head turns); `eye_L/R` and `jaw` are driven by `face_anim.gd` only.
- The gun is **not** a bone: the weapon mesh is parented to the `GunMount` Empty at runtime (`model_loader.get_gun_mount()`), exactly as today. The hands are posed *onto* the gun by `rig_animator.gd`.

## 2. Finger bones — per hand (the part that makes finger animation real)

Each hand has **14 finger bones**: thumb 2 segments, index / middle / ring / pinky 3 segments each.

| Finger | Bones (left hand shown; right hand identical with `_R`) |
|---|---|
| Thumb | `finger_thumb_L_1`, `finger_thumb_L_2` |
| Index | `finger_index_L_1`, `finger_index_L_2`, `finger_index_L_3` |
| Middle | `finger_middle_L_1`, `finger_middle_L_2`, `finger_middle_L_3` |
| Ring | `finger_ring_L_1`, `finger_ring_L_2`, `finger_ring_L_3` |
| Pinky | `finger_pinky_L_1`, `finger_pinky_L_2`, `finger_pinky_L_3` |

Full list (28 bones, both hands):

```
finger_thumb_L_1,  finger_thumb_L_2
finger_index_L_1,  finger_index_L_2,  finger_index_L_3
finger_middle_L_1, finger_middle_L_2, finger_middle_L_3
finger_ring_L_1,   finger_ring_L_2,   finger_ring_L_3
finger_pinky_L_1,  finger_pinky_L_2,  finger_pinky_L_3
finger_thumb_R_1,  finger_thumb_R_2
finger_index_R_1,  finger_index_R_2,  finger_index_R_3
finger_middle_R_1, finger_middle_R_2, finger_middle_R_3
finger_ring_R_1,   finger_ring_R_2,   finger_ring_R_3
finger_pinky_R_1,  finger_pinky_R_2,  finger_pinky_R_3
```

Parenting: `finger_*_L_1` bones are children of `hand_L`; `_2` is the child of `_1`; `_3` is the child of `_2`. Same on the right. Each segment bone sits at the knuckle / joint it rotates around, with its +Y axis along the finger (Blender bone convention: bone +Y points from base to tip).

What the runtime does with them (`rig_animator.gd`):

- **Grip:** all fingers curl onto the weapon grip (curl ≈ 0.55 / 0.75 / 0.55 rad across segments 1/2/3). The left hand curls onto the foregrip when aiming.
- **Trigger finger:** the right `finger_index_R` stays extended along the receiver while aiming (curl ≈ 0.1), then **pulls** on fire (curl pulse 0.1 → 0.55 → 0.1 in ≈ 0.08 s, driven by `RigAnimator.on_fire()`). This is a real finger movement, not a whole-hand bob.
- **Reload:** fingers open (curl → 0.05) to release the magazine, close (curl → 0.9) to seat the new one — keyed to reload progress, see `rig_animator.gd` § reload phases.
- **Throw / climb / drive:** open hand for a grenade throw, spread fingers on a climb reach, curled grip on the steering wheel.
- **Civilians:** same bones; civilians use them for idle / wave / carry / escort gestures (no trigger finger — civilians never hold weapons).

## 3. Arms, legs, face

| Group | Bones |
|---|---|
| Arms (per side) | `shoulder_L/R` (clavicle — small shrug / aim raise), `upper_arm_L/R`, `forearm_L/R`, `hand_L/R` |
| Legs (per side) | `thigh_L/R`, `shin_L/R`, `foot_L/R`, `toes_L/R` |
| Face | `neck`, `head`, `jaw`, `eye_L`, `eye_R` |

- `shoulder_*` is the clavicle: a small bone at the top of the chest. If the Blender rig uses a single `shoulder` chain without clavicles, add them — the aim pose raises the arms partly through the clavicle so the shoulder does not clip the chest.
- `foot_*` pivots at the ankle; `toes_*` pivots at the ball of the foot (toe-off in the gait cycle, crouch/prone foot drag).
- `jaw` pivots at the chin hinge; opening is rotation about the local X axis. `eye_L/R` are small bones at the centre of each eyeball; looking is rotation about local X (up/down) and Y (left/right).
- The current primitive characters (`player.gd` `ArmL/ArmR/LegL/LegR` pivots, `EyeL/EyeR` meshes) are **placeholders** with the same *roles* but not the same names — do not confuse them with this spec. When the GLB rigs land, `rig_animator.gd` drives the bones here and the primitive pivots are retired for that character.

## 4. Hair bones

```
hair_1, hair_2, hair_3, hair_4, hair_5
```

- Children of `head`, chained tip-ward: `hair_1` at the crown, each next bone further toward the back / tip of the hair (or beard-adjacent for Titan — Titan's beard is skinned to `jaw` + `hair_5`, not to a separate bone).
- Count: 3 bones minimum for short hair / helmeted variants (Falcon headband, Viper cap — hair barely visible, 3 bones is enough), 5 for longer hair. **Always name them `hair_1` … `hair_5`** and omit the tail bones you do not need — the runtime skips missing bones, so a 3-bone rig just leaves `hair_4/5` absent.
- Driven by `rig_animator.gd`: sway from wind + running speed (travelling wave down the chain), plus a wet/dirt weight from `wet_dirt.gd` (wet hair hangs heavier — less sway amplitude, more downward droop).

## 5. Complete bone list (count check)

| Group | Count |
|---|---|
| Core: root, hips, spine_1, spine_2, chest, neck, head, jaw, eye_L, eye_R | 10 |
| Arms: shoulder, upper_arm, forearm, hand × 2 sides | 8 |
| Fingers: 14 × 2 hands | 28 |
| Legs: thigh, shin, foot, toes × 2 sides | 8 |
| Hair: hair_1 … hair_5 | 5 |
| **Total per rig** | **59** |

(59, not 75–80 — the §0 estimate above was conservative; 59 is the exact count. Do not add extra bones without telling AN3 — the runtime looks bones up by name, so extras are harmless but must be named so they are never confused with these.)

## 6. Which system drives which bones

| System | Bones it writes | Never writes |
|---|---|---|
| `rig_animator.gd` (locomotion / combat) | `hips` (Y offset), `spine_1`, `spine_2`, `chest`, `shoulder_*`, `upper_arm_*`, `forearm_*`, `hand_*`, all `finger_*`, `thigh_*`, `shin_*`, `foot_*`, `toes_*`, `hair_*` | `neck`, `head`, `jaw`, `eye_*` |
| `face_anim.gd` (look / shout / blink) | `neck`, `head`, `jaw`, `eye_L`, `eye_R` | everything below the neck |
| `wet_dirt.gd` (wet / dirt states) | No bones directly — it writes **material parameters** on the skinned meshes, and modulates the hair-sway amplitude / droop that `rig_animator.gd` applies to `hair_*` | bone transforms (it never rotates a bone itself) |
| `player.gd` / `bot.gd` (existing, untouched) | Whole-character transform, camera, gun mesh, capsule — they must **not** rotate these bones | bone rotations (that is the animators' job) |

Ownership rule: **one writer per bone.** If a future system needs a bone another system owns, it goes through that system's public function (e.g. `RigAnimator.on_fire()`), never by writing the bone directly.

## 7. Material parameters the character materials need (for `wet_dirt.gd`)

Every skinned character material must be a `StandardMaterial3D` (or a shader with the same parameters) exposing, per material:

| Parameter | Dry value | Wet value (wetness = 1) | Dirty value (dirt = 1) |
|---|---|---|---|
| `albedo_color` (base, per part — shirt / pants / skin / hair) | authored colour | darkened × 0.55 (cloth) / × 0.75 (skin, hair) | tinted toward sand `Color(0.76, 0.66, 0.45)` by 0.6 |
| `roughness` | 0.85 (cloth), 0.6 (skin) | +0.10 (wet cloth looks heavier / slightly glossier — approximated, not a real water film) | +0.05 |
| `metallic` | 0.0 | 0.0 (unchanged) | 0.0 (unchanged) |

Implementation: `wet_dirt.gd` duplicates each character material once at setup (`setup()` stores the authored base colour), then writes the darkened / tinted colour every frame from the current `wetness` / `dirt` values. It never edits the shared `.glb` material resource, so two characters never leak state into each other. Exact parameter names are in `scripts/wet_dirt.gd` (`WET_DARKEN_CLOTH`, `WET_DARKEN_SKIN`, `DIRT_TINT`, …).

## 8. Acceptance checklist for A3 (Blender)

- [ ] All 59 bones present with the exact names in §5, in the hierarchy of §1.
- [ ] Finger segments chained `_1 → _2 → _3` under each `hand_*`; thumb has 2 segments.
- [ ] `jaw`, `eye_L`, `eye_R` deform the face mesh (open the jaw in Blender and confirm the chin moves; rotate an eye bone and confirm the eyeball turns, not the whole head).
- [ ] `hair_1 … hair_5` chained under `head` and weighted to the hair mesh.
- [ ] Rest pose is T/A-pose, feet at y = 0, character faces +Z.
- [ ] GLB loads via `ModelLoader.load_character("viper")` / `load_civilian("man")` and `ModelLoader.find_node(root, "finger_index_R_2")` returns a bone (verify with the AN3 headless test — see `tests/test_anim_an3.gd`).
- [ ] Same bone names on fighter variants and civilians.
- [ ] No copied rigs / animations from any commercial game (original work only).

## 9. What is procedural vs keyframed

All animation in this system is **procedural at runtime** (computed from the character's state every frame by `rig_animator.gd` / `face_anim.gd`) — there are **no imported animation clips** and no keyframed `.glb` animations. The gait cycle, finger curls, reload phases, head turns and hair sway are all functions of speed, weapon, reload progress, aim target and wind. This is deliberate: procedural animation cannot be a copy of another game's clips, it costs no animation-clip memory on the phone, and it blends continuously between states (walk → sprint → crouch → prone) instead of snapping between clips. If keyframed clips are ever added later, they must be authored originally in Blender for this rig and must use these same bone names.
