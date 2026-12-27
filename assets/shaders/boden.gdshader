// Boden je Biom: Grundtextur, fleckig mit einer zweiten Schicht (Asche, Moos, Schnee) überlagert.
shader_type spatial;
render_mode cull_back;

uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D b_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 a_tint : source_color = vec4(1.0);
uniform vec4 b_tint : source_color = vec4(1.0);
uniform vec4 c_tint : source_color = vec4(1.0);
uniform float a_scale = 0.2;
uniform float b_scale = 0.17;
uniform float cover = 0.45;
uniform float soft = 0.12;
uniform float roughness = 0.92;
uniform float nstr = 1.0;
uniform float wet = 0.0;

global uniform float gfx_wet;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 w = pow(abs(wn), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec3 a = texture(a_tex, wp.xz * a_scale).rgb * w.y + texture(a_tex, wp.xy * a_scale).rgb * w.z + texture(a_tex, wp.zy * a_scale).rgb * w.x;
	// große und kleine Flecken
	float n1 = texture(noise_tex, wp.xz * 0.023).r;
	float n2 = texture(noise_tex, wp.xz * 0.11 + vec2(0.37, 0.61)).r;
	float n = n1 * 0.62 + n2 * 0.38 + (dot(a, vec3(0.33)) - 0.25) * -0.35;
	float m = smoothstep(1.0 - cover - soft, 1.0 - cover + soft, n) * smoothstep(0.4, 0.9, wn.y);
	vec3 b = texture(b_tex, wp.xz * b_scale).rgb * b_tint.rgb;
	vec3 base = a * mix(a_tint.rgb, c_tint.rgb, smoothstep(0.35, 0.65, texture(noise_tex, wp.xz * 0.041 + vec2(0.71, 0.13)).r));
	ALBEDO = mix(base, b, m);
	NORMAL_MAP = texture(a_nrm, wp.xz * a_scale).rgb;
	NORMAL_MAP_DEPTH = nstr * (1.0 - m * 0.6);
	ROUGHNESS = roughness;
	// Nässe: dunkler, glänzender Stein, in Mulden stehende Pfützen
	float nass = wet * gfx_wet * smoothstep(0.6, 0.95, wn.y);
	if (nass > 0.0) {
		float low = 1.0 - dot(a, vec3(0.33));
		float pool = smoothstep(0.56, 0.68, texture(noise_tex, wp.xz * 0.063 + vec2(0.19, 0.83)).r + (low - 0.75) * 0.25);
		ALBEDO *= mix(1.0, mix(0.82, 0.5, pool), nass);
		ROUGHNESS = mix(roughness, mix(0.28, 0.04, pool), nass);
		NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), pool * nass);
		SPECULAR = mix(0.5, 0.62, nass);
	}
}
