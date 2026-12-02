extends RefCounted
class_name PropInstancing
## MultiMesh conversion module for map props (PERF1, 2026-12-02).
##
## PROBLEM (measured, see docs/performance-budget.md §1):
##   * world.tscn builds 1,935 MeshInstance3D from 1,752 UNIQUE
##     mesh resources — map.gd allocates a fresh CylinderMesh /
##     SphereMesh per prop, so nothing is shared and every
##     instance is ~1 draw call. Estimated visible draw calls
##     ~800-1,000 vs the ~100 budget (headless cannot measure
##     real draw calls; this is the honest estimate).
##   * SphereMesh/CylinderMesh use Godot's defaults (64 radial
##     segments, 32 rings / 4 rings): one tree canopy sphere is
##     4,224 tris (MEASURED, not 4,096), one cylinder 768 tris
##     (MEASURED, not 256) — the old per-primitive figures in
##     old_style_cost() were wrong and were fixed 2026-12-02
##     during verification; the real old cost is HIGHER than
##     first claimed. Total scene inventory: 2,254,860 tris,
##     70% spheres.
##
## WHAT THIS MODULE DOES (new code only — it does NOT edit
## map.gd; INT2 wires it in, see the call site in
## docs/performance-budget.md §6):
##   * One SHARED, vertex-coloured, merged ArrayMesh per prop
##     kind per LOD band (parts merged: trunk + canopy = one
##     mesh; part colours are vertex colours, so one white
##     material serves the whole kind).
##   * Per-instance tint via MultiMesh instance colours
##     (replaces map.gd's 3-4 material variants per kind).
##   * Chunked: one MultiMeshInstance3D per chunk (default
##     120 m) per kind per LOD band — culling is per chunk, not
##     per whole map (R2 §9: never one global MultiMesh).
##   * Two LOD bands per kind with visibility ranges (Fade Mode
##     DISABLED on mobile, R2 §9): LOD0 near, LOD1 far, culled
##     beyond the far band. Ranges scale with the tier's
##     draw_distance_multiplier from settings.gd.
##   * Low segment counts: spheres 12x6 (LOD0) / 8x4 (LOD1)
##     instead of 64x32; cylinders 8-10 segments instead of 64.
##     Measured result (tests/perf_test.gd, 129 checks PASS,
##     2026-12-02): the 624 map props (150 trees / 240 grass /
##     80 bushes / 72 boulders / 16 cacti / 66 reeds) cost
##     old-style 1,072 nodes / 906 mesh instances / 1,739,520
##     tris; converted they are 228 MultiMeshInstance3D nodes
##     / 16 shared meshes / 2,680 resident tris; rendered
##     all-LOD0 100,528 tris / all-LOD1 61,992 tris (both under
##     the Low 150k in-frame budget); estimated visible draw
##     calls 114 worst case (every chunk at once — unreachable
##     at ground level) / ~57 typical.
##
## CONVENTIONS (INT2 must follow these at the call site):
##   * Merged meshes are built with origin at GROUND level
##     (part offsets already include the y lift), so the
##     transform passed in has its origin on the ground.
##   * transforms carry position + rot_y + non-uniform scale
##     (scale variation is free — it is baked into the
##     instance transform, exactly as map.gd does today).
##   * colours[i] is the per-instance TINT (multiplies the
##     vertex colours). Pass an empty array for white (no tint).
##   * Colliders are NOT instanced: MultiMesh has no per-
##     instance collision. Keep colliders exactly as map.gd
##     builds them today (large bushes / boulders only, ~50
##     StaticBody3D) — only the VISUAL meshes move here.

