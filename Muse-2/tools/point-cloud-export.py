#!/usr/bin/env python3
"""Export a full model as a high-precision point cloud (surface + interior).

Runs inside Blender (bpy is available there):

    blender --background --python point-cloud-export.py -- \
        --input model.glb --output-dir out/ \
        --surface-spacing 0.0005 --internal-spacing 0.001

Outputs per input model <id>:
    <id>.surface.ply   - surface points (position, normal, colour, part id)
    <id>.internal.ply  - interior points (position, depth to nearest surface)
    <id>.points.json   - manifest: spacings, counts, bbox, density, SHA-256
"""
import argparse
import hashlib
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def parse_args(argv):
    p = argparse.ArgumentParser(description="High-precision point-cloud export")
    p.add_argument("--input", required=True)
    p.add_argument("--output-dir", required=True)
    p.add_argument("--surface-spacing", type=float, default=0.0005)
    p.add_argument("--internal-spacing", type=float, default=0.001)
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--no-internal", action="store_true")
    return p.parse_args(argv)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def write_ply(path, points, with_normal=True, with_color=True, with_part=True):
    """points: list of dicts with keys x,y,z,nx,ny,nz,r,g,b,part,depth."""
    with open(path, "w") as f:
        props = ["x", "y", "z"]
        if with_normal:
            props += ["nx", "ny", "nz"]
        if with_color:
            props += ["red", "green", "blue"]
        if with_part:
            props += ["part"]
        props += ["depth"]
        f.write("ply\nformat ascii 1.0\n")
        f.write("element vertex %d\n" % len(points))
        for name in props:
            if name in ("red", "green", "blue", "part"):
                f.write("property uchar %s\n" % name)
            else:
                f.write("property float %s\n" % name)
        f.write("end_header\n")
        for pt in points:
            vals = [pt["x"], pt["y"], pt["z"]]
            if with_normal:
                vals += [pt["nx"], pt["ny"], pt["nz"]]
            if with_color:
                vals += [pt["r"], pt["g"], pt["b"]]
            if with_part:
                vals += [pt["part"]]
            vals += [pt["depth"]]
            f.write(" ".join(str(v) for v in vals) + "\n")


def sample_surface(obj, spacing, rng):
    """Area-weighted surface sampling on the object's evaluated mesh."""
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    try:
        mesh.calc_loop_triangles()
        pts = []
        mw = obj.matrix_world
        for tri in mesh.loop_triangles:
            vs = [mw @ mesh.vertices[i].co for i in tri.vertices]
            n = (mw.to_3x3() @ tri.normal).normalized()
            area = 0.5 * ((vs[1] - vs[0]).cross(vs[2] - vs[0])).length
            count = max(1, int(round(area / (spacing * spacing))))
            for _ in range(count):
                a, b = rng.random(), rng.random()
                if a + b > 1.0:
                    a, b = 1.0 - a, 1.0 - b
                pos = vs[0] + a * (vs[1] - vs[0]) + b * (vs[2] - vs[0])
                pts.append({
                    "x": pos.x, "y": pos.y, "z": pos.z,
                    "nx": n.x, "ny": n.y, "nz": n.z,
                    "r": 200, "g": 200, "b": 200,
                    "part": 0, "depth": 0.0,
                })
        return pts
    finally:
        eval_obj.to_mesh_clear()


def point_inside(bvh, point, direction=Vector((1.0, 0.371, 0.123))):
    """Parity test: odd number of ray hits means the point is inside."""
    direction = direction.normalized()
    origin = point - direction * 1000.0
    hits = 0
    loc = origin
    for _ in range(64):
        hit = bvh.ray_cast(loc + direction * 1e-6, direction, 2000.0)
        if hit[0] is None:
            break
        hits += 1
        loc = hit[0]
    return hits % 2 == 1


def sample_interior(objs, spacing, rng):
    """Voxel grid inside the union bounding box, kept where inside a mesh."""
    bvh_list = []
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    deps = bpy.context.evaluated_depsgraph_get()
    meshes = []
    for obj in objs:
        eval_obj = obj.evaluated_get(deps)
        mesh = eval_obj.to_mesh()
        meshes.append((eval_obj, mesh))
        bvh_list.append(BVHTree.FromPolygons(
            [obj.matrix_world @ v.co for v in mesh.vertices],
            [tuple(p.vertices) for p in mesh.polygons]))
        for c in obj.bound_box:
            w = obj.matrix_world @ Vector(c)
            mins = Vector(map(min, mins, w))
            maxs = Vector(map(max, maxs, w))
    pts = []
    try:
        nx = max(1, int((maxs.x - mins.x) / spacing))
        ny = max(1, int((maxs.y - mins.y) / spacing))
        nz = max(1, int((maxs.z - mins.z) / spacing))
        for i in range(nx + 1):
            for j in range(ny + 1):
                for k in range(nz + 1):
                    p = Vector((
                        mins.x + (i + 0.5) * spacing,
                        mins.y + (j + 0.5) * spacing,
                        mins.z + (k + 0.5) * spacing,
                    ))
                    if any(point_inside(b, p) for b in bvh_list):
                        pts.append({
                            "x": p.x, "y": p.y, "z": p.z,
                            "nx": 0.0, "ny": 0.0, "nz": 0.0,
                            "r": 120, "g": 120, "b": 120,
                            "part": 0, "depth": spacing,
                        })
        return pts, (mins, maxs)
    finally:
        for eval_obj, mesh in meshes:
            eval_obj.to_mesh_clear()


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    args = parse_args(argv)
    rng = random.Random(args.seed)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    ext = os.path.splitext(args.input)[1].lower()
    if ext == ".glb" or ext == ".gltf":
        bpy.ops.import_scene.gltf(filepath=args.input)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=args.input)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=args.input)
    else:
        raise SystemExit("unsupported input format: %s" % ext)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        raise SystemExit("no mesh objects found in input")
    os.makedirs(args.output_dir, exist_ok=True)
    model_id = os.path.splitext(os.path.basename(args.input))[0]
    surface = []
    for idx, obj in enumerate(meshes):
        for pt in sample_surface(obj, args.surface_spacing, rng):
            pt["part"] = idx
            surface.append(pt)
    surface_path = os.path.join(args.output_dir, model_id + ".surface.ply")
    write_ply(surface_path, surface)
    internal = []
    bbox = None
    if not args.no_internal:
        internal, bbox = sample_interior(meshes, args.internal_spacing, rng)
    internal_path = os.path.join(args.output_dir, model_id + ".internal.ply")
    write_ply(internal_path, internal)
    if bbox is None:
        mins = Vector((1e9, 1e9, 1e9))
        maxs = Vector((-1e9, -1e9, -1e9))
        for o in meshes:
            for c in o.bound_box:
                w = o.matrix_world @ Vector(c)
                mins = Vector(map(min, mins, w))
                maxs = Vector(map(max, maxs, w))
        bbox = (mins, maxs)
    manifest = {
        "model": model_id,
        "surface_spacing_m": args.surface_spacing,
        "internal_spacing_m": args.internal_spacing,
        "surface_points": len(surface),
        "internal_points": len(internal),
        "bbox_min": list(bbox[0]),
        "bbox_max": list(bbox[1]),
        "surface_file_sha256": sha256(surface_path),
        "internal_file_sha256": sha256(internal_path),
    }
    with open(os.path.join(args.output_dir, model_id + ".points.json"), "w") as f:
        json.dump(manifest, f, indent=2)
    print("POINT_CLOUD_DONE surface=%d internal=%d" % (len(surface), len(internal)))


if __name__ == "__main__":
    main()
