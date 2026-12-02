class_name Gunsmith
extends RefCounted
## The gunsmith (AN2b) — attach/detach logic, slot validation,
## stat changes, the 1.2 s attach animation, and the visible 3D
## parts on the weapon model.
##
## Original designs only — no real-world brand names, no copied
## gunsmith UI, attachments or code from PUBG / Free Fire / CoD /
## Battlefield. The claimed "Meta license" is unverified and is
## NOT treated as authorisation to copy anything.
##
## Spec: research-reference/weapons-animation.md §4 (10 slots;
## the scope-on-sniper attach flow with a 1.2 s animation).
## Data: scripts/attachments.gd (the catalogue; this class is
## its first real caller — the audit found zero callers).
## Stats: scripts/weapons.gd (base weapon dicts) and
## scripts/weapon_forge.gd (variant dicts — see
## create_for_variant). Damage is NEVER changed by an
## attachment (spec §4.1).
##
## Integration contract (player.gd is owned by another
## specialist — this class does NOT edit it; the coordinator
## wires the call site, see docs/gunsmith.md §6):
##   Gunsmith.apply_to_player(player, weapon_id) mounts the
##   visible parts on the player's Rig/Gun node and stores the
##   effective stats as player metadata; player.gd must then
##   prefer that metadata in its WeaponsData.get_weapon() calls.
##
## Attach animation: the rig is owned by player.gd, so this
## class does NOT move bones. It exposes the animation as pure
## data — attach_animation_phases() (the timed step list) and
## attach_animation_pose(t) (gun/part offsets at time t in
## [0, 1.2]) — so player.gd / the UI preview can apply it and
## the headless test can prove the timing exactly.

## The attach animation length, from the spec (§4.2): ~1.2 s.
const ATTACH_DURATION: float = 1.2

## Mount-point prefix for parts mounted on a weapon node.
const PART_NODE_PREFIX: String = "Attach_"

## Forge part id -> gunsmith attachment id, per forge slot.
## "short"/"compact"/"sawn" forge barrels have no gunsmith
## equivalent, so they map to the standard barrel (closest
## match, documented — the forge's own stat deltas are kept in
## the variant dict; the gunsmith only adds its own slots).
## Grenade / rocket forge parts are NOT in this table: those
## families have no gunsmith slots at all.
const FORGE_TO_ATTACHMENT: Dictionary = {
	"barrel": {
		"std": "barrel_standard", "long": "barrel_extended",
		"short": "barrel_standard", "compact": "barrel_standard",
		"sawn": "barrel_standard",
	},
	"stock": {
		"std": "stock_standard", "tactical": "stock_cheek",
		"folding": "stock_folding", "padded": "stock_cheek",
	},
	"magazine": {
		"std": "mag_standard", "extended": "mag_extended",
		"drum": "mag_drum", "single": "mag_standard",
		"dual": "mag_extended", "triple": "mag_drum",
	},
	"scope": {
		"none": "scope_none", "reddot": "scope_reddot",
		"scope4x": "scope_4x", "scope8x": "scope_8x",
	},
}

var family: String = "rifle"
var base_weapon: Dictionary = {}
var _loadout: Dictionary = {}


## Build a gunsmith for a plain weapon family id ("sniper",
## "rifle", ...). Base stats come from WeaponsData; every slot
## starts at its default.
static func create_for_family(weapon_family: String) -> Gunsmith:
	var g := Gunsmith.new()
	g.family = weapon_family
	g.base_weapon = WeaponsData.get_weapon(weapon_family)
	g._loadout = Attachments.default_loadout(weapon_family)
	return g


## Build a gunsmith for a WeaponForge variant dict (the function
## attachments.gd's header referenced before it existed). The
## forge's barrel / stock / magazine / scope part ids map onto
## the gunsmith slots of the same name; the forge's colour is
## cosmetic and is not a slot; grip / muzzle / rear_grip /
## laser / ammunition / perk start at their defaults. The
## variant's own stats (damage, range, ...) are the BASE the
## gunsmith deltas apply to — forge deltas are NOT re-applied.
## Rocket / grenade variants: the gunsmith exists but has no
## slots (has_slots() == false; attach() always fails).
static func create_for_variant(variant: Dictionary) -> Gunsmith:
	var g := Gunsmith.new()
	g.family = String(variant.get("family", "rifle"))
	g.base_weapon = variant.duplicate()
	g._loadout = Attachments.default_loadout(g.family)
	var parts: Dictionary = variant.get("parts", {})
	for forge_slot in ["barrel", "stock", "magazine", "scope"]:
		var part_id: String = String(parts.get(forge_slot, ""))
		var table: Dictionary = FORGE_TO_ATTACHMENT.get(forge_slot, {})
		if table.has(part_id):
			g._loadout[forge_slot] = String(table[part_id])
	return g


