# Terrain3D week-1 phone test — Redmi 13C gate (INT2, 2026-12-02)

## What this is

Throwaway test APK for the R2 hard gate (a): prove Terrain3D v1.1.0
runs on the Redmi 13C **before** Dust Valley v2 is built on it.
This APK is NOT the game. Dust Valley v2 is NOT built on
Terrain3D until this gate passes on the real phone.

- APK: `builds/t3d-phone-test-debug.apk` (42 MB, debug, unsigned)
- Project: `~/tmp/t3d-phone-test/` (throwaway; Terrain3D addon + test scene only)
- Terrain: 1 region (1024 m), 2 textures (Poly Haven coast_sand_01
  1K PNG + ambientCG Ground054 1K PNG, CC0), FastNoiseLite fBm dunes,
  height scale 25 m, Compatibility renderer, ETC2/ASTC.
- Displacement OFF by construction (no displacement texture assigned).
- On screen: FPS + draw calls + primitives + region count, over a
  slow orbit of the dunes. Desktop headless run: exit 0, import
  succeeds, heights vary (12.5 m at 0,0; 18.5 m at 100,100),
  region_count=1. Headless draw calls/FPS are meaningless (no GL
  context) — the phone numbers are the test.

## How to run it on the Redmi 13C

1. Copy the APK to the phone, install (allow unknown sources).
2. Launch "Terrain3D Phone Test". Let it run 60 s, orbiting.
3. Read the numbers off the screen (or screenshot them):
   FPS, draw calls, primitives, regions (must read 1).
4. Note: any crash / freeze / black screen / terrain holes.

## Pass / fail

- PASS: stable launch, terrain renders, FPS >= 30 sustained,
  no crash in 60 s. Then the coordinator may build Dust Valley v2
  on Terrain3D (starting with the heightmap export from
  `scripts/terrain.gd`).
- FAIL: crash, black screen, FPS < 30 sustained, or visible
  corruption. Then Dust Valley v2 stays on the code-built
  displaced heightfield (`scripts/terrain.gd`, already in the
  game) and Terrain3D is re-evaluated later.

## API facts found while building this (v1.1.0, Godot 4.7.2)

- `Terrain3DData` has NO `max_regions` property and NO
  `region_count` property — use `get_region_count()`.
- `region_size` MUST be set AFTER `add_child` (the storage does
  not exist before the node enters the tree; an earlier assignment
  is silently dropped and the default 256 m grid splits a 512 m
  import into 4 regions).
- `import_images` position is the MIN corner of the image, rounded
  to the nearest `region_size`; the image is sliced into
  region-sized chunks. An import spanning a region boundary
  creates extra regions (e.g. -512..512 at 1024 m regions = 4).
- Max 1024 regions (32x32 grid); region size must be >
  image width / 32.
