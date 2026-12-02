extends SceneTree
## INT4b one-off probe: does the TwoVoIP GDExtension load on
## Godot 4.7.2, and what does its native Opus encoder expose?
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_probe_twovoip.gd

func _initialize() -> void:
	print("[TWOVOIP-PROBE] gdextension file: ", FileAccess.file_exists("res://addons/twovoip/twovoip.gdextension"))
	for cls in ["TwoVoipOpusEncoder", "TwoVoipConditioner", "TwoVoipWebRTCConditioner", "TwoVoipPacket"]:
		print("[TWOVOIP-PROBE] ClassDB ", cls, ": ", ClassDB.class_exists(cls))
	if ClassDB.class_exists("TwoVoipOpusEncoder"):
		var enc = ClassDB.instantiate("TwoVoipOpusEncoder")
		print("[TWOVOIP-PROBE] encoder instanced: ", enc != null)
		if enc != null:
			var methods: Array[String] = []
			for m in enc.get_method_list():
				methods.append(String(m.get("name", "")))
			print("[TWOVOIP-PROBE] encoder methods: ", methods)
	var two_voip: GDScript = load("res://addons/twovoip/two_voip.gd")
	if two_voip != null:
		print("[TWOVOIP-PROBE] TwoVoip.VERSION: ", two_voip.VERSION)
		print("[TWOVOIP-PROBE] version info: ", two_voip.get_version_info())
		print("[TWOVOIP-PROBE] native compatible: ", two_voip.native_version_is_compatible())
	print("[TWOVOIP-PROBE] mic tscn: ", FileAccess.file_exists("res://addons/twovoip/voiphelper/two_voip_mic.tscn"))
	print("[TWOVOIP-PROBE] speaker tscn: ", FileAccess.file_exists("res://addons/twovoip/voiphelper/two_voip_speaker.tscn"))
	print("[TWOVOIP-PROBE] input devices: ", AudioServer.get_input_device_list())
	print("[TWOVOIP-PROBE] input mix rate: ", AudioServer.get_input_mix_rate())
	quit()
