extends Node
class_name DynamicResolution
## Dynamic resolution scaling (PERF1, 2026-12-02).
##
## Monitors FPS and steps the viewport's 3D resolution scale
## down when the frame rate stays below target, and back up
## when it stays above target. R6 §5.4: "reduce resolution
## scale automatically if frame time exceeds budget for 5 s"
## (the GTA VI dynamic-resolution idea, simpler: steps
## 1.0 -> 0.85 -> 0.7 -> 0.6).
##
## ANTI-OSCILLATION (the whole point of this file):
##   * A step down needs FPS below target for DOWN_HOLD seconds
##     continuously (default 5 s); a step up needs FPS at/above
##     target for UP_HOLD seconds (default 10 s).
##   * After ANY step, a COOLDOWN (default 3 s) blocks the next
##     step, and the below/above timers reset — so one bad
##     second can never cause two steps, and flip-flopping
##     FPS cannot ping-pong the scale.
##   * Only ONE step per evaluation, never a jump to min/max.
##   * The scale NEVER leaves the tier's [min, max] bounds
##     (PerfBudget.DR_MIN/MAX_SCALE); MAX equals the static
##     scaling_3d_scale settings.gd applies for the tier, so
##     this node never fights the tier system — it only scales
##     DOWN from the tier's static value and back up to it.
##   * This node touches ONLY scaling_3d_scale. It never
##     changes scaling_3d_mode, MSAA, TAA or shadows (INT4's).
##
## WIRING (not done here — this file only defines the node;
## see docs/performance-budget.md §6 for the exact call site):
## world.gd _ready, AFTER settings apply: create, setup(tier),
## add_child. The node then drives get_viewport() itself.
##
## HEADLESS HONESTY: in a headless run Engine FPS reads ~1,
## so the Node would step straight down — that is expected,
## not a bug, and it is why the step logic lives in the pure
## Decider class below, which tests/perf_test.gd drives with
## SIMULATED fps values. Real-phone FPS behaviour is UNTESTED
## until the user runs it on the Redmi 13C.

## Seconds of sustained below-target FPS before stepping down.
const DOWN_HOLD := 5.0
## Seconds of sustained at/above-target FPS before stepping up.
const UP_HOLD := 10.0
## Seconds after a step during which no further step is taken.
const COOLDOWN := 3.0
## FPS margin: "below target" means fps < target - MARGIN, so
## hovering 1-2 fps under target does not trigger a step down.
const MARGIN := 2.0
## EMA smoothing factor for the FPS reading (per second).
const SMOOTHING := 2.0

## Pure step logic — no viewport, no Engine reads, fully
## testable with simulated FPS. The Node below is a thin
## wrapper that feeds it real FPS and applies its output.
class Decider:
	var steps: Array[float] = [1.0, 0.85, 0.7, 0.6]
	var target_fps: float = 60.0
	var index: int = 0
	var _below_time: float = 0.0
	var _above_time: float = 0.0
	var _since_change: float = 0.0

	func _init(p_steps: Array[float], p_target_fps: float) -> void:
		steps = p_steps.duplicate()
		target_fps = p_target_fps
		index = 0

	func current_scale() -> float:
		return steps[index]

	## Feed one frame's FPS and elapsed time; returns the scale
	## that should be applied now. Steps at most once per call.
	func feed(fps: float, delta: float) -> float:
		_since_change += delta
		if fps < target_fps - MARGIN:
			_below_time += delta
			_above_time = 0.0
			if _below_time >= DOWN_HOLD and _since_change >= COOLDOWN and index < steps.size() - 1:
				index += 1
				_below_time = 0.0
				_above_time = 0.0
				_since_change = 0.0
		elif fps >= target_fps:
			_above_time += delta
			_below_time = 0.0
			if _above_time >= UP_HOLD and _since_change >= COOLDOWN and index > 0:
				index -= 1
				_below_time = 0.0
				_above_time = 0.0
				_since_change = 0.0
		else:
			# Inside the margin band (target - MARGIN .. target):
			# neither timer advances — hovering near target
			# must not step in either direction.
			_below_time = 0.0
			_above_time = 0.0
		return steps[index]

	## Steps between min and max (inclusive), from min to max.
	static func steps_between(min_scale: float, max_scale: float) -> Array[float]:
		if max_scale <= min_scale:
			return [max_scale]
		var out: Array[float] = [max_scale]
		var mid: float = (max_scale + min_scale) * 0.5
		# Four steps when the range allows, else three.
		if max_scale - min_scale >= 0.3:
			out.append(max_scale - (max_scale - min_scale) * 0.33)
			out.append(max_scale - (max_scale - min_scale) * 0.66)
		else:
			out.append(mid)
		out.append(min_scale)
		# De-duplicate (rounding) and keep descending order.
		var clean: Array[float] = []
		for s in out:
			var r: float = roundf(s * 100.0) / 100.0
			if clean.is_empty() or not is_equal_approx(clean[clean.size() - 1], r):
				clean.append(r)
		return clean


var _decider: Decider = null
var _tier: String = "Medium"
var _smoothed_fps: float = 0.0
var _active: bool = false


## Configure for a tier. Reads the tier's target FPS from
## settings.gd and the DR scale bounds from PerfBudget.
## Call before add_child (or right after — _ready applies it).
func setup(tier: String) -> void:
	_tier = tier
	var s := SettingsManager.new()
	s.quality = tier
	var steps: Array[float] = Decider.steps_between(PerfBudget.dr_min_scale(tier), PerfBudget.dr_max_scale(tier))
	_decider = Decider.new(steps, float(s.target_fps()))
	_smoothed_fps = float(s.target_fps())
	_active = true


func _ready() -> void:
	if _decider == null:
		# No setup() call: fall back to the saved tier.
		var s: SettingsManager = SettingsManager.load_settings()
		setup(s.quality)
	_apply_scale(_decider.current_scale())


func _process(delta: float) -> void:
	if not _active or _decider == null:
		return
	var raw_fps: float = Engine.get_frames_per_second()
	if raw_fps <= 0.0:
		return
	if _smoothed_fps <= 0.0:
		_smoothed_fps = raw_fps
	else:
		_smoothed_fps = lerpf(_smoothed_fps, raw_fps, clampf(SMOOTHING * delta, 0.0, 1.0))
	var scale: float = _decider.feed(_smoothed_fps, delta)
	_apply_scale(scale)


func _apply_scale(scale: float) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	if not is_equal_approx(vp.scaling_3d_scale, scale):
		vp.scaling_3d_scale = scale


## Current scale / tier / smoothed FPS (for the HUD overlay
## and for tests that drive the Node in a real scene).
func get_scale() -> float:
	return _decider.current_scale() if _decider != null else 1.0


func get_tier() -> String:
	return _tier


func get_smoothed_fps() -> float:
	return _smoothed_fps
