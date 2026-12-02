extends SceneTree
## INT4 settings tier test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_settings_test.gd
## Checks the dual-platform tier system in scripts/settings.gd:
## auto-detect (PC -> Ultra, mobile -> Medium), manual override,
## save/load round-trip, tier API values, apply_to_tree values.
## Removes the user://settings.cfg it creates (none existed
## before the test). Prints PASS/FAIL lines and quits itself.

var _results: Array[String] = []

func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))

func _initialize() -> void:
	# No save file exists before this test: fresh install path.
	_check("no pre-existing save", not FileAccess.file_exists("user://settings.cfg"))
	var s: SettingsManager = SettingsManager.load_settings()
	print("[INT4-SETTINGS] platform=", OS.get_name(), " pc=", str(OS.has_feature("pc")), " auto quality=", s.quality, " override=", s.quality_override)
	_check("fresh PC auto-detect is Ultra", s.quality == "Ultra" and s.quality_override == "Auto", "quality=" + s.quality)
	_check("resolve Auto -> Ultra on PC", SettingsManager.resolve_tier("Auto") == "Ultra")
	_check("resolve Low -> Low", SettingsManager.resolve_tier("Low") == "Low")
	_check("resolve bogus -> platform default", SettingsManager.resolve_tier("Bogus") == "Ultra")
	_check("default_tier_for_platform is Ultra on PC", SettingsManager.default_tier_for_platform() == "Ultra")
	# Ultra tier API.
	_check("Ultra target_fps 144", s.target_fps() == 144, str(s.target_fps()))
	_check("Ultra draw distance 1.5", is_equal_approx(s.draw_distance_multiplier(), 1.5), str(s.draw_distance_multiplier()))
	_check("Ultra density 1.5", is_equal_approx(s.density_multiplier(), 1.5), str(s.density_multiplier()))
	_check("PC hud scale 1.15", is_equal_approx(s.hud_scale_multiplier(), 1.15), str(s.hud_scale_multiplier()))
	_check("PC texture budget high", s.texture_budget() == "high")
	_check("PC renderer forward_plus", s.renderer_name() == "forward_plus")
	_check("is_pc_build true on PC", s.is_pc_build())
	# Manual override to Low + save/load round-trip.
	s.set_quality_override("Low")
	_check("override Low -> quality Low", s.quality == "Low")
	_check("Low target_fps 30", s.target_fps() == 30, str(s.target_fps()))
	_check("Low draw distance 0.7", is_equal_approx(s.draw_distance_multiplier(), 0.7), str(s.draw_distance_multiplier()))
	_check("Low density 0.6", is_equal_approx(s.density_multiplier(), 0.6), str(s.density_multiplier()))
	s.save()
	var s2: SettingsManager = SettingsManager.load_settings()
	_check("round-trip keeps manual Low", s2.quality == "Low" and s2.quality_override == "Low", "quality=" + s2.quality + " override=" + s2.quality_override)
	# Back to Auto -> Ultra again on this PC.
	s2.set_quality_override("Auto")
	s2.save()
	var s3: SettingsManager = SettingsManager.load_settings()
	_check("round-trip Auto -> Ultra on PC", s3.quality == "Ultra" and s3.quality_override == "Auto")
	# apply_to_tree: Ultra values on the root viewport.
	s3.apply_to_tree(self)
	_check("apply Ultra max_fps 144", Engine.max_fps == 144, str(Engine.max_fps))
	_check("apply Ultra scaling mode FSR2 (2)", root.scaling_3d_mode == 2, str(root.scaling_3d_mode))
	_check("apply Ultra scaling scale 1.0", is_equal_approx(root.scaling_3d_scale, 1.0), str(root.scaling_3d_scale))
	_check("apply Ultra msaa disabled", root.msaa_3d == Viewport.MSAA_DISABLED, str(root.msaa_3d))
	_check("apply Ultra TAA off", root.use_taa == false, str(root.use_taa))
	# apply_to_tree: Low values.
	var s4 := SettingsManager.new()
	s4.set_quality_override("Low")
	s4.apply_to_tree(self)
	_check("apply Low max_fps 30", Engine.max_fps == 30, str(Engine.max_fps))
	_check("apply Low scaling mode FSR1 (1)", root.scaling_3d_mode == 1, str(root.scaling_3d_mode))
	_check("apply Low scaling scale 0.75", is_equal_approx(root.scaling_3d_scale, 0.75), str(root.scaling_3d_scale))
	_check("apply Low msaa disabled", root.msaa_3d == Viewport.MSAA_DISABLED, str(root.msaa_3d))
	# Cleanup: remove the save this test created.
	var d := DirAccess.open("user://")
	if d != null and d.file_exists("settings.cfg"):
		d.remove("settings.cfg")
	var failed: int = 0
	for r in _results:
		print("[INT4-SETTINGS] " + r)
		if r.begins_with("FAIL"):
			failed += 1
	print("[INT4-SETTINGS] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
	quit()