## Does this weapon have any gunsmith slots? (Rocket / grenade: no.)
func has_slots() -> bool:
	return not Attachments.slots_for_family(family).is_empty()


## Current loadout: {slot: attachment_id}. Duplicated — mutating
## the returned dict does not change the gunsmith.
func loadout() -> Dictionary:
	return _loadout.duplicate()


func get_attachment(slot: String) -> String:
	return String(_loadout.get(slot, Attachments.default_for_slot(slot)))


## Attach one part. Validates through Attachments.validate_slot
## (unknown slot / unknown attachment / wrong slot / wrong
## family all fail with a reason). Returns
## {"ok": bool, "reason": String, "slot": String,
##  "attached": String, "previous": String}.
func attach(slot: String, attachment_id: String) -> Dictionary:
	var v: Dictionary = Attachments.validate_slot(family, slot, attachment_id)
	var res: Dictionary = {
		"ok": bool(v["ok"]), "reason": String(v["reason"]),
		"slot": slot, "attached": attachment_id,
		"previous": get_attachment(slot),
	}
	if not bool(v["ok"]):
		return res
	_loadout[slot] = attachment_id
	return res


## Detach a part (back to the slot's default). Returns the same
## shape as attach().
func detach(slot: String) -> Dictionary:
	if not Attachments.SLOTS.has(slot):
		return {"ok": false, "reason": "Unknown slot '%s'" % slot, "slot": slot, "attached": "", "previous": ""}
	var prev: String = get_attachment(slot)
	_loadout[slot] = Attachments.default_for_slot(slot)
	return {"ok": true, "reason": "", "slot": slot, "attached": String(_loadout[slot]), "previous": prev}


## In-match quick equip (spec §4.2 step 6): auto-pickup equips
## a compatible attachment into its slot with NO animation and
## a "Scope attached" toast (the toast is the caller's job).
## Only equips into an empty/default slot — it never silently
## replaces a part the player chose. Returns the attach() result
## shape, plus "skipped": true when the slot was already filled.
func quick_equip(attachment_id: String) -> Dictionary:
	var slot: String = Attachments.slot_of(attachment_id)
	if slot == "":
		return {"ok": false, "reason": "Unknown attachment '%s'" % attachment_id, "slot": "", "attached": attachment_id, "previous": "", "skipped": false}
	if get_attachment(slot) != Attachments.default_for_slot(slot):
		return {"ok": false, "reason": "Slot '%s' already has '%s'" % [slot, get_attachment(slot)], "slot": slot, "attached": attachment_id, "previous": get_attachment(slot), "skipped": true}
	var res: Dictionary = attach(slot, attachment_id)
	res["skipped"] = false
	return res


## The weapon dict with every mounted attachment applied
## (Attachments.apply_deltas — damage never changes).
func effective_weapon() -> Dictionary:
	return Attachments.apply_deltas(base_weapon, _loadout)


## Aim zoom multiplier of the current loadout (1.0 = no scope).
func zoom() -> float:
	return float(effective_weapon().get("zoom", 1.0))


## Aim FOV in degrees for the current loadout (50 deg unscoped).
func aim_fov() -> float:
	return Attachments.aim_fov_for(_loadout)


## ----------------------------------------------------------------
## Attach animation — pure data, so it is headless-testable.
## The spec's scope-on-sniper flow (§4.2), step by step:
##   1. lower the rifle, left hand slides the scope onto the
##      top rail from the front, clicks it into place (audible
##      click), right hand tightens the locking lever, raise the
##      rifle and look through the scope once (brief scope
##      overlay flash).
## ----------------------------------------------------------------

