// Brandstelle am Boden: verrußte Flaeche mit gluehenden Rissen, die langsam flackern.
// Liegt auf einer PlaneMesh (XZ); UV-Mitte = Mittelpunkt.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float glow = 2.6; // HDR-Verstaerkung fuer das Glimmen
uniform float fade = 1.0; // 0..1 Ausblendung
uniform float time_offset = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float t = TIME + time_offset;
	float edge = smoothstep(1.0, 0.68, r);
	// Zwei Rauschschichten: grobe Flecken und feine Risse
	float n1 = texture(noise_tex, p * 0.3 + vec2(time_offset * 0.7, 0.11)).r;
	float n2 = texture(noise_tex, p * 0.85 + vec2(0.23, t * 0.025)).r;
	float n = n1 * 0.6 + n2 * 0.4;
	// Verkohlte Flaeche, innen dichter als am Rand
	float soot = smoothstep(0.22, 0.62, n) * edge * (0.9 - 0.35 * r) * 0.82;
	// Gluehende Risse, die leicht flackern
	float flicker = 0.74 + 0.26 * sin(t * 2.9 + n * 11.0) * sin(t * 1.3 + r * 7.0);
	float hot = smoothstep(0.5, 0.76, n + 0.06 * sin(t * 2.2 + r * 8.0));
	float ember = hot * flicker * edge;
	vec3 soot_col = vec3(0.03, 0.02, 0.016);
	vec3 hot_col = tint.rgb * glow * (0.55 + 0.55 * smoothstep(0.68, 0.98, n));
	ALBEDO = mix(soot_col, hot_col, clamp(ember * 1.35, 0.0, 1.0));
	ALPHA = clamp(max(soot, ember * 1.25) * fade * tint.a, 0.0, 1.0);
}
