// Weicher Nebelvorhang vor dem Drachenkessel (ersetzt die harte helle Querplatte
// des Standard-Nebeltors). Ränder und Boden laufen aus, aufsteigende Schwaden
// bewegen sich langsam, die Mitte bleibt durchscheinend genug, um den Drachen zu zeigen.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 mist_col : source_color = vec4(0.62, 0.70, 0.84, 1.0);
uniform float density = 0.40;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += vnoise(p) * a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 uv = UV;
	// Ränder weich ausblenden, damit keine Rechteckkante sichtbar wird
	float ex = smoothstep(0.0, 0.20, uv.x) * smoothstep(1.0, 0.80, uv.x);
	float ey = smoothstep(0.0, 0.26, uv.y) * smoothstep(1.0, 0.70, uv.y);
	float edge = ex * ey;
	// Aufsteigende Schwaden
	vec2 p = vec2(uv.x * 5.2, uv.y * 2.2);
	float n = fbm(p + vec2(TIME * 0.05, TIME * 0.16));
	float n2 = fbm(p * 2.3 + vec2(3.7, 1.3) - vec2(TIME * 0.09, TIME * 0.10));
	float wisp = smoothstep(0.24, 0.80, n * 0.72 + n2 * 0.42);
	// unten dichter, oben duenner
	float low = mix(1.30, 0.62, smoothstep(0.0, 0.95, uv.y));
	ALBEDO = mist_col.rgb * (0.80 + 0.28 * n2);
	ALPHA = clamp(edge * density * low * (0.34 + 0.74 * wisp), 0.0, 0.86);
}
