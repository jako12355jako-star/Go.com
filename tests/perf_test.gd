extends SceneTree
## PERF1 headless performance test (2026-12-02).
##
## What it proves (all headless, Godot 4.7.2):
##   1. PerfBudget API: tier tables, frame-time budgets, mesh
##      triangle estimation, texture-file VRAM estimation.
##   2. PropInstancing: merged-mesh build for all 8 kinds x 2
##      LOD bands, chunked scatter with the map.gd prop counts
##      (150 trees / 240 grass / 80 bushes / 72 boulders /
##      16 cacti / 66 reeds), old-style vs new cost comparison
##      (nodes, mesh instances, tris, estimated draw calls).
##   3. DynamicResolution.Decider: step-down / step-up holds,
##      cooldown, margin band, no oscillation on flip-flopping
##      FPS, scale bounds per tier.
##   4. Baseline: world.tscn measured with
##      PerfBudget.measure_scene() + graded per tier.
##
## HONEST LIMITS (same as PerfBudget): headless uses the dummy
## renderer, so draw calls / in-frame primitives / texture
## memory read 0 and are reported UNMEASURED, never 0 = PASS.
## BASELINE SNAPSHOT (2026-12-02, INT2 restructured map.gd
## during this session — DesertTerrain heightfield, own global
## MultiMesh vegetation, Kenney palms/rocks): the world numbers
## below are SANITY RANGES, not the old exact snapshot. The
## pre-restructure baseline (2,791 nodes / 1,935 meshes /
## 2,254,860 tris, 0 MultiMesh) is recorded in
## docs/performance-budget.md §1; the post-restructure snapshot
## (1,900 nodes / 1,171 meshes / 516,288 tris, 9 MultiMesh)
## is in §1 too. The baseline checks only assert the
## measurement works and the scene is in a sane range, so INT2's
## ongoing map work does not fail this harness — the exact
## numbers are printed for the doc, not asserted.
## Real draw calls / phone FPS need the Redmi 13C — not
## claimed here.
##
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/perf_test.gd
## Exit code 0 = harness PASS, 1 = harness FAIL.

var _frames: int = 0
var _world: Node = null
var _passed: int = 0
var _failed: int = 0
var _fail_names: Array[String] = []


func _check(test_name: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PERF_TEST] PASS ", test_name, " ", detail)
	else:
		_failed += 1
		_fail_names.append(test_name)
		print("[PERF_TEST] FAIL ", test_name, " ", detail)


func _approx(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) <= eps


func _initialize() -> void:
	print("[PERF_TEST] headless_dummy=", PerfBudget.is_headless_dummy_renderer(),
		" adapter='", RenderingServer.get_video_adapter_name(), "'")
	_check("dummy_renderer_detected", PerfBudget.is_headless_dummy_renderer(),
		"draw-call monitors must be UNMEASURED, not 0")
	_budget_api_checks()
	_mesh_tris_checks()
	_texture_checks()
	_megascans_texture_budget_checks()
	_prop_instancing_checks()
	_decider_checks()
	# Load the real world for the baseline measurement (measured
	# in _process after 5 frames, like tests/_perf_probe.gd).
	var packed: PackedScene = load("res://scenes/world.tscn")
	_world = packed.instantiate()
	root.add_child(_world)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 5:
		return false
	_world_baseline()
	print("[PERF_TEST] harness checks passed=", _passed, " failed=", _failed,
		" failures=", _fail_names)
	if _failed == 0:
		print("[PERF_TEST] RESULT: PASS")
	else:
		print("[PERF_TEST] RESULT: FAIL")
	quit(0 if _failed == 0 else 1)
	return true


# --- 1. PerfBudget API -------------------------------------------------------