## Chunk size in metres (map is 360x360 -> 3x3 = 9 chunks).
const CHUNK_SIZE := 120.0
## LOD band ranges in metres at draw-distance multiplier 1.0
## (Medium tier). Multiplied by the tier multiplier at build.
const LOD_RANGES := {
	"grass": [40.0, 100.0],
	"tree_round": [60.0, 180.0],
	"tree_pine": [60.0, 180.0],
	"tree_acacia": [60.0, 180.0],
	"bush": [50.0, 120.0],
	"boulder": [80.0, 200.0],
	"cactus": [60.0, 150.0],
	"reed": [40.0, 90.0],
}
## Shadow casting per kind (grass/reeds never cast; far LOD
## bands never cast — their shadows are invisible at range).
const CASTS_SHADOW := {
	"grass": false, "tree_round": true, "tree_pine": true,
	"tree_acacia": true, "bush": true, "boulder": true,
	"cactus": true, "reed": false,
}

const KINDS: Array[String] = [
	"grass", "tree_round", "tree_pine", "tree_acacia",
	"bush", "boulder", "cactus", "reed",
]

## Palette tints map.gd uses today (as instance colours).
## Grass: 3 greens; trees: 4 leaf greens; bushes: 4 greens;
## boulders: 3 greys; cactus/reed: single tone.
const PALETTE := {
	"grass": [Color(0.3, 0.55, 0.25), Color(0.38, 0.58, 0.26), Color(0.5, 0.55, 0.28)],
	"tree_round": [Color(0.25, 0.5, 0.2), Color(0.35, 0.55, 0.22), Color(0.3, 0.48, 0.18), Color(0.45, 0.52, 0.22)],
	"tree_pine": [Color(0.25, 0.5, 0.2), Color(0.35, 0.55, 0.22), Color(0.3, 0.48, 0.18), Color(0.45, 0.52, 0.22)],
	"tree_acacia": [Color(0.25, 0.5, 0.2), Color(0.35, 0.55, 0.22), Color(0.3, 0.48, 0.18), Color(0.45, 0.52, 0.22)],
	"bush": [Color(0.3, 0.5, 0.2), Color(0.4, 0.52, 0.22), Color(0.45, 0.48, 0.25), Color(0.35, 0.45, 0.2)],
	"boulder": [Color(0.55, 0.52, 0.48), Color(0.48, 0.44, 0.4), Color(0.6, 0.55, 0.48)],
	"cactus": [Color(0.25, 0.5, 0.25)],
	"reed": [Color(0.2, 0.4, 0.18)],
}
## Trunk / bark colour (vertex colour of the trunk part).
const TRUNK_COLOR := Color(0.4, 0.28, 0.15)
const DEAD_TRUNK_COLOR := Color(0.25, 0.2, 0.15)


## --- Part specs ------------------------------------------------------------
## One part = {shape, params, offset, scale, rot, color}.
## "lod0_segments" / "lod1_segments" are the radial segments
## (and rings for spheres) used per band. Geometry mirrors
## map.gd's builders (same sizes, same offsets) so a converted
## prop looks the same as the one it replaces.

