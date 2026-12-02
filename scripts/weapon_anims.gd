extends RefCounted
class_name WeaponAnims
## Per-weapon animation data + procedural pose functions (AN1b).
##
## One full animation set per weapon family — stance / aim / fire /
## recoil / step-by-step reload (with finger work) / switch / melee /
## throw. NO shared generic animation: every family has its own
## numbers, its own reload steps, its own melee. Values follow the
## per-weapon table in research-reference/weapons-animation.md §5
## (stance & grip, fire, recoil, reload steps with finger work,
## strike / special) and the strike table in §3.2.
##
## HONESTY: all poses here are PROCEDURAL — computed each frame
## from (family, phase) by these functions. There are no imported
## animation clips, no mocap, no keyframed .glb animations in the
## build. A clip source can replace any pose later through
## AnimationController.set_clip_pose_provider() (see
## docs/animation-integration.md §6); until then this is the only
## source. Finger curls are scalar channels (trigger_curl,
## grip_curl_l/r, thumb_curl, finger_spread); the primitive rig
## has no finger bones, so they are forwarded to RigAnimator for
## the future GLB rig (rig-spec.md §2) and only show on the
## primitive rig as hand/grip pose.
##
## Pose dictionary channels (see docs/animation-integration.md §4):
##   arm_l / arm_r  Vector3 target rotation of ArmL/ArmR pivots
##                  (rotation.x negative = arm raised forward)
##   gun_pos        Vector3 target Gun position in rig space
##   gun_rot        Vector3 target Gun rotation (dip / tilt)
##   gun_kick       float extra gun kickback along +Z
##   rig_lean       float extra Rig.rotation.x lean (forward +)
##   head_pitch     float extra head pitch (negative = look down)
##   trigger_curl   float 0..1 right index finger (0.1 rest, 0.55 pulled)
##   grip_curl_l/r  float 0..1 hand grip (0.05 open, 0.9 tight)
##   finger_spread  float 0..1 fingers spread (throw release)
##   thumb_curl     float 0..1 thumb (mag release, slide pinch)

const FAMILIES: Array[String] = [
	"rifle", "pistol", "shotgun", "smg", "rocket", "sniper", "lmg",
	"knife", "grenade",
]