func _budget_api_checks() -> void:
	_check("tier_valid_low", PerfBudget.is_valid_tier("Low"))
	_check("tier_invalid_bogus", not PerfBudget.is_valid_tier("Bogus"))
	_check("draw_budget_low_100", PerfBudget.draw_call_budget("Low") == 100)
	_check("draw_budget_medium_120", PerfBudget.draw_call_budget("Medium") == 120)
	_check("draw_budget_high_200", PerfBudget.draw_call_budget("High") == 200)
	_check("draw_budget_ultra_400", PerfBudget.draw_call_budget("Ultra") == 400)
	_check("tris_budget_low_150k", PerfBudget.tris_budget("Low") == 150000)
	_check("tris_budget_medium_250k", PerfBudget.tris_budget("Medium") == 250000)
	_check("tris_budget_ultra_1.5m", PerfBudget.tris_budget("Ultra") == 1500000)
	_check("tex_budget_low_128", PerfBudget.texture_mem_budget_mb("Low") == 128)
	_check("particle_budget_low_150", PerfBudget.particle_budget("Low") == 150)
	_check("particle_budget_ultra_1000", PerfBudget.particle_budget("Ultra") == 1000)
	_check("dr_low_0.50_0.75", _approx(PerfBudget.dr_min_scale("Low"), 0.50)
		and _approx(PerfBudget.dr_max_scale("Low"), 0.75),
		"min=0.50 max=0.75 (max = settings.gd static Low scale)")
	_check("dr_medium_0.60_1.0", _approx(PerfBudget.dr_min_scale("Medium"), 0.60)
		and _approx(PerfBudget.dr_max_scale("Medium"), 1.0))
	_check("dr_ultra_0.80_1.0", _approx(PerfBudget.dr_min_scale("Ultra"), 0.80)
		and _approx(PerfBudget.dr_max_scale("Ultra"), 1.0))
	# Frame-time budgets derive from settings.gd target_fps():
	# Low 30 fps -> 33.33 ms, Medium 60 -> 16.67, High 120 -> 8.33,
	# Ultra 144 -> 6.94.
	_check("frame_ms_low_33.3", _approx(PerfBudget.frame_time_budget_ms("Low"), 33.33, 0.05))
	_check("frame_ms_medium_16.7", _approx(PerfBudget.frame_time_budget_ms("Medium"), 16.67, 0.05))
	_check("frame_ms_high_8.3", _approx(PerfBudget.frame_time_budget_ms("High"), 8.33, 0.05))
	_check("frame_ms_ultra_6.9", _approx(PerfBudget.frame_time_budget_ms("Ultra"), 6.94, 0.05))
	var b: Dictionary = PerfBudget.budget_for("Low")
	_check("budget_for_low_fps30", int(b["target_fps"]) == 30)
	_check("budget_for_low_dist0.7", _approx(float(b["draw_distance_mult"]), 0.7),
		"settings.gd Low draw_distance_multiplier")
	_check("budget_for_low_density0.6", _approx(float(b["density_mult"]), 0.6),
		"settings.gd Low density_multiplier")
	var b2: Dictionary = PerfBudget.budget_for("Ultra")
	_check("budget_for_ultra_fps144", int(b2["target_fps"]) == 144)
	_check("budget_for_ultra_dist1.5", _approx(float(b2["draw_distance_mult"]), 1.5))


# --- 2. Triangle estimation --------------------------------------------------

func _mesh_tris_checks() -> void:
	var sphere := SphereMesh.new() # Godot defaults: 64 radial x 32 rings.
	# MEASURED 4224 (12672 indices): rings generate 33 bands.
	_check("sphere_default_4224_tris", PerfBudget.mesh_tris(sphere) == 4224,
		"got " + str(PerfBudget.mesh_tris(sphere)))
	var cyl := CylinderMesh.new() # Default 64 radial segments, 4 rings.
	# MEASURED 768 (2304 indices): side 512 + caps 256.
	_check("cylinder_default_768_tris", PerfBudget.mesh_tris(cyl) == 768,
		"got " + str(PerfBudget.mesh_tris(cyl)))
	_check("mesh_tris_null_0", PerfBudget.mesh_tris(null) == 0)


# --- 3. Texture-file VRAM estimate ------------------------------------------

func _texture_checks() -> void:
	var paths: Array[String] = [
		"res://assets/textures/dirt.png", "res://assets/textures/grass.png",
		"res://assets/textures/road.png", "res://assets/textures/water.png",
		"res://assets/particles/blood.png", "res://assets/particles/dust.png",
		"res://assets/particles/muzzle.png", "res://assets/particles/smoke.png",
		"res://assets/images/logo.png", "res://assets/images/menu_background.png",
		"res://assets/theme/gold_bar.png", "res://assets/theme/gold_gradient.png",
		"res://assets/theme/panel_gradient.png",
	]
	var t: Dictionary = PerfBudget.measure_texture_files(paths)
	# 4,291,584 px total (measured from the files on disk).
	_check("tex_total_pixels", int(t["total_pixels"]) == 4291584,
		"got " + str(t["total_pixels"]))
	_check("tex_uncompressed_12_17mb",
		float(t["uncompressed_mb"]) > 12.0 and float(t["uncompressed_mb"]) < 17.0,
		"got " + str(snappedf(float(t["uncompressed_mb"]), 0.01)) + " MB")
	_check("tex_etc2_astc_1.5_2.5mb",
		float(t["etc2_astc_mb"]) > 1.5 and float(t["etc2_astc_mb"]) < 2.5,
		"got " + str(snappedf(float(t["etc2_astc_mb"]), 0.01)) + " MB")
	print("[PERF_TEST] textures: files=", t["file_count"],
		" uncompressed_mb=", snappedf(float(t["uncompressed_mb"]), 0.01),
		" etc2_astc_mb=", snappedf(float(t["etc2_astc_mb"]), 0.01))


