// Prozeduraler Bodenring (Trefferwarnung, Schockwelle, Runenring) fuer Aschenkrone.
// Wird auf einer liegenden PlaneMesh (XZ) benutzt; UV-Mitte = Mittelpunkt.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float style = 0.0; // 0 = Warnkreis mit Fuellung, 1 = Schockwelle, 2 = Runenring
uniform float fill = 0.0; // 0..1 Fuellstand fuer style 0
uniform float fade = 1.0; // 0..1 Ausblendung fuer style 1/2
uniform float glow = 2.2; // HDR-Verstaerkung (Spiegelung/Glow)
uniform float ring_r = 0.88; // Radius des Rings im 0..1-Raster
uniform float ring_w = 0.022; // Linienbreite im 0..1-Raster
uniform float spin = 0.0; // zusaetzliche Drehung
uniform float time_offset = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

const float PI2 = 6.28318530718;

float band(float x, float c, float w) {
	return smoothstep(w, 0.0, abs(x - c));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = TIME + time_offset;
	float n1 = texture(noise_tex, p * 0.45 + vec2(time_offset * 1.3, 0.2)).r;
	float n2 = texture(noise_tex, p * 1.6 + vec2(0.4, t * 0.06)).r;
	float edge = smoothstep(1.0, 0.9, r);
	float a = 0.0;
	float a_ang = ang / PI2;
	if (style < 0.5) {
		// Warnkreis: gefuellter Kreis, Randlinie, rotierende Kerben, Wellen im Inneren
		float R = ring_r;
		float rim_line = band(r, R, ring_w);
		float rim_glow = exp(-pow((r - R) / 0.085, 2.0)) * 0.5;
		float seg = fract(a_ang * 34.0 + spin + t * 0.03);
		float dash = smoothstep(0.5, 0.62, seg) * smoothstep(1.0, 0.9, seg);
		float dash_line = band(r, R + 0.062, 0.02) * dash;
		float dash_soft = band(r, R + 0.062, 0.055) * dash * 0.35;
		float f = clamp(fill, 0.0, 1.0);
		float fr = f * (R - 0.03);
		float inside = smoothstep(fr, fr - 0.05, r);
		float wave = 0.86 + 0.16 * sin(r * 24.0 - t * 5.0);
		float fill_a = inside * (0.1 + 0.3 * smoothstep(0.0, max(fr, 0.001), r)) * (0.75 + 0.4 * n1) * wave;
		float lead = exp(-pow((r - fr) / 0.035, 2.0)) * step(0.005, f) * (1.0 - smoothstep(0.96, 1.0, f)) * 0.85;
		float pulse = 0.85 + 0.15 * sin(t * 9.0);
		float core = smoothstep(0.16, 0.0, r) * (0.75 + 0.5 * n2) * 0.3;
		a = rim_line * pulse + rim_glow * pulse + dash_line * 0.8 + dash_soft + fill_a + lead + core;
		a *= edge;
	} else if (style < 1.5) {
		// Schockwelle: scharfe Front mit Glow und Schweif nach innen
		float R = ring_r;
		float nl = 0.72 + 0.5 * n2;
		float front = band(r, R, ring_w * 1.3) * 0.95;
		float glow_f = exp(-pow((r - R) / 0.1, 2.0)) * 0.55;
		float trail = pow(clamp(r / R, 0.0, 1.0), 5.0) * (1.0 - smoothstep(R - 0.02, R + 0.01, r)) * (0.3 + 0.35 * n1);
		float inner = band(r, R * 0.7, 0.012) * 0.35 * nl;
		a = (front + glow_f) * nl + trail + inner;
		a *= edge * fade;
	} else {
		// Runenring: langsam drehende Doppellinie mit Kerben und Glyphen
		float R = ring_r;
		float rot = spin + t * 0.02;
		float n = 0.8 + 0.35 * n1;
		float l1 = band(r, R, ring_w);
		float g1 = exp(-pow((r - R) / 0.05, 2.0)) * 0.3;
		float l2 = band(r, R - 0.06, ring_w * 0.7) * 0.55;
		float ticks = fract(a_ang * 48.0 + rot * 4.0);
		float tk = smoothstep(0.34, 0.42, ticks) * smoothstep(1.0, 0.86, ticks);
		float l3 = band(r, R - 0.03, 0.016) * tk * 0.5;
		float glyphs = fract(a_ang * 12.0 - rot * 2.0);
		float gl = smoothstep(0.58, 0.66, glyphs) * smoothstep(1.0, 0.92, glyphs);
		float idx = floor(a_ang * 12.0 - rot * 2.0);
		float pulse = 0.82 + 0.18 * sin(t * 1.4 + ang * 2.0);
		float l4 = band(r, R - 0.115, 0.014) * gl * (0.3 + 0.3 * sin(idx * 7.0 + t * 0.8)) * 0.6;
		a = (l1 + g1 + l2 + l3 + l4) * n * pulse;
		a *= edge * fade;
	}
	ALBEDO = tint.rgb * glow;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}
