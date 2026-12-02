extends SceneTree
func _initialize() -> void:
	print("[MP-PROBE] root children: ", root.get_children().map(func(c): return c.name))
	var net: Node = root.get_node_or_null("Network")
	print("[MP-PROBE] Network node: ", net)
	var mp: MultiplayerAPI = get_multiplayer()
	print("[MP-PROBE] multiplayer_peer: ", mp.multiplayer_peer)
	if mp.multiplayer_peer != null:
		print("[MP-PROBE] peer class: ", mp.multiplayer_peer.get_class())
	if net != null:
		print("[MP-PROBE] Network.is_multiplayer_active: ", bool(net.call("is_multiplayer_active")))
	quit()
