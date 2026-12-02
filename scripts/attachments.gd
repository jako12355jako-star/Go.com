class_name Attachments
extends RefCounted
## Attachment part catalogue for the Desert Storm gunsmith (AN2).
##
## Original designs only — no real-world brand names, no copied
## gunsmith UI, attachments or code from PUBG / Free Fire / CoD /
## Battlefield. The claimed "Meta license" is unverified and is NOT
## treated as authorisation to copy anything.
##
## TEN SLOTS (research-reference/weapons-animation.md §4.1 — PUBG
## Mobile + COD Mobile Gunsmith): scope, barrel, muzzle, grip,
## magazine, stock, rear_grip, laser, ammunition, perk. The
## weapon forge (scripts/weapon_forge.gd) has FOUR part slots
## (barrel, stock, magazine, scope) + colour:
##   * forge barrel / stock / magazine / scope map 1:1 onto the
##     gunsmith slots of the same name (see Gunsmith.create_for_variant).
##   * forge colour is COSMETIC ONLY and is not a gunsmith slot.
##   * grip, muzzle, rear_grip, laser, ammunition, perk are
##     gunsmith-only slots — the forge has no option for them, so
##     every forge variant starts with their defaults and the
##     player adds parts in the gunsmith.
##   * muzzle vs barrel: the suppressor and compensator were
##     authored in the barrel slot before the 10-slot split and
##     STAY there (stable IDs); the muzzle slot adds the flash
##     hider and muzzle brake. A future pass may move the two
##     muzzle devices — one "slot" value per entry, no API change.
##
## STAT DELTAS (all keys optional; missing key = no change):
##   zoom_mult   multiplier on aim zoom (1.0 = no scope). Aim FOV
##               becomes 50 / zoom while aiming (player.gd aims at
##               50 deg unscoped = 1.5x over the 75 deg hip FOV;
##               a 4x scope aims at 12.5 deg, an 8x at 6.25 deg).
##               (An earlier header draft said 75 / zoom — wrong:
##               that double-counts the base 1.5x aim zoom.)
##   ads_mult    multiplier on aim-down-sights time (<1 = faster ADS).
##   recoil_mult multiplier on recoil_kick AND recoil_yaw (<1 = less kick).
##   range_mult  multiplier on effective range (m).
##   fr_mult     multiplier on fire_rate interval in seconds
##               (<1 = faster fire, >1 = slower).
##   spread_add  additive change to spread in radians (<0 = tighter).
##   reload_add  additive change to reload_time in seconds.
##   mag_pct     fractional magazine growth (+0.5 = +50%).
##   mag_add     absolute magazine growth (+1 shell / tube).
##   weight_add  fractional movement-speed penalty while this
##               attachment is mounted (0.05 = 5% slower).
##   loud_mult   multiplier on shot loudness (suppressor < 1).
##   muzzle_mult multiplier on muzzle-flash scale (suppressor < 1).
##
## 3D PART SPEC ("part" dict per attachment):
##   socket  the named socket node on the weapon model the part
##           mounts to (see SOCKETS below).
##   mesh    procedural fallback mesh kind used TODAY, because the
##           weapon .glb files on disk are single-mesh exports with
##           NO named part submeshes and NO sockets yet
##           (weapon_forge.gd header says the same). Gunsmith builds
##           the part from a BoxMesh/CylinderMesh at the socket
##           offset until the models specialist ships parted .glb
##           files with these exact socket names.
##   size / offset / color  the procedural part's dimensions (m),
##           local offset from the socket origin, and material colour.
##   glb_part  the intended part-mesh path inside a future parted
##           .glb, e.g. "Scope/scope8x" — the models specialist
##           builds to this; the loader ignores it until it exists.
##
## SOCKET NAMES THE MODELS SPECIALIST MUST ADD (exact names):
##   On every weapon .glb (weapon_rifle / pistol / shotgun / smg /
##   sniper / lmg — muzzle toward +Z, 1 unit = 1 m, origin at the
##   receiver centre, per ModelLoader's contract):
##     Socket_Scope     top rail, above the receiver.
##     Socket_Barrel    muzzle end, forward of the receiver.
##     Socket_Muzzle    muzzle tip, forward of Socket_Barrel.
##     Socket_Grip      underside rail, forward of the trigger.
##     Socket_Magazine  magazine well, below the receiver.
##     Socket_Stock     rear of the receiver.
##     Socket_RearGrip  pistol grip, below/behind the trigger.
##     Socket_Laser     side rail, left of the receiver.
##     Socket_Ammo      (no visible part — internal; socket kept
##                       so a future tracer/ammo mesh has a home).
##     Socket_Perk      (no visible part — behaviour only).
##   On the player rig (player.gd "Rig" / "Gun" node):
##     WeaponSocket     where the held weapon node is parented
##                      (today the gun is the primitive "Gun" box
##                      under Rig; the integration specialist parents
##                      the .glb weapon there instead).
##   Until those sockets exist, Gunsmith attaches procedural parts
##   at the computed offsets in PART_OFFSETS (measured from the
##   current primitive gun: a 0.09 x 0.12 x 0.70 m box at
##   Rig position (0.35, 1.25, 0.35), muzzle toward +Z).

