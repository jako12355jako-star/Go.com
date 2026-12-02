extends SceneTree
## INT4 probe v3 (delete after use): dump the engine-registered
## PropertyInfo (type + hint) for the keys INT4 set, to learn the
## exact valid values Godot 4.7.2 expects.

func _initialize() -> void:
	var want: Array[String] = [
		"physics/3d/physics_engine",
		"rendering/anti_aliasing/quality/screen_space_aa",
		"rendering/lights_and_shadows/directional_shadow/size.mobile",
		"rendering/lights_and_shadows/directional_shadow/size",
		"rendering/renderer/rendering_method.mobile",
		"rendering/anti_aliasing/quality/use_taa",
	]
	for p in ProjectSettings.get_property_list():
		var n: String = String(p.get("name", ""))
		if n in want:
			print("[INT4-V3] ", n, " type=", str(p.get("type")), " hint=", str(p.get("hint")), " hint_string=", str(p.get("hint_string")), " value=", str(ProjectSettings.get_setting(n)))
	quit()
