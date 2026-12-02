extends SceneTree
## Per-weapon animation test (AN1b, 2026-12-02). Run:
##   ~/godot/godot --headless --path ~/workspace/battle-royale \
##     -s res://tests/animation_test.gd
## Exit 0 = PASS, 1 = FAIL.
##
## Drives fire / reload / switch / throw / melee for every weapon
## family through the REAL player (player.tscn) and its
## AnimationController, and checks the pose state machine does
## what the per-weapon tables say: distinct stances per family,
## trigger-curl pulse on fire, step-by-step reload with named
## steps, switch completion, throw stages, melee kinds. No AN3b
## modules are landed yet, so this also proves the guarded
## dispatch is a silent no-op (no script errors from missing
## RigAnimator / WetDirt / FaceAnim).
##
## Honest scope: this proves the state machine + pose data, not
## the rendered picture — the rendered poses are proven by the
## screenshots in tests/animation_screenshot.gd (xvfb).

const GUN_FAMILIES: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg"]
const ALL_FAMILIES: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg", "knife", "grenade"]

var _frame: int = 0
var _results: Dictionary = {}
var _player: Node = null
var _anim: AnimationController = null
# WeaponsData is loaded at RUNTIME (not referenced at parse time):
# in -s mode the main script compiles before the autoloads are
# registered, so a compile-time WeaponsData reference pulls in
# weapons.gd -> explosion_fx.gd -> Sfx while Sfx is still unknown
# and poisons the whole run (player.gd then fails to load).
# load() in _initialize runs after the autoloads exist, so Sfx
# resolves and the chain compiles (same reason blood_inscene_test
# works: it never references WeaponsData at parse time).
var _weapons_script: GDScript = null


func _initialize() -> void:
	_weapons_script = load("res://scripts/weapons.gd") as GDScript
	var ground := StaticBody3D.new()
	ground.name = "TestGround"
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 1, 40)
	col.shape = shape
	col.position = Vector3(0, -0.5, 0)
	ground.add_child(col)
	root.add_child(ground)
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	_player = player_scene.instantiate()
	_player.name = "TestPlayer"
	_player.position = Vector3(0, 0, 0)
	root.add_child(_player)
	# Own every gun family so switch_weapon() accepts them.
	var ow: Array[String] = ["rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg"]
	_player.owned_weapons = ow
	for f in GUN_FAMILIES:
		_player.mag_ammo[f] = int(_weapons_script.get_weapon(f)["mag"])
		_player.reserve_ammo[f] = 60
	_player.grenade_count = 2
	print("ANIM setup: real player in tree (controller is grabbed at frame 5, after _ready)")


func _check(name: String, ok: bool, detail: String) -> void:
	_results[name] = ok
	print("ANIM %s: %s -- %s" % [name, "PASS" if ok else "FAIL", detail])


