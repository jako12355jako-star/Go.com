extends SceneTree
## INT4 one-off probe (delete after use): which TAA/FSR/shadow
## project-setting keys and Viewport properties actually exist in
## Godot 4.7.2, so the dual-platform tier code only uses real ones.
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_probe_render.gd

func _init() -> void:
	var keys: Array[String] = [
		"rendering/anti_aliasing/quality/use_taa",
		"rendering/anti_aliasing/quality/use_fsr2",
		"rendering/anti_aliasing/quality/screen_space_aa",
		"rendering/anti_aliasing/quality/msaa_3d",
		"rendering/lights_and_shadows/directional_shadow/size",
		"rendering/lights_and_shadows/directional_shadow/size.mobile",
		"rendering/lights_and_shadows/directional_shadow/mode",
		"rendering/global_illumination/sdfgi/enabled",
		"rendering/environment/defaults/default_clear_color",
		"display/window/vsync/vsync_mode",
		"display/window/size/mode",
		"rendering/textures/vram_compression/import_etc2_astc",
		"rendering/renderer/rendering_method",
		"rendering/renderer/rendering_method.mobile",
		"physics/3d/physics_engine",
	]
	for k in keys:
		print("[INT4-PROBE] has_setting ", k, " = ", str(ProjectSettings.has_setting(k)), " value=", str(ProjectSettings.get_setting(k)))
	print("[INT4-PROBE] OS.get_name()=", OS.get_name(), " has_feature pc=", str(OS.has_feature("pc")), " mobile=", str(OS.has_feature("mobile")), " android=", str(OS.has_feature("android")))
	print("[INT4-PROBE] Engine.max_fps=", str(Engine.max_fps), " physics_ticks=", str(Engine.physics_ticks_per_second))
	quit()

func _initialize() -> void:
	pass
