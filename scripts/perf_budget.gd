extends RefCounted
class_name PerfBudget
## Performance budgets + runtime measurement API (PERF1, 2026-12-02).
##
## The budget numbers live HERE (one place) and are agreed with
## INT4's tier system in scripts/settings.gd — the fps targets,
## draw-distance and density multipliers are READ from
## SettingsManager, never re-declared. PerfBudget ADDS the
## numbers settings.gd does not own: draw calls, triangles in
## frame, texture memory, particle counts, physics bodies,
## dynamic-resolution scale bounds. If a tier value in
## settings.gd changes, the budgets that derive from it move
## with it; the added numbers below are the ones INT4 must
## confirm (see docs/performance-budget.md §2, open item #1).
##
## Honest measurement limits (headless):
##   * Headless Godot runs the DUMMY renderer: Performance
##     RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
##     RENDER_TOTAL_PRIMITIVES_IN_FRAME, RENDER_TEXTURE_MEM_USED
##     and RENDER_VIDEO_MEM_USED all read 0. They are reported
##     as UNMEASURED, never as 0 = PASS.
##   * What headless CAN measure (and this file does): node
##     counts, MeshInstance3D / MultiMeshInstance3D counts,
##     UNIQUE mesh resources (the instancing smoking gun),
##     estimated total triangles from mesh surface arrays,
##     lights, particles, static bodies, MEMORY_STATIC, scene
##     build time, and texture-file VRAM estimates.
##   * Real draw calls, in-frame triangles, GPU frame time and
##     phone FPS are measurable ONLY on a device (Redmi 13C +
##     editor profiler / Perfetto). Nothing here claims them.

## --- Budget table (per tier) -------------------------------------------
## Sources: R6 mega-engine-systems.md §5.1 (field-guide budgets:
## ~100 draw calls, 150-250k tris, 512 MB RAM, 16.6 ms frame on
## Redmi-class phones) and R2 mega-world-terrain.md §9-10
## (<10 vegetation draw calls, <150k tris on screen).
## Low/Medium are the phone tiers; High is a strong phone / low
## PC; Ultra is PC only (auto-detect never picks it on mobile).

const DRAW_CALLS := {"Low": 100, "Medium": 120, "High": 200, "Ultra": 400}
const TRIS_IN_FRAME := {"Low": 150000, "Medium": 250000, "High": 500000, "Ultra": 1500000}
const TEXTURE_MEM_MB := {"Low": 128, "Medium": 192, "High": 256, "Ultra": 512}
const PARTICLES_MAX := {"Low": 150, "Medium": 300, "High": 500, "Ultra": 1000}
## R6 §5.1: <=64 active rigid bodies, <=2 ragdolls at once.
const PHYSICS_ACTIVE_BODIES := 64
## R6 §5.1: ~512 MB total app budget on a 4 GB phone.
const RAM_TOTAL_MB := 512
## Dynamic-resolution scale bounds. MAX equals the static
## scaling_3d_scale settings.gd applies per tier (Low 0.75,
## Medium/High/Ultra 1.0) so DynamicResolution never fights the
## tier; MIN is the floor the scaler may drop to under load.
## NOTE (open item for INT4): the Low floor 0.50 goes BELOW
## settings.gd's static 0.75 — confirm or change it there.
const DR_MIN_SCALE := {"Low": 0.50, "Medium": 0.60, "High": 0.70, "Ultra": 0.80}
const DR_MAX_SCALE := {"Low": 0.75, "Medium": 1.0, "High": 1.0, "Ultra": 1.0}
## Frame-time budget in ms, derived from the tier fps target.
## (Low 30 fps -> 33.3 ms; Medium 60 -> 16.6; High 120 -> 8.3;
##  Ultra 144 -> 6.9.)

