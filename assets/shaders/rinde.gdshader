// Holz, Rinde, Fels mit Belag (Moos, Schnee, Asche) auf nach oben zeigenden Flächen.
shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 top_col : source_color = vec4(1.0);
uniform float top_amt = 0.0;
uniform float top_level = 0.45;
uniform float roughness = 0.9;
uniform float nstr = 1.0;

varying vec3 wn;
varying vec3 wp;
varying float v_br;

void vertex() {
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_br = COLOR.g;
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tint.rgb * v_br;
	float n = texture(noise_tex, wp.xz * 0.19 + wp.y * 0.11).r;
	float m = smoothstep(top_level, top_level + 0.28, wn.y * 0.75 + n * 0.85 - 0.18) * top_amt;
	vec3 top = top_col.rgb * (0.75 + 0.5 * texture(noise_tex, wp.xz * 0.9).r);
	ALBEDO = mix(c, top, m);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = nstr * (1.0 - m * 0.7);
	ROUGHNESS = mix(roughness, 0.95, m);
}
