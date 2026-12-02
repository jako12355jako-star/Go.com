extends CanvasLayer
## In-game text chat (LAN only). Messages are broadcast with an
## RPC; offline / solo they are shown locally only.
## The chat panel is built in code so world.tscn stays small.

signal message_sent(text: String)

var _log: RichTextLabel = null
var _input: LineEdit = null
var _panel: PanelContainer = null
var _visible_chat: bool = false


func _ready() -> void:
	layer = 10
	_build_ui()
	set_process_input(true)


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.position = Vector2(12, -260)
	_panel.size = Vector2(360, 240)
	_panel.visible = false
	add_child(_panel)
	var vbox := VBoxContainer.new()
	_panel.add_child(vbox)
	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(340, 190)
	_log.scroll_following = true
	_log.fit_content = false
	vbox.add_child(_log)
	var voice_button := Button.new()
	voice_button.text = "🎤  Voice message (Phase 2 — see README)"
	voice_button.pressed.connect(start_voice_message)
	vbox.add_child(voice_button)
	_input = LineEdit.new()
	_input.placeholder_text = "Type a message, Enter to send (T to open)..."
	_input.custom_minimum_size = Vector2(340, 30)
	_input.text_submitted.connect(_on_text_submitted)
	vbox.add_child(_input)


## Voice messages: Godot has no built-in microphone-to-file
## recorder in 4.7 (AudioStreamMicrophone only plays the mic live),
## so live voice + recorded voice notes are Phase 2, via a native
## recorder / addon. This stub keeps the button visible and honest
## instead of claiming voice works. Text chat above is fully working.
func start_voice_message() -> void:
	add_system_message("Voice messages are not in this build yet (Phase 2). Text chat works now — type below.")
	if _log != null:
		_log.append_text("Tip: hold a voice note for Phase 2; live mic talk needs a native audio recorder addon.\n")


func toggle_chat() -> void:
	_visible_chat = not _visible_chat
	_panel.visible = _visible_chat
	if _visible_chat:
		_input.grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_input.release_focus()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_text_submitted(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	_input.clear()
	send_message(text.strip_edges())
	toggle_chat()


func send_message(text: String) -> void:
	var sender: String = Network.player_name if Network != null else "Player"
	var full: String = "%s: %s" % [sender, text]
	if Network != null and Network.is_multiplayer_active():
		_receive_message.rpc(full)
	else:
		_receive_message(full)
	message_sent.emit(full)


@rpc("any_peer", "call_local")
func _receive_message(full: String) -> void:
	if _log != null:
		_log.append_text(full + "\n")


func add_system_message(text: String) -> void:
	if _log != null:
		_log.append_text("[System] %s\n" % text)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("chat") and not _visible_chat:
		toggle_chat()
