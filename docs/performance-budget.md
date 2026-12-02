# Performance Budget — Desert Storm (PERF1)

**Owner:** PERF1 (Performance Engine) · **Date:** 2026-12-02 · **Godot 4.7.2**
**Code:** `scripts/perf_budget.gd` (budgets + measurement API),
`scripts/prop_instancing.gd` (MultiMesh conversion),
`scripts/dynamic_resolution.gd` (FPS-driven resolution scaling).
**Test:** `tests/perf_test.gd` — **129/129 checks PASS, exit 0, 0 script errors**
(2026-12-02, headless).
**Status:** engine complete and verified headless. NOT wired into the
game yet — the two call sites (§6, §8) belong to INT2 (`map.gd`) and
to `world.gd`; PERF1 is forbidden to edit those files. No phone FPS
numbers exist anywhere in this document: no phone test ran.

Sources for the numbers: R6 `mega-engine-systems.md` §5.1 (field-guide
budgets) and §5.4 (profile on the device), R2 `mega-world-terrain.md`
§9–10 (chunked MultiMesh, <10 vegetation draw calls, <150k tris).
Tier fps / draw-distance / density values are READ from
`scripts/settings.gd` (INT4 owns them), never re-declared here.

---

## §0 — Inherited-file verdicts (previous PERF1's three files)

All three existed on disk, unverified. Verified headless 2026-12-02
(`--import` + `tests/perf_test.gd`).

| file | verdict | what verification found |
|---|---|---|
| `scripts/perf_budget.gd` | **FIX** (1 bug) + keep | Budget table, `measure_scene()`, `grade_measurement()` all correct and proven by 30+ checks. **Bug found:** `measure_texture_files()` called `Image.has_alpha()`, which does not exist in Godot 4.7 → script error. Fixed to `img.detect_alpha() != Image.ALPHA_NONE` (line ~233). Texture measurement now passes (13 files, 13.39 MB / 2.05 MB ETC2/ASTC). |
| `scripts/prop_instancing.gd` | **FIX** (1 wrong constant set) + keep | Merged-mesh builder, chunking, LOD bands, visibility ranges, shadow rules all correct and proven. **Bug found:** `old_style_cost()` assumed SphereMesh = 4,096 tris and CylinderMesh = 256 tris. Measured Godot 4.7.2 defaults: sphere **4,224** tris (12,672 indices), cylinder **768** tris (2,304 indices, 4 rings). The old code UNDERSTATED the old cost — the conversion saves more than first claimed. Fixed; header numbers corrected to the measured values. |
| `scripts/dynamic_resolution.gd` | **KEEP** (no change) | `Decider` step logic proven by 14 simulation checks: 5 s down-hold, 10 s up-hold, 3 s cooldown, margin band, no oscillation on flip-flopping FPS, floor/ceiling per tier. Node wrapper is a thin viewport driver; no bug found. |

Also fixed during verification (test-side, not game code):
`tests/perf_test.gd` (new) initially built scatter transforms with
`Transform3D.scaled()` on a positioned transform, which scales the
origin too and inflated the map spread (28 grass chunks instead of
≤ 16). Fixed to build `Transform3D(Basis(rot).scaled(s), pos)`.
Lesson recorded: never `scaled()` a transform that already has an
origin.

---

## §1 — Baseline (measured 2026-12-02, headless, `tests/perf_test.gd`)

`world.tscn` instantiated headless, measured after 5 frames with
`PerfBudget.measure_scene()`. Identical to the earlier probe
(`tests/_perf_probe.gd`, now deleted — its numbers live here).

| metric | value |
|---|---|
| Nodes (world scene total) | **2,791** (Phase 2 map-only baseline was 2,217) |
| MeshInstance3D | **1,935** |
| Unique mesh resources | **1,752** (nothing is shared — the smoking gun) |
| MultiMeshInstance3D | **0** |
| Estimated tris (whole-scene inventory) | **2,254,860** |
| Lights | 2 |
| Particles (GPU/CPU nodes) | 4 |
| StaticBody3D / CollisionShape3D | 205 / 222 |
| Memory static (headless VM process — informational, NOT phone RAM) | 158.0 MB |
| Draw calls / primitives in frame / texture mem / video mem | **UNMEASURED** (headless dummy renderer reads 0) |

### Tris by mesh class

| class | instances | tris | share |
|---|---|---|---|
| SphereMesh | 374 | 1,579,776 | 70.1% |
| CylinderMesh | 746 | 572,928 | 25.4% |
| ArrayMesh | 278 | 91,120 | 4.0% |
| BoxMesh | 534 | 6,408 | 0.3% |
| CapsuleMesh | 1 | 3,456 | 0.2% |
| PlaneMesh | 2 | 1,172 | 0.1% |

Reading: **95.5% of all tris are default-segment spheres and
cylinders** (Godot defaults: sphere 4,224 tris, cylinder 768 tris)
allocated fresh per prop by `map.gd`. That is the whole problem:
~906 prop mesh instances that should be ~57 draw calls (§5).

### Texture files on disk (measured, `PerfBudget.measure_texture_files()`)

13 files, 4,291,584 px total: **13.39 MB uncompressed,
2.05 MB as ETC2/ASTC** (0.5 byte/px, the format Android ships with
`textures/vram_compression/import_etc2_astc=true` in `project.godot`).
Largest single files: `menu_background.png` 1920×1080 RGB (5.93 MB
uncompressed / 1.04 MB ETC2), `logo.png` 1024² RGBA (4.00 / 0.50 MB),
4 ground textures 512² RGB (0.75 MB each / 0.13 MB ETC2 each).
Total texture VRAM is **1.6% of the Low tier's 128 MB budget** —
textures are not the bottleneck (§7).

### Post-restructure snapshot (INT2 rewrote `map.gd` during this session)

While this work ran, INT2 restructured `map.gd` (DesertTerrain
heightfield, own global MultiMesh vegetation, Kenney palms/rocks —
see §5). Re-measured 2026-12-02 ~21:35 EET with the same test:

| metric | pre-restructure (§1 above) | post-restructure |
|---|---|---|
| Nodes | 2,791 | **1,900** |
| MeshInstance3D | 1,935 | **1,171** |
| Unique mesh resources | 1,752 | **966** |
| MultiMeshInstance3D | 0 | **9 (665 instances)** |
| Estimated tris (inventory) | 2,254,860 | **516,288** |
| SphereMesh instances / tris | 374 / 1,579,776 | 48 / 202,752 |
| CylinderMesh instances / tris | 746 / 572,928 | 174 / 133,632 |
| ArrayMesh instances / tris | 278 / 91,120 | 388 / 168,570 |
| Lights / particles / static bodies | 2 / 4 / 205 | 2 / 4 / 195 |

INT2's rewrite alone cut scene inventory **4.4x** (2.25M → 516k tris)
before PERF1's module is wired anywhere. The §1 numbers remain the
baseline-to-beat for the ORIGINAL map; the post-restructure numbers
are the new baseline. Both are snapshots — `map.gd` is still being
edited by INT2, so re-run `tests/perf_test.gd` to refresh them.
The test's baseline checks are sanity ranges only (see its header),
so INT2's ongoing map work does not fail the harness.

### What headless CANNOT measure (do not claim these)

