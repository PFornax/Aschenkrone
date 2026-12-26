shader_type spatial;
render_mode cull_disabled;
// Koerper zerfaellt von oben nach unten in Licht.
uniform float progress = 0.0;
uniform float base_y = 0.0;
uniform float top = 1.2;
varying vec3 w;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float h = clamp((w.y - base_y) / top, 0.0, 1.0);
	float n = hash(floor(w * 28.0)) * 0.55 + (1.0 - h) * 0.45;
	float d = n - progress * 1.25 + 0.12;
	if (d < 0.0) discard;
	float edge = 1.0 - smoothstep(0.0, 0.18, d);
	ALBEDO = vec3(0.16, 0.17, 0.2) + vec3(progress * 0.6);
	ROUGHNESS = 0.7;
	EMISSION = vec3(0.9, 0.95, 1.0) * (edge * 4.0 + progress * 0.7);
}