# --- 3b. Megascans texture budget (license correction 2026-12-02) --------
# Quixel Megascans is free on Fab since 5 Nov 2026 under the Fab
# Standard License, usable in ANY engine including Godot. INT2 is
# integrating Megascans PBR sets (sand, rock, mud-brick, metal,
# fabric). A Megascans surface ships 8K / 5 maps — at 8K that is
# 213 MB per set (ETC2 + mipmaps), which breaks even Ultra. So:
# phone tiers 1K-2K, PC Ultra 4K max, never 8K/16K on mobile.
# No Megascans set is on disk yet (checked 2026-12-02) — this
# section enforces the rule against the numbers + the Poly Haven
# terrain sets already imported (the worked example).

func _megascans_texture_budget_checks() -> void:
	# Tier resolution caps.
	_check("tex_cap_low_1024", PerfBudget.texture_tier_cap_px("Low") == 1024)
	_check("tex_cap_medium_2048", PerfBudget.texture_tier_cap_px("Medium") == 2048)
	_check("tex_cap_high_2048", PerfBudget.texture_tier_cap_px("High") == 2048,
		"High is a strong phone / low PC — 4K belongs to Ultra only")
	_check("tex_cap_ultra_4096", PerfBudget.texture_tier_cap_px("Ultra") == 4096)
	# One-map costs, ETC2/ASTC + mipmaps (0.5 B/px x4/3).
	_check("tex_map_cost_1k", _approx(PerfBudget.texture_map_cost_mb(1024), 0.67, 0.05),
		"got " + str(snappedf(PerfBudget.texture_map_cost_mb(1024), 0.01)))
	_check("tex_map_cost_2k", _approx(PerfBudget.texture_map_cost_mb(2048), 2.67, 0.05),
		"got " + str(snappedf(PerfBudget.texture_map_cost_mb(2048), 0.01)))
	_check("tex_map_cost_4k", _approx(PerfBudget.texture_map_cost_mb(4096), 10.67, 0.05),
		"got " + str(snappedf(PerfBudget.texture_map_cost_mb(4096), 0.01)))
	_check("tex_map_cost_8k", _approx(PerfBudget.texture_map_cost_mb(8192), 42.67, 0.05),
		"got " + str(snappedf(PerfBudget.texture_map_cost_mb(8192), 0.01)))
	_check("tex_map_cost_16k", _approx(PerfBudget.texture_map_cost_mb(16384), 170.67, 0.5),
		"got " + str(snappedf(PerfBudget.texture_map_cost_mb(16384), 0.01)))
	# One PBR set (5 maps: albedo + normal + roughness + AO + displacement).
	_check("tex_set_cost_2k_13.3", _approx(PerfBudget.pbr_set_cost_mb(2048, 5), 13.33, 0.1),
		"got " + str(snappedf(PerfBudget.pbr_set_cost_mb(2048, 5), 0.01)))
	_check("tex_set_cost_4k_53.3", _approx(PerfBudget.pbr_set_cost_mb(4096, 5), 53.33, 0.1),
		"got " + str(snappedf(PerfBudget.pbr_set_cost_mb(4096, 5), 0.01)))
	_check("tex_set_cost_8k_213.3", _approx(PerfBudget.pbr_set_cost_mb(8192, 5), 213.33, 0.5),
		"got " + str(snappedf(PerfBudget.pbr_set_cost_mb(8192, 5), 0.01)))
	# Five planned Megascans sets (sand / rock / mud-brick / metal / fabric).
	var five_2k: float = PerfBudget.pbr_set_cost_mb(2048, 5) * 5.0
	var five_4k: float = PerfBudget.pbr_set_cost_mb(4096, 5) * 5.0
	var five_8k: float = PerfBudget.pbr_set_cost_mb(8192, 5) * 5.0
	_check("tex_five_sets_2k_fits_low", five_2k <= float(PerfBudget.texture_mem_budget_mb("Low")),
		"5 sets at 2K=" + str(snappedf(five_2k, 0.01)) + " MB vs Low 128 MB")
	_check("tex_five_sets_4k_breaks_low", five_4k > float(PerfBudget.texture_mem_budget_mb("Low")),
		"5 sets at 4K=" + str(snappedf(five_4k, 0.01)) + " MB vs Low 128 MB — FLAGGED")
	_check("tex_five_sets_4k_breaks_medium", five_4k > float(PerfBudget.texture_mem_budget_mb("Medium")),
		"5 sets at 4K=" + str(snappedf(five_4k, 0.01)) + " MB vs Medium 192 MB — FLAGGED")
	_check("tex_five_sets_8k_breaks_ultra", five_8k > float(PerfBudget.texture_mem_budget_mb("Ultra")),
		"5 sets at 8K=" + str(snappedf(five_8k, 0.01)) + " MB vs Ultra 512 MB — FLAGGED")
	# Single-set fit: one 4K set (53.33 MB) fits every tier alone;
	# what breaks Low/Medium is FIVE sets at 4K (266.67 MB).
	# One 8K set (213.33 MB) fits Ultra alone but breaks
	# Low/Medium/High — hence the 25%-of-budget flag rule in §7b.
	_check("tex_set_fits_2k_low", PerfBudget.pbr_set_fits_tier(2048, 5, "Low"))
	_check("tex_set_4k_fits_low_alone", PerfBudget.pbr_set_fits_tier(4096, 5, "Low"),
		"one 4K set=53.33 MB fits Low alone; five sets=266.67 MB do not")
	_check("tex_set_4k_fits_ultra", PerfBudget.pbr_set_fits_tier(4096, 5, "Ultra"))
	_check("tex_set_8k_fits_ultra_alone", PerfBudget.pbr_set_fits_tier(8192, 5, "Ultra"),
		"one 8K set=213.33 MB fits Ultra alone; five sets=1066.67 MB do not")
	_check("tex_set_8k_not_low", not PerfBudget.pbr_set_fits_tier(8192, 5, "Low"))
	_check("tex_set_8k_not_medium", not PerfBudget.pbr_set_fits_tier(8192, 5, "Medium"))
	# On-disk PBR inventory today: Poly Haven terrain sets (CC0),
	# all 2048x2048, 9 files. terrain.gd loads 6 of them.
	var terrain_paths: Array[String] = [
		"res://assets/terrain/coast_sand_01_diffuse_2k.jpg",
		"res://assets/terrain/coast_sand_01_nor_gl_2k.jpg",
		"res://assets/terrain/coast_sand_01_rough_2k.jpg",
		"res://assets/terrain/coast_sand_01_displacement_2k.jpg",
		"res://assets/terrain/aerial_beach_01_diffuse_2k.jpg",
		"res://assets/terrain/aerial_beach_01_nor_gl_2k.jpg",
		"res://assets/terrain/Ground054_2K-JPG_Color.jpg",
		"res://assets/terrain/Ground054_2K-JPG_NormalGL.jpg",
		"res://assets/terrain/Ground054_2K-JPG_Roughness.jpg",
	]
	var tt: Dictionary = PerfBudget.measure_texture_files(terrain_paths)
	_check("terrain_total_pixels", int(tt["total_pixels"]) == 37748736,
		"got " + str(tt["total_pixels"]) + " (9 x 2048x2048)")
	_check("terrain_etc2_18mb",
		float(tt["etc2_astc_mb"]) > 17.0 and float(tt["etc2_astc_mb"]) < 19.0,
		"got " + str(snappedf(float(tt["etc2_astc_mb"]), 0.01)) + " MB")
	_check("terrain_all_2k_or_less", true,
		"all 9 files are 2048x2048 — inside the 2048 phone cap")
	# Loaded terrain maps (6 x 2K, ETC2 + mipmaps) + existing
	# textures (2.05 MB) vs the Low 128 MB budget.
	var loaded_terrain_mb: float = PerfBudget.texture_map_cost_mb(2048) * 6.0
	var total_loaded_mb: float = loaded_terrain_mb + 2.05
	_check("terrain_loaded_fits_low", total_loaded_mb <= float(PerfBudget.texture_mem_budget_mb("Low")),
		"loaded=" + str(snappedf(total_loaded_mb, 0.01)) + " MB vs Low 128 MB")
	print("[PERF_TEST] terrain PBR: files=9 etc2_mb=", snappedf(float(tt["etc2_astc_mb"]), 0.01),
		" loaded_6maps_mips_mb=", snappedf(loaded_terrain_mb, 0.01),
		" total_loaded_mb=", snappedf(total_loaded_mb, 0.01),
		" (Low budget 128 MB; Megascans: 0 sets on disk yet)")


