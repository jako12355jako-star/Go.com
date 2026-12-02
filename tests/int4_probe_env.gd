extends SceneTree
## INT4b one-off probe: which rendering/environment project
## settings exist in Godot 4.7.2 (what can be set in
## project.godot vs what lives per-Environment in map.gd).
func _initialize() -> void:
	for p in ProjectSettings.get_property_list():
		var n: String = String(p.get("name", ""))
		if n.begins_with("rendering/environment") or n.begins_with("rendering/lights_and_shadows") or n == "rendering/anti_aliasing/quality/screen_space_aa" or n.begins_with("rendering/textures/vram"):
			print("[ENV-PROBE] ", n, " = ", str(ProjectSettings.get_setting(n)))
	quit()
