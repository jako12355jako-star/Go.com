extends RefCounted
class_name ParachuteDamage
## Puncturable parachutes — Desert Storm (Physics Specialist P4,
## Wave 2: Air, 2026-12-02).
##
## Pure state + maths (no scene, no tree): one instance per
## parachuting player, owned by player.gd. Shooting a deployed
## parachute punctures the canopy:
##   * faster fall  — terminal descent 4.5 -> 9.0 m/s (x2.0)
##   * steering loss — steer speed 5.0 -> 1.75 m/s (x0.35)
##   * hard landing — landing damage (speed - 4.5) * 4.0, so a
##     punctured landing at 9.0 m/s deals 18 damage
##   * 3 punctures = canopy destroyed -> freefall (no terminal
##     clamp; the player's normal fall-damage rule at
##     player.gd:964, `_fall_speed > 16.0`, then applies)
##
## The constants below are LOCKED to player.gd so the numbers the
## test measures are the numbers the game uses:
##   BASE_DESCENT 4.5 == player.gd:932 `maxf(velocity.y - 6.0 *
##     delta, -4.5)` (parachute terminal velocity)
##   BASE_STEER 5.0 == player.gd:934 `direction.x * 5.0` (steer)
##   LANDING_DAMAGE_PER_MS 4.0 == player.gd:967 `(_fall_speed -
##     16.0) * 4.0` (same damage-per-m/s slope as fall damage)
##   SAFE_LANDING_SPEED 4.5 == the unpunctured descent speed, so
##     a clean landing deals exactly 0.
##
## One hit = one puncture; a heavy hit (>= 50 damage: sniper 90,
## rocket 80) tears a second hole. A puncture is permanent for
## that drop — there is no in-air repair.
##
## WIRING (honest): this file is STANDALONE-TESTED
## (tests/test_air_bury.gd). It is NOT called by the game yet:
## player.gd (owner) must hold one instance and apply it — see
## docs/air-bury-interface.md §2 for the exact call sites
## (player.gd:643 deploy_parachute, :931-935 descent branch,
## :964 landing, :1624 _shoot hit branch). Until then, shooting a
## canopy does nothing in a match.

## Unpunctured terminal descent (m/s) — player.gd:932.
const BASE_DESCENT := 4.5
## Unpunctured steer speed (m/s) — player.gd:934.
const BASE_STEER := 5.0
## Punctured descent multiplier (9.0 m/s).
const PUNCTURE_DESCENT_MULT := 2.0
## Punctured steer multiplier (1.75 m/s).
const PUNCTURE_STEER_MULT := 0.35
## Punctures that destroy the canopy outright -> freefall.
const MAX_PUNCTURES := 3
## Damage that tears a second hole in one hit (sniper / rocket).
const HEAVY_HIT_DAMAGE := 50.0
## Landing is safe at or below this speed (m/s).
const SAFE_LANDING_SPEED := 4.5
## Landing damage per m/s above SAFE_LANDING_SPEED.
const LANDING_DAMAGE_PER_MS := 4.0

var punctures: int = 0


## Register one bullet / blast hit on the canopy. `damage` is the
## weapon damage that hit (rifle 25, sniper 90, rocket 80...).
## Returns the new state Dictionary (see state()).
func apply_hit(damage: float) -> Dictionary:
	if is_canopy_destroyed():
		return state()
	punctures += 1
	if damage >= HEAVY_HIT_DAMAGE:
		punctures += 1
	punctures = mini(punctures, MAX_PUNCTURES)
	return state()


func is_punctured() -> bool:
	return punctures > 0


func is_canopy_destroyed() -> bool:
	return punctures >= MAX_PUNCTURES


## Terminal descent speed for this canopy state (m/s).
## 4.5 clean, 9.0 punctured. Destroyed returns -1.0: the owner
## must NOT clamp the fall (freefall under gravity).
func descent_speed() -> float:
	if is_canopy_destroyed():
		return -1.0
	if is_punctured():
		return BASE_DESCENT * PUNCTURE_DESCENT_MULT
	return BASE_DESCENT


## Steering speed for this canopy state (m/s). 5.0 clean,
## 1.75 punctured, 0.0 destroyed (no canopy = no steering).
func steer_speed() -> float:
	if is_canopy_destroyed():
		return 0.0
	if is_punctured():
		return BASE_STEER * PUNCTURE_STEER_MULT
	return BASE_STEER


## Landing damage for a touchdown at `impact_speed` (m/s).
## 0 at/below 4.5 m/s, 18.0 at the punctured 9.0 m/s, and it
## keeps rising in freefall — the owner applies it on top of
## (not instead of) the normal fall-damage rule, because
## player.gd:964 only fires above 16.0 m/s and a punctured
## landing at 9.0 m/s would otherwise be free.
func landing_damage(impact_speed: float) -> float:
	return maxf(0.0, (impact_speed - SAFE_LANDING_SPEED) * LANDING_DAMAGE_PER_MS)


## Full state for tests / HUD / debugging.
func state() -> Dictionary:
	return {
		"punctures": punctures,
		"is_punctured": is_punctured(),
		"canopy_destroyed": is_canopy_destroyed(),
		"descent_speed": descent_speed(),
		"steer_speed": steer_speed(),
	}


## Reset for a new drop (new match / redeploy).
func reset() -> void:
	punctures = 0