const SLOTS: Array[String] = ["scope", "barrel", "muzzle", "grip", "magazine", "stock", "rear_grip", "laser", "ammunition", "perk"]

const SLOT_NAMES: Dictionary = {
	"scope": "Scope",
	"barrel": "Barrel",
	"muzzle": "Muzzle",
	"grip": "Foregrip",
	"magazine": "Magazine",
	"stock": "Stock",
	"rear_grip": "Rear Grip",
	"laser": "Laser",
	"ammunition": "Ammunition",
	"perk": "Perk",
}

## Socket node name on the weapon model, per slot.
const SOCKETS: Dictionary = {
	"scope": "Socket_Scope",
	"barrel": "Socket_Barrel",
	"muzzle": "Socket_Muzzle",
	"grip": "Socket_Grip",
	"magazine": "Socket_Magazine",
	"stock": "Socket_Stock",
	"rear_grip": "Socket_RearGrip",
	"laser": "Socket_Laser",
	"ammunition": "Socket_Ammo",
	"perk": "Socket_Perk",
}

## Fallback offsets (metres, in weapon-local space) used while the
## .glb files have no sockets. Origin = receiver centre, +Z = muzzle
## direction, matching ModelLoader's weapon convention. Measured
## against the current primitive gun box (0.70 m long, muzzle at
## z = +0.35 from its centre).
const PART_OFFSETS: Dictionary = {
	"scope": Vector3(0, 0.10, 0.02),
	"barrel": Vector3(0, 0.0, 0.42),
	"muzzle": Vector3(0, 0.0, 0.58),
	"grip": Vector3(0, -0.10, 0.18),
	"magazine": Vector3(0, -0.11, -0.02),
	"stock": Vector3(0, 0.0, -0.42),
	"rear_grip": Vector3(0, -0.10, -0.10),
	"laser": Vector3(-0.06, 0.02, 0.15),
	"ammunition": Vector3(0, 0, 0),
	"perk": Vector3(0, 0, 0),
}

## Icon per slot. Paths that exist today are used; the missing ones
## are listed honestly in MISSING_ICONS and the UI falls back to a
## text label + the generic weapon icon for them.
const SLOT_ICONS: Dictionary = {
	"scope": "res://assets/icons/crosshair.png",
	"barrel": "res://assets/icons/weapon.png",
	"muzzle": "res://assets/icons/weapon.png",
	"grip": "res://assets/icons/weapon.png",
	"magazine": "res://assets/icons/ammo.png",
	"stock": "res://assets/icons/weapon.png",
	"rear_grip": "res://assets/icons/weapon.png",
	"laser": "res://assets/icons/crosshair.png",
	"ammunition": "res://assets/icons/ammo.png",
	"perk": "res://assets/icons/weapon.png",
}
const MISSING_ICONS: Array[String] = [
	"res://assets/icons/scope.png",
	"res://assets/icons/suppressor.png",
	"res://assets/icons/grip.png",
	"res://assets/icons/stock.png",
	"res://assets/icons/sniper.png",
	"res://assets/icons/lmg.png",
]

