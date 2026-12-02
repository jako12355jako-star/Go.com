extends Node
## F2 screenshot capture (temporary tool, not part of the game):
## loads the menu, waits for tweens to settle, saves a screenshot,
## then loads the world and saves a HUD screenshot. Run under Xvfb:
##   xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
##     --path ~/workspace/battle-royale --resolution 1280x720 \
##     res://scenes/screenshot_capture.tscn
## Output: screenshots/menu_<WxH>.png and screenshots/hud_<WxH>.png
## (the size tag is read at SAVE time — the window only reaches the
## --resolution size a few frames after _ready, so tagging in _ready
## mislabelled the 1920x1080 run as 1280x720 and overwrote it).

func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# --- menu ---
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main_inst: Node = main_scene.instantiate()
	add_child(main_inst)
	for i in range(25):
		await get_tree().process_frame
	# _save_shot is async (awaits frame_post_draw) — it MUST be
	# awaited. Without await, _ready raced ahead, freed the menu and
	# started loading the world, and the save captured an empty
	# (solid blue) viewport.
	await _save_shot("menu")
	if "--menu-only" in OS.get_cmdline_user_args():
		print("SCREENSHOTS_DONE_MENU_ONLY")
		get_tree().quit()
		return
	main_inst.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# --- world / HUD ---
	var world_scene: PackedScene = load("res://scenes/world.tscn") as PackedScene
	var world_inst: Node = world_scene.instantiate()
	add_child(world_inst)
	for i in range(60):
		await get_tree().process_frame
	await _save_shot("hud")
	print("SCREENSHOTS_DONE")
	get_tree().quit()


func _save_shot(kind: String) -> void:
	# Wait for a real drawn frame, otherwise the viewport texture
	# still holds the clear colour.
	await RenderingServer.frame_post_draw
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var tag: String = "%dx%d" % [int(vp_size.x), int(vp_size.y)]
	var path: String = "res://screenshots/" + kind + "_" + tag + ".png"
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	if err == OK:
		print("SHOT_SAVED ", path, " ", img.get_size())
	else:
		printerr("SHOT_FAILED ", path, " err=", err)
