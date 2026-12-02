extends Node
class_name VoiceChat
## Voice chat (TwoVoIP v7.0.2, MIT — Opus + RNNoise, GDExtension).
## INT4b, 2026-12-02. LAN only, ENet transport (same peer as
## scripts/network.gd). Opus packets travel as unreliable RPCs.
##
## CONSENT + PRIVACY — hard rules, enforced in code, not notes:
##   * Mic is OFF by default. Nothing is captured, encoded or
##     sent until the player explicitly calls grant_consent()
##     (the in-game voice button / settings toggle must call it).
##   * Push-to-talk ONLY. Transmission happens only while
##     set_ptt_held(true) is active AND consent is granted.
##     VOX (voice activation) is forced OFF after init, so the
##     mic can never open by itself on loud audio.
##   * Revoking consent (revoke_consent()) releases PTT, stops
##     the mic device and stops the mic's _process loop.
##   * NEVER secret-record: there is no code path that captures
##     without consent + PTT, no recording to disk, and live mic
##     audio is NEVER fed to NpcLearning or any bot — this file
##     does not reference NpcLearning at all.
##   * A visible transmitting indicator is the caller's job:
##     connect to `transmitting_changed` and show it in the HUD
##     (chat.gd / world.gd wiring — see docs/engine-notes-int4.md).
##
## BACKEND: the TwoVoIP addon lives in res://addons/twovoip/
## (GDExtension, libs for Linux/Windows/macOS/Android/iOS/Web).
## If the addon is absent, this node still loads and every call
## is a safe no-op reporting backend_available == false — the
## game never breaks. `backend_available` is true only when the
## native Opus encoder class exists AND the GDScript helper
## reports a matching version (TwoVoip.native_version_is_compatible).
##
## WIRING (not done by this file — it is a plain Node, nothing
## instantiates it yet): add one VoiceChat node to the world
## scene (or an autoload) and connect it to chat.gd's voice
## button: button -> grant_consent() + set_ptt_held(true/false),
## `transmitting_changed` -> HUD mic icon. Exact snippet in
## docs/engine-notes-int4.md §7. Until then this file is
## PROVEN STANDALONE by tests/int4_voice_test.gd (headless).
##
## HEADLESS / NO-MIC BEHAVIOUR: without a microphone the input
## device yields zero frames, so no packet is ever encoded or
## sent; grant_consent() then reports mic_unavailable instead
## of pretending voice works. Nothing here crashes headless.

signal transmitting_changed(is_transmitting: bool)
signal consent_changed(granted: bool)
signal peer_started_talking(peer_id: int)
signal peer_stopped_talking(peer_id: int)

const MIC_SCENE := "res://addons/twovoip/voiphelper/two_voip_mic.tscn"
const SPEAKER_SCENE := "res://addons/twovoip/voiphelper/two_voip_speaker.tscn"
const TWO_VOIP_GD := "res://addons/twovoip/two_voip.gd"
const GDEXTENSION := "res://addons/twovoip/twovoip.gdextension"

## Opus speech settings (the TwoVoIP minimal-demo speech mode):
## 48 kHz, 20 ms frames, mono, 12 kbps, complexity 5,
## voice-optimised, WebRTC conditioner (RNNoise denoise + AGC).
const OPUS_SAMPLE_RATE := 48000
const OPUS_FRAME_MS := 20
const OPUS_CHANNELS := 1
const OPUS_BITRATE := 12000
const OPUS_COMPLEXITY := 5
const CONDITIONER_WEBRTC := 1

var backend_available: bool = false
var consent_granted: bool = false
var mic_unavailable: bool = false
var packets_sent: int = 0
var packets_received: int = 0
var packets_encoded_local_only: int = 0

var _mic: Node = null
var _speakers: Dictionary = {} # peer_id (int) -> {"player": AudioStreamPlayer3D, "speaker": Node}
var _transmitting: bool = false
var _peer_talking: Dictionary = {} # peer_id (int) -> bool


func _ready() -> void:
	backend_available = _detect_backend()
	if not backend_available:
		push_warning("VoiceChat: TwoVoIP backend not present — voice disabled (no mic capture, no crash).")
		return
	_setup_mic()