## The catalogue. Every attachment lists the families it fits
## ("families"); anything not listed is rejected by the
## compatibility table (see is_compatible). "none"/"standard"
## entries are the slot's empty/default state and are always
## compatible with every family that has the slot at all.
const ATTACHMENTS: Dictionary = {
	# --- SCOPE -------------------------------------------------
	"scope_none": {
		"id": "scope_none", "name": "No Sight", "slot": "scope", "tier": 0,
		"desc": "Iron sights. No zoom, no penalty.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Scope", "mesh": "none", "glb_part": ""},
	},
	"scope_reddot": {
		"id": "scope_reddot", "name": "Red Dot Sight", "slot": "scope", "tier": 1,
		"desc": "Quick close-range dot. Slightly tighter spread.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"zoom_mult": 1.25, "spread_add": -0.004, "weight_add": 0.02, "ads_mult": 0.95,
		"part": {"socket": "Socket_Scope", "mesh": "box", "size": Vector3(0.05, 0.05, 0.09), "offset": Vector3(0, 0.10, 0.02), "color": Color(0.12, 0.12, 0.12), "glb_part": "Scope/reddot"},
	},
	"scope_4x": {
		"id": "scope_4x", "name": "4x Marksman Scope", "slot": "scope", "tier": 1,
		"desc": "4x magnification for mid-range shots. Slower reload.",
		"families": ["rifle", "smg", "sniper", "lmg"],
		"zoom_mult": 4.0, "spread_add": -0.006, "range_mult": 1.20,
		"reload_add": 0.15, "weight_add": 0.05, "ads_mult": 1.05,
		"part": {"socket": "Socket_Scope", "mesh": "cylinder", "size": Vector3(0.035, 0.16, 0.035), "offset": Vector3(0, 0.11, 0.02), "color": Color(0.1, 0.1, 0.1), "glb_part": "Scope/scope4x"},
	},
	"scope_8x": {
		"id": "scope_8x", "name": "8x Long-Range Scope", "slot": "scope", "tier": 2,
		"desc": "8x magnification. Sniper and rifle only — too heavy and too slow for anything else.",
		"families": ["sniper", "rifle"],
		"zoom_mult": 8.0, "spread_add": -0.008, "range_mult": 1.35,
		"reload_add": 0.25, "weight_add": 0.08, "ads_mult": 1.10,
		"part": {"socket": "Socket_Scope", "mesh": "cylinder", "size": Vector3(0.045, 0.22, 0.045), "offset": Vector3(0, 0.12, 0.02), "color": Color(0.1, 0.1, 0.1), "glb_part": "Scope/scope8x"},
	},
	# --- BARREL ------------------------------------------------
	"barrel_standard": {
		"id": "barrel_standard", "name": "Standard Barrel", "slot": "barrel", "tier": 0,
		"desc": "Factory barrel. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Barrel", "mesh": "none", "glb_part": ""},
	},
	"barrel_suppressor": {
		"id": "barrel_suppressor", "name": "Whisper Suppressor", "slot": "barrel", "tier": 1,
		"desc": "Hides the muzzle flash and quiets the shot. Less kick, slightly shorter reach.",
		"families": ["rifle", "pistol", "smg", "sniper", "lmg"],
		"recoil_mult": 0.85, "loud_mult": 0.5, "muzzle_mult": 0.4,
		"range_mult": 0.95, "weight_add": 0.03,
		"part": {"socket": "Socket_Barrel", "mesh": "cylinder", "size": Vector3(0.045, 0.22, 0.045), "offset": Vector3(0, 0.0, 0.46), "color": Color(0.08, 0.08, 0.08), "glb_part": "Barrel/suppressor"},
	},
	"barrel_extended": {
		"id": "barrel_extended", "name": "Long Barrel", "slot": "barrel", "tier": 1,
		"desc": "Longer barrel, longer reach. Kicks a little harder and reloads a touch slower.",
		"families": ["rifle", "smg", "sniper", "lmg"],
		"range_mult": 1.15, "recoil_mult": 1.10, "reload_add": 0.10, "weight_add": 0.03,
		"part": {"socket": "Socket_Barrel", "mesh": "cylinder", "size": Vector3(0.03, 0.30, 0.03), "offset": Vector3(0, 0.0, 0.50), "color": Color(0.15, 0.15, 0.15), "glb_part": "Barrel/long"},
	},
	"barrel_compensator": {
		"id": "barrel_compensator", "name": "Muzzle Compensator", "slot": "barrel", "tier": 1,
		"desc": "Vents gas upward to fight muzzle climb. Louder shot.",
		"families": ["rifle", "shotgun", "smg", "sniper", "lmg"],
		"recoil_mult": 0.75, "spread_add": -0.002, "loud_mult": 1.10, "weight_add": 0.02,
		"part": {"socket": "Socket_Barrel", "mesh": "box", "size": Vector3(0.06, 0.06, 0.12), "offset": Vector3(0, 0.0, 0.42), "color": Color(0.18, 0.18, 0.18), "glb_part": "Barrel/compensator"},
	},
	# --- GRIP --------------------------------------------------
	"grip_none": {
		"id": "grip_none", "name": "No Grip", "slot": "grip", "tier": 0,
		"desc": "Bare forend. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Grip", "mesh": "none", "glb_part": ""},
	},
	"grip_vertical": {
		"id": "grip_vertical", "name": "Vertical Foregrip", "slot": "grip", "tier": 1,
		"desc": "Pull the weapon down into your shoulder. Steadier sustained fire.",
		"families": ["rifle", "shotgun", "smg", "sniper", "lmg"],
		"recoil_mult": 0.85, "spread_add": -0.002, "weight_add": 0.02,
		"part": {"socket": "Socket_Grip", "mesh": "box", "size": Vector3(0.05, 0.12, 0.05), "offset": Vector3(0, -0.12, 0.18), "color": Color(0.12, 0.12, 0.12), "glb_part": "Grip/vertical"},
	},
	"grip_angled": {
		"id": "grip_angled", "name": "Angled Foregrip", "slot": "grip", "tier": 1,
		"desc": "Angled grip for faster handling. Slightly faster fire, slightly less kick.",
		"families": ["rifle", "smg", "sniper", "lmg"],
		"recoil_mult": 0.92, "fr_mult": 0.95, "spread_add": -0.001, "weight_add": 0.01,
		"part": {"socket": "Socket_Grip", "mesh": "box", "size": Vector3(0.05, 0.07, 0.10), "offset": Vector3(0, -0.10, 0.18), "color": Color(0.12, 0.12, 0.12), "glb_part": "Grip/angled"},
	},
	# --- MAGAZINE ----------------------------------------------
	"mag_standard": {
		"id": "mag_standard", "name": "Standard Magazine", "slot": "magazine", "tier": 0,
		"desc": "Factory magazine. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Magazine", "mesh": "none", "glb_part": ""},
	},
	"mag_extended": {
		"id": "mag_extended", "name": "Extended Magazine", "slot": "magazine", "tier": 1,
		"desc": "+50% magazine capacity. Reload takes 0.2 s longer.",
		"families": ["rifle", "pistol", "smg", "sniper", "lmg"],
		"mag_pct": 0.50, "reload_add": 0.20, "weight_add": 0.02,
		"part": {"socket": "Socket_Magazine", "mesh": "box", "size": Vector3(0.06, 0.20, 0.10), "offset": Vector3(0, -0.14, -0.02), "color": Color(0.14, 0.14, 0.14), "glb_part": "Magazine/extended"},
	},
	"mag_drum": {
		"id": "mag_drum", "name": "Drum Magazine", "slot": "magazine", "tier": 2,
		"desc": "Double capacity for sustained fire. SMG and LMG only — heavy, and reload takes 0.5 s longer.",
		"families": ["smg", "lmg"],
		"mag_pct": 1.00, "reload_add": 0.50, "recoil_mult": 1.05, "weight_add": 0.08,
		"part": {"socket": "Socket_Magazine", "mesh": "cylinder", "size": Vector3(0.11, 0.05, 0.11), "offset": Vector3(0, -0.14, -0.02), "color": Color(0.14, 0.14, 0.14), "glb_part": "Magazine/drum"},
	},
	# --- STOCK -------------------------------------------------
	"stock_standard": {
		"id": "stock_standard", "name": "Standard Stock", "slot": "stock", "tier": 0,
		"desc": "Factory stock. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Stock", "mesh": "none", "glb_part": ""},
	},
	"stock_folding": {
		"id": "stock_folding", "name": "Folding Stock", "slot": "stock", "tier": 1,
		"desc": "Lighter and faster to reload, but kicks a little harder.",
		"families": ["rifle", "shotgun", "smg", "sniper"],
		"recoil_mult": 1.08, "reload_add": -0.10, "weight_add": -0.03,
		"part": {"socket": "Socket_Stock", "mesh": "box", "size": Vector3(0.05, 0.10, 0.22), "offset": Vector3(0, 0.0, -0.46), "color": Color(0.12, 0.12, 0.12), "glb_part": "Stock/folding"},
	},
	"stock_cheek": {
		"id": "stock_cheek", "name": "Cheek Rest Stock", "slot": "stock", "tier": 1,
		"desc": "Raised cheek rest for a steady cheek weld. Steadier aim, steadier shots.",
		"families": ["sniper", "rifle", "lmg"],
		"recoil_mult": 0.88, "spread_add": -0.003, "weight_add": 0.03,
		"part": {"socket": "Socket_Stock", "mesh": "box", "size": Vector3(0.07, 0.14, 0.28), "offset": Vector3(0, 0.02, -0.46), "color": Color(0.16, 0.12, 0.08), "glb_part": "Stock/cheek"},
	},
	# --- MUZZLE ------------------------------------------------
	"muzzle_none": {
		"id": "muzzle_none", "name": "No Muzzle Device", "slot": "muzzle", "tier": 0,
		"desc": "Bare muzzle. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Muzzle", "mesh": "none", "glb_part": ""},
	},
	"muzzle_flash_hider": {
		"id": "muzzle_flash_hider", "name": "Flash Hider", "slot": "muzzle", "tier": 1,
		"desc": "Hides the muzzle flash so enemies cannot spot the shot. No recoil help.",
		"families": ["rifle", "pistol", "smg", "sniper", "lmg"],
		"muzzle_mult": 0.3, "loud_mult": 0.95, "weight_add": 0.01,
		"part": {"socket": "Socket_Muzzle", "mesh": "box", "size": Vector3(0.05, 0.05, 0.10), "offset": Vector3(0, 0.0, 0.58), "color": Color(0.10, 0.10, 0.10), "glb_part": "Muzzle/flash_hider"},
	},
	"muzzle_brake": {
		"id": "muzzle_brake", "name": "Muzzle Brake", "slot": "muzzle", "tier": 1,
		"desc": "Vents gas sideways to fight muzzle climb. Louder shot.",
		"families": ["rifle", "shotgun", "smg", "sniper", "lmg"],
		"recoil_mult": 0.82, "loud_mult": 1.15, "weight_add": 0.02,
		"part": {"socket": "Socket_Muzzle", "mesh": "box", "size": Vector3(0.07, 0.06, 0.09), "offset": Vector3(0, 0.0, 0.58), "color": Color(0.18, 0.18, 0.18), "glb_part": "Muzzle/brake"},
	},
	# --- REAR GRIP ---------------------------------------------
	"rear_grip_standard": {
		"id": "rear_grip_standard", "name": "Standard Rear Grip", "slot": "rear_grip", "tier": 0,
		"desc": "Factory grip. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_RearGrip", "mesh": "none", "glb_part": ""},
	},
	"rear_grip_stippled": {
		"id": "rear_grip_stippled", "name": "Stippled Grip Tape", "slot": "rear_grip", "tier": 1,
		"desc": "Textured tape for a surer hold. Faster handling, a little less kick.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"recoil_mult": 0.95, "fr_mult": 0.97, "spread_add": -0.001, "weight_add": 0.01,
		"part": {"socket": "Socket_RearGrip", "mesh": "box", "size": Vector3(0.05, 0.09, 0.08), "offset": Vector3(0, -0.10, -0.10), "color": Color(0.09, 0.09, 0.09), "glb_part": "RearGrip/stippled"},
	},
	# --- LASER -------------------------------------------------
	"laser_none": {
		"id": "laser_none", "name": "No Laser", "slot": "laser", "tier": 0,
		"desc": "No laser. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Laser", "mesh": "none", "glb_part": ""},
	},
	"laser_tactical": {
		"id": "laser_tactical", "name": "Tactical Laser", "slot": "laser", "tier": 1,
		"desc": "Visible beam that tightens hip-fire. Enemies can see the beam.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"spread_add": -0.006, "weight_add": 0.01,
		"part": {"socket": "Socket_Laser", "mesh": "box", "size": Vector3(0.03, 0.03, 0.09), "offset": Vector3(-0.06, 0.02, 0.15), "color": Color(0.10, 0.10, 0.10), "glb_part": "Laser/tactical"},
	},
	# --- AMMUNITION --------------------------------------------
	"ammo_standard": {
		"id": "ammo_standard", "name": "Standard Rounds", "slot": "ammunition", "tier": 0,
		"desc": "Factory rounds. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Ammo", "mesh": "none", "glb_part": ""},
	},
	"ammo_stopping": {
		"id": "ammo_stopping", "name": "Stopping Power Rounds", "slot": "ammunition", "tier": 1,
		"desc": "Heavier rounds that carry further. Kicks a little harder. (No damage change — spec §4.1: no attachment adds damage.)",
		"families": ["rifle", "pistol", "smg", "sniper", "lmg"],
		"range_mult": 1.05, "recoil_mult": 1.06, "weight_add": 0.01,
		"part": {"socket": "Socket_Ammo", "mesh": "none", "glb_part": ""},
	},
	"ammo_extended": {
		"id": "ammo_extended", "name": "Extended-Box Rounds", "slot": "ammunition", "tier": 1,
		"desc": "Longer feed, +25% magazine capacity. Reload takes 0.1 s longer.",
		"families": ["rifle", "smg", "lmg"],
		"mag_pct": 0.25, "reload_add": 0.10, "weight_add": 0.01,
		"part": {"socket": "Socket_Ammo", "mesh": "none", "glb_part": ""},
	},
	# --- PERK --------------------------------------------------
	"perk_none": {
		"id": "perk_none", "name": "No Perk", "slot": "perk", "tier": 0,
		"desc": "No perk. No change.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"part": {"socket": "Socket_Perk", "mesh": "none", "glb_part": ""},
	},
	"perk_sleight_of_hand": {
		"id": "perk_sleight_of_hand", "name": "Sleight of Hand", "slot": "perk", "tier": 1,
		"desc": "Practised hands: reload 0.3 s faster.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"reload_add": -0.30,
		"part": {"socket": "Socket_Perk", "mesh": "none", "glb_part": ""},
	},
	"perk_fmj": {
		"id": "perk_fmj", "name": "FMJ Rounds", "slot": "perk", "tier": 1,
		"desc": "Full-metal-jacket rounds punch further through cover. (Penetration itself is INT3b's ballistics table — this perk extends range; it does not change the penetration power number.)",
		"families": ["rifle", "smg", "sniper", "lmg"],
		"range_mult": 1.10, "recoil_mult": 1.03,
		"part": {"socket": "Socket_Perk", "mesh": "none", "glb_part": ""},
	},
	"perk_toughness": {
		"id": "perk_toughness", "name": "Toughness", "slot": "perk", "tier": 1,
		"desc": "Steadier under fire: less flinch, tighter spread.",
		"families": ["rifle", "pistol", "shotgun", "smg", "sniper", "lmg"],
		"spread_add": -0.002, "recoil_mult": 0.97,
		"part": {"socket": "Socket_Perk", "mesh": "none", "glb_part": ""},
	},
}