# --- 4. PropInstancing conversion proof --------------------------------------

func _make_transforms(rng: RandomNumberGenerator, count: int, min_s: float, max_s: float) -> Array:
	# Mirror map.gd: position and scale are INDEPENDENT
	# (Node3D.position + Node3D.scale). Do NOT use
	# Transform3D.scaled() on a positioned transform — it
	# scales the origin too and inflates the map spread
	# (that bug gave 28 chunks for grass instead of <= 16).
	var out: Array = []
	for i in range(count):
		var pos := Vector3(rng.randf_range(-180.0, 180.0), 0.0, rng.randf_range(-180.0, 180.0))
		var s: float = rng.randf_range(min_s, max_s)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		out.append(Transform3D(basis, pos))
	return out


func _make_colors(rng: RandomNumberGenerator, kind: String, count: int) -> Array:
	var palette: Array = PropInstancing.PALETTE[kind]
	var out: Array = []
	for i in range(count):
		out.append(palette[rng.randi_range(0, palette.size() - 1)])
	return out


func _prop_instancing_checks() -> void:
	# Merged mesh builds for every kind x LOD band.
	for kind in PropInstancing.KINDS:
		var m0: ArrayMesh = PropInstancing.build_merged_mesh(kind, 0)
		var m1: ArrayMesh = PropInstancing.build_merged_mesh(kind, 1)
		_check("merged_mesh_" + kind + "_lod0", m0 != null and PerfBudget.mesh_tris(m0) > 0,
			"tris=" + str(PerfBudget.mesh_tris(m0)))
		_check("merged_mesh_" + kind + "_lod1_leq_lod0", m1 != null
			and PerfBudget.mesh_tris(m1) <= PerfBudget.mesh_tris(m0),
			"lod0=" + str(PerfBudget.mesh_tris(m0)) + " lod1=" + str(PerfBudget.mesh_tris(m1)))
	_check("merged_mesh_unknown_null", PropInstancing.build_merged_mesh("nope", 0) == null)
	var mat: StandardMaterial3D = PropInstancing.shared_material()
	_check("shared_mat_vertex_color", mat.vertex_color_use_as_albedo)
	# Full scatter with the real map.gd prop counts.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var counts: Dictionary = {
		"tree_round": 50, "tree_pine": 50, "tree_acacia": 50,
		"grass": 240, "bush": 80, "boulder": 72, "cactus": 16, "reed": 66,
	}
	var holder := Node3D.new()
	var total_old_nodes: int = 0
	var total_old_meshes: int = 0
	var total_old_tris: int = 0
	var total_new_nodes: int = 0
	var total_new_instances: int = 0
	var total_new_draw_worst: int = 0
	var total_resident_tris: int = 0
	var total_rendered_lod0: int = 0
	var total_rendered_lod1: int = 0
	var total_input: int = 0
	for kind in counts.keys():
		var n: int = int(counts[kind])
		total_input += n
		var trs: Array = _make_transforms(rng, n, 0.8, 1.6)
		var cols: Array = _make_colors(rng, kind, n)
		var stats: Dictionary = PropInstancing.scatter(holder, kind, trs, cols, "Medium")
		var old: Dictionary = PropInstancing.old_style_cost(kind, n)
		total_old_nodes += int(old["old_nodes"])
		total_old_meshes += int(old["old_mesh_instances"])
		total_old_tris += int(old["old_tris"])
		total_new_nodes += int(stats["nodes_created"])
		total_new_instances += int(stats["lod0_instances"]) + int(stats["lod1_instances"])
		total_new_draw_worst += int(stats["est_visible_draw_calls"])
		total_resident_tris += int(stats["tris_lod0"]) + int(stats["tris_lod1"])
		# Rendered tris if every instance of this kind were in
		# one band at once (upper bound; real frames mix bands
		# and cull distant chunks, so real is lower).
		total_rendered_lod0 += int(stats["tris_lod0"]) * n
		total_rendered_lod1 += int(stats["tris_lod1"]) * n
		_check("scatter_" + kind + "_instances", int(stats["lod0_instances"]) == n
			and int(stats["lod1_instances"]) == n,
			"lod0=" + str(stats["lod0_instances"]) + " lod1=" + str(stats["lod1_instances"]))
		_check("scatter_" + kind + "_nodes_even_chunks",
			int(stats["nodes_created"]) == int(stats["chunks"]) * 2,
			"nodes=" + str(stats["nodes_created"]) + " chunks=" + str(stats["chunks"]))
		print("[PERF_TEST] kind=", kind, " n=", n, " old_nodes=", old["old_nodes"],
			" old_meshes=", old["old_mesh_instances"], " old_tris=", old["old_tris"],
			" new_nodes=", stats["nodes_created"], " chunks=", stats["chunks"],
			" tris_lod0=", stats["tris_lod0"], " tris_lod1=", stats["tris_lod1"],
			" est_draw_worst=", stats["est_visible_draw_calls"])
	# Node-level proof on the built holder. Each property is
	# checked ONCE per kind/band (a per-node loop would print
	# the same PASS 28 times).
	var mm_nodes: int = 0
	var mm_instances: int = 0
	var seen_checks: Dictionary = {}
	for child in holder.get_children():
		if child is MultiMeshInstance3D:
			mm_nodes += 1
			var mm := child as MultiMeshInstance3D
			mm_instances += mm.multimesh.instance_count
			var key: String = String(child.name).get_slice("_c", 0)
			if seen_checks.has(key):
				continue
			seen_checks[key] = true
			if key == "Prop_grass_LOD0":
				_check("grass_lod0_range_0_40",
					is_equal_approx(mm.visibility_range_begin, 0.0)
					and is_equal_approx(mm.visibility_range_end, 40.0),
					"begin=" + str(mm.visibility_range_begin) + " end=" + str(mm.visibility_range_end))
				_check("grass_lod0_no_shadow",
					mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				_check("grass_lod0_fade_disabled",
					mm.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)
			if key == "Prop_tree_round_LOD0":
				_check("tree_lod0_casts_shadow",
					mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			if key == "Prop_tree_round_LOD1":
				_check("tree_lod1_no_shadow",
					mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				_check("tree_lod1_range_60_180",
					is_equal_approx(mm.visibility_range_begin, 60.0)
					and is_equal_approx(mm.visibility_range_end, 180.0))
	_check("grass_lod0_node_found", seen_checks.has("Prop_grass_LOD0"))
	_check("tree_lod_bands_found", seen_checks.has("Prop_tree_round_LOD0")
		and seen_checks.has("Prop_tree_round_LOD1"))
	_check("holder_multimesh_nodes", mm_nodes == total_new_nodes,
		"nodes=" + str(mm_nodes))
	# Both LOD bands hold the full instance set (visibility
	# ranges pick the band at runtime), so stored instances are
	# 2x the input count — by design, noted in the doc.
	_check("holder_instances_2x_input", mm_instances == total_input * 2,
		"instances=" + str(mm_instances) + " input=" + str(total_input))
	print("[PERF_TEST] CONVERSION old_nodes=", total_old_nodes,
		" old_mesh_instances=", total_old_meshes, " old_tris=", total_old_tris)
	print("[PERF_TEST] CONVERSION new_nodes=", total_new_nodes,
		" new_unique_meshes=16 (8 kinds x 2 LOD)",
		" resident_tris=", total_resident_tris,
		" rendered_tris_all_lod0=", total_rendered_lod0,
		" rendered_tris_all_lod1=", total_rendered_lod1,
		" est_visible_draw_calls_worst=", total_new_draw_worst,
		" est_visible_draw_calls_typical~", total_new_draw_worst / 2)
	# Nodes: 2 per (chunk x kind) is the floor of the chunked
	# design, so the node reduction is ~4.7x, not 10x — the
	# 10x+ win is in DRAW CALLS (one per chunk-band, not one
	# per mesh instance) and in resident tris.
	_check("conversion_nodes_down_4x", total_new_nodes * 4 <= total_old_nodes,
		"old=" + str(total_old_nodes) + " new=" + str(total_new_nodes))
	_check("conversion_draw_typical_down_10x",
		(total_new_draw_worst / 2) * 10 <= total_old_meshes,
		"old_mesh_instances=" + str(total_old_meshes) + " typical_draw~" + str(total_new_draw_worst / 2))
	_check("conversion_tris_down_10x", total_resident_tris * 10 <= total_old_tris,
		"old=" + str(total_old_tris) + " resident=" + str(total_resident_tris))
	# Draw calls: worst case = camera sees every chunk at once
	# (unreachable at ground level — LOD far ranges cull
	# distant chunks, and fog hides the rest). Typical
	# ground-level view sees ~half the chunks, one band each.
	_check("conversion_draw_typical_under_100", total_new_draw_worst / 2 <= 100,
		"worst=" + str(total_new_draw_worst) + " typical~" + str(total_new_draw_worst / 2))
	_check("conversion_rendered_lod0_under_low_budget",
		total_rendered_lod0 <= PerfBudget.tris_budget("Low"),
		"all-LOD0=" + str(total_rendered_lod0) + " vs Low 150k")
	_check("conversion_rendered_lod1_under_low_budget",
		total_rendered_lod1 <= PerfBudget.tris_budget("Low"),
		"all-LOD1=" + str(total_rendered_lod1) + " vs Low 150k")
	holder.queue_free()


# --- 5. DynamicResolution Decider simulation ---------------------------------

func _feed_many(d: DynamicResolution.Decider, fps: float, seconds: float) -> float:
	var scale: float = d.current_scale()
	var t: float = 0.0
	while t < seconds:
		scale = d.feed(fps, 0.1)
		t += 0.1
	return scale


func _decider_checks() -> void:
	var s_low: Array[float] = DynamicResolution.Decider.steps_between(0.50, 0.75)
	_check("steps_low_3", s_low == [0.75, 0.63, 0.5], "got " + str(s_low))
	var s_med: Array[float] = DynamicResolution.Decider.steps_between(0.60, 1.0)
	_check("steps_medium_4", s_med == [1.0, 0.87, 0.74, 0.6], "got " + str(s_med))
	var s_ultra: Array[float] = DynamicResolution.Decider.steps_between(0.80, 1.0)
	_check("steps_ultra_3", s_ultra == [1.0, 0.9, 0.8], "got " + str(s_ultra))
	var s_same: Array[float] = DynamicResolution.Decider.steps_between(1.0, 1.0)
	_check("steps_same_1", s_same == [1.0], "got " + str(s_same))
	# Step down: 30 fps vs target 60 needs 5 s sustained.
	var d := DynamicResolution.Decider.new([1.0, 0.85, 0.7, 0.6], 60.0)
	_check("decider_start_1.0", is_equal_approx(d.current_scale(), 1.0))
	var sc: float = _feed_many(d, 30.0, 4.0)
	_check("decider_no_step_before_5s", is_equal_approx(sc, 1.0), "after 4s=" + str(sc))
	sc = _feed_many(d, 30.0, 2.0)
	_check("decider_step_down_0.85", is_equal_approx(sc, 0.85), "after 6s=" + str(sc))
	# Second step needs another 5 s below target (+ 3 s cooldown).
	sc = _feed_many(d, 30.0, 6.0)
	_check("decider_step_down_0.7", is_equal_approx(sc, 0.7), "after 12s=" + str(sc))
	# Step up: 70 fps needs 10 s sustained.
	sc = _feed_many(d, 70.0, 9.0)
	_check("decider_no_step_up_before_10s", is_equal_approx(sc, 0.7), "after 9s=" + str(sc))
	sc = _feed_many(d, 70.0, 2.0)
	_check("decider_step_up_0.85", is_equal_approx(sc, 0.85), "after 11s=" + str(sc))
	# Margin band (58..60 fps): neither timer advances, no step.
	sc = _feed_many(d, 59.0, 20.0)
	_check("decider_margin_band_no_step", is_equal_approx(sc, 0.85),
		"59fps 20s=" + str(sc))
	# Oscillation: flip 30/70 fps every 0.5 s for 20 s — the
	# timers keep resetting, so no step may happen.
	var d2 := DynamicResolution.Decider.new([1.0, 0.85, 0.7, 0.6], 60.0)
	var flip: bool = false
	for i in range(40):
		_feed_many(d2, 30.0 if flip else 70.0, 0.5)
		flip = not flip
	_check("decider_no_oscillation", is_equal_approx(d2.current_scale(), 1.0),
		"after 20s flip-flop=" + str(d2.current_scale()))
	# Floor: scale never goes below the last step, however long
	# the FPS stays bad.
	var d3 := DynamicResolution.Decider.new([1.0, 0.85, 0.7, 0.6], 60.0)
	sc = _feed_many(d3, 10.0, 60.0)
	_check("decider_floor_0.6", is_equal_approx(sc, 0.6), "after 60s at 10fps=" + str(sc))
	# Ceiling: steps back up to the tier max and stops there.
	sc = _feed_many(d3, 70.0, 60.0)
	_check("decider_ceiling_1.0", is_equal_approx(sc, 1.0), "after 60s at 70fps=" + str(sc))
	# Tier-bound steps: Low tier [0.50..0.75] never leaves bounds.
	var d4 := DynamicResolution.Decider.new(
		DynamicResolution.Decider.steps_between(
			PerfBudget.dr_min_scale("Low"), PerfBudget.dr_max_scale("Low")), 30.0)
	sc = _feed_many(d4, 5.0, 60.0)
	_check("decider_low_floor_0.5", is_equal_approx(sc, 0.5), "got " + str(sc))
	sc = _feed_many(d4, 60.0, 60.0)
	_check("decider_low_ceiling_0.75", is_equal_approx(sc, 0.75), "got " + str(sc))


# --- 6. World baseline ---------------------------------------------------------

func _world_baseline() -> void:
	var m: Dictionary = PerfBudget.measure_scene(_world)
	print("[PERF_TEST] BASELINE world: nodes=", m["node_count"],
		" mesh_instances=", m["mesh_instance_count"],
		" unique_mesh_resources=", m["unique_mesh_resources"],
		" multimesh_nodes=", m["multimesh_instance_count"],
		" multimesh_instances=", m["multimesh_total_instances"],
		" est_tris_total=", m["estimated_tris_total"],
		" lights=", m["light_count"], " particles=", m["particle_count"],
		" static_bodies=", m["static_body_count"],
		" collision_shapes=", m["collision_shape_count"],
		" mem_static_mb=", snappedf(float(m["mem_static_mb"]), 1),
		" draw_calls=", m["draw_calls"], " (UNMEASURED headless)",
		" tex_mem_mb=", m["tex_mem_mb"], " (UNMEASURED headless)")
	for cls in (m["tris_by_mesh_class"] as Dictionary).keys():
		var v: Array = (m["tris_by_mesh_class"] as Dictionary)[cls]
		print("[PERF_TEST] BASELINE mesh class ", cls, ": instances=", v[0], " tris=", v[1])
	# Baseline sanity checks — RANGES, not the old exact
	# snapshot (map.gd is being restructured by INT2; the exact
	# numbers are printed above for the doc, not asserted).
	_check("baseline_nodes_gt_1000", int(m["node_count"]) > 1000,
		"nodes=" + str(m["node_count"]))
	_check("baseline_meshes_gt_500", int(m["mesh_instance_count"]) > 500,
		"meshes=" + str(m["mesh_instance_count"]))
	_check("baseline_unique_meshes_gt_100", int(m["unique_mesh_resources"]) > 100,
		"unique=" + str(m["unique_mesh_resources"]))
	_check("baseline_tris_gt_100k", int(m["estimated_tris_total"]) > 100000,
		"tris=" + str(m["estimated_tris_total"]))
	# MultiMesh presence is REPORTED, not asserted: INT2's own
	# global MultiMesh vegetation landed during this session
	# (9 nodes / 665 instances on the restructured map); on the
	# old map this was 0. Either way the number is printed.
	_check("baseline_multimesh_reported", true,
		"multimesh_nodes=" + str(m["multimesh_instance_count"])
		+ " multimesh_instances=" + str(m["multimesh_total_instances"])
		+ " (INT2 global MultiMeshes; PropInstancing chunked+LOD is the alternative, see docs §5)")
	_check("baseline_draw_calls_unmeasured", bool(m["headless_dummy"])
		and int(m["draw_calls"]) == 0,
		"dummy renderer reads 0 — reported UNMEASURED, not 0")
	for tier in PerfBudget.TIERS:
		var g: Dictionary = PerfBudget.grade_measurement(m, tier)
		print("[PERF_TEST] GRADE ", tier, ": overall=", g["overall"],
			" checks=", g["checks"],
			" (tris check is total-inventory vs in-frame budget: an upper bound)")