- Real draw calls, in-frame triangles, GPU frame time, phone FPS.
  Headless Godot runs the dummy renderer: `Performance`
  `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `RENDER_TOTAL_PRIMITIVES_IN_FRAME`,
  `RENDER_TEXTURE_MEM_USED`, `RENDER_VIDEO_MEM_USED` all read 0 by
  construction. `PerfBudget.is_headless_dummy_renderer()` detects this
  (adapter name `""`) and `grade_measurement()` reports those checks
  as **UNMEASURED**, never as 0 = PASS.
- `estimated_tris_total` is the WHOLE scene inventory, not in-frame
  tris. Frustum culling removes much of it at runtime and headless
  cannot tell how much. It is an upper bound: if inventory is under
  the in-frame budget the frame is safe; if over (as now), the scene
  needs culling/instancing work.
- Real draw calls / FPS are measurable ONLY on a device (Redmi 13C +
  editor profiler / Perfetto). The estimated visible prop draw calls
  in §5 (~57 typical) are an arithmetic estimate from instance counts,
  not a GPU reading.

---

## §2 — Budget table (per tier)

| tier | target fps | frame time | draw calls | tris in frame | texture mem | particles | dyn-res scale |
|---|---|---|---|---|---|---|---|
| **Low** (phone battery-saver) | 30 | 33.3 ms | 100 | 150,000 | 128 MB | 150 | 0.50 – 0.75 |
| **Medium** (phone default) | 60 | 16.7 ms | 120 | 250,000 | 192 MB | 300 | 0.60 – 1.00 |
| **High** (strong phone / low PC) | 120 | 8.3 ms | 200 | 500,000 | 256 MB | 500 | 0.70 – 1.00 |
| **Ultra** (PC only) | 144 | 6.9 ms | 400 | 1,500,000 | 512 MB | 1,000 | 0.80 – 1.00 |

Also: physics ≤ 64 active rigid bodies (R6 §5.1), total app RAM
~512 MB on a 4 GB phone. Draw-call target ~100 on mobile
Low/Medium is the R6 field-guide number; the R2 vegetation
sub-budget is <10 vegetation draw calls, <150k tris on screen.

### Agreement with INT4's tier system (`scripts/settings.gd`, read 2026-12-02)

`PerfBudget.budget_for()` derives fps / frame time / draw distance /
density from `SettingsManager` — no disagreement on any value INT4
owns:

| setting | Low | Medium | High | Ultra | source |
|---|---|---|---|---|---|
| `target_fps()` | 30 | 60 | 120 | 144 | `settings.gd` |
| `draw_distance_multiplier()` | 0.7 | 1.0 | 1.25 | 1.5 | `settings.gd` |
| `density_multiplier()` | 0.6 | 1.0 | 1.25 | 1.5 | `settings.gd` |
| static `scaling_3d_scale` | 0.75 | 1.0 | 1.0 | 1.0 | `settings.gd:apply_to_tree()` |

**Open item #1 for INT4b:** `PerfBudget.DR_MIN_SCALE["Low"] = 0.50`
goes BELOW `settings.gd`'s static Low scale of 0.75. That is
deliberate (dynamic resolution only ever scales DOWN from the tier
value, and 0.50 is the floor under heavy load), but INT4 must
confirm it or change the number in `perf_budget.gd` — PERF1 does
not edit `settings.gd`. If INT4 changes the static Low scale, the
DR max follows automatically (`DR_MAX_SCALE` equals the static
scale per tier).

---

## §3 — Measurement method (how to reproduce)

```bash
~/godot/godot --headless --path ~/workspace/battle-royale --import
~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/perf_test.gd
# exit 0 = harness PASS; prints [PERF_TEST] lines + BASELINE + GRADE tables
```

`PerfBudget.measure_scene(root)` walks the tree and counts nodes,
`MeshInstance3D` / `MultiMeshInstance3D`, unique mesh RIDs,
estimated tris from mesh surface arrays (index array when present,
else vertices), lights, particles, static bodies, collision shapes,
plus the `Performance` monitors (reported UNMEASURED headless).
`PerfBudget.grade_measurement(m, tier)` grades per tier: draw calls
UNMEASURED headless, tris as an inventory-vs-in-frame upper bound,
MultiMesh presence as PASS/FAIL.
`PerfBudget.measure_texture_files(paths)` sums file dimensions into
uncompressed + ETC2/ASTC estimates.
`PerfBudget.mesh_tris(mesh)` is the shared triangle estimator; it
is how the 4,224 / 768 default-primitive figures were established.


---

## §4 — MultiMesh conversion (`scripts/prop_instancing.gd`)

### Measured result (map.gd prop counts, `tests/perf_test.gd`)

| | old-style (`map.gd` today) | converted (MultiMesh) |
|---|---|---|
| Nodes (props only) | 1,072 | **228** (2 per chunk × kind) |
| Mesh instances | 906 | **0** (16 shared meshes: 8 kinds × 2 LOD) |
| Unique mesh resources | ~906 (one fresh primitive per part) | **16** |
| Resident tris (mesh inventory) | 1,739,520 | **2,680** |
| Rendered tris, all instances LOD0 | 1,739,520 | **100,528** (< Low 150k) |
| Rendered tris, all instances LOD1 | 1,739,520 | **61,992** (< Low 150k) |
| Estimated visible draw calls | ~906 (1 per instance) | **114 worst** / **~57 typical** |

Per-kind old → new (nodes / tris): tree_round 150 / 249,600 → 42
nodes / 264+152 tris; tree_pine 200 / 115,200 → 28 / 336+216;
tree_acacia 200 / 460,800 → 38 / 344+200; grass 240 / 184,320 → 56
/ 96+60; bush 80 / 337,920 → 36 / 120+80; boulder 72 / 304,128 →
38 / 168+80; cactus 64 / 36,864 → 26 / 240+192; reed 66 / 50,688
→ 40 / 72+60. Worst case = camera sees every chunk at once
(unreachable at ground level — LOD far ranges cull distant chunks);
typical = ~half the chunks, one band each. The node reduction is
~4.7x (2 nodes per chunk × kind is the floor of the chunked design);
the 10x+ wins are draw calls (~16x typical) and resident tris
(~650x).

### Design (implemented, verified headless)

- One shared vertex-coloured merged `ArrayMesh` per kind per LOD
  band (parts merged: trunk + canopy = one mesh; one white material
  for all kinds; per-instance tint via MultiMesh colours replaces
  `map.gd`'s 3–4 material variants per kind).
- Chunked: one `MultiMeshInstance3D` per 120 m chunk per kind per
  LOD band (map is 360×360 → max 16 chunks per kind). Never one
  global MultiMesh (R2 §9, Godot issue #76436).
- Two LOD bands per kind with visibility ranges, Fade Mode DISABLED
  on mobile (R2 §9): LOD0 near, LOD1 far, culled beyond the far
  band. Ranges scale with the tier's `draw_distance_multiplier()`
  (Medium: grass 40/100 m, trees 60/180 m, bush 50/120 m, boulder
  80/200 m, cactus 60/150 m, reed 40/90 m).
- Low segment counts: spheres 12×6 (LOD0) / 8×4 (LOD1), cylinders
  8–10 segments — vs Godot defaults 64×32 / 64.
- Shadows: grass/reeds never cast; far LOD bands never cast; LOD0
  trees/bushes/boulders/cacti cast.
- Colliders are NOT instanced (MultiMesh has no per-instance
  collision). Keep colliders exactly as `map.gd` builds them today
  (large bushes / boulders only, ~50 `StaticBody3D`) — only the
  VISUAL meshes move here.
- Known cost, by design: both LOD bands store the full instance set
  (visibility ranges pick the band at runtime), so stored instances
  are 2× the input count. Only one band renders at a time.

### §5 — Call site for INT2 (exact wiring — `map.gd`, INT2 owns it)

**UPDATE 2026-12-02 ~21:35 EET — INT2 already landed their own
version.** While this work ran, INT2 rewrote `map.gd` with its own
global MultiMesh vegetation (`scripts/map.gd:623-720`:
`_make_multimesh()`, `_merge_primitives()`, foliage sway shader,
Kenney GLB rocks, trees/grass/bushes as 9 global MultiMeshes).
Their header comment says it explicitly: "Chunked MultiMesh +
visibility-range HLOD is PERF1's prop_instancing.gd (not landed
yet) — this code is the input to it, not a rival: the per-part
transform/color arrays below are exactly what a chunked streamer
consumes." So:

- **Do NOT wire both.** `PropInstancing.scatter()` and INT2's
  `_make_multimesh()` build the SAME props. Wiring PERF1's module
  on top of INT2's would double the vegetation.
- **INT2's version already banks most of the win:** inventory
  2,254,860 → 516,288 tris (§1 post-restructure snapshot), 9 draw
  calls for all vegetation by their count ("worst case is 9 draw
  calls / ~40k tris").
- **What PERF1's module still adds, if the coordinator wants it:**
  chunking (per-chunk culling instead of whole-map nodes — R2 §9
  warns never one global MultiMesh, Godot issue #76436) and LOD
  bands with visibility ranges (near/far geometry, culled beyond
  the far band). INT2's version has neither: no visibility ranges
  ("whole-node culling would be wrong for a map-wide node") and no
  LOD bands — every instance renders at full segment count at any
  distance. The trade is real: INT2's is simpler and already has
  the sway shader + GLB rocks; PERF1's culls better at distance.
  Coordinator decision, not PERF1's — PERF1 does not edit `map.gd`.
- **Palms are out of scope for either conversion:** 12 Kenney date
  palms (`map.gd:930-950`) are hero GLB instances by INT2's design
  ("not MultiMesh — only 12, each GLB keeps its own materials").

If the coordinator picks the PERF1 module, the wiring below is the
exact call site (function names, not line numbers — `map.gd` was
restructured during this session; line numbers as of 19:34 UTC).
PERF1 does not edit `map.gd`. INT2 replaces the VISUAL-mesh part of
each builder below with transform/colour collection + one
`PropInstancing.scatter()` call per kind, at the END of each builder
(after the rejection-sampling loop). Template — `_build_trees()`
(`scripts/map.gd:857`, the pattern for all kinds):

```gdscript
# Inside _build_trees(): keep the rejection sampling, the kind
# choice (count % 3), tree_scale and rotation exactly as today,
# but collect instead of creating nodes:
var round_trs: Array = []
var round_cols: Array = []
var pine_trs: Array = []
var pine_cols: Array = []
var acacia_trs: Array = []
var acacia_cols: Array = []
# ... inside the placement loop, per tree:
var tr := Transform3D(
    Basis(Vector3.UP, rot_y).scaled(Vector3(ts, ts * y_stretch, ts)),
    Vector3(x, 0, z))
