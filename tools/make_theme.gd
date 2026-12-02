extends SceneTree
## One-off generator: writes assets/theme/desert_storm_theme.tres
## from UiTheme.build_theme(). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale --script res://tools/make_theme.gd

func _init() -> void:
	var theme: Theme = UiTheme.build_theme()
	var err: Error = ResourceSaver.save(theme, "res://assets/theme/desert_storm_theme.tres")
	if err == OK:
		print("THEME_SAVED assets/theme/desert_storm_theme.tres")
	else:
		printerr("THEME_SAVE_FAILED: ", err)
	quit(1)
	quit(0)