static func _part(shape: String, params: Dictionary, offset: Vector3, color: Color, part_scale: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> Dictionary:
	return {"shape": shape, "params": params, "offset": offset, "color": color, "scale": part_scale, "rot": rot}


static func parts_for_kind(kind: String) -> Array:
	match kind:
		"grass":
			# map.gd: cone top 0.02 / bottom 0.28 / h 0.7.
			return [_part("cylinder", {"top": 0.02, "bottom": 0.28, "height": 0.7, "seg0": 8, "seg1": 5}, Vector3(0, 0.35, 0), Color(0.3, 0.55, 0.25))]
		"tree_round":
			# map.gd: trunk cyl (0.16/0.28, h 2.2, y 1.1) + canopy
			# sphere r ~1.8 at y 3.0.
			return [
				_part("cylinder", {"top": 0.16, "bottom": 0.28, "height": 2.2, "seg0": 8, "seg1": 6}, Vector3(0, 1.1, 0), TRUNK_COLOR),
				_part("sphere", {"radius": 1.8, "radial0": 12, "rings0": 6, "radial1": 8, "rings1": 4}, Vector3(0, 3.0, 0), Color(0.3, 0.5, 0.2)),
			]
		"tree_pine":
			# map.gd: trunk + two stacked cones (bottom r 1.6 /
			# 1.05, h 2.0, y 2.6 / 3.9).
			return [
				_part("cylinder", {"top": 0.16, "bottom": 0.28, "height": 2.2, "seg0": 8, "seg1": 6}, Vector3(0, 1.1, 0), TRUNK_COLOR),
				_part("cylinder", {"top": 0.05, "bottom": 1.6, "height": 2.0, "seg0": 10, "seg1": 6}, Vector3(0, 2.6, 0), Color(0.3, 0.5, 0.2)),
				_part("cylinder", {"top": 0.05, "bottom": 1.05, "height": 2.0, "seg0": 10, "seg1": 6}, Vector3(0, 3.9, 0), Color(0.3, 0.5, 0.2)),
			]
		"tree_acacia":
			# map.gd: trunk + flat canopy sphere (r ~2.1,
			# squashed y 0.45, y 3.1) + tuft sphere (r 0.9 at
			# (0.8, 3.5, 0.4)).
			return [
				_part("cylinder", {"top": 0.16, "bottom": 0.28, "height": 2.2, "seg0": 8, "seg1": 6}, Vector3(0, 1.1, 0), TRUNK_COLOR),
				_part("sphere", {"radius": 2.1, "radial0": 12, "rings0": 6, "radial1": 8, "rings1": 4}, Vector3(0, 3.1, 0), Color(0.3, 0.5, 0.2), Vector3(1.3, 0.45, 1.3)),
				_part("sphere", {"radius": 0.9, "radial0": 8, "rings0": 4, "radial1": 6, "rings1": 3}, Vector3(0.8, 3.5, 0.4), Color(0.3, 0.5, 0.2)),
			]
		"bush":
			# map.gd: squashed sphere r 1.0, scale (1.2, 0.6, 1.2).
			return [_part("sphere", {"radius": 1.0, "radial0": 10, "rings0": 5, "radial1": 8, "rings1": 4}, Vector3(0, 0.27, 0), Color(0.35, 0.5, 0.2), Vector3(1.2, 0.6, 1.2))]
		"boulder":
			# map.gd: squashed sphere, scale (1.0, 0.7, 1.0),
			# y_off = r * 0.75 * 0.3 -> 0.225 at r 1.0.
			return [_part("sphere", {"radius": 1.0, "radial0": 12, "rings0": 6, "radial1": 8, "rings1": 4}, Vector3(0, 0.225, 0), Color(0.55, 0.52, 0.48), Vector3(1.0, 0.7, 1.0))]
		"cactus":
			# map.gd: trunk cyl (0.25/0.32, h 2.0) + two arms
			# (r 0.14, h 0.7) at (+/-0.4, 1.1, 0), rot.z +/-1.35.
			return [
				_part("cylinder", {"top": 0.25, "bottom": 0.32, "height": 2.0, "seg0": 8, "seg1": 6}, Vector3(0, 1.0, 0), Color(0.25, 0.5, 0.25)),
				_part("cylinder", {"top": 0.14, "bottom": 0.14, "height": 0.7, "seg0": 6, "seg1": 5}, Vector3(0.4, 1.1, 0), Color(0.25, 0.5, 0.25), Vector3.ONE, Vector3(0, 0, 1.35)),
				_part("cylinder", {"top": 0.14, "bottom": 0.14, "height": 0.7, "seg0": 6, "seg1": 5}, Vector3(-0.4, 1.1, 0), Color(0.25, 0.5, 0.25), Vector3.ONE, Vector3(0, 0, -1.35)),
			]
		"reed":
			# map.gd swamp reeds: cone (0.02/0.08, h ~1.0).
			return [_part("cylinder", {"top": 0.02, "bottom": 0.08, "height": 1.0, "seg0": 6, "seg1": 5}, Vector3(0, 0.5, 0), Color(0.2, 0.4, 0.18))]
	return []


## --- Mesh building -----------------------------------------------------------

## One shared white material for ALL instanced props: vertex
## colours carry the part colours, instance colours the tint.
static func shared_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	return mat


static func _primitive_for_part(part: Dictionary, lod: int) -> PrimitiveMesh:
	var p: Dictionary = part["params"]
	if String(part["shape"]) == "cylinder":
		var c := CylinderMesh.new()
		c.top_radius = float(p["top"])
		c.bottom_radius = float(p["bottom"])
		c.height = float(p["height"])
		c.radial_segments = int(p["seg0"]) if lod == 0 else int(p["seg1"])
		return c
	# sphere
	var s := SphereMesh.new()
	s.radius = float(p["radius"])
	s.height = float(p["radius"]) * 2.0
	s.radial_segments = int(p["radial0"]) if lod == 0 else int(p["radial1"])
	s.rings = int(p["rings0"]) if lod == 0 else int(p["rings1"])
	return s


## Merges a kind's parts into ONE vertex-coloured ArrayMesh for
## one LOD band. Parts keep their offsets/scales/rotations and
## their own vertex colour; the merged mesh origin is at ground
## level. Returns null for an unknown kind.
static func build_merged_mesh(kind: String, lod: int) -> ArrayMesh:
	var parts: Array = parts_for_kind(kind)
	if parts.is_empty():
		return null
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for part in parts:
		var prim: PrimitiveMesh = _primitive_for_part(part, lod)
		var arr: Array = prim.surface_get_arrays(0)
		var pverts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pnorms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var pindex: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var basis := Basis.from_euler(Vector3(part["rot"])).scaled(Vector3(part["scale"]))
		var xform := Transform3D(basis, Vector3(part["offset"]))
		var base: int = verts.size()
		for v in pverts:
			verts.append(xform * v)
		for nrm in pnorms:
			normals.append((basis * nrm).normalized())
		for i in range(pverts.size()):
			colors.append(Color(part["color"]))
		if pindex != null and not pindex.is_empty():
			for idx in pindex:
				indices.append(base + idx)
		else:
			for i in range(pverts.size()):
				indices.append(base + i)
	var out := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, shared_material())
	return out


