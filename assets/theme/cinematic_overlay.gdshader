shader_type canvas_item;
## Desert Storm — shared cinematic overlay (F2, theme asset).
##
## What this does (and does NOT do):
## - Vignette: darkens the frame corners (the cinematic look in
##   images 02/08/12). The world already gets a vignette from
##   scripts/cinematic.gd (_build_vignette, CanvasLayer 4) — this
##   shader is for the MENU (main.tscn), where no CinematicDirector
##   runs, and for the transient damage/kill flashes in
##   scripts/touch_controls.gd. It is NOT a second static vignette
##   over the world.
## - Film grain: animated hash noise (uses the built-in TIME).
## - Flash: a red edge flash (damage feedback, images 13/20) and a
##   gold edge flash (kill feedback). Both are transient uniforms
##   driven by tweens in touch_controls.gd.
## - This is a ColorRect shader: it can only ADD colour/alpha on
##   top of what is already drawn. It cannot colour-grade the
##   pixels beneath it — the warm grade lives in the Environment
##   resource (assets/theme/desert_dusk_environment.tres:
##   ACES tonemap + adjustment contrast/saturation), not here.

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.35;
uniform float grain_strength : hint_range(0.0, 1.0) = 0.05;
uniform float flash : hint_range(0.0, 1.0) = 0.0; // red damage edge
uniform float gold_flash : hint_range(0.0, 1.0) = 0.0; // gold kill edge

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	// Vignette: distance from centre, stretched to the frame.
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.25, 1.75));
	float vig = smoothstep(0.85, 0.42, d);
	float alpha = (1.0 - vig) * vignette_strength;

	// Animated film grain (subtle, mostly visible in the dark).
	float n = hash12(UV * vec2(1920.0, 1080.0) + fract(TIME) * 100.0);
	alpha += (n - 0.5) * grain_strength * 0.6;

	vec3 col = vec3(0.0); // vignette + grain are dark
	// Damage flash: red at the edges, clear in the middle.
	float edge = smoothstep(0.25, 0.75, d);
	col = mix(col, vec3(0.85, 0.08, 0.05), edge * flash);
	alpha = max(alpha, edge * flash * 0.85);
	// Kill flash: gold at the edges.
	col = mix(col, vec3(1.0, 0.78, 0.30), edge * gold_flash);
	alpha = max(alpha, edge * gold_flash * 0.55);

	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
