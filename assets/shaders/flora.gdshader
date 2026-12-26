// Blattkarten aus dem Flora-Atlas: Wind, Schnee/Frost, Durchleuchten.
// Eckfarbe: r = Beweglichkeit, g = Helligkeit, b = Schneeanteil
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 tip : source_color = vec4(1.0);
uniform vec4 snow_col : source_color = vec4(0.82, 0.87, 0.96, 1.0);
uniform float snow_amt = 0.0;
uniform float wind = 0.07;
uniform float through = 0.25;
uniform float glow = 0.0;

varying float v_sway;
varying float v_br;
varying float v_snow;

void vertex() {
	v_sway = COLOR.r;
	v_br = COLOR.g;
	v_snow = COLOR.b;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.5 + wp.x * 0.31 + wp.z * 0.23) + 0.45 * sin(TIME * 3.3 + wp.x * 1.4 + wp.z * 1.1);
	float gust = 0.7 + 0.5 * sin(TIME * 0.45 + wp.x * 0.05 - wp.z * 0.04);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(s, -abs(s) * 0.12, s * 0.45) * wind * gust * COLOR.r);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	vec2 px = UV * vec2(textureSize(atlas, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = t.a * (1.0 + lod * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = t.rgb * mix(tint.rgb, tip.rgb, clamp(v_sway, 0.0, 1.0)) * v_br;
	float lum = dot(t.rgb, vec3(0.33));
	float sn = clamp(v_snow * snow_amt * (0.3 + 1.0 * smoothstep(0.12, 0.34, lum)), 0.0, 1.0);
	ALBEDO = mix(c, snow_col.rgb, sn);
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * through;
	EMISSION = ALBEDO * glow;
	// eigene Normalen behalten, auch auf der Rückseite
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