match kind:
    0:
        round_trs.append(tr)
        round_cols.append(leaf_mat_color)  # Color, not Material
    1:
        pine_trs.append(tr)
        pine_cols.append(leaf_mat_color)
    _:  # 2
        acacia_trs.append(tr)
        acacia_cols.append(leaf_mat_color)
# ... after the loop:
var tier: String = SettingsManager.load_settings().quality
PropInstancing.scatter(self, "tree_round", round_trs, round_cols, tier)
PropInstancing.scatter(self, "tree_pine", pine_trs, pine_cols, tier)
PropInstancing.scatter(self, "tree_acacia", acacia_trs, acacia_cols, tier)
```

Same shape for the other builders (line numbers from `map.gd` as
read 2026-12-02 19:34 UTC, after INT2's restructure — use the
function names, the numbers move):

| builder | lines | kind(s) | counts |
|---|---|---|---|
| `_build_trees()` | 857–929 | tree_round / tree_pine / tree_acacia | 50 each |
| `_build_ground_detail()` grass tufts | 1031–1060 | grass | 240 |
| `_build_ground_detail()` swamp reeds | ~1096–1130 | reed | 24 |
| `_build_roads_and_river()` river reeds | 461–567 (~552) | reed | 42 |
| `_build_bushes()` | 1357–1395 | bush | 80 |
| `_build_cacti()` | 1396–1430 | cactus | 16 |
| `_add_boulder()` (called from `_build_cover()` 1278–1356 and `_build_mountains()` 1193–1277) | 1174–1192 | boulder | ~72 |

Per-kind instance-scale formulas (the merged mesh origin is at
ground level; part offsets are baked in — see
`PropInstancing.parts_for_kind()`):

- **tree / grass / reed / cactus:** instance scale = the map scale
  directly (trees: `Vector3(ts, ts * y_stretch, ts)`; grass:
  uniform `s`; reed: `sy = height`, cactus: `sy = h / 2.0`).
  Grass lean (rotation x/z ±0.12) goes into the transform basis.
- **bush:** merged mesh squash is baked as (1.2, 0.6, 1.2), offset
  0.27. Instance scale = `Vector3(r*bx/1.2, r*by/0.6, r*bz/1.2)`
  reproduces map.gd's `y_off = r * by * 0.45` exactly.
- **boulder:** baked squash (1.0, 0.7, 1.0), offset 0.225. Instance
  scale = `Vector3(r*bx, r*by/0.7, r*bz)`; the y-offset then differs
  from map.gd's `y_off = r*0.225` by at most ~0.13 m (by ranges
  0.6–0.85) — accepted, boulders sit in dirt.
- **Accepted visual differences** (small, noted, not hidden): the
  two trunk tones in `_build_trees()` collapse to one `TRUNK_COLOR`
  (instance tint multiplies the whole tree, trunk + canopy); cactus
  arms sit at `1.1 * h/2` instead of fixed 1.1 m; reed bases sit on
  the ground instead of sunk up to 0.15 m as `map.gd` places them.
  If INT2 wants the second trunk tone back, split trees into two
  scatter calls by trunk tone.

After wiring, re-run `tests/perf_test.gd`: `baseline_no_multimesh_yet`
must flip to a MultiMesh count > 0 and the grade
`multimesh_present` to PASS. The tris upper-bound grade will still
FAIL until the remaining big meshes are addressed — see §9.

---

## §6 — Occlusion + culling

**Implemented in PERF1 files (verified headless):** frustum culling
is automatic (Godot); distance culling via visibility ranges on
every `PropInstancing` node (bands in §4, Fade Mode DISABLED on
mobile); per-chunk culling via the 120 m chunking (a chunk's two
nodes are culled as units); shadow-casting rules (§4).

**NOT in PERF1 files — exact lines for INT4 (`project.godot`,
INT4 owns it).** `project.godot` currently has NO occlusion-culling
setting (grep 2026-12-02). Add under `[rendering]`:

```ini
occlusion_culling/use_occlusion_culling=true
occlusion_culling/bvh_build_quality=2
```

Then, in the editor, add an `OccluderInstance3D` to `scenes/map.tscn`
(or `world.tscn`) and **Bake Occluders** — it bakes a simplified
occluder mesh from the houses' `MeshInstance3D`s. Notes, verified
against the Godot 4.3/4.7 docs:

- Only `MeshInstance3D` is baked. `MultiMeshInstance3D`,
  `GPUParticles3D` and CSG are silently excluded — the converted
  props will NOT be occluders, and do not need to be (visibility
  ranges already cull them).
- Occludees are culled only when their AABB is FULLY covered by
  occluders. Houses occluding houses works; a prop peeking over a
  roofline does not get culled.
- Godot's own guidance: large OPEN scenes benefit more from mesh
  LOD and visibility ranges than from occlusion culling. Dust Valley
  is open desert — occlusion culling is a secondary win for the town
  area only, not the main perf lever. Do not expect it to move the
  headline numbers; the MultiMesh conversion (§4) does.
- Rebake after moving level geometry; moving an `OccluderInstance3D`
  at runtime rebuilds the BVH over several frames (don't).

---

## §7 — Texture atlases: evaluated, builder DEFERRED (with evidence)

Evaluated 2026-12-02. **No atlas builder script was written, and
none is needed now:**

- The repeated props (trees/grass/bushes/boulders/cacti/reeds) use
  NO textures at all — vertex colours + one white material. There
  is nothing to atlas for them.
- The 13 texture files on disk are each used exactly once (4 ground
  textures, 4 particle sprites, 2 menu images, 3 tiny theme
  gradients). Merging single-use textures into an atlas saves ~0
  VRAM and adds import complexity.
- Total texture VRAM is 2.05 MB ETC2/ASTC vs the 128 MB Low budget
  (1.6%). Textures are not the bottleneck.

**Revisit when:** textured `.glb` props land (INT1/INT2 — Rocketbox /
Quaternius / Kenney). Then the atlas plan is: one 1024² atlas per
prop family (Kenney/KayKit ship one 1024→128 atlas already), one
shared material per family, mipmaps on, ASTC on Android. Until then
the builder is deferred, not forgotten.

**Related open item #2 for INT4:** every texture `.import` file
(`assets/textures/*.import`, `assets/particles/*.import`,
`assets/images/*.import`) has `mipmaps/generate=false`. Distant
ground/particle textures will shimmer and alias without mipmaps.
INT4 to flip the import setting (or set the project default) and
re-import; PERF1 does not edit `.import` files.

---

## §7b — Megascans texture budget (ENFORCED — license correction 2026-12-02)

**Correction:** the old claim that Quixel Megascans is "Unreal-only"
was WRONG and is withdrawn. Verified fresh by web search
2026-12-02 (and re-verified by PERF1 the same day): the full
Megascans library (~23,000 photoscanned assets) is **free on Fab
since 5 November 2026 under the Fab Standard License, usable in ANY
engine or tool including Godot** — commercial use, modify, ship
inside projects. Cautions for the record: tree packs + scenes are
Unreal-only (verify on the Fab listing before importing any pack);
no standalone redistribution (never resell / re-share the raw
files); Personal vs Professional tiers split at **$100k revenue in
the last 12 months**; AI training is now allowed on Megascans /
Megaplants. INT2 is integrating Megascans PBR materials (sand,
rock, mud-brick, metal, fabric) into Dust Valley. The old
"Unreal-only" row in §11 is corrected below.

### The rule (enforced, not advisory)

| tier | max texture edge | why |
|---|---|---|
| Low (phone) | **1K (1024)** | a 5-map set at 2K is already 13.3 MB; 1K keeps 5 sets at 16.7 MB |
| Medium (phone default) | **2K (2048)** | 5 sets at 2K = 66.7 MB, half the 192 MB budget |
| High (strong phone / low PC) | **2K (2048)** | 4K belongs to Ultra only — High still runs on phones |
| Ultra (PC only) | **4K (4096) max** | 5 sets at 4K = 266.7 MB, half the 512 MB budget |
| Any tier | **never 8K / 16K on mobile** | 8K breaks every tier (see table); 16K breaks Ultra with one set |

### Cost table (ETC2/ASTC, WITH mipmaps — the recommended configuration)

One square map: 1K = 0.67 MB, 2K = 2.67 MB, 4K = 10.67 MB,
8K = 42.67 MB, 16K = 170.67 MB. One PBR set (5 maps: albedo +
normal + roughness + AO + displacement):

| set resolution | one set (5 maps) | five sets (sand/rock/mud-brick/metal/fabric) | verdict (five-set projection) |
|---|---|---|---|
| 1K | 3.33 MB | 16.67 MB | fits ALL tiers |
| 2K | 13.33 MB | 66.67 MB | fits ALL tiers (52% of Low 128 MB) |
| 4K | 53.33 MB | 266.67 MB | **FLAG: breaks Low (128) + Medium (192); fits High (256) + Ultra (512)** |
| 8K | 213.33 MB | 1,066.67 MB | **FLAG: breaks ALL tiers, including Ultra (512)** |
| 16K | 853.33 MB | — | **FLAG: one set alone breaks Ultra** |

Single-set nuance (proven in `tests/perf_test.gd`): one 4K set
(53.33 MB) fits every tier alone — it is the five-set total that
breaks Low/Medium. One 8K set (213.33 MB) fits Ultra alone but
breaks Low/Medium/High, and eats 42% of Ultra's whole texture
budget for a single surface — hence the 25% flag rule below.

Without mipmaps the numbers are 25% lower (5 sets at 4K = 200 MB —
still breaks Low + Medium; 5 sets at 8K = 800 MB — still breaks
all). Mipmaps are the recommended configuration (open item #2,
§7), so the WITH-mipmaps column governs. Note: ETC2 compresses
normal maps with visible artifacts; ASTC is better for normals —
Godot's `import_etc2_astc=true` ships ASTC where the device
supports it, ETC2 otherwise. All costs computed by
`PerfBudget.texture_map_cost_mb()` / `pbr_set_cost_mb()` and proven
in `tests/perf_test.gd` (§3b checks).

### Per-set record (INT2 fills in on import — currently EMPTY)

**Zero Megascans sets are on disk yet** (checked 2026-12-02:
no `megascans` / `quixel` / `fab` files anywhere in `assets/`,
no references in any `.gd` / `.md`). When INT2 imports a set, it
gets one row here before it ships:

| set | maps | resolution imported | ETC2+mips cost | tier it fits | over budget? |
|---|---|---|---|---|---|
| *(none yet)* | — | — | — | — | — |

**Flag rule:** any single set over 25% of its tier's texture
budget gets flagged here; any tier total over budget blocks the
import at that resolution (downscale, don't ship).

### Worked example — what is already on disk (Poly Haven, CC0)

`assets/terrain/` holds 9 PBR maps, all 2048×2048 (2K), imported by
INT2 for the terrain shader (`scripts/terrain.gd:370-375` loads 6):
`coast_sand_01` (diffuse / normal / roughness / displacement),
`aerial_beach_01` (diffuse / normal), `Ground054` (Color / NormalGL /
Roughness). All 9 files: 18.0 MB ETC2 (24.0 MB with mipmaps). Loaded
6 maps: 12.0 MB ETC2 (16.0 MB with mipmaps). Running total texture
VRAM: existing 2.05 MB (§1) + 12.0 MB loaded terrain = **14.05 MB**
(18.05 MB with mipmaps) — **11–14% of the Low 128 MB budget**.
Compliant. Also note: all 9 terrain `.import` files still have
`mipmaps/generate=false` (open item #2) — enabling mipmaps adds
~4 MB here and is still fine.

### INT2 import workflow (the enforcement point)

1. On Fab, download the **2K variant** of each Megascans surface
   (Fab offers multiple resolutions per asset — the resolution is
   chosen at download). If only 4K/8K is available, downscale to
   2K (phone) / 4K (Ultra) BEFORE import — never import 8K into
   this project.
2. Verify the listing's licence on Fab before importing (Fab
   Standard License; tree packs + scenes stay Unreal-only).
3. Import with mipmaps on (see open item #2) and ETC2/ASTC
   (already `project.godot: textures/vram_compression/
   import_etc2_astc=true`).
4. Add the row to the per-set record above + re-run
   `tests/perf_test.gd` (the §3b checks fail the run if a set
   breaks its tier).

## §8 — Dynamic resolution (`scripts/dynamic_resolution.gd`)

### Design

`DynamicResolution` (a `Node`, add to the world — call site below)
monitors FPS and steps the viewport's `scaling_3d_scale` down/up
through the tier's steps (e.g. Medium `[1.0, 0.87, 0.74, 0.6]`,
Low `[0.75, 0.63, 0.5]` — built by `Decider.steps_between(min,
max)` from `PerfBudget` bounds). It touches ONLY `scaling_3d_scale`
— never `scaling_3d_mode`, MSAA, TAA or shadows (INT4's). The scale
never leaves the tier's `[min, max]`; max equals the static scale
`settings.gd` applies, so it never fights the tier system.

Anti-oscillation (the whole point): step down needs FPS below
target − 2 for **5 s** continuously; step up needs FPS at/above
target for **10 s**; after ANY step a **3 s** cooldown blocks the
next step and both timers reset; only one step per evaluation; FPS
inside the 2-fps margin band advances neither timer. The step logic
is the pure `Decider` class (no viewport, no Engine reads) so it is
fully testable with simulated FPS.

### Simulated proof (`tests/perf_test.gd`, all PASS)

| scenario | result |
|---|---|
| 30 fps vs target 60, 4 s | no step (still 1.0) |
| 30 fps, 6 s | steps down once → 0.85 |
| 30 fps, 12 s total | steps down again → 0.7 |
| 70 fps, 9 s | no step up yet (still 0.7) |
| 70 fps, 11 s total | steps up → 0.85 |
| 59 fps (margin band), 20 s | no step either way |
| Flip-flop 30/70 fps every 0.5 s, 20 s | **no step** (timers keep resetting) |
| 10 fps, 60 s | floor 0.6, never below |
| 70 fps, 60 s | ceiling 1.0, never above |
| Low tier `[0.50..0.75]`, 5 fps then 60 fps | floor 0.50, ceiling 0.75 |

### Call site (`scripts/world.gd`, NOT INT4 — world owner adds it)

In `world.gd:_ready()`, right after the settings apply at lines
121–122 (`settings.apply_to_tree(get_tree())`):

```gdscript
var dyn_res := DynamicResolution.new()
dyn_res.setup(settings.quality)
add_child(dyn_res)
```

`setup()` must run before `add_child()` (or the node falls back to
the saved tier in `_ready()`). The node then drives `get_viewport()`
itself every frame.

### Honest limit

Real-phone FPS behaviour is **UNTESTED** until the user runs it on
the Redmi 13C. Headless FPS reads ~1, so the Node would step
straight down in a headless run — expected, not a bug, and the
reason the step logic lives in the testable `Decider`. No FPS
numbers are claimed for any device in this document.


---

## §9 — Profiler report (2026-12-02, headless)

### `tests/perf_test.gd` — PASS (129 checks, 0 failed, exit 0, 0 script errors)

| group | checks | result |
|---|---|---|
| PerfBudget API (tiers, budgets, frame-time, DR bounds) | 24 | PASS |
| Triangle estimation (measured defaults) | 3 | PASS (sphere 4,224, cylinder 768) |
| Texture-file VRAM estimate | 3 | PASS (13.39 MB / 2.05 MB ETC2) |
| Megascans texture budget (tier caps, set costs, 5-set projections, on-disk terrain PBR) | 26 | PASS (2K fits Low; 4K breaks Low/Medium; 8K breaks all; 0 Megascans sets on disk) |
| PropInstancing merged meshes + scatter + node properties | ~50 | PASS |
| Conversion totals (old vs new) | 6 | PASS |
| DynamicResolution Decider simulation | 14 | PASS |
| World baseline sanity | 6 | PASS |

### Grade table — baseline world vs budget (expected FAILs)

| tier | overall | draw calls | tris (inventory vs in-frame) | MultiMesh present |
|---|---|---|---|---|
| Low | FAIL | UNMEASURED | FAIL (2,254,860 vs 150,000) | FAIL (0 MultiMesh) |
| Medium | FAIL | UNMEASURED | FAIL (2,254,860 vs 250,000) | FAIL (0 MultiMesh) |
| High | FAIL | UNMEASURED | FAIL (2,254,860 vs 500,000) | FAIL (0 MultiMesh) |
| Ultra | FAIL | UNMEASURED | FAIL (2,254,860 vs 1,500,000) | FAIL (0 MultiMesh) |

These FAILs are the **baseline finding**, not a test failure: the
grade compares whole-scene inventory against an in-frame budget by
design. Note the grades moved during this session as INT2's
restructure landed: on the post-restructure map (516,288 tris,
9 MultiMeshes) `multimesh_present` is PASS and the tris check
passes on Ultra. The tris upper-bound grade still FAILs on
Low/Medium/High after INT2's rewrite — the remainder is mountains,
dunes, hills and ground (large default-segment spheres and
ArrayMesh), which is INT2's terrain work (Terrain3D heightfield),
not PERF1's. Frustum culling + visibility ranges mean the in-frame
number is far below inventory; only a device profiler can state it.
If the coordinator picks PERF1's chunked+LOD module over INT2's
global MultiMeshes (§5), the projected prop numbers are: inventory
1,739,520 → 2,680 tris for the 624 primitive props, rendered
≤ 100,528 (all-LOD0) / 61,992 (all-LOD1).

### Verification runs (Godot 4.7.2 headless)

- `--import` — exit 0, 0 script errors.
- `-s res://tests/perf_test.gd` — exit 0, RESULT: PASS, 0 script errors.
  Re-run 2026-12-02 ~21:35 EET on INT2's restructured map: harness
  checks all pass; the grade table now shows `multimesh_present`
  PASS (INT2's 9 global MultiMeshes) and the tris upper-bound check
  PASS on Ultra (516,288 < 1,500,000), still FAIL on Low/Medium/High
  (516,288 > 150k/250k/500k as whole-scene inventory vs in-frame
  budget — an upper bound, not an in-frame measurement).
- `res://scenes/main.tscn --quit-after 90` — exit 0, 0 script errors.
- `res://scenes/world.tscn --quit-after 600` — exit 0, 0 script errors
  on the re-run. First run failed with 1 script error because INT2
  was mid-edit on `map.gd` at that minute (call to `_build_palms()`
  before the function existed → parse error → map failed to load);
  re-ran after INT2 landed the function and it passed clean. That
  error was INT2's in-flight work, not PERF1's.
- Headless exit warnings only: leaked ObjectDB instances on forced
  exit + `ERROR: Capture not registered: 'beehave'` (debugger noise
  from another agent's Beehave addon work, not PERF1's) — benign,
  same as previous runs.

### Observed during measurement — NOT PERF1's, flagged for INT2/INT4

`world.tscn` build prints **81 Jolt errors**: `Failed to correctly
scale body ... A scale of (1.02, 0.16, 0.95) is not supported by
Jolt Physics for this shape/body` (backtrace:
`map.gd:236 _add_ellipsoid_collider` ← `_build_dunes` /
`_build_bushes` / `_add_boulder`). Jolt does not support
non-uniform scaling on a `StaticBody3D` with a sphere shape, so it
silently substitutes a uniform scale (~0.7) — the dune/bush/boulder
colliders in-game are WRONG shapes (spheres instead of the intended
flat ellipsoids). This is a correctness bug in `map.gd` (INT2's file;
the Jolt static-body gotcha the plan warned about), not a
performance file. Fix belongs to INT2/INT4: bake the ellipsoid into
the `SphereShape3D` (scale the shape, not the body) or use a
`BoxShape3D`/convex shape. PERF1 did not touch `map.gd` and did not
fix it.

---

## §10 — What is done, what is not, open items

### Done (PERF1, verified headless 2026-12-02)

- [x] `scripts/perf_budget.gd` — budgets + measurement API (1 bug fixed, §0).
- [x] `scripts/prop_instancing.gd` — MultiMesh conversion module (1 wrong constant set fixed, §0).
- [x] `scripts/dynamic_resolution.gd` — hysteresis scaler (kept as-is, §0).
- [x] `docs/performance-budget.md` — this document (baseline, budgets, method, call sites, profiler report).
- [x] `tests/perf_test.gd` — 129/129 PASS, exit 0, 0 script errors.
- [x] Baseline measured and recorded (§1, both snapshots). `tests/_perf_probe.gd` (temporary probe) deleted — its numbers live in §1.
- [x] Occlusion/culling: implemented what is measurable in PERF1 files (visibility ranges, chunking, shadow rules); project settings documented with exact lines for INT4 (§6).
- [x] Texture atlases: evaluated with evidence; builder deferred because there is nothing to atlas (§7).
- [x] Megascans texture budget enforced (§7b): tier resolution caps in `PerfBudget` (`texture_tier_cap_px()`, `texture_map_cost_mb()`, `pbr_set_cost_mb()`), 5-set cost projections proven in `tests/perf_test.gd` (§3b), per-set record table created (currently empty — 0 Megascans sets on disk), §11 licence row corrected (Fab Standard License, any engine).

### NOT done (not PERF1's to do — owners named)

- [ ] **Coordinator decision — INT2's global MultiMeshes vs PERF1's
  chunked+LOD module** (§5). INT2's version is live and already
  banks most of the win; PERF1's adds chunking + LOD bands. Pick
  one; do NOT wire both.
- [ ] **World owner — add `DynamicResolution` in `world.gd:_ready()`** (§8, 3 lines after line 122).
- [ ] **INT4b — confirm or change the Low DR floor 0.50** (open item #1, §2) and the occlusion-culling project settings (§6); enable texture mipmaps (open item #2, §7).
- [ ] **INT2/INT4 — the 80 Jolt non-uniform-scale collider errors** (§9). Gameplay correctness, found during measurement.
- [ ] **INT2 — record every Megascans set in the §7b per-set record
  on import** (resolution, maps, cost, tier fit). Any set breaking
  its tier blocks at that resolution — downscale, don't ship.
  Currently 0 sets on disk; the 5-set projection is 66.7 MB at 2K
  (fits Low) vs 266.7 MB at 4K (breaks Low + Medium) vs 1,066.7 MB
  at 8K (breaks all).
- [ ] **Real-device proof:** draw calls, in-frame tris, GPU frame time, FPS on the Redmi 13C (editor profiler / Perfetto). Nothing in this document claims them. The next step after the §5 decision is a phone run with the on-screen perf overlay (FPS + draw calls + frame ms, R6 §5.4) before/after.
- [ ] No live playtest claimed. No phone FPS claimed.

### Files created / changed by PERF1 this session

- Created: `docs/performance-budget.md`, `tests/perf_test.gd`.
- Changed (own files only): `scripts/perf_budget.gd` (1 line: `has_alpha()` → `detect_alpha()`; + Megascans helpers `texture_tier_cap_px()` / `texture_map_cost_mb()` / `pbr_set_cost_mb()` / `pbr_set_fits_tier()`), `scripts/prop_instancing.gd` (`old_style_cost()` constants 4096→4224 / 256→768 + header numbers corrected), `tests/perf_test.gd` (Megascans §3b checks + baseline checks made snapshot-tolerant for INT2's map restructure).
- Deleted: `tests/_perf_probe.gd` (temporary probe; baseline recorded in §1).
- Untouched (as ordered): `scripts/settings.gd`, `scripts/map.gd`, `scripts/terrain.gd`, `scripts/player.gd`, `scripts/main.gd`, `scripts/touch_controls.gd`, `scripts/ui_theme.gd`, `project.godot`, `export_presets.cfg`, all `.tscn`.


---

## §11 — UE5 + Unity techniques, as Godot equivalents (user order 2026-12-02)

**Boundary (non-negotiable): the game STAYS in Godot 4.7.2.** UE5 and
Unity editors cannot run on this VM (no GPU, 1.5 CPUs, ~6 GB RAM)
and rebuilding the game in another engine is not feasible — there
is NO port. What is adopted is the TECHNIQUE, re-implemented with
Godot built-ins + this project's own code. U1's research file
(`research-reference/ue5-unity-tech.md`, 53,668 bytes, 365 lines)
LANDED 2026-12-02 21:39 EET and this section is reconciled against
it below (U1's §0 license corrections, §1–§2 technique mappings,
§4 honest gaps, §5 top 10). PERF1's assigned U1 items are #6
(FSR 2.2 + dynamic resolution, §11.4) and #15 (ProtonScatter,
§11.5). DLSS is NOT adopted (license UNVERIFIED — INT4b owns it).

### 11.1 Nanite (UE5 virtualised geometry) → MultiMesh + LOD bands + visibility-range HLOD

- **What Nanite is:** UE5's virtualized micropolygon geometry —
  meshes are clustered, streamed, and rasterized at roughly one
  triangle per pixel; artists ship film-quality meshes and the
  engine picks per-cluster LOD automatically, with no manual LOD
  authoring and no visible pop-in.
- **Godot equivalent in this project:** (a) INT2's global MultiMesh
  vegetation (live, `map.gd:623+`) and/or PERF1's chunked MultiMesh
  + 2 LOD bands + visibility ranges (`scripts/prop_instancing.gd`,
  §4–5); (b) Godot's built-in auto mesh LOD (meshoptimizer) on
  `.glb` imports (R2 §9); (c) manual decimation in Blender for hero
  meshes.
- **Honest limits:** NO automatic cluster streaming, NO pixel-scale
  triangle budget, NO virtualized rasterization in Godot 4.7. LOD
  bands are manual (2 bands per kind in `PropInstancing`; INT2's
  version has none) and authored, not derived per pixel. The
  equivalence is "same goal — huge triangle counts at bounded cost
  — different mechanism: instancing + authored LOD instead of
  virtualized clusters". A phone cannot run Nanite; the Godot
  approximation is the right call for the Redmi 13C target. U1
  (§1.1) concurs — "Godot 4.7 equivalent: NONE" — and suggests
  3 LOD bands (0–30 m full, 30–70 m mid, 70–150 m low) as the
  target shape; PERF1's module currently ships 2 bands, and a
  third band is a future refinement (needs re-verification, and
  the §5 coordinator decision comes first).
- **Licence:** Nanite is Unreal-only proprietary tech — study only,
  zero code imported. The Godot equivalents are engine built-ins
  (Godot MIT licence) + this project's own GDScript.

### 11.2 Unity 6 GPU Resident Drawer → MultiMeshInstance3D + occlusion culling + distance culling

- **What it is:** a Unity 6 URP/HDRP feature built on the
  BatchRendererGroup API — eligible MeshRenderers are ingested as
  GPU-resident instance data; identical mesh+material pairs collapse
  into instanced draws grouped by visibility (draw ranges), so the
  CPU stops issuing per-object draw calls. It requires Forward+
  (6.0) / Deferred+ (6.1), compute-shader-capable graphics APIs
  (not OpenGL ES), DOTS-instancing shaders, no MaterialPropertyBlocks,
  no per-instance render callbacks, and static batching off. It
  reorganises WHO issues draws; it does not remove GPU work — it
  pays only when the project is CPU-bound on draw submission.
- **Godot equivalent in this project:** `MultiMeshInstance3D` (one
  draw call per MultiMesh node, instance transforms/colours resident
  on the GPU) + occlusion culling (project setting §6,
  `OccluderInstance3D` bakes) + visibility-range distance culling
  (§4) + automatic frustum culling. INT2's 9 global MultiMeshes are
  the live instance of this pattern (9 draw calls for all
  vegetation, per INT2's count).
- **Honest limits — the gap is real:** Godot has NO GPU-driven draw
  submission and NO BatchRendererGroup equivalent. Culling is
  CPU-side (per-node frustum test; occlusion via a CPU-rasterized
  Embree buffer, not GPU occlusion queries); each MultiMesh node is
  still one CPU-issued draw call per frame; there is no indirect
  draw / GPU scene traversal. What the equivalence buys is the same
  outcome the Drawer buys for CPU-bound scenes — collapsing ~906
  per-instance CPU draws into ~9–57 instanced draws — by authoring
  content as MultiMesh instead of by an engine switch. It does NOT
  buy Unity's automatic ingestion: in Godot the content must be
  authored as MultiMesh (INT2 did); a plain `MeshInstance3D` scene
  gets nothing. Occlusion culling's on-device behaviour per tier is
  still unverified (phone test pending).
- **Licence:** Unity's BatchRendererGroup / GPU Resident Drawer are
  proprietary Unity engine features — study only, zero code
  imported. The Godot equivalents are engine built-ins (Godot MIT)
  + this project's own GDScript.

### 11.3 TSR (UE5 Temporal Super Resolution) → dynamic resolution scaling + FSR/TAA

- **What TSR is:** Unreal's temporal upscaler — renders below native
  resolution and reconstructs to native using motion vectors +
  history (temporal accumulation), giving near-native quality at a
  fraction of the shading cost; it pairs with dynamic resolution
  (resolution drops under load, TSR hides the drop).
- **Godot equivalent in this project:** (a) dynamic resolution
  scaling — `scripts/dynamic_resolution.gd` (§8): FPS-monitored
  viewport scale steps with hysteresis, tier-bounded, proven in
  simulation; (b) the upscaler itself is Godot's built-in scaling
  modes, set per tier by `settings.gd` (INT4, verified by probe):
  FSR 1.0 spatial on Low/Medium, Bilinear on High, FSR 2.2 temporal
  on Ultra (native res = AA). TAA exists in Godot 4.7 but is
  Forward+-only and is left OFF everywhere (Ultra uses FSR 2.2
  instead).
- **Honest limits:** Godot 4.7 has NO TSR and NO ML-based upscaling
  (no DLSS, XeSS, or FSR 3 frame generation). FSR 2.2 is a temporal
  upscaler and the closest shipping equivalent, but it is not TSR —
  different reconstruction, no Unreal motion-vector pipeline — and
  on mobile tiers the game uses FSR 1.0 (spatial only, softer image)
  because FSR 2.2's temporal cost on a Redmi-class GPU is unproven.
  The dynamic-resolution half of the TSR pairing IS implemented (§8)
  and proven in simulation; the reconstruction half is approximated
  by FSR, not matched. **DLSS:** a community GDExtension exists
  (`godot-latency-upscaling`, U1 §1.9/#6) for PC/NVIDIA only — its
  **license is UNVERIFIED, so it is NOT adopted** until its LICENSE
  file is read; it is INT4b's item, not PERF1's, and it never runs
  on Android in any case.
- **Licence:** TSR is Unreal proprietary — study only. FSR 1.0/2.2
  are AMD GPUOpen technologies under the MIT licence, integrated as
  Godot engine built-ins (Godot MIT); no separate FSR code was
  imported into this project — the project uses the engine's
  `scaling_3d_mode` setting only.

### 11.4 U1 #6 — FSR 2.2 + dynamic resolution scaling (PERF1's item)

- **What it is:** U1 top-10 #6 — AMD FSR 2.2 (MIT, AMD FSR 2.2.1)
  built into Godot 4.2+ as a viewport scaling option, plus the
  dynamic-resolution scaler in this project. U1's proof gate: "PC
  tier renders at FSR2 Quality with FPS measured; mobile holds
  60 fps with dynamic resolution scaling."
- **Godot equivalent — already in this project, no new code:**
  (a) `scripts/dynamic_resolution.gd` (§8) — FPS-monitored viewport
  scale steps with hysteresis (5 s down-hold / 10 s up-hold / 3 s
  cooldown / 2-fps margin band), tier-bounded, proven in simulation
  by 14 checks in `tests/perf_test.gd` (step-down, step-up, margin
  band, no oscillation on flip-flopping FPS, floor/ceiling per
  tier); (b) the upscaler itself is the engine's `scaling_3d_mode`,
  set per tier by `settings.gd` (INT4): Low/Medium FSR 1.0 spatial,
  High Bilinear, Ultra FSR 2.2 temporal at native res; FXAA from
  `project.godot` (`anti_aliasing/quality/screen_space_aa=1`) on
  the phone tiers; TAA left OFF everywhere (Forward+-only).
- **Proof status (honest):** the scaler logic is PROVEN in
  simulation; the FSR 2.2 setting is PROVEN present (INT4's probe
  verified the scaling modes). What is NOT proven: "mobile holds
  60 fps" — no phone test has run, no FPS numbers exist. U1's
  proof gate is therefore HALF met (logic + settings) and half
  open (device FPS on the Redmi 13C). The wiring that turns the
  scaler on in-game is still the 3-line `world.gd:_ready()` call
  site (§8) — not yet added by the world owner.
- **Licence:** FSR 1.0/2.2 — MIT (AMD GPUOpen), via Godot built-in;
  no code imported. DLSS addon — license UNVERIFIED, NOT adopted,
  INT4b's item, PC/NVIDIA only (see §11.3).
- **User commitment (2026-12-02):** use everything; the company
  WILL pay when revenue reaches $1M. No licence in this section
  needs payment below its threshold (FSR is MIT — free at any
  revenue).

### 11.5 U1 #15 — ProtonScatter (PERF1's item — coordinate, do not duplicate)

- **What it is:** U1 "next 5" #15 — ProtonScatter (MIT,
  https://github.com/HungryProton/scatter): a scatter system for
  distributing vegetation/props (placement rules, density, masks,
  modifiers) in the Godot editor. It DISTRIBUTES transforms; it
  does not render them.
- **Relationship to PERF1's work (no duplication):** ProtonScatter
  and `PropInstancing` do different jobs and compose rather than
  compete. ProtonScatter decides WHERE props go (placement);
  `PropInstancing.scatter()` / INT2's `_make_multimesh()` decide
  HOW they render (MultiMesh instancing + LOD + culling). Today
  placement is hand-rolled rejection sampling inside `map.gd`
  (`_build_trees()` etc.) — that logic is INT2's, and ProtonScatter
  would replace the placement half only. PERF1 does NOT install or
  evaluate ProtonScatter here: INT4b owns the evaluation
  (coordinator's order), and installing an editor addon into the
  project mid-restructure — while INT2 is rewriting `map.gd` —
  would collide with in-flight work. When INT4b's evaluation lands,
  the integration shape is: ProtonScatter (or the existing
  rejection sampling) produces transform/colour arrays →
  `PropInstancing.scatter()` (or INT2's `_make_multimesh()`)
  renders them. Nothing in `prop_instancing.gd` needs to change
  for that — its `scatter()` API already consumes exactly those
  arrays.
- **Licence:** MIT (verified: U1 §5 #15; repo
  https://github.com/HungryProton/scatter — re-verify the LICENSE
  file in the repo at install time, per the standing rule).
- **Proof status:** NOT installed, NOT evaluated by PERF1 (INT4b's
  evaluation pending). No claim is made about its Godot 4.7.2
  import or its behaviour on this map.

### Licence table (this section)

| source tech | licence / status | used in this project? |
|---|---|---|
| UE5 Nanite / Lumen / TSR / VSM / Chaos / World Partition | Unreal proprietary (Epic) — study only | NO code; technique approximated with Godot built-ins |
| Unity 6 GPU Resident Drawer / BatchRendererGroup | Unity proprietary — study only | NO code; technique approximated with MultiMesh + culling |
| Quixel Megascans | Fab Standard License — FREE since 5 Nov 2026, usable in ANY engine incl. Godot (see §7b) | YES — INT2 integrating PBR materials; tree packs + scenes Unreal-only; no standalone redistribution; $100k revenue tiers |
| MetaHuman (+ Animator) | UE EULA from UE 5.6 — usable in ANY engine (official metahuman.com/license: "MetaHumans can be used with any engine or creative software"); free under $1M/yr gross revenue; Non-Engine Products = no royalties outside Unreal; seat license above $1M | NOT PERF1's file (INT1 owns characters). Authoring needs UE 5.6+ on a GPU machine (VM cannot run it — export pipeline must be solved outside this VM); NO AI training on MetaHumans, ever; old-addendum content may be UE-only — check per asset |
| Unity Asset Store assets | Per-listing EULA — verify EACH listing's own current license text; usable in Godot ONLY if that text permits use outside Unity (U1 §0.3) | NEVER unless the listing's own text permits it — then record the exact text in the README |
| AMD FSR 1.0 / 2.2 | MIT (GPUOpen), via Godot built-in | YES — via engine `scaling_3d_mode` only, no code import (§11.4) |
| ProtonScatter | MIT | NOT installed — INT4b evaluates; PERF1 coordinates, does not duplicate (§11.5) |
| DLSS addon (`godot-latency-upscaling`) | License UNVERIFIED | NOT adopted until its LICENSE is read; INT4b owns it; PC/NVIDIA only, never Android |
| Godot 4.7.2 engine (MultiMesh, occlusion culling, visibility ranges, FSR/TAA, auto LOD) | MIT | YES — engine built-ins |
| PERF1 code (`perf_budget` / `prop_instancing` / `dynamic_resolution` / `perf_test`) | Project's own code | YES |

Rule going forward (user order, non-negotiable): only MIT/Apache/
CC0/OFL tech with a licence that permits Godot use, verified from
the repo's own LICENSE file before integration. When U1's file lands
with the top 10, each item gets the same treatment: technique +
Godot equivalent + licence row in this table.

**Correction note (2026-12-02):** the Megascans row above was
previously "Free ONLY for Unreal projects — NEVER". That was wrong
and is withdrawn: the user was right, the old claim was wrong.
Verified fresh by web search 2026-12-02 (multiple sources, incl.
the Fab Standard License summary: "used with any compatible tool,
not only Unreal Engine", commercial use, modify, ship inside
projects; no standalone redistribution; Personal/Professional tiers
at $100k revenue; AI training now allowed). The MetaHuman row was
likewise "Unreal-only — study only" and is also withdrawn: verified
from the official page (metahuman.com/license + FAQ, and U1 §0.2):
from UE 5.6 MetaHuman is covered by the standard UE EULA,
"MetaHumans can be used with any engine or creative software",
free under $1M/yr gross revenue, Non-Engine Products (no royalties
outside Unreal), seat license above $1M; authoring still needs
UE 5.6+ on a GPU machine. One honest nuance (U1 §0.2, and an
independent licence index): the older Content License addendum says
acquired MetaHuman content may be UE-only — the plausible reading
is that characters authored in-engine (5.6+) fall under the UE EULA
and may leave Unreal, while old-addendum content stays UE-only.
Check per asset; the per-asset licence text is binding. Lesson
recorded: verify every licence from the vendor's current page
before calling it restricted.

**User commitment (2026-12-02):** use everything; the company WILL
pay when revenue reaches $1M; no asset is skipped on license
grounds unless its own current license text forbids it — then show
the exact text. This commitment covers the payment thresholds in
this table (MetaHuman seat license above $1M; Fab Professional tier
above $100k). It does NOT waive the per-asset checks above (old
addendum content, tree packs/scenes, Asset Store listings) — those
still need their own current license text read before shipping.

### Related UE5/Unity items NOT owned by PERF1 (for the coordinator)

One line each — owners named, no detail (not PERF1's files):
Lumen → Godot SDFGI / VoxelGI / baked LightmapGI (INT4); Virtual
Shadow Maps → PCSS shadows (INT4); World Partition / HLOD →
chunked streamer + visibility-range HLOD (INT2 + PERF1 §4–5);
MetaHuman Animator → MetaHuman itself, now usable cross-engine
(INT1 — pipeline proof first, Rocketbox fallback; §11 table);
Chaos destruction → Jolt + VoronoiShatter (INT4 / INT2); Unity
Adaptive Probe Volumes → LightmapGI + reflection/light probes
(INT4); Cinemachine → Phantom Camera (MIT) (F2/INT4); VFX Graph →
`GPUParticles3D` + `explosion_fx` + Juicee (MIT) (F3).
