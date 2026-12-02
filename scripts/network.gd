extends Node
## Network autoload ("Network").
## LAN multiplayer with ENetMultiplayerPeer over a Wi-Fi hotspot.
## Host phone / PC = server, port 7777. Join by IP, plus optional
## UDP LAN discovery on port 7778 (host announces, clients listen).
## Max 16 players. Text chat only in phase 1 (no voice).
## Internet multiplayer is NOT implemented.

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal room_created
signal room_joined
signal connection_failed(reason: String)
signal host_found(ip: String, room_name: String)

const DEFAULT_PORT := 7777
const DISCOVERY_PORT := 7778
const MAX_PLAYERS := 16

var is_host: bool = false
var is_client: bool = false
var room_name: String = "Dust Valley Room"
var local_peer_id: int = 1

# Lobby choices, set by the main menu before the world loads.
var selected_map: String = "dust_valley"
var character_variant: int = 1 # 0 slim/tall, 1 medium, 2 heavy
var team_id: int = 0 # 0 = solo / no team, 1 = Team A, 2 = Team B
var player_name: String = "Player"
var bot_count: int = 6
var solo_vs_bots: bool = false

var _peer: ENetMultiplayerPeer = null
var _discovery_sender: PacketPeerUDP = null
var _discovery_listener: PacketPeerUDP = null
var _discovery_active: bool = false
var _announce_timer: float = 0.0
var _discovered: Dictionary = {}


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_multiplayer_active() -> bool:
	return multiplayer.multiplayer_peer != null


func host_room(port: int = DEFAULT_PORT) -> bool:
	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		push_error("Network: could not host on port %d (error %d)" % [port, err])
		return false
	multiplayer.multiplayer_peer = _peer
	is_host = true
	is_client = false
	local_peer_id = multiplayer.get_unique_id()
	start_announcing()
	room_created.emit()
	return true


func join_room(ip: String, port: int = DEFAULT_PORT) -> bool:
	if ip.strip_edges().is_empty():
		connection_failed.emit("Enter a host IP address.")
		return false
	_peer = ENetMultiplayerPeer.new()
	var err: Error = _peer.create_client(ip.strip_edges(), port)
	if err != OK:
		push_error("Network: could not join %s:%d (error %d)" % [ip, port, err])
		connection_failed.emit("Could not connect to %s:%d." % [ip, port])
		return false
	multiplayer.multiplayer_peer = _peer
	is_client = true
	is_host = false
	return true


func leave_room() -> void:
	stop_announcing()
	stop_discovery()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	_peer = null
	is_host = false
	is_client = false


# --- LAN discovery (UDP broadcast, best effort) ---
func start_announcing() -> void:
	_discovery_sender = PacketPeerUDP.new()
	_discovery_sender.set_broadcast_enabled(true)
	_discovery_active = true
	_announce_timer = 0.0


func stop_announcing() -> void:
	_discovery_active = false
	if _discovery_sender != null:
		_discovery_sender.close()
		_discovery_sender = null


func start_discovery() -> void:
	_discovery_listener = PacketPeerUDP.new()
	var err: Error = _discovery_listener.bind(DISCOVERY_PORT)
	if err != OK:
		push_warning("Network: could not bind discovery port %d" % DISCOVERY_PORT)
		_discovery_listener = null
		return
	_discovered.clear()


func stop_discovery() -> void:
	if _discovery_listener != null:
		_discovery_listener.close()
		_discovery_listener = null


func _process(delta: float) -> void:
	if _discovery_active and _discovery_sender != null and is_host:
		_announce_timer += delta
		if _announce_timer >= 1.0:
			_announce_timer = 0.0
			var msg: String = "BR-DUST|%s" % room_name
			_discovery_sender.set_dest_address("255.255.255.255", DISCOVERY_PORT)
			_discovery_sender.put_packet(msg.to_utf8_buffer())
	if _discovery_listener != null:
		while _discovery_listener.get_available_packet_count() > 0:
			var packet: PackedByteArray = _discovery_listener.get_packet()
			var sender_ip: String = _discovery_listener.get_packet_ip()
			var text: String = packet.get_string_from_utf8()
			if text.begins_with("BR-DUST|") and not _discovered.has(sender_ip):
				_discovered[sender_ip] = text.trim_prefix("BR-DUST|")
				host_found.emit(sender_ip, String(_discovered[sender_ip]))


func _on_peer_connected(peer_id: int) -> void:
	player_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	player_disconnected.emit(peer_id)


func _on_connected_to_server() -> void:
	local_peer_id = multiplayer.get_unique_id()
	room_joined.emit()


func _on_connection_failed() -> void:
	connection_failed.emit("Connection failed. Check the host IP and that both devices are on the same Wi-Fi hotspot.")


func _on_server_disconnected() -> void:
	leave_room()
	connection_failed.emit("Disconnected from host.")