## True only when the native encoder exists and the helper
## version matches the GDExtension (same check the helpers run).
func _detect_backend() -> bool:
	if not FileAccess.file_exists(GDEXTENSION):
		return false
	if not ClassDB.class_exists("TwoVoipOpusEncoder"):
		return false
	if not FileAccess.file_exists(TWO_VOIP_GD):
		return false
	var helper: GDScript = load(TWO_VOIP_GD)
	if helper == null:
		return false
	return bool(helper.call("native_version_is_compatible"))


## Build the TwoVoipMic node from its .tscn (it needs the
## ClockSync child), configure Opus speech values, then force
## the privacy defaults: VOX off, mic device off, no processing
## until consent is granted.
func _setup_mic() -> void:
	var packed: PackedScene = load(MIC_SCENE) as PackedScene
	if packed == null:
		push_warning("VoiceChat: TwoVoipMic scene missing — voice disabled.")
		backend_available = false
		return
	_mic = packed.instantiate()
	_mic.name = "TwoVoipMic"
	add_child(_mic)
	# All-null buttons: the helper creates its own internal
	# Buttons (mic-on defaults ON, vox defaults ON) — the next
	# lines immediately force the privacy defaults below.
	_mic.call("init_voip_mic", false, null, null, null, null, null, null, null, null)
	_mic.call("set_opus_values", OPUS_SAMPLE_RATE, OPUS_FRAME_MS, OPUS_CHANNELS,
		OPUS_BITRATE, OPUS_COMPLEXITY, true, -1, CONDITIONER_WEBRTC)
	_mic.call("set_vox_threshhold", 0.07)
	# VOX OFF (push-to-talk only): releasing the vox toggle also
	# clears PTT and makes the PTT button non-toggle, so only
	# this file's set_ptt_held() can open the mic.
	if _mic.get("voxbutton") != null:
		(_mic.get("voxbutton") as Button).set_pressed(false)
	# Mic device OFF by default: releasing the mic-on toggle
	# calls AudioServer.set_input_device_active(false).
	if _mic.get("miconbutton") != null:
		(_mic.get("miconbutton") as Button).set_pressed(false)
	# No processing (and no frame polling) until consent.
	_mic.set_process(false)
	_mic.connect("transmit_audio_packet", _on_mic_audio_packet)
	_mic.connect("transmit_control_packet", _on_mic_control_packet)


## The player explicitly allows microphone use (voice button /
## settings toggle). Activates the input device and the mic's
## processing loop. Still transmits NOTHING until PTT is held.
## Returns false when there is no usable mic (headless / no
## device): the caller must show "mic unavailable", not a
## transmitting icon.
func grant_consent() -> bool:
	if not backend_available or _mic == null:
		return false
	if consent_granted:
		return not mic_unavailable
	consent_granted = true
	_mic.set_process(true)
	if _mic.get("miconbutton") != null:
		(_mic.get("miconbutton") as Button).set_pressed(true)
		# The helper turns the toggle back off itself when
		# set_input_device_active() fails (no mic / denied).
		if not (_mic.get("miconbutton") as Button).button_pressed:
			mic_unavailable = true
			consent_granted = false
			_mic.set_process(false)
			consent_changed.emit(false)
			return false
	mic_unavailable = false
	consent_changed.emit(true)
	return true


## Revoke consent: release PTT, stop the input device, stop
## the mic loop. After this, no frame is read or sent.
func revoke_consent() -> void:
	if not consent_granted:
		return
	consent_granted = false
	set_ptt_held(false)
	if _mic != null:
		if _mic.get("miconbutton") != null:
			(_mic.get("miconbutton") as Button).set_pressed(false)
		_mic.set_process(false)
	consent_changed.emit(false)


## Hold (true) / release (false) push-to-talk. Only has an
## effect while consent is granted; releasing ends the talk
## episode in the mic helper (footer packet is emitted).
func set_ptt_held(held: bool) -> void:
	if _mic == null:
		return
	if not consent_granted and held:
		return # No consent -> the mic never opens.
	if _mic.get("pttbutton") != null:
		(_mic.get("pttbutton") as Button).button_pressed = held


func is_transmitting() -> bool:
	return _transmitting


func is_ptt_held() -> bool:
	if _mic == null or _mic.get("pttbutton") == null:
		return false
	return bool((_mic.get("pttbutton") as Button).button_pressed)


func _process(_delta: float) -> void:
	if _mic == null:
		return
	var talking: bool = bool(_mic.get("currentlytalking"))
	if talking != _transmitting:
		_transmitting = talking
		transmitting_changed.emit(_transmitting)