## --- Scattering ----------------------------------------------------------------
## Groups transforms into chunks. Key = "cx,cz" cell indices.
static func _chunk_key(t: Transform3D, chunk_size: float) -> Vector2i:
	return Vector2i(int(floor(t.origin.x / chunk_size)), int(floor(t.origin.z / chunk_size)))


## Core API. Builds chunked, LOD-banded MultiMeshes for one
## prop kind under `parent` and returns a stats Dictionary:
##   {kind, input_count, lod0_instances, lod1_instances,
##    nodes_created, chunks, tris_lod0, tris_lod1,
##    est_visible_draw_calls}
## `transforms` and `colors` are parallel arrays (colors may be
## empty -> white tint). `tier` scales the visibility ranges by
## the tier's draw_distance_multiplier. `chunk_size` defaults
## to CHUNK_SIZE (120 m). One node per (chunk x LOD band);
## LOD0 range [0, r0], LOD1 range [r0, r1], culled beyond r1.
## Nodes are named "Prop_<kind>_LOD<band>_c<cx>_<cz>".
static func scatter(parent: Node3D, kind: String, transforms: Array, colors: Array = [], tier: String = "Medium", chunk_size: float = CHUNK_SIZE) -> Dictionary:
	var stats: Dictionary = {
		"kind": kind, "input_count": transforms.size(),
		"lod0_instances": 0, "lod1_instances": 0,
		"nodes_created": 0, "chunks": 0,
		"tris_lod0": 0, "tris_lod1": 0,
		"est_visible_draw_calls": 0,
	}
	if not (kind in KINDS):
		push_error("[PropInstancing] unknown kind: " + kind)
		return stats
	if transforms.is_empty():
		return stats
	var s := SettingsManager.new()
	s.quality = tier
	var dist_mult: float = s.draw_distance_multiplier()
	var ranges: Array = LOD_RANGES[kind]
	var r0: float = float(ranges[0]) * dist_mult
	var r1: float = float(ranges[1]) * dist_mult
	# Group indices by chunk.
	var chunks: Dictionary = {}
	for i in range(transforms.size()):
		var key: Vector2i = _chunk_key(transforms[i], chunk_size)
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(i)
	stats["chunks"] = chunks.size()
	var mesh0: ArrayMesh = build_merged_mesh(kind, 0)
	var mesh1: ArrayMesh = build_merged_mesh(kind, 1)
	var tris0: int = PerfBudget.mesh_tris(mesh0)
	var tris1: int = PerfBudget.mesh_tris(mesh1)
	stats["tris_lod0"] = tris0
	stats["tris_lod1"] = tris1
	var casts: bool = bool(CASTS_SHADOW.get(kind, false))
	for key in chunks.keys():
		var idxs: Array = chunks[key]
		for band in [0, 1]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh0 if band == 0 else mesh1
			mm.instance_count = idxs.size()
			for j in range(idxs.size()):
				var src: int = int(idxs[j])
				mm.set_instance_transform(j, transforms[src])
				var tint := Color.WHITE
				if src < colors.size() and colors[src] != null:
					tint = colors[src]
				mm.set_instance_color(j, tint)
			var node := MultiMeshInstance3D.new()
			node.name = "Prop_%s_LOD%d_c%d_%d" % [kind, band, key.x, key.y]
			node.multimesh = mm
			node.visibility_range_begin = 0.0 if band == 0 else r0
			node.visibility_range_end = r0 if band == 0 else r1
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (casts and band == 0) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			stats["nodes_created"] = int(stats["nodes_created"]) + 1
			if band == 0:
				stats["lod0_instances"] = int(stats["lod0_instances"]) + idxs.size()
			else:
				stats["lod1_instances"] = int(stats["lod1_instances"]) + idxs.size()
	# Visible draw calls: at most one band per chunk is visible
	# at a time, so the worst case is one call per (chunk, kind)
	# when the camera sees every chunk; the typical ground-level
	# case sees ~half the chunks. Report the worst case.
	stats["est_visible_draw_calls"] = chunks.size()
	return stats


