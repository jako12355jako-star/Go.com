extends SceneTree
## INT4b voice test (headless only, not part of the game).
## Run: ~/godot/godot --headless --path ~/workspace/battle-royale
##        -s res://tests/int4_voice_test.gd
## What CAN be tested without a mic (this test):
##   (a) TwoVoIP backend present + native version compatible;
##   (b) VoiceChat builds its mic node, VOX off, mic device off,
##       nothing transmitting, no consent at startup;
##   (c) PTT without consent does NOT open the mic;
##   (d) grant/revoke consent transitions without crashing and
##       never transmit on a mic-less headless VM;
##   (e) a positional speaker can be created for a remote peer;
##   (f) solo/offline packets are counted, never sent.
## What CANNOT be tested here (needs a real phone, see
## docs/engine-notes-int4.md §7): a real voice heard by a
## second device, Android RECORD_AUDIO permission flow, Opus
## quality / latency on a hotspot.
## Prints PASS/FAIL lines and quits itself.

const VoiceChatScript := preload("res://scripts/voice.gd")

var _frame: int = 0
var _voice: Node = null
var _results: Array[String] = []
var _transmit_events: int = 0


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_results.append("PASS " + label + (" (" + detail + ")" if detail != "" else ""))
	else:
		_results.append("FAIL " + label + (" (" + detail + ")" if detail != "" else ""))


func _initialize() -> void:
	_voice = VoiceChatScript.new()
	_voice.name = "VoiceChatTest"
	root.add_child(_voice)
	_voice.transmitting_changed.connect(func(_t: bool) -> void: _transmit_events += 1)
	print("[VOICE-TEST] setup done; backend=", _voice.backend_available)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		# (a) backend present (TwoVoIP installed, native 7.0.2).
		_check("backend available", _voice.backend_available, "TwoVoIP 7.0.2")
		# (b) privacy defaults: no consent, not transmitting,
		# PTT released, mic device off, VOX off.
		_check("no consent at startup", not _voice.consent_granted)
		_check("not transmitting at startup", not _voice.is_transmitting())
		_check("PTT released at startup", not _voice.is_ptt_held())
		var mic: Node = _voice.get("_mic")
		_check("mic node built", mic != null)
		if mic != null:
			var vox: Button = mic.get("voxbutton")
			_check("VOX forced off", vox != null and not vox.button_pressed, "vox off = PTT only")
			var micon: Button = mic.get("miconbutton")
			_check("mic device off by default", micon != null and not micon.button_pressed)
			_check("mic not processing until consent", not mic.is_processing())
		# (c) PTT without consent must NOT open the mic.
		_voice.set_ptt_held(true)
		_check("PTT without consent stays closed", not _voice.is_ptt_held())
		_voice.set_ptt_held(false)
	if _frame == 30:
		# (d) consent round-trip. On this mic-less VM the grant
		# may report mic_unavailable (false) or succeed with
		# zero input frames — either is honest, but it must
		# never crash and never transmit.
		var granted: bool = _voice.grant_consent()
		print("[VOICE-TEST] grant_consent -> ", granted, " mic_unavailable=", _voice.mic_unavailable)
		if granted:
			_check("consent granted", _voice.consent_granted)
			_voice.set_ptt_held(true)
			_check("PTT opens after consent", _voice.is_ptt_held())
			_voice.set_ptt_held(false)
			_check("PTT release closes mic", not _voice.is_ptt_held())
		else:
			_check("grant without mic reports unavailable", _voice.mic_unavailable, "no mic on VM")
			_check("no consent held after failed grant", not _voice.consent_granted)
		_voice.revoke_consent()
		_check("revoke clears consent", not _voice.consent_granted)
		_check("revoke releases PTT", not _voice.is_ptt_held())
		_check("never transmitted without a mic", not _voice.is_transmitting() and _transmit_events == 0,
			"transmit_events=%d" % _transmit_events)
		# (e) positional speaker for a remote peer.
		var entry: Dictionary = _voice._speaker_for(7)
		_check("speaker created for peer 7", not entry.is_empty())
		if not entry.is_empty():
			var player: AudioStreamPlayer3D = entry.get("player")
			_check("speaker player is AudioStreamPlayer3D", player != null)
			_check("speaker stream is AudioStreamOpus",
				player != null and player.stream is AudioStreamOpus)
			_voice.set_peer_position(7, Vector3(10, 0, 5))
			_check("speaker positioned", player != null and player.global_position == Vector3(10, 0, 5))
			_voice.remove_peer(7)
			_check("speaker removed", _voice.get("_speakers").is_empty())
		# (f) offline packets counted, never sent.
		_voice._on_mic_audio_packet(PackedByteArray([1, 2, 3]))
		var stats: Dictionary = _voice.get_stats()
		_check("offline packet counted local-only, sent=0",
			int(stats.get("packets_encoded_local_only", 0)) == 1 and int(stats.get("packets_sent", 0)) == 0,
			str(stats))
		var failed: int = 0
		for r in _results:
			print("[VOICE-TEST] " + r)
			if r.begins_with("FAIL"):
				failed += 1
		print("[VOICE-TEST] SUMMARY: %d passed, %d failed" % [_results.size() - failed, failed])
		quit()
	return false