## Timed phase list for attaching into `slot`. Each entry:
## {"name": String, "t_start": float, "t_end": float,
##  "desc": String}. The phases always sum to ATTACH_DURATION.
static func attach_animation_phases(slot: String) -> Array:
	var mount_verb: String = "Slide the part onto the rail"
	var part_name: String = Attachments.SLOT_NAMES.get(slot, slot)
	if slot == "scope":
		mount_verb = "Slide the scope onto the top rail from the front"
	elif slot == "magazine":
		mount_verb = "Seat the magazine with a palm slap"
	elif slot == "stock":
		mount_verb = "Slide the stock onto the rear of the receiver"
	return [
		{"name": "lower", "t_start": 0.00, "t_end": 0.30,
			"desc": "Lower the rifle; left hand moves to the %s" % part_name.to_lower()},
		{"name": "mount", "t_start": 0.30, "t_end": 0.75,
			"desc": mount_verb},
		{"name": "lock", "t_start": 0.75, "t_end": 1.00,
			"desc": "Click into place; right hand tightens the locking lever"},
		{"name": "raise", "t_start": 1.00, "t_end": 1.20,
			"desc": "Raise the rifle; look through the sight once (scope overlay flash)"},
	]


## The exact scope-on-sniper reference flow (spec §4.2), as a
## printable step list with timestamps. Step 0 is the loot step
## (before the animation starts).
static func scope_on_sniper_flow() -> Array:
	return [
		{"step": 0, "t": -1.0, "text": "Loot a 6x/8x scope from the ground or a crate"},
		{"step": 1, "t": -1.0, "text": "Open the backpack / Gunsmith; the scope slot on the sniper highlights (empty optic rail glows)"},
		{"step": 2, "t": 0.00, "text": "Attach animation (1.2 s): lower the rifle"},
		{"step": 3, "t": 0.30, "text": "Left hand slides the scope onto the top rail from the front"},
		{"step": 4, "t": 0.75, "text": "Click into place (audible click); right hand tightens the locking lever"},
		{"step": 5, "t": 1.00, "text": "Raise the rifle and look through the scope once (brief scope overlay flash)"},
		{"step": 6, "t": 1.20, "text": "Done — zoom 1x -> 8x, ADS speed -10%, sway -25% with bipod, reticle changes to the scope crosshair"},
		{"step": 7, "t": -1.0, "text": "Detach is the reverse: loosen lever, slide scope off, stow it in the backpack"},
		{"step": 8, "t": -1.0, "text": "In-match quick version: auto-pickup equips into an empty slot, 'Scope attached' toast, no full animation"},
	]


## Gun / part pose at time `t` seconds into the attach
## animation for `slot` (t in [0, ATTACH_DURATION]).
## Returns {"phase": String, "phase_index": int,
## "gun_offset": Vector3, "gun_rotation": Vector3 (radians),
## "part_offset": Vector3 (the part's travel toward its seat),
## "part_visible": bool, "overlay_flash": float 0..1}.
## Offsets are in weapon-local space (origin = receiver centre,
## +Z = muzzle). The UI preview and player.gd apply these to
## the gun node / the incoming part node; the rig itself is
## player.gd's job (see docs/gunsmith.md §5).
static func attach_animation_pose(t: float, slot: String) -> Dictionary:
	var tt: float = clampf(t, 0.0, ATTACH_DURATION)
	var phases: Array = attach_animation_phases(slot)
	var phase_index: int = 0
	for i in range(phases.size()):
		if tt >= float(phases[i]["t_start"]):
			phase_index = i
	var phase: String = String(phases[phase_index]["name"])
	var gun_offset := Vector3.ZERO
	var gun_rotation := Vector3.ZERO
	var part_offset := Vector3.ZERO
	var part_visible: bool = false
	var overlay_flash: float = 0.0
	# The part's seat offset (its final mounted position).
	var seat: Vector3 = Attachments.PART_OFFSETS.get(slot, Vector3.ZERO)
	match phase:
		"lower":
			var k: float = tt / 0.30
			gun_offset = Vector3(0, -0.12 * k, 0.05 * k)
			gun_rotation = Vector3(0.35 * k, 0, 0)
		"mount":
			var k: float = (tt - 0.30) / 0.45
			gun_offset = Vector3(0, -0.12, 0.05)
			gun_rotation = Vector3(0.35, 0, 0)
			part_visible = true
			# Part travels from 0.25 m in front of its seat onto it.
			part_offset = seat + Vector3(0, 0.02, 0.25 * (1.0 - k))
		"lock":
			var k: float = (tt - 0.75) / 0.25
			gun_offset = Vector3(0, -0.12, 0.05)
			gun_rotation = Vector3(0.35, 0, 0)
			part_visible = true
			part_offset = seat
			# Tiny tightening shake on the gun.
			gun_rotation.z = 0.02 * sin(k * PI * 4.0)
		"raise":
			var k: float = (tt - 1.00) / 0.20
			gun_offset = Vector3(0, -0.12 * (1.0 - k), 0.05 * (1.0 - k))
			gun_rotation = Vector3(0.35 * (1.0 - k), 0, 0)
			part_visible = true
			part_offset = seat
			# Brief scope-overlay flash as the eye meets the sight.
			overlay_flash = 1.0 - k if slot == "scope" else 0.0
	return {
		"phase": phase, "phase_index": phase_index,
		"gun_offset": gun_offset, "gun_rotation": gun_rotation,
		"part_offset": part_offset, "part_visible": part_visible,
		"overlay_flash": overlay_flash,
	}


