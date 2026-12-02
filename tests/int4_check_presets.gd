extends SceneTree
## INT4 one-off preset check (delete after use): parses
## export_presets.cfg with ConfigFile (the same parser Godot
## uses) and prints every preset's name/platform/path plus the
## Windows/Linux/Android keys Stage 2 cares about. A malformed
## file or a missing key shows up here instead of at export time.
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale -s res://tests/int4_check_presets.gd

func _initialize() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load("res://export_presets.cfg")
	print("[INT4-PRESETS] load err=", str(err))
	if err != OK:
		quit()
		return
	for i in range(3):
		var sec: String = "preset.%d" % i
		var opt: String = "preset.%d.options" % i
		if not cfg.has_section(sec):
			print("[INT4-PRESETS] ", sec, " MISSING")
			continue
		print("[INT4-PRESETS] ", sec, " name=", str(cfg.get_value(sec, "name")), " platform=", str(cfg.get_value(sec, "platform")), " runnable=", str(cfg.get_value(sec, "runnable")), " path=", str(cfg.get_value(sec, "export_path")))
		if cfg.has_section(opt):
			for k in ["binary_format/architecture", "binary_format/embed_pck", "binary_format/debug", "application/icon", "vram_texture_compression/for_mobile", "texture_format/etc2", "texture_format/astc", "permissions/record_audio", "variant/extensions_support", "debug/export_console_wrapper", "codesign/enable"]:
				if cfg.has_section_key(opt, k):
					print("[INT4-PRESETS]   ", k, " = ", str(cfg.get_value(opt, k)))
	print("[INT4-PRESETS] logo exists=", str(FileAccess.file_exists("res://assets/images/logo.png")))
	quit()
