extends SceneTree
## INT4c 4K tier test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_tiers_test.gd
## Prints one line per tier with the values the code actually
## holds (texture cap + renderer + target fps + upscaler +
## render target + GI flags) and checks the tier spec in
## scripts/settings.gd against scripts/perf_budget.gd:
##   Low 1K / Medium 2K / High 2K / Ultra 4K max, never 8K/16K
##   on mobile; fps Low 30 / Medium 60 / High 120 / Ultra 144.
## Any disagreement FAILS the run — it is reported, never
## silently reconciled. Uses fresh SettingsManager instances
## only (set_quality_override); writes no user:// file.
## No live phone test, no PC 4K run — this proves the VALUES
## agree, not that 4K renders on hardware.

var _results: Array[String] = []

func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))

func _tier_settings(tier: String) -> SettingsManager:
	var s := SettingsManager.new()
	s.set_quality_override(tier)
	return s

func _initialize() -> void:
	print("[INT4-TIERS] platform=", OS.get_name(), " pc=", str(OS.has_feature("pc")))
	# Print + check every tier from the values the code holds.
	for tier in SettingsManager.TIERS:
		var s := _tier_settings(tier)
		var cap: int = s.texture_cap_px()
		var budget_cap: int = PerfBudget.texture_tier_cap_px(tier)
		var b: Dictionary = PerfBudget.budget_for(tier)
		print("[INT4-TIERS] tier=%s texture_cap=%dpx renderer=%s target_fps=%d upscaler=%s(mode %d) render_target=%s sdfgi=%s voxelgi=%s gi=%s" % [
			tier, cap, s.renderer_name(), s.target_fps(), s.upscaler_name(), s.upscaler_mode(),
			s.render_target_label(), str(s.sdfgi_enabled()), str(s.voxel_gi_enabled()), s.gi_mode()])
		_check(tier + " texture cap agrees with PerfBudget", cap == budget_cap,
			"settings=%d perf_budget=%d" % [cap, budget_cap])
		_check(tier + " target_fps agrees with PerfBudget", s.target_fps() == int(b["target_fps"]),
			"settings=%d perf_budget=%d" % [s.target_fps(), int(b["target_fps"])])
		_check(tier + " draw distance agrees with PerfBudget", is_equal_approx(s.draw_distance_multiplier(), float(b["draw_distance_mult"])),
			str(s.draw_distance_multiplier()))
		_check(tier + " density agrees with PerfBudget", is_equal_approx(s.density_multiplier(), float(b["density_mult"])),
			str(s.density_multiplier()))
	# Exact per-tier texture caps (PERF1 §7b enforced rule).
	_check("Low texture cap 1024 (1K)", _tier_settings("Low").texture_cap_px() == 1024)
	_check("Medium texture cap 2048 (2K)", _tier_settings("Medium").texture_cap_px() == 2048)
	_check("High texture cap 2048 (2K, not 4K)", _tier_settings("High").texture_cap_px() == 2048)
	_check("Ultra texture cap 4096 (4K)", _tier_settings("Ultra").texture_cap_px() == 4096)
	# Never 8K/16K anywhere; mobile tiers never above 2K.
	for tier in ["Low", "Medium", "High"]:
		_check(tier + " cap <= 2048 (never 4K/8K/16K on mobile)", _tier_settings(tier).texture_cap_px() <= 2048,
			str(_tier_settings(tier).texture_cap_px()))
	_check("Ultra cap < 8192 (never 8K/16K)", _tier_settings("Ultra").texture_cap_px() < 8192)
	# Exact per-tier fps.
	_check("Low target_fps 30", _tier_settings("Low").target_fps() == 30)
	_check("Medium target_fps 60", _tier_settings("Medium").target_fps() == 60)
	_check("High target_fps 120", _tier_settings("High").target_fps() == 120)
	_check("Ultra target_fps 144", _tier_settings("Ultra").target_fps() == 144)
	# Ultra = the 4K tier, exact values.
	var u := _tier_settings("Ultra")
	_check("Ultra is_4k_tier", u.is_4k_tier())
	_check("Ultra render target 3840x2160", u.render_target_px() == Vector2i(3840, 2160), str(u.render_target_px()))
	_check("Ultra upscaler FSR 2.2 Quality", u.upscaler_name() == "FSR 2.2 Quality", u.upscaler_name())
	_check("Ultra upscaler mode 2 (FSR 2.2)", u.upscaler_mode() == 2, str(u.upscaler_mode()))
	_check("Ultra SDFGI flag true", u.sdfgi_enabled())
	_check("Ultra VoxelGI flag true", u.voxel_gi_enabled())
	_check("Ultra GI mode SDFGI + VoxelGI interiors", u.gi_mode() == "SDFGI + VoxelGI interiors", u.gi_mode())
	_check("Ultra renderer forward_plus on PC", u.renderer_name() == "forward_plus", u.renderer_name())
	_check("Ultra draw distance 1.5", is_equal_approx(u.draw_distance_multiplier(), 1.5))
	_check("Ultra density 1.5", is_equal_approx(u.density_multiplier(), 1.5))
	# Other tiers are NOT 4K: display-native target, no SDFGI/VoxelGI flags.
	for tier in ["Low", "Medium", "High"]:
		var s := _tier_settings(tier)
		_check(tier + " is not a 4K tier", not s.is_4k_tier())
		_check(tier + " render target display native (0,0)", s.render_target_px() == Vector2i.ZERO, str(s.render_target_px()))
		_check(tier + " SDFGI flag false", not s.sdfgi_enabled())
		_check(tier + " VoxelGI flag false", not s.voxel_gi_enabled())
		_check(tier + " GI mode baked LightmapGI", s.gi_mode() == "baked LightmapGI + ReflectionProbe", s.gi_mode())
	_check("High upscaler Bilinear mode 0", _tier_settings("High").upscaler_name() == "Bilinear" and _tier_settings("High").upscaler_mode() == 0)
	_check("Medium upscaler FSR 1.0 mode 1", _tier_settings("Medium").upscaler_name() == "FSR 1.0" and _tier_settings("Medium").upscaler_mode() == 1)
	_check("Low upscaler FSR 1.0 mode 1", _tier_settings("Low").upscaler_name() == "FSR 1.0" and _tier_settings("Low").upscaler_mode() == 1)
	# upscaler_mode() agrees with what apply_to_tree() writes.
	u.apply_to_tree(self)
	_check("apply Ultra scaling mode == upscaler_mode()", root.scaling_3d_mode == u.upscaler_mode(),
		"viewport=%d api=%d" % [root.scaling_3d_mode, u.upscaler_mode()])
	_check("apply Ultra max_fps 144", Engine.max_fps == 144, str(Engine.max_fps))
	var l := _tier_settings("Low")
	l.apply_to_tree(self)
	_check("apply Low scaling mode == upscaler_mode()", root.scaling_3d_mode == l.upscaler_mode(),
		"viewport=%d api=%d" % [root.scaling_3d_mode, l.upscaler_mode()])
	_check("apply Low max_fps 30", Engine.max_fps == 30, str(Engine.max_fps))
	var failed: int = 0
	for r in _results:
		print("[INT4-TIERS] " + r)
		if r.begins_with("FAIL"):
			failed += 1
	print("[INT4-TIERS] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
	quit()
