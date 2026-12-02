extends RefCounted
class_name SettingsManager
## Settings logic (saved to user://settings.cfg).
## The settings UI itself lives in main.gd; this class only
## loads, saves and applies the values.
##
## DUAL PLATFORM (INT4, 2026-12-02): one shared project, two
## builds. Quality tiers are Ultra / High / Medium / Low.
##   * PC (Windows/Linux, Forward+): auto-detect picks Ultra —
##     FSR 2.2 at native res, 144 fps cap, high draw distances.
##     Ultra is the 4K tier (3840x2160 where hardware allows,
##     4K texture cap) — see texture_cap_px() / render_target_px()
##     (INT4c, 2026-12-02). Mobile NEVER runs 4K.
##   * Mobile (Android, Mobile renderer): auto-detect picks
##     Medium — FXAA, 60 fps cap, reduced distances/density.
## `quality` is the EFFECTIVE tier. `quality_override` is the
## user's manual choice ("Auto" = platform auto-detect, the
## default for new installs). Old saves that only have `quality`
## keep that value as their manual choice (no silent change).
##
## TIER API for other systems (INT2 terrain/vegetation, INT1
## characters — call these, do not re-detect the platform):
##   tier() / is_pc_build() / is_mobile_build() /
##   target_fps() / draw_distance_multiplier() /
##   density_multiplier() / hud_scale_multiplier() /
##   texture_budget() / renderer_name() /
##   texture_cap_px() / render_target_px() /
##   render_target_label() / upscaler_name() / upscaler_mode() /
##   sdfgi_enabled() / voxel_gi_enabled() / gi_mode() /
##   is_4k_tier()
## No mobile-only shortcuts in shared code: every system reads
## the same tier and scales itself (see docs/engine-notes-int4.md).

const SAVE_PATH := "user://settings.cfg"

## Effective tier: "Low" / "Medium" / "High" / "Ultra".
var quality: String = "Medium"
## Manual override: "Auto" (platform auto-detect) or one tier.
var quality_override: String = "Auto"
var sensitivity: float = 1.0 # 0.2 .. 3.0
var volume: float = 0.8 # 0.0 .. 1.0
# Blood (scripts/blood.gd): Off / Low / High. Default High —
# the shipped game already shows blood on every hit, so the
# setting exists to turn it down/off, not to silently change
# current behaviour. Off = nothing spawns; Low = spray only,
# no decals / no body stain; High = full blood. blood_enabled
# is kept in sync (false exactly when blood_amount == "Off")
# so callers can use either field.
var blood_amount: String = "High"
var blood_enabled: bool = true

const TIERS: Array[String] = ["Low", "Medium", "High", "Ultra"]


## Platform auto-detect. PC (Windows/Linux/macOS, Forward+)
## defaults to Ultra; Android/mobile defaults to Medium
## (Redmi-class target — High is a manual choice for stronger
## phones, Low is the battery-saver). Anything else (web,
## unknown) is treated as mobile-class: Medium.
static func default_tier_for_platform() -> String:
	if OS.has_feature("pc"):
		return "Ultra"
	return "Medium"


static func is_pc_platform() -> bool:
	return OS.has_feature("pc")


static func is_mobile_platform() -> bool:
	return OS.has_feature("mobile") or OS.get_name() == "Android"


## Resolve an override value ("Auto" or a tier) to the
## effective tier it produces on this device.
static func resolve_tier(override_value: String) -> String:
	if override_value == "Auto" or override_value == "":
		return default_tier_for_platform()
	if override_value in TIERS:
		return override_value
	return default_tier_for_platform()


static func load_settings() -> SettingsManager:
	var s := SettingsManager.new()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		# Manual override, if the save has one. An old save
		# with only `quality` keeps that value as its manual
		# choice (quality_override = the saved quality), so
		# existing players are not silently re-tiered.
		if cfg.has_section_key("settings", "quality_override"):
			s.quality_override = String(cfg.get_value("settings", "quality_override", "Auto"))
		elif cfg.has_section_key("settings", "quality"):
			s.quality_override = String(cfg.get_value("settings", "quality", "Medium"))
		else:
			s.quality_override = "Auto"
		if s.quality_override != "Auto" and not (s.quality_override in TIERS):
			s.quality_override = "Auto"
		s.quality = resolve_tier(s.quality_override)
		s.sensitivity = float(cfg.get_value("settings", "sensitivity", 1.0))
		s.volume = float(cfg.get_value("settings", "volume", 0.8))
		s.blood_amount = String(cfg.get_value("settings", "blood_amount", "High"))
		if s.blood_amount != "Off" and s.blood_amount != "Low" and s.blood_amount != "High":
			s.blood_amount = "High"
		s.blood_enabled = bool(cfg.get_value("settings", "blood_enabled", s.blood_amount != "Off"))
		# The two fields stay in sync: amount wins if they disagree.
		s.blood_enabled = s.blood_amount != "Off"
	else:
		# Fresh install: auto-detect for this platform.
		s.quality_override = "Auto"
		s.quality = default_tier_for_platform()
	return s


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "quality", quality)
	cfg.set_value("settings", "quality_override", quality_override)
	cfg.set_value("settings", "sensitivity", sensitivity)
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "blood_amount", blood_amount)
	cfg.set_value("settings", "blood_enabled", blood_amount != "Off")
	cfg.save(SAVE_PATH)