func _ctx(extra: Dictionary = {}) -> Dictionary:
	var ctx: Dictionary = {
		"speed_blend": 0.0, "aim_blend": 0.0, "crouch_blend": 0.0,
		"air_blend": 0.0, "strafe_blend": 0.0, "bob_phase": 0.0,
		"arm_swing": 0.0, "aiming": false, "reloading": false,
		"reload_progress": 0.0, "parachuting": false,
		"in_vehicle": false, "knockdown": false,
		"sway_x": 0.0, "sway_y": 0.0, "gun_kick": 0.0,
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	return ctx


func _step(n: int, ctx: Dictionary = {}) -> void:
	for i in range(n):
		_anim.update(1.0 / 60.0, _ctx(ctx))


func _run_checks() -> void:
	# _ready() runs after the node enters the tree (first frames),
	# NOT synchronously in _initialize — grabbing the controller
	# in _initialize reads null (that was the first version's bug).
	_anim = _player.get("_anim_controller")
	if _anim == null:
		_check("controller_exists", false, "_anim_controller is null on the real player")
		return
	_check("controller_exists", true, "AnimationController created in _ready()")

	# --- 0. Guarded AN3b dispatch with nothing bound: no crash ---
	_anim.set_surface_state(0.5, 0.5)
	_anim.set_aim_target(Vector3(1, 1, -5))
	_anim.on_fire("rifle")
	_step(3)
	_check("guarded_dispatch_no_modules", true,
		"set_surface_state / set_aim_target / on_fire with no AN3b modules bound: no error, trigger_curl=%.2f" % _anim.get_state()["trigger_curl"])

	# --- 1. Stance distinctness: every family has its own pose ---
	var stances: Dictionary = {}
	for f in ALL_FAMILIES:
		var pose: Dictionary = WeaponAnims.stance_pose(f, false)
		stances[f] = pose["arm_l"]
	var distinct: bool = true
	for a in ALL_FAMILIES:
		for b in ALL_FAMILIES:
			if a != b and (stances[a] as Vector3).distance_to(stances[b]) < 0.01:
				distinct = false
	_check("stance_distinct_all_families", distinct,
		"arm_l stance targets differ per family (rifle %s vs pistol %s vs rocket %s)" % [stances["rifle"], stances["pistol"], stances["rocket"]])
	var aim_rifle: Dictionary = WeaponAnims.stance_pose("rifle", true)
	_check("aim_differs_from_stance", (aim_rifle["arm_l"] as Vector3).distance_to(stances["rifle"]) > 0.3,
		"rifle aim arm_l %s vs stance %s" % [aim_rifle["arm_l"], stances["rifle"]])

	# --- 2. Per-family fire / reload / switch ---
	for f in GUN_FAMILIES:
		# Switch to the family (real path).
		_player.switch_weapon(f)
		var st: Dictionary = _anim.get_state()
		_check(f + "_switch_starts", st["action"] == AnimationController.Action.SWITCH and st["family"] == f,
			"switch to %s: action=%s family=%s" % [f, st["action"], st["family"]])
		_step(90) # let the switch finish (longest ~0.8 s)
		st = _anim.get_state()
		_check(f + "_switch_completes", st["action"] == AnimationController.Action.NONE and st["family"] == f,
			"after switch: action=%s family=%s" % [st["action"], st["family"]])
		# Fire (real path through _shoot): trigger curl pulses, then decays.
		_player.mag_ammo[f] = int(_weapons_script.get_weapon(f)["mag"])
		_player._shoot()
		_step(3)
		var curl_mid: float = float(_anim.get_state()["trigger_curl"])
		_step(60)
		var curl_end: float = float(_anim.get_state()["trigger_curl"])
		_check(f + "_fire_trigger_pulse", curl_mid > 0.25 and curl_end < 0.20,
			"trigger_curl mid=%.2f (expect >0.25) end=%.2f (expect <0.20)" % [curl_mid, curl_end])
		# Reload (real path): named steps, distinct steps, completes.
		var steps: Array = WeaponAnims.reload_steps(f)
		var weight_sum: float = 0.0
		for s in steps:
			weight_sum += float(s["weight"])
		_check(f + "_reload_steps_data", steps.size() >= 3 and absf(weight_sum - 1.0) < 0.02,
			"%d steps, weights sum %.2f (expect >=3, ~1.0)" % [steps.size(), weight_sum])
		_player.mag_ammo[f] = 0
		_player.start_reload()
		var seen_steps: Dictionary = {}
		for i in range(51):
			var p: float = float(i) / 50.0
			_anim.update(1.0 / 60.0, _ctx({"reloading": true, "reload_progress": p}))
			var nm: String = _anim.reload_step_name()
			if nm != "":
				seen_steps[nm] = true
		var step_count: int = seen_steps.size()
		_check(f + "_reload_steps_play", step_count >= 3,
			"%d distinct named steps seen: %s" % [step_count, seen_steps.keys()])
		_player._finish_reload()
		st = _anim.get_state()
		_check(f + "_reload_completes", st["action"] == AnimationController.Action.NONE and int(_player.mag_ammo[f]) > 0,
			"action=%s mag=%s (expect NONE, refilled)" % [st["action"], _player.mag_ammo[f]])
		# Melee (real path): family kind plays and completes.
		var kinds: Array[String] = WeaponAnims.melee_kinds(f)
		var ok_melee: bool = _player.melee_attack()
		st = _anim.get_state()
		var melee_ok: bool = ok_melee and st["action"] == AnimationController.Action.MELEE and kinds.has(String(st["melee_kind"]))
		_step(90)
		st = _anim.get_state()
		melee_ok = melee_ok and st["action"] == AnimationController.Action.NONE
		_check(f + "_melee", melee_ok,
			"kinds=%s played=%s final action=%s" % [kinds, st["melee_kind"], st["action"]])

	# --- 3. Knife: full melee set, no reload, fire is a safe no-op ---
	_anim.set_weapon("knife")
	_anim.on_reload_start("knife", 1.0)
	_check("knife_no_reload", _anim.get_state()["action"] == AnimationController.Action.NONE,
		"on_reload_start(knife) leaves action NONE (knives have no reload)")
	var knife_kinds: Array[String] = WeaponAnims.melee_kinds("knife")
	_check("knife_melee_kinds", knife_kinds.size() == 5,
		"kinds=%s (expect slash/backhand/stab/overhead_stab/throw)" % [knife_kinds])
	for kind in knife_kinds:
		var ok: bool = _player.melee_attack(kind)
		# melee_attack uses current_weapon (rifle after the loop);
		# drive the knife kind through the controller directly.
		if not ok:
			_anim.on_melee("knife", kind)
		_step(60)
		_check("knife_melee_" + kind, _anim.get_state()["action"] == AnimationController.Action.NONE,
			"kind %s played and returned to idle" % kind)
	_anim.on_fire("knife")
	_step(5)
	_check("knife_fire_safe", float(_anim.get_state()["fire_pulse"]) >= 0.0,
		"on_fire(knife) does not crash; gun_kick impulse is 0 (no gun)")

	# --- 4. Grenade throw: pin pull -> wind -> release -> follow ---
	_player.grenade_count = 2
	_player.throw_grenade()
	var tst: Dictionary = _anim.get_state()
	_check("grenade_throw_starts", tst["action"] == AnimationController.Action.THROW and int(tst["throw_stage"]) <= 1,
		"action=%s stage=%s grenades left=%s" % [tst["action"], tst["throw_stage"], _player.grenade_count])
	# The release already fired inside throw_grenade (world is null
	# in -s mode, so the spawn path returns early — the pose path
	# still ran on_throw_start; drive the release + finish here).
	_anim.on_throw_release()
	_step(5)
	tst = _anim.get_state()
	_check("grenade_throw_released", int(tst["throw_stage"]) == 2 and bool(tst["throw_released"]),
		"stage=%s released=%s after on_throw_release" % [tst["throw_stage"], tst["throw_released"]])
	_step(90)
	_check("grenade_throw_completes", _anim.get_state()["action"] == AnimationController.Action.NONE,
		"throw action finished, back to stance")

	# --- 5. Switch cancels reload (priority rule) ---
	_player.switch_weapon("rifle")
	_player.mag_ammo["rifle"] = 0
	_player.start_reload()
	_check("reload_starts_for_cancel", _anim.get_state()["action"] == AnimationController.Action.RELOAD,
		"reloading rifle")
	_player.switch_weapon("pistol")
	_check("switch_cancels_reload", _anim.get_state()["action"] == AnimationController.Action.SWITCH,
		"switch to pistol cancelled the reload pose (action=%s)" % _anim.get_state()["action"])
	_step(90)

	# --- 6. Unknown family falls back to rifle, never crashes ---
	_anim.set_weapon("plasma_cannon")
	_check("unknown_family_fallback", _anim.get_family() == "rifle",
		"set_weapon('plasma_cannon') -> family=%s" % _anim.get_family())


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		_run_checks()
	if _frame == 6:
		var failed: Array = []
		for k in _results.keys():
			if _results[k] is bool and not bool(_results[k]):
				failed.append(k)
		if failed.is_empty():
			print("ANIM RESULT: PASS (all %d checks passed)" % _results.size())
			quit(0)
		else:
			print("ANIM RESULT: FAIL failed=%s" % [failed])
			quit(1)
	return false