## Stance / aim targets per family. Arm rotations are in the
## player.gd convention: rotation.x ≈ -1.05 raises the arm to aim
## forward; rotation.z spreads the arm sideways. gun_pos is rig
## space: hip (0.35, 1.25, 0.35), aim (0.0, 1.32, 0.45).
const FAMILY_DATA: Dictionary = {
	"rifle": {
		"hold": "two_hand_shoulder",
		"stance_arm_l": Vector3(-0.55, 0.0, 0.10), "stance_arm_r": Vector3(-0.55, 0.0, -0.10),
		"aim_arm_l": Vector3(-1.15, 0.0, 0.12), "aim_arm_r": Vector3(-1.15, 0.0, -0.12),
		"stance_gun": Vector3(0.35, 1.25, 0.35), "aim_gun": Vector3(0.0, 1.32, 0.45),
		"recoil_kick": 0.05, "recoil_arm": 0.10, "recoil_rock": 0.03,
		"switch_time": 0.55, "melee": "butt_strike", "melee_time": 0.45,
	},
	"pistol": {
		"hold": "one_hand_extended",
		"stance_arm_l": Vector3(-0.15, 0.0, 0.10), "stance_arm_r": Vector3(-0.75, 0.0, -0.05),
		"aim_arm_l": Vector3(-1.05, 0.0, 0.10), "aim_arm_r": Vector3(-1.05, 0.0, -0.05),
		"stance_gun": Vector3(0.32, 1.22, 0.30), "aim_gun": Vector3(0.0, 1.32, 0.42),
		"recoil_kick": 0.035, "recoil_arm": 0.16, "recoil_rock": 0.015,
		"switch_time": 0.40, "melee": "pistol_whip", "melee_time": 0.35,
	},
	"shotgun": {
		"hold": "two_hand_wide",
		"stance_arm_l": Vector3(-0.65, 0.0, 0.22), "stance_arm_r": Vector3(-0.55, 0.0, -0.10),
		"aim_arm_l": Vector3(-1.20, 0.0, 0.25), "aim_arm_r": Vector3(-1.15, 0.0, -0.12),
		"stance_gun": Vector3(0.35, 1.22, 0.35), "aim_gun": Vector3(0.0, 1.30, 0.45),
		"recoil_kick": 0.12, "recoil_arm": 0.28, "recoil_rock": 0.10,
		"switch_time": 0.60, "melee": "butt_strike", "melee_time": 0.50,
	},
	"smg": {
		"hold": "two_hand_low_close",
		"stance_arm_l": Vector3(-0.70, 0.0, 0.08), "stance_arm_r": Vector3(-0.70, 0.0, -0.08),
		"aim_arm_l": Vector3(-1.10, 0.0, 0.10), "aim_arm_r": Vector3(-1.10, 0.0, -0.10),
		"stance_gun": Vector3(0.30, 1.18, 0.32), "aim_gun": Vector3(0.0, 1.30, 0.42),
		"recoil_kick": 0.03, "recoil_arm": 0.06, "recoil_rock": 0.015,
		"switch_time": 0.45, "melee": "butt_strike", "melee_time": 0.40,
	},
	"rocket": {
		"hold": "shoulder_sideways",
		"stance_arm_l": Vector3(-0.95, 0.35, 0.35), "stance_arm_r": Vector3(-0.85, -0.25, -0.30),
		"aim_arm_l": Vector3(-1.25, 0.30, 0.35), "aim_arm_r": Vector3(-1.05, -0.20, -0.30),
		"stance_gun": Vector3(0.30, 1.35, 0.10), "aim_gun": Vector3(0.05, 1.38, 0.30),
		"recoil_kick": 0.16, "recoil_arm": 0.35, "recoil_rock": 0.16,
		"switch_time": 0.80, "melee": "tube_swing", "melee_time": 0.70,
	},
	"sniper": {
		"hold": "two_hand_cheek_weld",
		"stance_arm_l": Vector3(-0.60, 0.0, 0.10), "stance_arm_r": Vector3(-0.60, 0.0, -0.10),
		"aim_arm_l": Vector3(-1.18, 0.0, 0.12), "aim_arm_r": Vector3(-1.05, 0.0, -0.28),
		"stance_gun": Vector3(0.35, 1.28, 0.35), "aim_gun": Vector3(0.0, 1.36, 0.48),
		"recoil_kick": 0.14, "recoil_arm": 0.30, "recoil_rock": 0.12,
		"switch_time": 0.65, "melee": "bolt_club", "melee_time": 0.45,
	},
	"lmg": {
		"hold": "two_hand_braced",
		"stance_arm_l": Vector3(-0.70, 0.0, 0.14), "stance_arm_r": Vector3(-0.60, 0.0, -0.10),
		"aim_arm_l": Vector3(-1.15, 0.0, 0.16), "aim_arm_r": Vector3(-1.10, 0.0, -0.12),
		"stance_gun": Vector3(0.35, 1.20, 0.35), "aim_gun": Vector3(0.0, 1.28, 0.45),
		"recoil_kick": 0.06, "recoil_arm": 0.12, "recoil_rock": 0.05,
		"switch_time": 0.75, "melee": "butt_strike", "melee_time": 0.55,
	},
	"knife": {
		"hold": "hammer_grip",
		"stance_arm_l": Vector3(-0.25, 0.0, 0.12), "stance_arm_r": Vector3(-0.55, 0.0, -0.15),
		"aim_arm_l": Vector3(-0.45, 0.0, 0.12), "aim_arm_r": Vector3(-0.85, 0.0, -0.15),
		"stance_gun": Vector3(0.30, 1.05, 0.30), "aim_gun": Vector3(0.15, 1.20, 0.35),
		"recoil_kick": 0.0, "recoil_arm": 0.0, "recoil_rock": 0.0,
		"switch_time": 0.35, "melee": "slash", "melee_time": 0.30,
	},
	"grenade": {
		"hold": "pin_in_hand",
		"stance_arm_l": Vector3(-0.20, 0.0, 0.10), "stance_arm_r": Vector3(-0.45, 0.0, -0.10),
		"aim_arm_l": Vector3(-0.40, 0.0, 0.10), "aim_arm_r": Vector3(-0.70, 0.0, -0.10),
		"stance_gun": Vector3(0.30, 1.10, 0.28), "aim_gun": Vector3(0.10, 1.25, 0.35),
		"recoil_kick": 0.0, "recoil_arm": 0.0, "recoil_rock": 0.0,
		"switch_time": 0.35, "melee": "jab", "melee_time": 0.25,
	},
}