## Families the gunsmith does NOT customise, and why:
##   rocket  — its forge slots are tube / brace / tube-count, not
##             scope/barrel/grip/magazine/stock; customise it in
##             the forge (WeaponForge BARRELS_ROCKET /
##             STOCKS_ROCKET / MAGS_ROCKET). Mounting a scope on a
##             rocket tube is rejected.
##   grenade — throwable, not a firearm; its forge slots are fuse /
##             shell / charge / throw aid. No gunsmith slots apply.
const NO_GUNSMITH_FAMILIES: Array[String] = ["rocket", "grenade"]

## Default (empty) attachment per slot — what a slot holds when
## nothing is mounted.
const DEFAULTS: Dictionary = {
	"scope": "scope_none",
	"barrel": "barrel_standard",
	"muzzle": "muzzle_none",
	"grip": "grip_none",
	"magazine": "mag_standard",
	"stock": "stock_standard",
	"rear_grip": "rear_grip_standard",
	"laser": "laser_none",
	"ammunition": "ammo_standard",
	"perk": "perk_none",
}

## Stat-delta keys every attachment may carry. stats_for() returns
## only these keys (missing key = no change for that stat).
const DELTA_KEYS: Array[String] = [
	"zoom_mult", "ads_mult", "recoil_mult", "range_mult", "fr_mult",
	"spread_add", "reload_add", "mag_pct", "mag_add", "weight_add",
	"loud_mult", "muzzle_mult",
]