## --- Texture resolution caps + PBR-set costs (Megascans) ------------
## Added 2026-12-02 (license correction): Quixel Megascans is
## free on Fab since 5 Nov 2026 under the Fab Standard License,
## usable in ANY engine including Godot. INT2 is integrating
## Megascans PBR sets (sand, rock, mud-brick, metal, fabric).
## A Megascans surface ships 8K with 5 maps (albedo, normal,
## roughness, AO, displacement) — at 8K that is 5 x 42.7 MB =
## 213 MB per set WITH mipmaps (ETC2/ASTC), which breaks even
## the Ultra budget. So the caps below are ENFORCED, not
## advisory: phone tiers 1K-2K, PC Ultra 4K max, never 8K/16K
## on mobile. See docs/performance-budget.md §7b for the full
## cost table + the per-set record INT2 fills in on import.
## Max texture edge (px) per tier. High is 2048, not 4096:
## High is a strong phone / low PC — 4K belongs to Ultra only.
const TEXTURE_TIER_CAP_PX := {"Low": 1024, "Medium": 2048, "High": 2048, "Ultra": 4096}
## ETC2/ASTC = 4 bits/px = 0.5 byte/px; uncompressed RGB = 3.
## A mip chain adds 1/3 (x4/3). All costs below are per SQUARE
## map; a PBR set multiplies by its map count (typically 5).

const TIERS: Array[String] = ["Low", "Medium", "High", "Ultra"]


static func is_valid_tier(tier: String) -> bool:
	return tier in TIERS


static func draw_call_budget(tier: String) -> int:
	return int(DRAW_CALLS.get(tier, DRAW_CALLS["Medium"]))


static func tris_budget(tier: String) -> int:
	return int(TRIS_IN_FRAME.get(tier, TRIS_IN_FRAME["Medium"]))


static func texture_mem_budget_mb(tier: String) -> int:
	return int(TEXTURE_MEM_MB.get(tier, TEXTURE_MEM_MB["Medium"]))


static func particle_budget(tier: String) -> int:
	return int(PARTICLES_MAX.get(tier, PARTICLES_MAX["Medium"]))


static func dr_min_scale(tier: String) -> float:
	return float(DR_MIN_SCALE.get(tier, DR_MIN_SCALE["Medium"]))


static func dr_max_scale(tier: String) -> float:
	return float(DR_MAX_SCALE.get(tier, DR_MAX_SCALE["Medium"]))


## Max texture edge in px for a tier (Megascans rule, §7b).
static func texture_tier_cap_px(tier: String) -> int:
	return int(TEXTURE_TIER_CAP_PX.get(tier, TEXTURE_TIER_CAP_PX["Medium"]))


## VRAM cost (MB) of ONE square texture map at `resolution_px`
## edge. `compressed` = ETC2/ASTC (0.5 B/px, what Android ships
## with import_etc2_astc=true); false = uncompressed RGB (3 B/px).
## `mipmaps` adds the mip chain (x4/3). Examples (compressed +
## mipmaps): 1K = 0.67 MB, 2K = 2.67 MB, 4K = 10.67 MB,
## 8K = 42.67 MB, 16K = 170.67 MB.
static func texture_map_cost_mb(resolution_px: int, compressed: bool = true, mipmaps: bool = true) -> float:
	var bpp: float = 0.5 if compressed else 3.0
	var cost: float = float(resolution_px * resolution_px) * bpp / 1048576.0
	if mipmaps:
		cost *= 4.0 / 3.0
	return cost


## VRAM cost (MB) of one full PBR set (e.g. a Megascans surface:
## albedo + normal + roughness + AO + displacement = 5 maps) at
## `resolution_px`. 5 maps at 2K = 13.33 MB, at 4K = 53.33 MB,
## at 8K = 213.33 MB (compressed + mipmaps).
static func pbr_set_cost_mb(resolution_px: int, map_count: int, compressed: bool = true, mipmaps: bool = true) -> float:
	return texture_map_cost_mb(resolution_px, compressed, mipmaps) * float(map_count)


## True when a PBR set at `resolution_px` with `map_count` maps
## fits inside a tier's texture-memory budget on its own.
static func pbr_set_fits_tier(resolution_px: int, map_count: int, tier: String) -> bool:
	return pbr_set_cost_mb(resolution_px, map_count) <= float(texture_mem_budget_mb(tier))


