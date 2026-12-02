extends Node
class_name SandNotes
## Sand writing + paper notes — P5 (Wave 3, 2026-12-02).
##
## Two original mechanics, both visible to other players in the
## match (LAN: the records replicate through the same RPC pattern
## the world already uses for pickups — the integration step owns
## the RPC, this file owns the data + the nodes):
##   1. SAND WRITING: the player writes short text on the sand.
##      The text becomes a flat Label3D decal lying on the sand
##      surface (like P1's footprints, which are flat cylinders
##      at y 0.03). It fades after SAND_TEXT_LIFETIME seconds so
##      the sand never fills up. Max 120 characters, plain text
##      only — never rendered inside a video, never Arabic text
##      baked into a generated image; it is a live Label3D.
##   2. PAPER NOTES: a note item the player drops / leaves. Any
##      other player can walk up, press E (the existing interact
##      key) and read it. The text is stored on the note node
##      (metadata), never in a filename.
##
## IN-GAME WIRING (NOT done here — player.gd is READ-ONLY):
## player.gd _try_interact() gains a sand_note branch (same
## radius as pickups, 2.6 m) and a write action; see
## docs/p5-interface.md §4. Until then: BUILT + STANDALONE-TESTED.

const MAX_TEXT_LEN := 120
const SAND_TEXT_LIFETIME := 180.0   # seconds before the writing fades
const MAX_SAND_TEXTS := 20          # per match, oldest freed first
const NOTE_READ_RADIUS := 2.6       # same as pickup interact radius
const NOTE_GROUP := "sand_note"
const SAND_TEXT_GROUP := "sand_text"

var sand_texts: Array = []   # Array[Dictionary] records
var notes: Array = []        # Array[Node] live note nodes
var _next_id: int = 1


static func sanitise_text(text: String) -> String:
	var t: String = text.strip_edges()
	if t.length() > MAX_TEXT_LEN:
		t = t.substr(0, MAX_TEXT_LEN)
	return t


## Write text on the sand at `pos`. Returns the record, or {}
## when the text is empty. Pure data — the decal node is spawned
## by spawn_sand_decal() (integration step / test).
func write_sand_text(text: String, pos: Vector3, author_id: int = 0) -> Dictionary:
	var clean: String = sanitise_text(text)
	if clean == "":
		return {}
	var rec: Dictionary = {
		"id": _next_id, "text": clean, "pos": pos,
		"author_id": author_id, "age": 0.0,
		"lifetime": SAND_TEXT_LIFETIME,
	}
	_next_id += 1
	sand_texts.append(rec)
	while sand_texts.size() > MAX_SAND_TEXTS:
		sand_texts.pop_front()
	return rec


## Age the writings; returns the ids that expired this tick.
func update(delta: float) -> Array:
	var expired: Array = []
	for i in range(sand_texts.size() - 1, -1, -1):
		var rec: Dictionary = sand_texts[i]
		rec["age"] = float(rec["age"]) + delta
		sand_texts[i] = rec
		if float(rec["age"]) >= float(rec["lifetime"]):
			expired.append(rec["id"])
			sand_texts.remove_at(i)
	return expired


## Flat text decal lying on the sand (Label3D rotated flat, like
## a footprint). Returns the node; the caller adds it to the
## world and frees it when the record expires.
func spawn_sand_decal(parent: Node, rec: Dictionary) -> Node3D:
	var label := Label3D.new()
	label.name = "SandText%d" % int(rec.get("id", 0))
	label.text = String(rec.get("text", ""))
	label.font_size = 96
	label.pixel_size = 0.01
	label.modulate = Color(0.35, 0.25, 0.12)
	label.outline_size = 8
	label.outline_modulate = Color(0.85, 0.75, 0.55)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.rotation = Vector3(-PI / 2.0, 0, 0)
	label.position = Vector3(rec.get("pos", Vector3.ZERO))
	label.add_to_group(SAND_TEXT_GROUP)
	if parent != null:
		parent.add_child(label)
	return label


## Create a paper note item. Returns the record Dictionary.
func create_note(text: String, author_id: int = 0, author_name: String = "") -> Dictionary:
	var clean: String = sanitise_text(text)
	if clean == "":
		return {}
	var rec: Dictionary = {
		"id": _next_id, "text": clean,
		"author_id": author_id, "author_name": author_name,
	}
	_next_id += 1
	return rec


## Spawn the readable note as a world node (paper-white box +
## stored text). The player reads it with E inside NOTE_READ_RADIUS.
func spawn_note(parent: Node, pos: Vector3, rec: Dictionary) -> Node3D:
	var note := Node3D.new()
	note.name = "PaperNote%d" % int(rec.get("id", 0))
	note.set_meta("note_text", String(rec.get("text", "")))
	note.set_meta("note_id", int(rec.get("id", 0)))
	note.set_meta("note_author", String(rec.get("author_name", "")))
	note.add_to_group(NOTE_GROUP)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.02, 0.4)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.92, 0.8)
	mesh.material_override = mat
	note.add_child(mesh)
	if parent != null:
		parent.add_child(note)
	note.global_position = pos
	notes.append(note)
	return note


## Read a note node. Returns "" when it is not a note.
static func read_note(note_node: Node) -> String:
	if note_node == null:
		return ""
	if note_node.has_meta("note_text"):
		return String(note_node.get_meta("note_text"))
	return ""


## Nearest readable note to `pos` within NOTE_READ_RADIUS, or null.
func nearest_note(pos: Vector3) -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var best: Node = null
	var best_d: float = NOTE_READ_RADIUS
	for node in tree.get_nodes_in_group(NOTE_GROUP):
		if node is Node3D:
			var d: float = pos.distance_to((node as Node3D).global_position)
			if d < best_d:
				best_d = d
				best = node
	return best


func get_state() -> Dictionary:
	return {"sand_texts": sand_texts.size(), "notes": notes.size()}