static func get_attachment(attachment_id: String) -> Dictionary:
	if ATTACHMENTS.has(attachment_id):
		return ATTACHMENTS[attachment_id]
	return {}


static func slot_of(attachment_id: String) -> String:
	var a: Dictionary = get_attachment(attachment_id)
	return String(a.get("slot", ""))


static func is_compatible(family: String, attachment_id: String) -> bool:
	var a: Dictionary = get_attachment(attachment_id)
	if a.is_empty():
		return false
	if NO_GUNSMITH_FAMILIES.has(family):
		return false
	var fams: Array = a.get("families", [])
	return fams.has(family)


static func attachments_for_slot(slot: String) -> Array:
	var out: Array = []
	for key in ATTACHMENTS.keys():
		if String(ATTACHMENTS[key]["slot"]) == slot:
			out.append(ATTACHMENTS[key])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("tier", 0)) < int(b.get("tier", 0)))
	return out


static func compatible_attachments(family: String, slot: String) -> Array:
	var out: Array = []
	for a in attachments_for_slot(slot):
		if is_compatible(family, String(a["id"])):
			out.append(a)
	return out


static func socket_for_slot(slot: String) -> String:
	return String(SOCKETS.get(slot, ""))


static func default_for_slot(slot: String) -> String:
	return String(DEFAULTS.get(slot, ""))