## Set a manual tier ("Auto" re-enables platform auto-detect)
## and refresh the effective tier. Callers that change the
## tier at runtime should save() then apply_to_tree().
func set_quality_override(override_value: String) -> void:
	if override_value == "Auto" or override_value in TIERS:
		quality_override = override_value
	else:
		quality_override = "Auto"
	quality = resolve_tier(quality_override)


# --- Tier API (INT2 / INT1 hook into these) ---

func tier() -> String:
	return quality


func is_pc_build() -> bool:
	return is_pc_platform()


func is_mobile_build() -> bool:
	return is_mobile_platform()


## Frame-rate target for the active tier (Engine.max_fps is
## set to this in apply_to_tree; 0 would mean uncapped).
func target_fps() -> int:
	match quality:
		"Ultra":
			return 144
		"High":
			return 120
		"Medium":
			return 60
		"Low":
			return 30
	return 60


## Multiply the base draw / shadow / visibility distances by
## this (INT2: terrain chunks, vegetation, props, sun shadow
## distance; INT1: character LOD distances).
func draw_distance_multiplier() -> float:
	match quality:
		"Ultra":
			return 1.5
		"High":
			return 1.25
		"Medium":
			return 1.0
		"Low":
			return 0.7
	return 1.0


## Multiply vegetation / prop counts by this (INT2 scatter).
func density_multiplier() -> float:
	match quality:
		"Ultra":
			return 1.5
		"High":
			return 1.25
		"Medium":
			return 1.0
		"Low":
			return 0.6
	return 1.0


## HUD scale factor for the active tier. PC monitors get a
## slightly larger HUD (1.15); handheld screens stay at 1.0.
## The UI owner (main.gd / world.gd) applies this; this class
## only publishes the number.
func hud_scale_multiplier() -> float:
	if is_pc_platform():
		return 1.15
	match quality:
		"Low":
			return 0.9
	return 1.0


## Texture budget label: "high" = 4K sets allowed (PC, Ultra
## 4K max — never 8K/16K, per PERF1 docs/performance-budget.md
## §7b), "mobile" = ETC2/ASTC, 2K cap (Android). Descriptive
## only; the import/export presets enforce the real formats.
## The exact per-tier cap in px is texture_cap_px() below.
func texture_budget() -> String:
	if is_pc_platform():
		return "high"
	return "mobile"


## Renderer the active platform uses (Forward+ on desktop,
## Mobile on Android — see project.godot rendering_method).
func renderer_name() -> String:
	if is_pc_platform():
		return "forward_plus"
	return "mobile"


# --- 4K tier spec (INT4c, 2026-12-02) ---
## PC ULTRA = the 4K tier. Mobile NEVER runs 4K (see
## docs/engine-notes-int4.md §4.4 / §8).
##
## These are SETTINGS VALUES only: they publish what each tier
## asks for. They enable nothing by themselves. The actual
## Environment features (SDFGI / VoxelGI / SSR / volumetric
## fog) are per-scene properties owned by INT2 (map.gd) and F2
## (cinematic.gd); this class never touches an Environment,
## and apply_to_tree() below does not set them either.
##
## Texture caps MUST agree with PerfBudget.TEXTURE_TIER_CAP_PX
## (docs/performance-budget.md §7b: Low 1K, Medium/High 2K,
## Ultra 4K max, never 8K/16K on mobile). The numbers below are
## deliberately written out here (not read from PerfBudget) so
## the two sides stay independent; tests/int4_tiers_test.gd
## checks every tier against PerfBudget and FAILS on any
## disagreement — report it, never silently reconcile it.
## This class does NOT reference PerfBudget (PerfBudget already
## reads SettingsManager; a back-reference would be a cycle).

## Max texture edge in px per tier (enforced caps, §7b).
const TEXTURE_CAP_PX := {"Low": 1024, "Medium": 2048, "High": 2048, "Ultra": 4096}
## Ultra render target in px. Other tiers have no fixed target
## (display native) — represented by Vector2i.ZERO here.
const ULTRA_RENDER_TARGET_PX := Vector2i(3840, 2160)


## Max texture edge (px) for the active tier.
func texture_cap_px() -> int:
	return int(TEXTURE_CAP_PX.get(quality, TEXTURE_CAP_PX["Medium"]))


## Render target for the active tier in px. Ultra returns
## (3840, 2160) — 4K where hardware allows, falling back to
## display native when the display/GPU cannot do 4K. Every
## other tier returns Vector2i.ZERO = display native, no
## fixed target. Godot has no viewport call that forces a
## 4K render target: the target is met by the PC build
## running at a 4K display resolution with scaling_3d_scale
## 1.0 (native, see apply_to_tree Ultra branch).
func render_target_px() -> Vector2i:
	if quality == "Ultra":
		return ULTRA_RENDER_TARGET_PX
	return Vector2i.ZERO


