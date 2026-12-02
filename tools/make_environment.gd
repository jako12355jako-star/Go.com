extends SceneTree
## F2 tool: build the shared cinematic Environment resource.
## Run: ~/godot/godot --headless --path . -s res://tools/make_environment.gd
## Output: res://assets/theme/desert_dusk_environment.tres
##
## Base = scripts/map.gd _build_environment() (same late-afternoon
## desert sky colours, same warm sun, ACES already there) PLUS the
## cinematic stack from research-reference/mega-ui-audio.md §6:
##   - ACES tonemap (already in map.gd) + adjustment grade
##     (contrast/saturation — the "Desert Dusk LUT" equivalent;
##     Godot 4 Environment has no LUT slot, this is the grade).
##   - Volumetric fog (Forward+ only; ignored on Mobile).
##   - Stronger glow bloom than map.gd's base 0.15.
##   - NO depth of field: Godot 4.7.2 has no dof_* Environment
##     properties (verified by tools/probe_env.gd); DoF comes from
##     Juicee's DoF screen effect instead (see the spec doc).
## WIRING (not this script — map.gd is INT2's file): in map.gd
## _build_environment(), replace `var env := Environment.new()`
## and the sky/property block with:
##   var env := load("res://assets/theme/desert_dusk_environment.tres") as Environment
## (the .tres carries its own Sky sub-resource with the same
## colours, so the whole sky+env block is replaced by the load).
## NOTE: scripts/cinematic.gd _apply_graphics() still runs after
## the map builds and re-tunes glow/exposure/fog/adjustment per
## quality tier — that is the quality scaler, working as designed
## on top of this base. It does NOT touch ACES, volumetric fog,
## DoF or the sky, so those survive.

func _init() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.48, 0.85)
	sky_mat.sky_horizon_color = Color(0.98, 0.72, 0.48)
	sky_mat.ground_bottom_color = Color(0.45, 0.36, 0.26)
	sky_mat.ground_horizon_color = Color(0.95, 0.7, 0.48)
	sky_mat.sun_angle_max = 30.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	# Fog: warm desert haze (same base as map.gd).
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.78, 0.6)
	env.fog_density = 0.0035
	env.fog_sun_scatter = 0.35
	env.fog_sky_affect = 0.5
	# Volumetric fog: light shafts / dust haze (Forward+ only).
	# (Property names verified by tools/probe_env.gd on 4.7.2:
	# there is no volumetric_fog_light_energy / sun_scatter.)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.95, 0.8, 0.6)
	env.volumetric_fog_emission_energy = 0.6
	env.volumetric_fog_sky_affect = 0.5
	# Cinematic grade: ACES + adjustment (the LUT equivalent).
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	env.adjustment_brightness = 1.0
	# Glow: sun + muzzle flashes bloom (stronger than map.gd 0.15).
	env.glow_enabled = true
	env.glow_bloom = 0.35
	env.glow_intensity = 0.9
	env.glow_strength = 1.2
	# NOTE: Godot 4.7.2 has NO depth_of_field properties on
	# Environment (verified by tools/probe_env.gd — no dof_* props
	# exist). DoF in this engine version comes from a post-process
	# shader instead: Juicee's DoF screen effect (see
	# docs/f2-hud-theme-spec.md §cinematic). The DoF block that was
	# here was removed for that reason — do not re-add
	# dof_blur_* properties, they error on assignment.

	var err: Error = ResourceSaver.save(env, "res://assets/theme/desert_dusk_environment.tres")
	if err == OK:
		print("ENV_SAVED res://assets/theme/desert_dusk_environment.tres")
	else:
		printerr("ENV_SAVE_FAILED err=", err)
	quit(1)
	quit(0)