## Human-readable one-line summary of what an attachment changes,
## e.g. "Zoom x4.0  |  Range +20%  |  Reload +0.15s".
## Used by the UI; pure text, no scene-tree access.
static func delta_summary(attachment_id: String) -> String:
	var a: Dictionary = get_attachment(attachment_id)
	if a.is_empty():
		return ""
	var bits: Array[String] = []
	if a.has("zoom_mult"):
		bits.append("Zoom x%.1f" % float(a["zoom_mult"]))
	if a.has("recoil_mult"):
		bits.append("Recoil %s%d%%" % ["+" if float(a["recoil_mult"]) > 1.0 else "", int(round((float(a["recoil_mult"]) - 1.0) * 100.0))])
	if a.has("range_mult"):
		bits.append("Range %s%d%%" % ["+" if float(a["range_mult"]) > 1.0 else "", int(round((float(a["range_mult"]) - 1.0) * 100.0))])
	if a.has("fr_mult"):
		bits.append("Fire rate %s%d%%" % ["+" if float(a["fr_mult"]) < 1.0 else "", -int(round((float(a["fr_mult"]) - 1.0) * 100.0))])
	if a.has("spread_add"):
		bits.append("Spread %s%.3f" % ["+" if float(a["spread_add"]) > 0.0 else "", float(a["spread_add"])])
	if a.has("reload_add"):
		bits.append("Reload %s%.2fs" % ["+" if float(a["reload_add"]) > 0.0 else "", float(a["reload_add"])])
	if a.has("mag_pct"):
		bits.append("Mag %s%d%%" % ["+" if float(a["mag_pct"]) > 0.0 else "", int(round(float(a["mag_pct"]) * 100.0))])
	if a.has("mag_add"):
		bits.append("Mag %s%d" % ["+" if int(a["mag_add"]) > 0 else "", int(a["mag_add"])])
	if a.has("weight_add"):
		bits.append("Move %s%d%%" % ["+" if float(a["weight_add"]) < 0.0 else "", -int(round(float(a["weight_add"]) * 100.0))])
	if a.has("loud_mult"):
		bits.append("Loudness %s%d%%" % ["+" if float(a["loud_mult"]) > 1.0 else "", int(round((float(a["loud_mult"]) - 1.0) * 100.0))])
	if a.has("ads_mult"):
		bits.append("ADS %s%d%%" % ["+" if float(a["ads_mult"]) < 1.0 else "", -int(round((float(a["ads_mult"]) - 1.0) * 100.0))])
	if bits.is_empty():
		return "No stat change"
	return "  |  ".join(bits)


## ----------------------------------------------------------------
## Gunsmith API (AN2b) — the calls Gunsmith + WeaponsData +
## GunsmithUI make. Before this file had a catalogue and no
## callers; these functions are the wiring proof's other end.
## ----------------------------------------------------------------

