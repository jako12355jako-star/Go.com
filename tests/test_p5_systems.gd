extends Node3D
## Headless proof for P5 (Wave 3): climb_system, concealment,
## cave_system, sand_notes, mines, vehicle_hide. Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     res://tests/test_p5_systems.tscn --quit-after 600
## Exit 0 = PASS, 1 = FAIL. Prints P5_TEST lines for the report.
## Scene-based like tests/test_physics_p1.gd (NOT -s SceneTree
## mode): -s mode does not load autoloads, so destruction.gd
## (Sfx reference) fails to compile there and ExplosionForce
## aborts at its Destruction hook — a test-harness artefact,
## not a game bug. In scene mode autoloads load and the full
## blast path runs. One case per physics frame.
## No live phone test; no player.gd / bot.gd / vehicle.gd edits —
## everything here drives the new systems directly.

const ClimbScript := preload("res://scripts/climb_system.gd")
const ConcealScript := preload("res://scripts/concealment.gd")
const CaveScript := preload("res://scripts/cave_system.gd")
const SandScript := preload("res://scripts/sand_notes.gd")
const MinesScript := preload("res://scripts/mines.gd")
const HideScript := preload("res://scripts/vehicle_hide.gd")
const RigScript := preload("res://scripts/rig_animator.gd")
const AtlasScript := preload("res://scripts/loot_atlas.gd")

class DummyVehicle extends Node3D:
	var speed: float = 0.0
	var driver: Node = null
	var destroyed: bool = false

class DummyTarget extends CharacterBody3D:
	var alive: bool = true
	var health: float = 100.0
	var knocked: Vector3 = Vector3.ZERO
	func take_damage(amount: float, attacker_id: int, hit_pos: Vector3 = Vector3.ZERO) -> void:
		health -= amount
	func apply_knockback(impulse: Vector3, strength: float) -> void:
		knocked += impulse
		velocity += impulse

var _frame: int = 0
var _results: Dictionary = {}
var _fail: int = 0
var _climb: ClimbSystem
var _conc: Concealment
var _cave: CaveSystem
var _sand: SandNotes
var _mines: Mines
var _hide: VehicleHide
var _near: DummyTarget
var _far: DummyTarget
var _mine_rec: Dictionary = {}
var _note_node: Node = null


func _check(test_name: String, ok: bool, detail: String) -> void:
	_results[test_name] = ok
	if not ok:
		_fail += 1
	print("P5_TEST %s: %s -- %s" % [test_name, "PASS" if ok else "FAIL", detail])


func _ready() -> void:
	_climb = ClimbScript.new()
	_conc = ConcealScript.new()
	_cave = CaveScript.new()
	_sand = SandScript.new()
	_mines = MinesScript.new()
	_hide = HideScript.new()
	add_child(_sand)  # nearest_note() needs get_tree()
	# Blast dummies for the mine test (group "player", like P1).
	_near = DummyTarget.new()
	_near.name = "MineNear"
	add_child(_near)
	_near.global_position = Vector3(1.0, 0, 0)
	_near.add_to_group("player")
	_far = DummyTarget.new()
	_far.name = "MineFar"
	add_child(_far)
	_far.global_position = Vector3(5.0, 0, 0)
	_far.add_to_group("player")
	print("P5_TEST setup: systems + 2 blast dummies in tree")


func _build_prim_char() -> Node3D:
	var ch := Node3D.new()
	ch.name = "PrimChar"
	var rig := Node3D.new()
	rig.name = "Rig"
	ch.add_child(rig)
	for part_name in ["ArmL", "ArmR", "LegL", "LegR", "Head", "Hair"]:
		var p := Node3D.new()
		p.name = part_name
		rig.add_child(p)
	return ch