# --- Transport (LAN, ENet — same peer as Network) ---

## TRUE only with a live ENet peer (host or client). Deliberately
## does NOT use Network.is_multiplayer_active(): in Godot 4.7
## multiplayer_peer defaults to an OfflineMultiplayerPeer, so
## that helper is true even offline (verified by probe
## tests/int4_probe_mp.gd — pre-existing, network.gd is not
## this task's file, and harmless there because every RPC in
## the game uses call_local). Voice must never "send" into the
## offline peer, so the gate here is a real ENet peer.
func _multiplayer_active() -> bool:
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	if peer == null:
		return false
	if peer is OfflineMultiplayerPeer:
		return false
	return true


## One Opus packet encoded by the mic while PTT is held.
## Sent to every LAN peer; offline/solo it is counted and
## dropped (never stored, never fed to anything else).
func _on_mic_audio_packet(packet: PackedByteArray) -> void:
	if not _multiplayer_active():
		packets_encoded_local_only += 1
		return
	packets_sent += 1
	_receive_voice.rpc(packet)


## Clock-sync control packet from the mic helper (tiny JSON).
## Same unreliable broadcast as audio; the receiver routes it
## to its mic's ClockSync instead of the speaker.
func _on_mic_control_packet(packet: PackedByteArray, _recipient: String) -> void:
	if not _multiplayer_active():
		return
	_receive_voice_control.rpc(packet)


@rpc("any_peer", "call_remote", "unreliable")
func _receive_voice(packet: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	packets_received += 1
	var entry: Dictionary = _speaker_for(sender)
	if entry.is_empty():
		return
	var speaker: Node = entry.get("speaker")
	if speaker != null and speaker.has_method("receive_audio_packet"):
		var was_talking: bool = bool(_peer_talking.get(sender, false))
		speaker.call("receive_audio_packet", packet)
		if not was_talking:
			_peer_talking[sender] = true
			peer_started_talking.emit(sender)


@rpc("any_peer", "call_remote", "unreliable")
func _receive_voice_control(packet: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if _mic != null and _mic.has_method("receive_control_packet"):
		_mic.call("receive_control_packet", str(sender), packet)


## Positional speaker for one remote peer: an
## AudioStreamPlayer3D (so voice comes from the speaker's
## position in the world) with a TwoVoipSpeaker child, which
## sets an AudioStreamOpus on it in _ready().
func _speaker_for(peer_id: int) -> Dictionary:
	if _speakers.has(peer_id):
		return _speakers[peer_id]
	var packed: PackedScene = load(SPEAKER_SCENE) as PackedScene
	if packed == null:
		return {}
	var player := AudioStreamPlayer3D.new()
	player.name = "VoiceSpeaker_%d" % peer_id
	player.max_distance = 60.0
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(player)
	var speaker: Node = packed.instantiate()
	speaker.name = "TwoVoipSpeaker"
	player.add_child(speaker)
	var entry: Dictionary = {"player": player, "speaker": speaker}
	_speakers[peer_id] = entry
	return entry


## Move a peer's speaker to their in-world position (call from
## the world update, e.g. when a remote player's transform is
## known). No-op for unknown peers.
func set_peer_position(peer_id: int, pos: Vector3) -> void:
	var entry: Dictionary = _speakers.get(peer_id, {})
	if entry.is_empty():
		return
	(entry.get("player") as AudioStreamPlayer3D).global_position = pos


## Drop a peer's speaker (disconnect / leave). Ends any open
## talk episode so a stale voice does not hang.
func remove_peer(peer_id: int) -> void:
	if not _speakers.has(peer_id):
		return
	var entry: Dictionary = _speakers[peer_id]
	_speakers.erase(peer_id)
	_peer_talking.erase(peer_id)
	var speaker: Node = entry.get("speaker")
	if speaker != null and speaker.has_method("external_end_stream"):
		speaker.call("external_end_stream")
	var player: Node = entry.get("player")
	if player != null:
		player.queue_free()


func get_stats() -> Dictionary:
	return {
		"backend_available": backend_available,
		"consent_granted": consent_granted,
		"mic_unavailable": mic_unavailable,
		"transmitting": _transmitting,
		"packets_sent": packets_sent,
		"packets_received": packets_received,
		"packets_encoded_local_only": packets_encoded_local_only,
		"speakers": _speakers.size(),
	}