## Every attachment that fits this weapon family, in slot order
## (SLOTS) then tier. `weapon_family` is a family id such as
## "sniper" / "rifle" — NOT a weapon dict (use
## list_attachments_for_variant for a forge variant dict).
static func list_attachments_for(weapon_family: String) -> Array:
	var out: Array = []
	if NO_GUNSMITH_FAMILIES.has(weapon_family):
		return out
	for slot in SLOTS:
		for a in compatible_attachments(weapon_family, slot):
			out.append(a)
	return out


## Same as list_attachments_for, but takes a forge variant dict
## (its "family" key) so callers holding a variant need no lookup.
static func list_attachments_for_variant(variant: Dictionary) -> Array:
	return list_attachments_for(String(variant.get("family", "")))


## The stat deltas of one attachment, as a plain dictionary of
## DELTA_KEYS only. Unknown id -> {}.
static func stats_for(attachment_id: String) -> Dictionary:
	var a: Dictionary = get_attachment(attachment_id)
	var out: Dictionary = {}
	for key in DELTA_KEYS:
		if a.has(key):
			out[key] = a[key]
	return out


## The gunsmith slots a family actually has. Rocket / grenade
## have none (see NO_GUNSMITH_FAMILIES); every other family has
## all ten.
static func slots_for_family(weapon_family: String) -> Array[String]:
	if NO_GUNSMITH_FAMILIES.has(weapon_family):
		return []
	return SLOTS.duplicate()


## Default (empty) loadout for a family: {slot: default_id}.
static func default_loadout(weapon_family: String) -> Dictionary:
	var out: Dictionary = {}
	for slot in slots_for_family(weapon_family):
		out[slot] = default_for_slot(slot)
	return out


## Validate one attach request. `weapon` is either a family id
## String ("sniper") or a Dictionary with a "family" key (a
## forge variant dict or a WeaponsData dict). Returns
## {"ok": bool, "reason": String, "family": String,
##  "slot": String, "attachment": String} — "reason" is "" on ok.
static func validate_slot(weapon: Variant, slot: String, attachment_id: String) -> Dictionary:
	var family: String = ""
	if weapon is String:
		family = String(weapon)
	elif weapon is Dictionary:
		family = String((weapon as Dictionary).get("family", ""))
	var res: Dictionary = {"ok": false, "reason": "", "family": family, "slot": slot, "attachment": attachment_id}
	if not SLOTS.has(slot):
		res["reason"] = "Unknown slot '%s'" % slot
		return res
	var a: Dictionary = get_attachment(attachment_id)
	if a.is_empty():
		res["reason"] = "Unknown attachment '%s'" % attachment_id
		return res
	if String(a.get("slot", "")) != slot:
		res["reason"] = "'%s' belongs to slot '%s', not '%s'" % [attachment_id, String(a.get("slot", "")), slot]
		return res
	if NO_GUNSMITH_FAMILIES.has(family):
		res["reason"] = "Family '%s' has no gunsmith slots" % family
		return res
	if not is_compatible(family, attachment_id):
		res["reason"] = "'%s' does not fit a %s" % [String(a.get("name", attachment_id)), family]
		return res
	res["ok"] = true
	return res


## Apply a whole loadout's deltas to a base weapon dict (a
## WeaponsData.WEAPONS entry or a WeaponForge variant dict) and
## return a NEW dict — the base is never mutated. Damage is
## NEVER changed (spec §4.1: no attachment adds damage).
## Extra keys on the result: "zoom" (aim zoom multiplier),
## "ads_mult" (ADS-time multiplier), "move_mult" (movement-speed
## multiplier, <1 = slower), "range_raw" (range before the
## 20..300 m clamp), "attachments" (the loadout, duplicated).
## Clamps match WeaponForge's formula (range 20..300, fire-rate
## interval 0.05..2.0, spread 0.001..0.09, mag 1..150, reload
## 0.8..4.0, kick 0..0.08, yaw 0..0.03).
static func apply_deltas(base: Dictionary, loadout: Dictionary) -> Dictionary:
	var w: Dictionary = base.duplicate()
	var zoom: float = 1.0
	var ads: float = 1.0
	var recoil: float = 1.0
	var range_m: float = 1.0
	var fr: float = 1.0
	var spread: float = 0.0
	var reload: float = 0.0
	var mag_pct: float = 0.0
	var mag_add: int = 0
	var weight: float = 0.0
	var loud: float = 1.0
	var muzzle: float = 1.0
	for slot in loadout.keys():
		var a: Dictionary = get_attachment(String(loadout[slot]))
		if a.is_empty():
			continue
		zoom *= float(a.get("zoom_mult", 1.0))
		ads *= float(a.get("ads_mult", 1.0))
		recoil *= float(a.get("recoil_mult", 1.0))
		range_m *= float(a.get("range_mult", 1.0))
		fr *= float(a.get("fr_mult", 1.0))
		spread += float(a.get("spread_add", 0.0))
		reload += float(a.get("reload_add", 0.0))
		mag_pct += float(a.get("mag_pct", 0.0))
		mag_add += int(a.get("mag_add", 0))
		weight += float(a.get("weight_add", 0.0))
		loud *= float(a.get("loud_mult", 1.0))
		muzzle *= float(a.get("muzzle_mult", 1.0))
	var range_raw: float = float(w.get("range", 120.0)) * range_m
	w["range_raw"] = range_raw
	w["range"] = clampf(range_raw, 20.0, 300.0)
	w["fire_rate"] = clampf(float(w.get("fire_rate", 0.12)) * fr, 0.05, 2.0)
	w["spread"] = clampf(float(w.get("spread", 0.015)) + spread, 0.001, 0.09)
	w["reload_time"] = clampf(float(w.get("reload_time", 1.8)) + reload, 0.8, 4.0)
	w["mag"] = clampi(int(round(float(w.get("mag", 30)) * (1.0 + mag_pct))) + mag_add, 1, 150)
	w["recoil_kick"] = clampf(float(w.get("recoil_kick", 0.016)) * recoil, 0.0, 0.08)
	w["recoil_yaw"] = clampf(float(w.get("recoil_yaw", 0.004)) * recoil, 0.0, 0.03)
	w["loud"] = float(w.get("loud", 0.9)) * loud
	w["muzzle_scale"] = float(w.get("muzzle_scale", 1.0)) * muzzle
	w["zoom"] = zoom
	w["ads_mult"] = ads
	w["move_mult"] = 1.0 - weight
	w["attachments"] = loadout.duplicate()
	return w