## Human-readable render target for the active tier.
func render_target_label() -> String:
	if quality == "Ultra":
		return "3840x2160 (where hardware allows; falls back to display native)"
	return "display native"


## Upscaler for the active tier, as the tier's declared
## setting value. Ultra = "FSR 2.2 Quality" (Godot built-in
## FSR 2.2, scaling_3d_mode 2, at native scale 1.0 — Godot
## 4.7 exposes no separate FSR 2 quality-preset property, so
## "Quality" is the tier's declared preset, not an engine
## enum value; the applied engine values are mode 2 +
## scale 1.0 in apply_to_tree()). High = Bilinear, Low/Medium
## = FSR 1.0 (spatial only).
func upscaler_name() -> String:
	match quality:
		"Ultra":
			return "FSR 2.2 Quality"
		"High":
			return "Bilinear"
		"Medium", "Low":
			return "FSR 1.0"
	return "FSR 1.0"


## Viewport scaling_3d_mode value for the active tier
## (Godot 4.7: 0 Bilinear, 1 FSR 1.0, 2 FSR 2.2). This is the
## same value apply_to_tree() writes to the root viewport.
func upscaler_mode() -> int:
	match quality:
		"Ultra":
			return 2
		"High":
			return 0
		"Medium", "Low":
			return 1
	return 1


## SDFGI flag for the active tier — SETTINGS VALUE ONLY.
## True on Ultra (PC, Forward+ only). INT2/F2 enable the real
## `sdfgi_enabled` on the World's Environment per scene; this
## flag only publishes the tier's intent.
func sdfgi_enabled() -> bool:
	return quality == "Ultra"


## VoxelGI flag for the active tier — SETTINGS VALUE ONLY.
## True on Ultra (interiors). INT2/F2 place the real VoxelGI
## nodes inside house interiors; this flag only publishes the
## tier's intent.
func voxel_gi_enabled() -> bool:
	return quality == "Ultra"


## GI approach for the active tier (per §2.1 dual-GI plan).
func gi_mode() -> String:
	if quality == "Ultra":
		return "SDFGI + VoxelGI interiors"
	return "baked LightmapGI + ReflectionProbe"


## True exactly when the active tier is the 4K tier (Ultra).
func is_4k_tier() -> bool:
	return quality == "Ultra"


func apply_to_tree(tree: SceneTree) -> void:
	# Master volume.
	var bus: int = AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)) if volume > 0.0 else -80.0)
	# Frame-rate cap for the tier (vsync in project.godot is
	# the other cap; max_fps is the fallback / battery cap).
	Engine.max_fps = target_fps()
	# Graphics quality: MSAA / scaling mode / TAA / scale.
	# Viewport scaling modes in Godot 4.7 (verified by probe):
	# 0 Bilinear, 1 FSR 1.0, 2 FSR 2.2, 3/4 MetalFX, 5 Nearest.
	# There is NO "disabled" mode 0 — the old comment saying
	# "0 disabled, 1 bilinear, 2 FSR" was wrong; the values
	# below were already correct and are unchanged for
	# Low/Medium/High. TAA (Viewport.use_taa) is Forward+ only
	# and is left OFF everywhere: Ultra uses FSR 2.2 at native
	# resolution as its temporal AA instead (R6: native-res
	# FSR2 = best AA); mobile tiers use FXAA from project.godot.
	match quality:
		"Low":
			tree.root.msaa_3d = Viewport.MSAA_DISABLED
			tree.root.use_taa = false
			tree.root.scaling_3d_mode = 1 # FSR 1.0
			tree.root.scaling_3d_scale = 0.75
			# Shadows are toggled on the DirectionalLight3D by world.gd
			# reading SettingsManager.load_settings().quality.
		"Medium":
			tree.root.msaa_3d = Viewport.MSAA_2X
			tree.root.use_taa = false
			tree.root.scaling_3d_mode = 1 # FSR 1.0
			tree.root.scaling_3d_scale = 1.0
		"High":
			tree.root.msaa_3d = Viewport.MSAA_4X
			tree.root.use_taa = false
			tree.root.scaling_3d_mode = 0 # Bilinear
			tree.root.scaling_3d_scale = 1.0
		"Ultra":
			# PC only (auto-detect never picks Ultra on mobile).
			# 4K tier (INT4c): render target 3840x2160 where the
			# hardware/display allows it — met by running the PC
			# build at 4K with scale 1.0 below (native res, no
			# downscale). No viewport call forces 4K; if the
			# display is not 4K the game renders at display
			# native. FSR 2.2 Quality, 144 fps cap, 4K textures.
			tree.root.msaa_3d = Viewport.MSAA_DISABLED
			tree.root.use_taa = false
			tree.root.scaling_3d_mode = 2 # FSR 2.2, native res = AA
			tree.root.scaling_3d_scale = 1.0