## Frame-time budget (ms) for a tier, from INT4's target_fps().
static func frame_time_budget_ms(tier: String) -> float:
	var s := SettingsManager.new()
	s.quality = tier
	var fps: int = s.target_fps()
	if fps <= 0:
		return 16.6
	return 1000.0 / float(fps)


## The whole budget table for one tier, as a Dictionary.
static func budget_for(tier: String) -> Dictionary:
	var s := SettingsManager.new()
	s.quality = tier
	return {
		"tier": tier,
		"target_fps": s.target_fps(),
		"frame_time_ms": frame_time_budget_ms(tier),
		"draw_calls": draw_call_budget(tier),
		"tris_in_frame": tris_budget(tier),
		"texture_mem_mb": texture_mem_budget_mb(tier),
		"particles_max": particle_budget(tier),
		"physics_active_bodies": PHYSICS_ACTIVE_BODIES,
		"ram_total_mb": RAM_TOTAL_MB,
		"draw_distance_mult": s.draw_distance_multiplier(),
		"density_mult": s.density_multiplier(),
		"dr_min_scale": dr_min_scale(tier),
		"dr_max_scale": dr_max_scale(tier),
	}


## True when this run uses the dummy (headless) renderer, i.e.
## when draw-call / primitive / GPU-memory monitors are 0 by
## construction and must be reported UNMEASURED, not 0.
static func is_headless_dummy_renderer() -> bool:
	return RenderingServer.get_video_adapter_name() == ""


## --- Triangle estimation -------------------------------------------------
## Estimated triangles in one mesh (sum over surfaces). Uses the
## index array when present, else the vertex array. Works
## headless because it reads mesh resource data, not the GPU.
static func mesh_tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total: int = 0
	for si in range(mesh.get_surface_count()):
		var arr: Array = mesh.surface_get_arrays(si)
		if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
			total += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		elif arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
			total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