## Aim FOV (degrees) for a weapon + loadout. Unscoped aim is
## 50 deg (player.gd); a scope divides it by its zoom.
static func aim_fov_for(loadout: Dictionary) -> float:
	var zoom: float = 1.0
	for slot in loadout.keys():
		var a: Dictionary = get_attachment(String(loadout[slot]))
		if not a.is_empty():
			zoom *= float(a.get("zoom_mult", 1.0))
	return 50.0 / zoom


## ----------------------------------------------------------------
## 3D part meshes (AN2b) — procedural fallback until the models
## specialist ships parted .glb files with the SOCKETS names.
## ----------------------------------------------------------------

## Build the visible part mesh for one attachment, positioned at
## its part offset in weapon-local space. Returns null for
## "none"/default parts and for ammo/perk (no visible part).
static func build_part_mesh(attachment_id: String) -> MeshInstance3D:
	var a: Dictionary = get_attachment(attachment_id)
	if a.is_empty():
		return null
	var part: Dictionary = a.get("part", {})
	if String(part.get("mesh", "none")) == "none":
		return null
	var mi := MeshInstance3D.new()
	mi.name = "AttachPart_" + attachment_id
	var size: Vector3 = part.get("size", Vector3(0.05, 0.05, 0.1))
	match String(part.get("mesh", "box")):
		"cylinder":
			var cyl := CylinderMesh.new()
			cyl.top_radius = float(size.x)
			cyl.bottom_radius = float(size.x)
			cyl.height = float(size.y)
			mi.mesh = cyl
			# Cylinder axis is Y; lay it along the barrel (Z).
			mi.rotation.x = PI / 2.0
		_:
			var box := BoxMesh.new()
			box.size = size
			mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = part.get("color", Color(0.12, 0.12, 0.12))
	mat.roughness = 0.6
	mat.metallic = 0.4
	mi.material_override = mat
	mi.position = part.get("offset", PART_OFFSETS.get(String(a.get("slot", "")), Vector3.ZERO))
	return mi


## Mount one attachment's visible part on a weapon node. If the
## node has a child named SOCKETS[slot] the part is parented
## there at local origin; otherwise it is parented to the weapon
## node at the fallback PART_OFFSETS offset. Returns the created
## node, or null when the attachment has no visible part.
static func mount_part(gun_node: Node3D, attachment_id: String) -> MeshInstance3D:
	var mi: MeshInstance3D = build_part_mesh(attachment_id)
	if mi == null:
		return null
	var a: Dictionary = get_attachment(attachment_id)
	var slot: String = String(a.get("slot", ""))
	var socket: Node3D = gun_node.get_node_or_null(String(SOCKETS.get(slot, "")))
	if socket != null:
		socket.add_child(mi)
		mi.position = Vector3.ZERO
	else:
		gun_node.add_child(mi)
	return mi


## Remove every mounted part (children named "Attach_*") from a
## weapon node. Mounting a full loadout = unmount_parts() then
## mount_part() per slot. Uses free() (not queue_free()) so the
## node is gone the moment this returns — mount_parts() relies
## on that, and tests can count children immediately.
static func unmount_parts(gun_node: Node3D) -> void:
	for child in gun_node.get_children():
		if child is Node3D and String(child.name).begins_with("Attach_"):
			child.free()
	# Sockets (when they exist) hold the parts one level deeper.
	for child in gun_node.get_children():
		if child is Node3D and String(child.name).begins_with("Socket_"):
			for grand in child.get_children():
				if grand is Node3D and String(grand.name).begins_with("Attach_"):
					grand.free()
