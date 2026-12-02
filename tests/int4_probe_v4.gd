extends SceneTree
## INT4 probe v4 (delete after use): Viewport AA/scaling properties
## available in Godot 4.7.2, so settings.gd tiers only use real ones.

func _initialize() -> void:
	var vp: Viewport = root
	for p in vp.get_property_list():
		var n: String = String(p.get("name", ""))
		if "taa" in n or "fsr" in n or "scaling_3d" in n or "msaa" in n or "screen_space_aa" in n or "sharpen" in n:
			print("[INT4-V4] Viewport.", n, " type=", str(p.get("type")), " hint_string=", str(p.get("hint_string")), " value=", str(vp.get(n)))
	quit()