## --- Scene measurement ---------------------------------------------------
## Walks a scene tree and counts everything the headless run can
## measure honestly. Returns a Dictionary; see docs for keys.
## NOTE: "estimated_tris_total" is the WHOLE scene inventory
## (every mesh summed), NOT in-frame triangles — frustum
## culling removes much of it at runtime, and headless cannot
## tell how much. Compare it against the in-frame budget only
## as an upper bound: if the total inventory is already under
## the budget, the in-frame number is safe; if it is over, the
## scene needs culling/instancing work (which is the case now).
static func measure_scene(root: Node) -> Dictionary:
	var m: Dictionary = {
		"node_count": 0,
		"mesh_instance_count": 0,
		"unique_mesh_resources": 0,
		"multimesh_instance_count": 0,
		"multimesh_total_instances": 0,
		"estimated_tris_total": 0,
		"tris_by_mesh_class": {},
		"light_count": 0,
		"particle_count": 0,
		"static_body_count": 0,
		"collision_shape_count": 0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives_in_frame": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"mem_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"tex_mem_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"video_mem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"headless_dummy": is_headless_dummy_renderer(),
	}
	var unique: Dictionary = {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		m["node_count"] = int(m["node_count"]) + 1
		if n is MeshInstance3D:
			m["mesh_instance_count"] = int(m["mesh_instance_count"]) + 1
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				unique[mi.mesh.get_rid()] = true
				var cls: String = mi.mesh.get_class()
				var by_class: Dictionary = m["tris_by_mesh_class"]
				if not by_class.has(cls):
					by_class[cls] = [0, 0]
				by_class[cls][0] = int(by_class[cls][0]) + 1
				var t: int = mesh_tris(mi.mesh)
				by_class[cls][1] = int(by_class[cls][1]) + t
				m["estimated_tris_total"] = int(m["estimated_tris_total"]) + t
		if n is MultiMeshInstance3D:
			m["multimesh_instance_count"] = int(m["multimesh_instance_count"]) + 1
			var mm := n as MultiMeshInstance3D
			if mm.multimesh != null:
				m["multimesh_total_instances"] = int(m["multimesh_total_instances"]) + mm.multimesh.instance_count
		if n is Light3D:
			m["light_count"] = int(m["light_count"]) + 1
		if n is GPUParticles3D or n is CPUParticles3D:
			m["particle_count"] = int(m["particle_count"]) + 1
		if n is StaticBody3D:
			m["static_body_count"] = int(m["static_body_count"]) + 1
		if n is CollisionShape3D:
			m["collision_shape_count"] = int(m["collision_shape_count"]) + 1
		for c in n.get_children():
			stack.push_back(c)
	m["unique_mesh_resources"] = unique.size()
	return m


## --- Texture VRAM estimate ----------------------------------------------
## Estimated VRAM for texture files on disk: loads each PNG,
## sums width*height*bytes-per-pixel (RGBA 4, RGB 3), plus the
## ETC2/ASTC estimate (4 bits per pixel = 0.5 byte/px, the
## format Android actually ships with import_etc2_astc=true).
## This is an ESTIMATE from file dimensions, not a GPU reading
## (headless reports 0 for texture memory).
static func measure_texture_files(paths: Array[String]) -> Dictionary:
	var total_px: int = 0
	var uncompressed_mb: float = 0.0
	var per_file: Dictionary = {}
	for p in paths:
		var tex: Texture2D = load(p)
		if tex == null:
			continue
		var px: int = tex.get_width() * tex.get_height()
		var bpp: int = 4
		var img: Image = tex.get_image()
		if img != null:
			# Image.has_alpha() does not exist in Godot 4.7;
			# detect_alpha() is the API (fixed 2026-12-02,
			# PERF1 verification: was a script error).
			bpp = 4 if img.detect_alpha() != Image.ALPHA_NONE else 3
		total_px += px
		uncompressed_mb += float(px * bpp) / 1048576.0
		per_file[p] = {"w": tex.get_width(), "h": tex.get_height(), "bpp": bpp}
	return {
		"file_count": paths.size(),
		"total_pixels": total_px,
		"uncompressed_mb": uncompressed_mb,
		"etc2_astc_mb": float(total_px) * 0.5 / 1048576.0,
		"per_file": per_file,
	}


## --- Grading ---------------------------------------------------------------
## Grades a measurement against one tier's budget. Every entry
## is "PASS", "FAIL" or "UNMEASURED" (headless-dummy monitors).
## "overall" is FAIL if any measurable check fails.
static func grade_measurement(m: Dictionary, tier: String) -> Dictionary:
	var b: Dictionary = budget_for(tier)
	var g: Dictionary = {"tier": tier, "checks": {}, "overall": "PASS"}
	var checks: Dictionary = g["checks"]
	# Draw calls: UNMEASURED headless (dummy renderer reports 0).
	if bool(m.get("headless_dummy", true)):
		checks["draw_calls"] = "UNMEASURED"
	else:
		checks["draw_calls"] = "PASS" if int(m["draw_calls"]) <= int(b["draw_calls"]) else "FAIL"
	# Triangles: total scene inventory vs the IN-FRAME budget.
	# This is an upper-bound check by design (see measure_scene).
	checks["tris_total_vs_inframe_budget"] = "PASS" if int(m["estimated_tris_total"]) <= int(b["tris_in_frame"]) else "FAIL"
	# Nodes / mesh instances have no hard budget; they are
	# reported as INFO with the R6-derived soft caps (nodes are
	# a proxy for per-frame CPU iteration cost).
	checks["node_count_info"] = "INFO"
	checks["mesh_instance_count_info"] = "INFO"
	# Static memory vs the 512 MB app budget (headless number is
	# the editor/VM process, NOT phone RAM — informational).
	checks["mem_static_mb_info"] = "INFO"
	# MultiMesh coverage: PASS when at least one MultiMesh exists
	# and it carries instances (the conversion actually landed).
	if int(m.get("multimesh_instance_count", 0)) > 0 and int(m.get("multimesh_total_instances", 0)) > 0:
		checks["multimesh_present"] = "PASS"
	else:
		checks["multimesh_present"] = "FAIL"
	for k in checks.keys():
		if String(checks[k]) == "FAIL":
			g["overall"] = "FAIL"
	return g