## Reload steps per family, from research §5 (finger work in
## the `fingers` channel values). `weight` is the fraction of the
## total reload time the step takes; weights sum to 1.0. The
## `pose` is a partial pose Dictionary (see channels above) that
## the reload pose blends between across steps. Durations come
## from WeaponsData.reload_time at runtime — the steps only say
## WHERE the time goes, so a quickdraw mag (shorter reload_time)
## speeds the whole sequence up without re-keying the animation.
## Shotgun shells: step 2 ("feed_shells") is the per-shell loop —
## its pose is held for the whole shell-feeding fraction.
const RELOAD_STEPS: Dictionary = {
	"rifle": [
		{"id": "mag_release", "name": "Mag release (thumb)", "weight": 0.15,
			"pose": {"arm_l": Vector3(-0.85, 0.0, 0.10), "arm_r": Vector3(-0.90, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.18, 0.30), "gun_rot": Vector3(0.25, 0.0, 0.0),
				"head_pitch": -0.12, "thumb_curl": 0.9, "grip_curl_l": 0.6, "trigger_curl": 0.1}},
		{"id": "mag_out", "name": "Mag out, stow", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.45, 0.35, 0.45), "arm_r": Vector3(-0.90, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.15, 0.30), "gun_rot": Vector3(0.35, 0.0, 0.10),
				"head_pitch": -0.18, "grip_curl_l": 0.05, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "mag_grab", "name": "Grab fresh mag", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.30, 0.45, 0.55), "arm_r": Vector3(-0.90, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.15, 0.30), "gun_rot": Vector3(0.35, 0.0, 0.10),
				"head_pitch": -0.20, "grip_curl_l": 0.5, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "mag_seat", "name": "Seat mag, palm slap", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.95, 0.0, 0.10), "arm_r": Vector3(-0.90, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.20, 0.30), "gun_rot": Vector3(0.15, 0.0, 0.0),
				"head_pitch": -0.10, "grip_curl_l": 0.9, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "charge", "name": "Rack charging handle", "weight": 0.15,
			"pose": {"arm_l": Vector3(-0.55, 0.0, 0.10), "arm_r": Vector3(-0.70, 0.55, -0.35),
				"gun_pos": Vector3(0.32, 1.22, 0.32), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.7, "grip_curl_r": 0.85, "thumb_curl": 0.4, "trigger_curl": 0.1}},
		{"id": "back_to_aim", "name": "Back to aim", "weight": 0.10,
			"pose": {"arm_l": Vector3(-1.15, 0.0, 0.12), "arm_r": Vector3(-1.15, 0.0, -0.12),
				"gun_pos": Vector3(0.0, 1.32, 0.45), "gun_rot": Vector3.ZERO,
				"head_pitch": 0.0, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
	],
	"pistol": [
		{"id": "mag_release", "name": "Thumb mag release", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.35, 0.0, 0.10), "arm_r": Vector3(-0.80, 0.0, -0.05),
				"gun_pos": Vector3(0.30, 1.20, 0.30), "gun_rot": Vector3(0.30, 0.0, 0.0),
				"head_pitch": -0.12, "thumb_curl": 0.9, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "mag_drop", "name": "Mag drops free", "weight": 0.15,
			"pose": {"arm_l": Vector3(-0.25, 0.30, 0.40), "arm_r": Vector3(-0.80, 0.0, -0.05),
				"gun_pos": Vector3(0.30, 1.20, 0.30), "gun_rot": Vector3(0.30, 0.0, 0.0),
				"head_pitch": -0.15, "grip_curl_l": 0.05, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "mag_insert", "name": "Insert mag, palm slap", "weight": 0.35,
			"pose": {"arm_l": Vector3(-0.85, 0.0, 0.10), "arm_r": Vector3(-0.80, 0.0, -0.05),
				"gun_pos": Vector3(0.30, 1.20, 0.30), "gun_rot": Vector3(0.20, 0.0, 0.0),
				"head_pitch": -0.10, "grip_curl_l": 0.9, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "slide_rack", "name": "Rack slide (pinch serrations)", "weight": 0.30,
			"pose": {"arm_l": Vector3(-1.00, 0.0, 0.25), "arm_r": Vector3(-0.90, 0.0, -0.05),
				"gun_pos": Vector3(0.28, 1.25, 0.32), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.85, "grip_curl_r": 0.6, "thumb_curl": 0.7, "trigger_curl": 0.1}},
	],
	"shotgun": [
		{"id": "pump_back", "name": "Pump back (shell ejects)", "weight": 0.15,
			"pose": {"arm_l": Vector3(-0.45, 0.0, 0.22), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.32, 1.18, 0.30), "gun_rot": Vector3(0.20, 0.0, 0.0),
				"head_pitch": -0.10, "grip_curl_l": 0.8, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "feed_shells", "name": "Feed shells one by one (thumb)", "weight": 0.55,
			"pose": {"arm_l": Vector3(-0.35, 0.30, 0.45), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.12, 0.28), "gun_rot": Vector3(0.45, 0.0, 0.15),
				"head_pitch": -0.22, "grip_curl_l": 0.4, "grip_curl_r": 0.7, "thumb_curl": 0.9, "trigger_curl": 0.1}},
		{"id": "pump_forward", "name": "Pump forward (chamber)", "weight": 0.20,
			"pose": {"arm_l": Vector3(-1.20, 0.0, 0.25), "arm_r": Vector3(-1.00, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.22, 0.32), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.85, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "back_to_aim", "name": "Back to aim", "weight": 0.10,
			"pose": {"arm_l": Vector3(-1.20, 0.0, 0.25), "arm_r": Vector3(-1.15, 0.0, -0.12),
				"gun_pos": Vector3(0.0, 1.30, 0.45), "gun_rot": Vector3.ZERO,
				"head_pitch": 0.0, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
	],
	"smg": [
		{"id": "mag_pull", "name": "Pull mag fast", "weight": 0.25,
			"pose": {"arm_l": Vector3(-0.40, 0.30, 0.40), "arm_r": Vector3(-0.85, 0.0, -0.08),
				"gun_pos": Vector3(0.28, 1.15, 0.30), "gun_rot": Vector3(0.30, 0.0, 0.10),
				"head_pitch": -0.12, "grip_curl_l": 0.1, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "mag_slap", "name": "Slap new mag in", "weight": 0.35,
			"pose": {"arm_l": Vector3(-0.95, 0.0, 0.08), "arm_r": Vector3(-0.85, 0.0, -0.08),
				"gun_pos": Vector3(0.28, 1.18, 0.30), "gun_rot": Vector3(0.15, 0.0, 0.0),
				"head_pitch": -0.08, "grip_curl_l": 0.9, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "charge", "name": "Charge handle", "weight": 0.25,
			"pose": {"arm_l": Vector3(-0.70, 0.0, 0.08), "arm_r": Vector3(-0.70, 0.45, -0.30),
				"gun_pos": Vector3(0.30, 1.20, 0.32), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.7, "grip_curl_r": 0.85, "trigger_curl": 0.1}},
		{"id": "back_to_aim", "name": "Back to aim", "weight": 0.15,
			"pose": {"arm_l": Vector3(-1.10, 0.0, 0.10), "arm_r": Vector3(-1.10, 0.0, -0.10),
				"gun_pos": Vector3(0.0, 1.30, 0.42), "gun_rot": Vector3.ZERO,
				"head_pitch": 0.0, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
	],
	"rocket": [
		{"id": "lower_tube", "name": "Lower tube", "weight": 0.25,
			"pose": {"arm_l": Vector3(-0.40, 0.20, 0.30), "arm_r": Vector3(-0.40, -0.10, -0.20),
				"gun_pos": Vector3(0.30, 1.05, 0.25), "gun_rot": Vector3(0.55, 0.0, 0.0),
				"head_pitch": -0.15, "grip_curl_l": 0.6, "grip_curl_r": 0.6, "trigger_curl": 0.1}},
		{"id": "load_rear", "name": "Load new rocket from rear", "weight": 0.35,
			"pose": {"arm_l": Vector3(-0.30, 0.50, 0.50), "arm_r": Vector3(-0.55, -0.15, -0.25),
				"gun_pos": Vector3(0.28, 1.02, 0.20), "gun_rot": Vector3(0.65, 0.0, 0.0),
				"head_pitch": -0.20, "grip_curl_l": 0.5, "grip_curl_r": 0.6, "trigger_curl": 0.1}},
		{"id": "shoulder", "name": "Shoulder again", "weight": 0.25,
			"pose": {"arm_l": Vector3(-0.95, 0.35, 0.35), "arm_r": Vector3(-0.85, -0.25, -0.30),
				"gun_pos": Vector3(0.30, 1.35, 0.10), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
		{"id": "sight_up", "name": "Flip sight up", "weight": 0.15,
			"pose": {"arm_l": Vector3(-1.25, 0.30, 0.35), "arm_r": Vector3(-1.05, -0.20, -0.30),
				"gun_pos": Vector3(0.05, 1.38, 0.30), "gun_rot": Vector3.ZERO,
				"head_pitch": 0.0, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
	],
	"sniper": [
		{"id": "bolt_up", "name": "Bolt handle up", "weight": 0.18,
			"pose": {"arm_l": Vector3(-0.90, 0.0, 0.10), "arm_r": Vector3(-0.85, 0.35, -0.35),
				"gun_pos": Vector3(0.30, 1.25, 0.32), "gun_rot": Vector3(0.15, 0.0, 0.0),
				"head_pitch": -0.08, "grip_curl_l": 0.8, "grip_curl_r": 0.6, "thumb_curl": 0.5, "trigger_curl": 0.1}},
		{"id": "bolt_back", "name": "Bolt back (case ejects)", "weight": 0.22,
			"pose": {"arm_l": Vector3(-0.90, 0.0, 0.10), "arm_r": Vector3(-0.70, 0.55, -0.45),
				"gun_pos": Vector3(0.30, 1.25, 0.30), "gun_rot": Vector3(0.20, 0.0, 0.0),
				"head_pitch": -0.10, "grip_curl_l": 0.8, "grip_curl_r": 0.5, "trigger_curl": 0.1}},
		{"id": "bolt_forward", "name": "Bolt forward (chamber)", "weight": 0.22,
			"pose": {"arm_l": Vector3(-0.90, 0.0, 0.10), "arm_r": Vector3(-1.00, 0.15, -0.30),
				"gun_pos": Vector3(0.32, 1.26, 0.34), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"head_pitch": -0.08, "grip_curl_l": 0.8, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "bolt_down", "name": "Bolt down, click", "weight": 0.18,
			"pose": {"arm_l": Vector3(-0.95, 0.0, 0.10), "arm_r": Vector3(-1.05, 0.0, -0.15),
				"gun_pos": Vector3(0.32, 1.28, 0.36), "gun_rot": Vector3(0.05, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "thumb_curl": 0.6, "trigger_curl": 0.1}},
		{"id": "reacquire", "name": "Re-acquire through scope", "weight": 0.20,
			"pose": {"arm_l": Vector3(-1.18, 0.0, 0.12), "arm_r": Vector3(-1.05, 0.0, -0.28),
				"gun_pos": Vector3(0.0, 1.36, 0.48), "gun_rot": Vector3.ZERO,
				"head_pitch": 0.0, "grip_curl_l": 0.8, "grip_curl_r": 0.75, "trigger_curl": 0.1}},
	],
	"lmg": [
		{"id": "tray_open", "name": "Open feed tray", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.50, 0.30, 0.30), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.12, 0.30), "gun_rot": Vector3(0.35, 0.0, 0.10),
				"head_pitch": -0.15, "grip_curl_l": 0.5, "grip_curl_r": 0.7, "thumb_curl": 0.8, "trigger_curl": 0.1}},
		{"id": "belt_out", "name": "Remove belt", "weight": 0.20,
			"pose": {"arm_l": Vector3(-0.35, 0.45, 0.50), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.10, 0.28), "gun_rot": Vector3(0.40, 0.0, 0.15),
				"head_pitch": -0.20, "grip_curl_l": 0.1, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "box_seat", "name": "Seat new box", "weight": 0.25,
			"pose": {"arm_l": Vector3(-0.70, 0.20, 0.30), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.12, 0.30), "gun_rot": Vector3(0.30, 0.0, 0.10),
				"head_pitch": -0.18, "grip_curl_l": 0.9, "grip_curl_r": 0.7, "trigger_curl": 0.1}},
		{"id": "tray_close", "name": "Close tray", "weight": 0.15,
			"pose": {"arm_l": Vector3(-0.85, 0.0, 0.14), "arm_r": Vector3(-0.85, 0.0, -0.10),
				"gun_pos": Vector3(0.32, 1.18, 0.32), "gun_rot": Vector3(0.15, 0.0, 0.0),
				"head_pitch": -0.10, "grip_curl_l": 0.8, "grip_curl_r": 0.7, "thumb_curl": 0.7, "trigger_curl": 0.1}},
		{"id": "charge", "name": "Charge handle", "weight": 0.20,
			"pose": {"arm_l": Vector3(-1.15, 0.0, 0.16), "arm_r": Vector3(-0.70, 0.50, -0.30),
				"gun_pos": Vector3(0.32, 1.22, 0.34), "gun_rot": Vector3(0.05, 0.0, 0.0),
				"head_pitch": -0.05, "grip_curl_l": 0.8, "grip_curl_r": 0.85, "trigger_curl": 0.1}},
	],
}

## Melee kinds per family (research §3.2 strike table + §5
## strike column). Knife gets the full set; guns get their
## butt/whip strike; rocket gets a heavy tube swing; grenade
## (unarmed hand) gets a jab.
const MELEE_KINDS: Dictionary = {
	"rifle": ["butt_strike"],
	"pistol": ["pistol_whip"],
	"shotgun": ["butt_strike", "pump_flourish"],
	"smg": ["butt_strike"],
	"rocket": ["tube_swing"],
	"sniper": ["bolt_club"],
	"lmg": ["butt_strike"],
	"knife": ["slash", "backhand", "stab", "overhead_stab", "throw"],
	"grenade": ["jab"],
}


static func is_family(weapon_id: String) -> bool:
	return FAMILIES.has(weapon_id)


static func family_data(family: String) -> Dictionary:
	if FAMILY_DATA.has(family):
		return FAMILY_DATA[family]
	return FAMILY_DATA["rifle"]


static func stance_pose(family: String, aiming: bool) -> Dictionary:
	var d: Dictionary = family_data(family)
	var prefix: String = "aim_" if aiming else "stance_"
	var gun_key: String = "aim_gun" if aiming else "stance_gun"
	return {
		"arm_l": d[prefix + "arm_l"],
		"arm_r": d[prefix + "arm_r"],
		"gun_pos": d[gun_key],
		"gun_rot": Vector3.ZERO,
		"rig_lean": 0.0,
		"head_pitch": 0.0,
		"trigger_curl": 0.1,
		"grip_curl_l": 0.8,
		"grip_curl_r": 0.75,
		"finger_spread": 0.0,
		"thumb_curl": 0.3,
	}


## Per-shot fire impulse (recoil). The controller turns this
## into a decaying pulse; player.gd still owns the camera
## recoil + bloom (weapons specialist's feel fields).
static func fire_impulse(family: String) -> Dictionary:
	var d: Dictionary = family_data(family)
	return {
		"gun_kick": float(d["recoil_kick"]),
		"arm_kick": float(d["recoil_arm"]),
		"rig_rock": float(d["recoil_rock"]),
		"trigger_curl": 0.55,
	}


static func reload_steps(family: String) -> Array:
	if RELOAD_STEPS.has(family):
		return (RELOAD_STEPS[family] as Array).duplicate(true)
	return []


## Reload pose at progress 0..1: blends between the step poses
## (smoothstep inside each step so the hands never snap).
## Returns the pose plus "_step" (index) and "_step_name".
static func reload_pose(family: String, progress: float) -> Dictionary:
	var steps: Array = reload_steps(family)
	if steps.is_empty():
		var p: Dictionary = stance_pose(family, false)
		p["_step"] = -1
		p["_step_name"] = ""
		return p
	var prog: float = clampf(progress, 0.0, 1.0)
	# Find the step this progress falls in.
	var acc: float = 0.0
	var step_idx: int = steps.size() - 1
	var step_local: float = 1.0
	for i in range(steps.size()):
		var w: float = float(steps[i]["weight"])
		if prog <= acc + w or i == steps.size() - 1:
			step_idx = i
			step_local = clampf((prog - acc) / maxf(w, 0.001), 0.0, 1.0)
			break
		acc += w
	var cur: Dictionary = steps[step_idx]["pose"]
	var prev: Dictionary = steps[maxi(step_idx - 1, 0)]["pose"] if step_idx > 0 else stance_pose(family, false)
	# Ease into the step pose over its first half, hold in the
	# second half (the hand work happens at the hold).
	var t: float = smoothstep(0.0, 0.5, step_local)
	var pose: Dictionary = _blend_poses(prev, cur, t)
	pose["_step"] = step_idx
	pose["_step_name"] = String(steps[step_idx]["name"])
	return pose


static func reload_step_at(family: String, progress: float) -> int:
	var pose: Dictionary = reload_pose(family, progress)
	return int(pose.get("_step", -1))


static func switch_duration(from_family: String, to_family: String) -> float:
	# Lower old (40%) + raise new (60%); heavier weapons take
	# longer to bring up. Knife/grenade are fastest.
	var a: float = float(family_data(from_family).get("switch_time", 0.55))
	var b: float = float(family_data(to_family).get("switch_time", 0.55))
	return (a + b) * 0.5


## Switch pose at phase 0..1: 0–0.4 lower the old weapon
## (gun dips, arms drop), 0.4–0.6 hold low, 0.6–1.0 raise the
## new weapon into its stance.
static func switch_pose(from_family: String, to_family: String, phase: float) -> Dictionary:
	var ph: float = clampf(phase, 0.0, 1.0)
	var old_stance: Dictionary = stance_pose(from_family, false)
	var new_stance: Dictionary = stance_pose(to_family, false)
	var lowered: Dictionary = {
		"arm_l": Vector3(-0.25, 0.0, 0.10), "arm_r": Vector3(-0.25, 0.0, -0.10),
		"gun_pos": Vector3(0.35, 0.95, 0.25), "gun_rot": Vector3(0.6, 0.0, 0.0),
		"rig_lean": 0.05, "head_pitch": -0.08,
		"trigger_curl": 0.1, "grip_curl_l": 0.6, "grip_curl_r": 0.6,
		"finger_spread": 0.0, "thumb_curl": 0.3,
	}
	if ph < 0.4:
		return _blend_poses(old_stance, lowered, smoothstep(0.0, 0.4, ph))
	if ph < 0.6:
		return lowered
	return _blend_poses(lowered, new_stance, smoothstep(0.6, 1.0, ph))


static func melee_kinds(family: String) -> Array[String]:
	if MELEE_KINDS.has(family):
		var out: Array[String] = []
		for k in MELEE_KINDS[family]:
			out.append(String(k))
		return out
	return ["jab"]


static func melee_duration(family: String, kind: String) -> float:
	var d: Dictionary = family_data(family)
	var base: float = float(d.get("melee_time", 0.4))
	# Knife throw is the longest (wind back + snap); overhead
	# stab is a slow heavy plunge.
	if kind == "throw":
		return 0.65
	if kind == "overhead_stab":
		return 0.60
	if kind == "stab":
		return 0.45
	return base


## Melee pose at t 0..1 through the strike. Wind-up (0–0.3),
## strike (0.3–0.6), recovery (0.6–1.0) — the recovery is part
## of the animation, not a snap (research §3.2 melee rules).
## Every strike moves the whole body: rig_lean steps in with
## the front foot; the hand never leaves the weapon.
static func melee_pose(family: String, kind: String, t: float) -> Dictionary:
	var tt: float = clampf(t, 0.0, 1.0)
	var base: Dictionary = stance_pose(family, false)
	var wind: Dictionary = base.duplicate(true)
	var strike: Dictionary = base.duplicate(true)
	match kind:
		"slash": # quick horizontal slash right -> left, arm across body
			wind["arm_r"] = Vector3(-0.55, -0.55, -0.45)
			wind["rig_lean"] = -0.04
			strike["arm_r"] = Vector3(-0.95, 0.55, 0.35)
			strike["gun_rot"] = Vector3(0.0, 0.0, 0.9)
			strike["rig_lean"] = 0.12
		"backhand": # backhand slash left -> right
			wind["arm_r"] = Vector3(-0.95, 0.55, 0.35)
			wind["rig_lean"] = 0.08
			strike["arm_r"] = Vector3(-0.55, -0.55, -0.45)
			strike["gun_rot"] = Vector3(0.0, 0.0, -0.9)
			strike["rig_lean"] = 0.10
		"stab": # forward thrust, step in with the front foot
			wind["arm_r"] = Vector3(-0.45, 0.0, -0.15)
			wind["rig_lean"] = -0.03
			strike["arm_r"] = Vector3(-1.35, 0.0, -0.10)
			strike["gun_pos"] = Vector3(0.15, 1.25, 0.55)
			strike["rig_lean"] = 0.18
		"overhead_stab": # raise beside the ear, plunge down
			wind["arm_r"] = Vector3(-2.40, 0.0, -0.30)
			wind["rig_lean"] = -0.06
			strike["arm_r"] = Vector3(-0.30, 0.0, -0.10)
			strike["gun_pos"] = Vector3(0.20, 0.95, 0.45)
			strike["rig_lean"] = 0.20
		"throw": # arm winds back, snap forward, knife spins away
			wind["arm_r"] = Vector3(-0.30, -0.60, -0.50)
			wind["rig_lean"] = -0.08
			strike["arm_r"] = Vector3(-1.50, 0.0, -0.05)
			strike["gun_pos"] = Vector3(0.15, 1.30, 0.60)
			strike["rig_lean"] = 0.15
			strike["finger_spread"] = 0.9
		"butt_strike": # swing the stock forward with both hands
			wind["arm_l"] = Vector3(-0.55, -0.35, 0.25)
			wind["arm_r"] = Vector3(-0.55, -0.35, -0.25)
			wind["rig_lean"] = -0.05
			strike["arm_l"] = Vector3(-1.30, 0.0, 0.15)
			strike["arm_r"] = Vector3(-1.30, 0.0, -0.15)
			strike["gun_pos"] = Vector3(0.15, 1.30, 0.60)
			strike["rig_lean"] = 0.16
		"pistol_whip": # backhand with the slide
			wind["arm_r"] = Vector3(-0.75, -0.50, -0.40)
			wind["rig_lean"] = -0.04
			strike["arm_r"] = Vector3(-1.00, 0.50, 0.30)
			strike["gun_rot"] = Vector3(0.0, 0.0, 0.8)
			strike["rig_lean"] = 0.12
		"pump_flourish": # pump-rack intimidation flourish
			wind["arm_l"] = Vector3(-0.45, 0.0, 0.22)
			wind["rig_lean"] = -0.03
			strike["arm_l"] = Vector3(-1.20, 0.0, 0.25)
			strike["gun_pos"] = Vector3(0.30, 1.25, 0.40)
			strike["rig_lean"] = 0.08
		"bolt_club": # weak swing with the bolt-action rifle
			wind["arm_l"] = Vector3(-0.60, -0.30, 0.20)
			wind["arm_r"] = Vector3(-0.60, -0.30, -0.20)
			wind["rig_lean"] = -0.04
			strike["arm_l"] = Vector3(-1.20, 0.0, 0.15)
			strike["arm_r"] = Vector3(-1.20, 0.0, -0.15)
			strike["rig_lean"] = 0.12
		"tube_swing": # slow heavy swing of the launcher tube
			wind["arm_l"] = Vector3(-0.60, -0.40, 0.40)
			wind["arm_r"] = Vector3(-0.60, -0.40, -0.40)
			wind["rig_lean"] = -0.08
			strike["arm_l"] = Vector3(-1.10, 0.30, 0.30)
			strike["arm_r"] = Vector3(-1.10, -0.30, -0.30)
			strike["gun_pos"] = Vector3(0.10, 1.35, 0.45)
			strike["rig_lean"] = 0.14
		"jab": # fast left jab (unarmed / grenade in hand)
			wind["arm_l"] = Vector3(-0.30, 0.0, 0.12)
			wind["rig_lean"] = -0.02
			strike["arm_l"] = Vector3(-1.30, 0.0, 0.05)
			strike["rig_lean"] = 0.10
		_:
			wind = base.duplicate(true)
			strike = base.duplicate(true)
	if tt < 0.3:
		return _blend_poses(base, wind, smoothstep(0.0, 0.3, tt))
	if tt < 0.6:
		return _blend_poses(wind, strike, smoothstep(0.3, 0.6, tt))
	return _blend_poses(strike, base, smoothstep(0.6, 1.0, tt))


## Grenade throw pose. Stage 0 pin pull (left-hand fingers pull
## the ring, right hand clamps the spoon), 1 wind back (cooking:
## fingers clamp the spoon, arm back), 2 throw (arm snap forward,
## spoon flies off, fingers spread), 3 follow-through (arm drops,
## hand returns to weapon). Research §2.1–2.2: three visible
## states (pin in / pin pulled / thrown) + cooking shake warning.
static func throw_pose(stage: int, t: float) -> Dictionary:
	var tt: float = clampf(t, 0.0, 1.0)
	match stage:
		0: # pin pull
			return {
				"arm_l": Vector3(-0.70, 0.30, 0.35), "arm_r": Vector3(-0.60, 0.0, -0.10),
				"gun_pos": Vector3(0.30, 1.15, 0.30), "gun_rot": Vector3(0.20, 0.0, 0.0),
				"rig_lean": 0.02, "head_pitch": -0.10,
				"trigger_curl": 0.1, "grip_curl_l": 0.6, "grip_curl_r": 0.9,
				"finger_spread": 0.0, "thumb_curl": 0.9,
			}
		1: # wind back (cooking — fingers clamp the spoon)
			var shake: float = sin(tt * 40.0) * 0.02 * tt
			return {
				"arm_l": Vector3(-0.40, 0.0, 0.10), "arm_r": Vector3(-0.30 + shake, -0.55, -0.45),
				"gun_pos": Vector3(0.30, 1.10, 0.28), "gun_rot": Vector3(0.10, 0.0, 0.0),
				"rig_lean": -0.06, "head_pitch": 0.0,
				"trigger_curl": 0.1, "grip_curl_l": 0.9, "grip_curl_r": 0.95,
				"finger_spread": 0.0, "thumb_curl": 0.5,
			}
		2: # throw (arm snap, spoon off, fingers spread)
			return {
				"arm_l": Vector3(-0.40, 0.0, 0.10), "arm_r": Vector3(-1.60, 0.0, -0.05),
				"gun_pos": Vector3(0.30, 1.10, 0.28), "gun_rot": Vector3(0.0, 0.0, 0.0),
				"rig_lean": 0.14, "head_pitch": 0.0,
				"trigger_curl": 0.1, "grip_curl_l": 0.9, "grip_curl_r": 0.3,
				"finger_spread": 0.9, "thumb_curl": 0.2,
			}
		_: # follow-through / return to weapon
			return {
				"arm_l": Vector3(-0.55, 0.0, 0.10), "arm_r": Vector3(-0.80, 0.0, -0.10),
				"gun_pos": Vector3(0.35, 1.25, 0.35), "gun_rot": Vector3.ZERO,
				"rig_lean": 0.0, "head_pitch": 0.0,
				"trigger_curl": 0.1, "grip_curl_l": 0.8, "grip_curl_r": 0.75,
				"finger_spread": 0.0, "thumb_curl": 0.3,
			}


## Blend two pose dictionaries channel by channel. Vector3
## channels lerp; float channels lerp; missing keys keep the
## value from `a`. String/int keys are copied from `b`.
static func _blend_poses(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = a.duplicate(true)
	for key in b.keys():
		var bv: Variant = b[key]
		if bv is Vector3 and a.has(key) and a[key] is Vector3:
			out[key] = (a[key] as Vector3).lerp(bv, t)
		elif (bv is float or bv is int) and a.has(key) and (a[key] is float or a[key] is int):
			out[key] = lerpf(float(a[key]), float(bv), t)
		else:
			out[key] = bv
	return out
