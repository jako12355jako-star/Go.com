extends SceneTree
## INT4 one-off check: prints the physics/rendering settings this
## task set, so an unknown/typo'd project.godot key shows up as
## null instead of silently doing nothing. Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_check_settings.gd
## Delete after use (it is not part of the game).

func _init() -> void:
	var keys: Array[String] = [
		"physics/3d/physics_engine",
		"physics/common/physics_ticks_per_second",
		"rendering/renderer/rendering_method",
		"rendering/renderer/rendering_method.mobile",
		"rendering/textures/vram_compression/import_etc2_astc",
		"rendering/anti_aliasing/quality/screen_space_aa",
		"rendering/lights_and_shadows/directional_shadow/size.mobile",
		"rendering/anti_aliasing/quality/msaa_3d",
	]
	for k in keys:
		print("[INT4-CHECK] ", k, " = ", str(ProjectSettings.get_setting(k)))
	quit()
