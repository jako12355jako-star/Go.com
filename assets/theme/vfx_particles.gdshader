shader_type particles;
// VFX Graph (Unity) -> Godot equivalent: shader-driven particle
// behaviour for GPUParticles3D (GPU sim, Forward+ — the direct
// VFX Graph analogue) and CPUParticles3D (CPU sim, the project's
// current mobile-safe path — ExplosionFx, Sfx dust, vehicle smoke).
//
// This is a PROCESS shader (per-particle simulation), not a second
// explosion system. Wiring (INT3 / the owner of those files):
// assign it as the process_material (ShaderMaterial) of the
// particles created in ExplosionFx.create_fx_particles() and
// Sfx.create_dust_particles() — one place, every caller (rockets,
// grenades, breakables, vehicle dust, muzzle smoke) inherits the
// behaviour. Do NOT duplicate ExplosionFx.
//
// Modes (tune the uniforms per call site):
//   flash  : size_start 0.6, size_end 0.1, drag 6.0, gravity 0,
//            color_start bright orange, color_end transparent,
//            lifetime ~0.25 s.
//   fire   : size_start 0.4, size_end 1.2, growth 1.5, drag 2.0,
//            gravity +1.5 (hot air rises), orange -> dark red.
//   smoke  : size_start 0.5, size_end 2.5, growth 1.2, drag 1.0,
//            gravity +0.6, dark grey -> transparent.
//   debris : size_start 0.25, size_end 0.25, growth 0, drag 0.2,
//            gravity -9.8, spin 6.0, solid colour, no fade to 0.

uniform float speed_min = 2.0;
uniform float speed_max = 6.0;
uniform float up_bias = 0.6;
uniform float gravity = -4.0;
uniform float drag = 1.5;
uniform float growth = 0.8;
uniform float spin = 0.0;
uniform vec4 color_start : source_color = vec4(1.0, 0.6, 0.15, 1.0);
uniform vec4 color_end : source_color = vec4(0.1, 0.1, 0.1, 0.0);

// Random helpers, taken from Godot's default particle process
// shader (docs: particle shader reference). Per-particle seed is
// hash(NUMBER + RANDOM_SEED); rand_from_seed advances the seed, so
// successive calls give different values. There is no built-in
// START_SEED in 4.7.2 — do not use it.
uint hash(uint x) {
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	x = ((x >> uint(16)) ^ x) * uint(73244475);
	x = (x >> uint(16)) ^ x;
	return x;
}

float rand_from_seed(inout uint seed) {
	int k;
	int s = int(seed);
	if (s == 0) {
		s = 305420679;
	}
	k = s / 127773;
	s = 16807 * (s - k * 127773) - 2836 * k;
	if (s < 0) {
		s += 2147483647;
	}
	seed = uint(s);
	return float(seed % uint(65536)) / 65535.0;
}

void start() {
	uint alt_seed = hash(NUMBER + uint(1) + RANDOM_SEED);
	// Random direction on a sphere, biased upward.
	float a = rand_from_seed(alt_seed) * TAU;
	float z = rand_from_seed(alt_seed) * 2.0 - 1.0;
	float r = sqrt(max(0.0, 1.0 - z * z));
	vec3 dir = vec3(r * cos(a), z + up_bias, r * sin(a));
	dir = normalize(dir);
	float speed = mix(speed_min, speed_max, rand_from_seed(alt_seed));
	VELOCITY = dir * speed;
	COLOR = color_start;
}

void process() {
	// Drag + gravity.
	VELOCITY -= VELOCITY * drag * DELTA;
	VELOCITY.y += gravity * DELTA;
	// Grow over the particle's life (smoke expands, fire billows).
	// (Shader language has no Transform3D.scaled()/rotated() — use
	// explicit matrices.)
	float s = 1.0 + growth * DELTA;
	TRANSFORM = TRANSFORM * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	// Spin (debris tumble) around the particle's local Z axis.
	if (spin != 0.0) {
		float ang = spin * DELTA;
		float c = cos(ang);
		float si = sin(ang);
		TRANSFORM = TRANSFORM * mat4(vec4(c, si, 0.0, 0.0), vec4(-si, c, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
	// Colour ramp over normalized lifetime (0 = birth, 1 = death).
	float t = clamp(LIFETIME, 0.0, 1.0);
	COLOR = mix(color_start, color_end, t);
}