func _physics_process(_delta: float) -> void:
	_frame += 1
	match _frame:
		1:
			# --- Climb: grip points + latch + stamina drain ---
			var grips: Array = ClimbSystem.grip_points_for_rock(Vector3(0, 0, 0), 3.0, Vector3(0, 0, 1), 4)
			_check("climb_grips", grips.size() == 4 and absf((grips[1] as Vector3).y - (grips[0] as Vector3).y - 1.4) < 0.01,
				"4 grips, spacing 1.4 m, first y=%.2f" % (grips[0] as Vector3).y)
			var started: bool = _climb.try_start_climb(Vector3(0, 1.2, 2.7), Vector3(0, 0, 0), 3.0, 100.0, true)
			_check("climb_start", started and _climb.climbing, "latched at grip, climbing=true")
			var no_stamina: bool = ClimbSystem.new().try_start_climb(Vector3(0, 1.2, 2.7), Vector3(0, 0, 0), 3.0, 5.0, true)
			_check("climb_no_stamina", not no_stamina, "5 stamina < 15 minimum, refused")
		2:
			# --- Climb: 5 s of climbing drains 60 stamina; empty -> fall ---
			var st: String = _climb.update_climb(5.0, true, 100.0, 0.0)
			_check("climb_drain", st == "climbing" and absf(_climb.stamina - 40.0) < 0.01,
				"5 s x 12/s = 60 drained, stamina=%.1f state=%s" % [_climb.stamina, st])
			var st2: String = _climb.update_climb(4.0, true, 100.0, 0.0)
			_check("climb_fall", st2 == "fell" and _climb.fell and not _climb.climbing,
				"stamina 40 - 48 -> 0, fell=true state=%s" % st2)
		3:
			# --- Climb: rig pose hook (pose_climb exists in RigAnimator) ---
			var ch: Node3D = _build_prim_char()
			add_child(ch)
			var rig: RigAnimator = RigScript.new()
			var ok_setup: bool = rig.setup(ch)
			_climb.try_start_climb(Vector3(0, 1.2, 2.7), Vector3(0, 0, 0), 3.0, 100.0, true)
			var posed: bool = _climb.apply_pose(rig)
			var curl: float = rig.get_finger_curl("middle_L")
			_check("climb_rig_pose", ok_setup and posed and absf(curl - 0.95) < 0.01,
				"pose_climb ran, middle_L curl=%.2f (grip 0.95)" % curl)
			ch.queue_free()
		4:
			# --- Concealment: detection-range numbers (base 55 m) ---
			var open_stand: float = Concealment.detection_range(55.0, "stand", false)
			var crouch_open: float = Concealment.detection_range(55.0, "crouch", false)
			var prone_bush: float = Concealment.detection_range(55.0, "prone", true)
			var crouch_bush: float = Concealment.detection_range(55.0, "crouch", true)
			var sit_bush: float = Concealment.detection_range(55.0, "sit", true)
			var fired: float = Concealment.detection_range(55.0, "prone", true, false, true)
			_check("conceal_ranges", absf(open_stand - 55.0) < 0.01 and absf(crouch_open - 38.5) < 0.01 and absf(prone_bush - 16.5) < 0.01 and absf(crouch_bush - 24.75) < 0.01 and absf(sit_bush - 22.0) < 0.01 and absf(fired - 55.0) < 0.01,
				"stand 55.0, crouch 38.5, prone+bush 16.5, crouch+bush 24.75, sit+bush 22.0, fired 55.0")
			var vis: String = Concealment.visibility_state(30.0, "prone", true)
			_check("conceal_hidden", vis == "hidden", "prone in bush at 30 m (range 16.5) -> hidden")
		5:
			# --- Concealment: SIT + peek state machine ---
			var sat: bool = _conc.sit_down()
			var sit_range: float = _conc.current_detection_range()
			_conc.set_cover(true, "bush")
			var peek_ok: bool = _conc.start_peek(1.0)
			var peek_range: float = _conc.current_detection_range()
			_conc.on_peek_shot()
			var reveal_range: float = _conc.current_detection_range()
			_check("conceal_sit_peek", sat and _conc.sitting and absf(sit_range - 44.0) < 0.01 and peek_ok and _conc.peeking and peek_range > 16.5 and absf(reveal_range - 55.0) < 0.01,
				"sit open 44.0 m; peek from bush started; peek range %.2f m; shot reveals to 55.0 m" % peek_range)
			_conc.update(2.5)
			_check("conceal_peek_timeout", not _conc.peeking and _conc.reveal_timer <= 0.0, "peek auto lean-back + reveal expired after 2.5 s")
		6:
			# --- Caves: placement data + enter/exit + loot + atlas ---
			var spots: Array = CaveSystem.cave_spots()
			var mouth: String = CaveSystem.nearest_mouth(Vector3(-140, 2.0, -95))
			var inside: String = CaveSystem.cave_containing(Vector3(-140, 2.0, -108))
			var loot: Array = CaveSystem.loot_for_cave("cave_nw")
			var atlas: LootAtlas = AtlasScript.new()
			var ids: Array = _cave.register_loot_into_atlas(atlas)
			_check("cave_data", spots.size() == 4 and mouth == "cave_nw" and inside == "cave_nw" and loot.size() == 5 and ids.size() == 14,
				"4 caves; mouth cave_nw; interior cave_nw; tier-2 loot 5 items; atlas ids 14 (5+5+2+2)")
			var entered: String = _cave.update_player(Vector3(-140, 2.0, -108))
			var exited: String = _cave.update_player(Vector3(0, 0, 0))
			_check("cave_enter_exit", entered == "entered:cave_nw" and exited == "exited:cave_nw", "entered then exited cave_nw")
		7:
			# --- Sand notes: write / decal / note read round-trip ---
			var rec: Dictionary = _sand.write_sand_text("meet at the north cave at dusk", Vector3(10, 0, 20), 7)
			var long_rec: Dictionary = _sand.write_sand_text("x".repeat(200), Vector3(0, 0, 0), 7)
			var decal: Node3D = _sand.spawn_sand_decal(self, rec)
			var note_rec: Dictionary = _sand.create_note("the cache is under the third rock", 7, "Falcon")
			_note_node = _sand.spawn_note(self, Vector3(12, 0.5, 20), note_rec)
			var read_back: String = SandNotes.read_note(_note_node)
			var near_note: Node = _sand.nearest_note(Vector3(12, 0.5, 21))
			_check("sand_notes", rec.get("text", "") == "meet at the north cave at dusk" and String(long_rec.get("text", "")).length() == 120 and decal is Label3D and read_back == "the cache is under the third rock" and near_note == _note_node,
				"sand text stored; 200 chars truncated to 120; decal is Label3D; note read back verbatim; nearest_note found at 1 m")
		8:
			# --- Mines: plant cap, arming, visibility, trigger ---
			_mine_rec = _mines.plant_mine(Vector3(0, 0, 0), 7, 1)
			var enemy_sees_far: bool = Mines.visible_to(_mine_rec, 9, 2, Vector3(10, 0, 0))
			var enemy_sees_close: bool = Mines.visible_to(_mine_rec, 9, 2, Vector3(3, 0, 0))
			var team_sees: bool = Mines.visible_to(_mine_rec, 8, 1, Vector3(50, 0, 0))
			_mines.update(2.0)
			var armed: bool = bool(_mines.mines[0].get("armed", false))
			var trig: Dictionary = Mines.check_trigger(_mines.mines[0], [
				{"pos": Vector3(1.0, 0, 0), "team_id": 2, "owner_id": 9, "alive": true},
				{"pos": Vector3(50, 0, 0), "team_id": 1, "owner_id": 8, "alive": true},
			])
			var friendly_trig: Dictionary = Mines.check_trigger(_mines.mines[0], [
				{"pos": Vector3(1.0, 0, 0), "team_id": 1, "owner_id": 8, "alive": true},
			])
			_check("mines_logic", not _mine_rec.is_empty() and not enemy_sees_far and enemy_sees_close and team_sees and armed and not trig.is_empty() and int(trig.get("owner_id", -1)) == 9 and friendly_trig.is_empty(),
				"enemy blind at 10 m, sees at 3 m; team sees at 50 m; armed after 2 s; enemy at 1 m triggers; teammate at 1 m does not")
		9:
			# --- Mines: detonate through ExplosionForce (falloff) ---
			var res: Dictionary = _mines.detonate(self, int(_mine_rec.get("id", 0)))
			_check("mines_blast", int(res.get("players_hit", 0)) == 2 and _near.health < _far.health and _near.knocked.length() > _far.knocked.length(),
				"blast hit 2 dummies; near (1 m) hp=%.1f < far (5 m) hp=%.1f; near knockback %.2f > far %.2f" % [_near.health, _far.health, _near.knocked.length(), _far.knocked.length()])
			var again: Dictionary = _mines.detonate(self, int(_mine_rec.get("id", 0)))
			_check("mines_once", int(again.get("players_hit", 0)) == 0, "second detonate of same mine hits 0 (no double damage)")
		10:
			# --- Vehicle hide: park check, conceal props, minimap ---
			var parked: bool = VehicleHide.can_conceal({"speed": 0.0, "driver": null, "destroyed": false})
			var moving: bool = VehicleHide.can_conceal({"speed": 5.0, "driver": null, "destroyed": false})
			var occupied: bool = VehicleHide.can_conceal({"speed": 0.0, "driver": self, "destroyed": false})
			var car := DummyVehicle.new()
			car.name = "HideCar"
			add_child(car)
			var rec2: Dictionary = _hide.conceal(car)
			var props: int = int((rec2.get("props", []) as Array).size())
			var enemy_map: bool = VehicleHide.is_visible_on_minimap(true, true)
			var team_map: bool = VehicleHide.is_visible_on_minimap(true, false)
			var open_map: bool = VehicleHide.is_visible_on_minimap(false, true)
			_check("vehicle_hide", parked and not moving and not occupied and props == 6 and car.is_in_group("concealed_vehicle") and not enemy_map and team_map and open_map,
				"parked concealable, moving/occupied not; 6 cover props; enemy minimap hidden, team sees, unconcealed seen")
			var broke: bool = _hide.reveal(car)
			_check("vehicle_reveal", broke and not car.is_in_group("concealed_vehicle") and _hide.concealed_count() == 0, "reveal frees props, leaves group, count 0")
			car.queue_free()
		11:
			# --- Movement-set evidence (read-only checks on player.gd) ---
			var src: String = FileAccess.get_file_as_string("res://scripts/player.gd")
			var prone_toggle: bool = src.contains("_prone = not _prone")
			var swim: bool = src.contains("swimming = is_in_river()")
			var drive: bool = src.contains("in_vehicle != null") and src.contains("func get_drive_input")
			var crouch: bool = src.contains("_crouching = Input.is_action_pressed(\"crouch\")")
			var sprint: bool = src.contains("Input.is_action_pressed(\"sprint\")")
			var jump: bool = src.contains("velocity.y = jump_velocity")
			_check("movement_evidence", prone_toggle and swim and drive and crouch and sprint and jump,
				"player.gd: prone toggle=%s swim=%s drive=%s crouch=%s sprint=%s jump=%s" % [str(prone_toggle), str(swim), str(drive), str(crouch), str(sprint), str(jump)])
			print("P5_TEST RESULT: %s" % ("PASS" if _fail == 0 else "FAIL"))
			print("P5_TEST checks=%d failed=%d" % [_results.size(), _fail])
			get_tree().quit(0 if _fail == 0 else 1)