## Old-style cost of the same prop count, for the before/after
## comparison in tests/perf_test.gd: map.gd builds one Node3D
## + one MeshInstance3D per part, each with a FRESH default-
## segment mesh (SphereMesh 64x32, CylinderMesh 64 seg).
## Returns {old_nodes, old_mesh_instances, old_tris}.
static func old_style_cost(kind: String, count: int) -> Dictionary:
	var parts: Array = parts_for_kind(kind)
	var nodes: int = 0
	var tris: int = 0
	for part in parts:
		var p: Dictionary = part["params"]
		var t: int = 0
		if String(part["shape"]) == "cylinder":
			# CylinderMesh default: 64 radial segments, 4
			# rings — MEASURED 768 tris (Godot 4.7.2,
			# tests/perf_test.gd + /tmp probe: 2304 indices).
			# The old 256 figure was wrong (it assumed 1 ring
			# and 64-tri caps); the real old cost is 3x worse,
			# so the conversion saves MORE than first claimed.
			t = 768
		else:
			# SphereMesh default: 64 radial x 32 rings —
			# MEASURED 4224 tris (12672 indices), not the
			# 64*32*2 = 4096 the old code assumed.
			t = 4224
		tris += t
		nodes += 1
	# One Node3D wrapper per prop (trees/cacti) + one
	# MeshInstance3D per part. Grass/bush/boulder have no
	# wrapper node (direct MeshInstance3D under the map).
	var wrapper: int = 1 if kind in ["tree_round", "tree_pine", "tree_acacia", "cactus"] else 0
	return {
		"old_nodes": count * (wrapper + parts.size()),
		"old_mesh_instances": count * parts.size(),
		"old_tris": count * tris,
	}