## ----------------------------------------------------------------
## 3D mounting — attachments VISIBLE on the weapon model.
## ----------------------------------------------------------------

## Mount every mounted part of this loadout on `gun_node`
## (a Node3D in weapon-local space, e.g. the player's Rig/Gun
## node or the UI preview gun). Old parts are removed first.
## Returns the list of attachment ids that got a visible part.
static func mount_parts(gun_node: Node3D, loadout: Dictionary) -> Array:
	Attachments.unmount_parts(gun_node)
	var mounted: Array = []
	for slot in loadout.keys():
		var part_node: MeshInstance3D = Attachments.mount_part(gun_node, String(loadout[slot]))
		if part_node != null:
			# Name by slot so the scene tree reads clearly.
			part_node.name = PART_NODE_PREFIX + slot
			mounted.append(String(loadout[slot]))
	return mounted


## Instance version: mount this gunsmith's loadout on `gun_node`.
func mount_on(gun_node: Node3D) -> Array:
	return mount_parts(gun_node, _loadout)


## Remove every mounted part from `gun_node`.
static func unmount_from(gun_node: Node3D) -> void:
	Attachments.unmount_parts(gun_node)


## ----------------------------------------------------------------
## player.gd call site (the API the coordinator wires in —
## this file never edits player.gd).
## ----------------------------------------------------------------

## Apply this gunsmith to a player node: mount the visible
## parts on the player's Rig/Gun node and store the effective
## weapon stats + loadout as player metadata, so player.gd can
## prefer them over the base WeaponsData dict.
##   player: the player Node (must have a "Rig/Gun" Node3D
##           child, as player.gd builds in _build_body()).
##   weapon_id: e.g. "sniper" — must equal this gunsmith's family.
## Returns {"ok": bool, "reason": String, "mounted": Array,
##          "effective": Dictionary, "aim_fov": float}.
## The metadata keys are "gunsmith_effective_<weapon_id>" and
## "gunsmith_loadout_<weapon_id>".
func apply_to_player(player: Node, weapon_id: String) -> Dictionary:
	var res: Dictionary = {"ok": false, "reason": "", "mounted": [], "effective": {}, "aim_fov": 50.0}
	if player == null:
		res["reason"] = "player is null"
		return res
	if weapon_id != family:
		res["reason"] = "Gunsmith is for '%s', not '%s'" % [family, weapon_id]
		return res
	var gun_node: Node3D = player.get_node_or_null("Rig/Gun")
	if gun_node == null:
		res["reason"] = "Player has no Rig/Gun node (player.gd _build_body not run?)"
		return res
	var mounted: Array = mount_on(gun_node)
	var eff: Dictionary = effective_weapon()
	player.set_meta("gunsmith_effective_" + weapon_id, eff)
	player.set_meta("gunsmith_loadout_" + weapon_id, _loadout.duplicate())
	res["ok"] = true
	res["mounted"] = mounted
	res["effective"] = eff
	res["aim_fov"] = aim_fov()
	return res


## Read back what apply_to_player stored (player.gd's lookup
## helper — see docs/gunsmith.md §6 for the exact call site).
static func effective_for_player(player: Node, weapon_id: String) -> Dictionary:
	if player == null:
		return {}
	if player.has_meta("gunsmith_effective_" + weapon_id):
		return player.get_meta("gunsmith_effective_" + weapon_id)
	return WeaponsData.get_weapon(weapon_id)


## Serialise for a save file (progression / inventory).
func to_save() -> Dictionary:
	return {"family": family, "loadout": _loadout.duplicate()}


## Restore from to_save(). Unknown / incompatible entries are
## skipped (never crash on an old save).
static func from_save(data: Dictionary) -> Gunsmith:
	var g := Gunsmith.new()
	g.family = String(data.get("family", "rifle"))
	g.base_weapon = WeaponsData.get_weapon(g.family)
	g._loadout = Attachments.default_loadout(g.family)
	var saved: Dictionary = data.get("loadout", {})
	for slot in saved.keys():
		g.attach(String(slot), String(saved[slot]))
	return g
