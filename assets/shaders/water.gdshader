// Wasser: Tiefenfarbe, zwei wandernde Normalen in Fließrichtung, Schaum und weiches Ufer.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D wave_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 shallow : source_color = vec4(0.12, 0.2, 0.2, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.06, 0.08, 1.0);
uniform vec4 foam : source_color = vec4(0.7, 0.72, 0.7, 1.0);
uniform vec4 sky : source_color = vec4(0.35, 0.2, 0.15, 1.0);
uniform vec2 flow = vec2(0.0, 0.35);
uniform float depth_range = 0.6;
uniform float foam_width = 0.09;
uniform float waves = 0.55;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(TIME * 1.3 + wp.x * 1.7 + wp.z * 0.9) + sin(TIME * 0.9 - wp.z * 1.3)) * 0.006;
}

void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	float below = max(0.0, wp.y - (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).y);
	vec2 uv = wp.xz;
	vec3 n1 = texture(wave_nrm, uv * 0.16 - flow * TIME * 0.16).rgb;
	vec3 n2 = texture(wave_nrm, uv * 0.43 - flow.yx * vec2(-0.3, 0.3) * TIME * 0.2 - flow * TIME * 0.5).rgb;
	NORMAL_MAP = normalize((n1 + n2) - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = waves;
	float k = clamp(below / depth_range, 0.0, 1.0);
	float nz = texture(noise_tex, uv * 0.55 - flow * TIME * 0.45).r;
	float nz2 = texture(noise_tex, uv * 0.21 + flow * TIME * 0.11).r;
	float shore = 1.0 - smoothstep(0.0, foam_width, below);
	float f = smoothstep(0.55, 0.8, shore * 0.75 + nz * 0.55);
	// Schaumfäden in der Strömung
	f = max(f, smoothstep(0.74, 0.86, nz * 0.6 + nz2 * 0.45) * 0.3 * step(0.01, length(flow)));
	vec3 col = mix(shallow.rgb, deep.rgb, k);
	ALBEDO = mix(col, foam.rgb, f);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);
	EMISSION = (sky.rgb * fres * (0.5 + 0.6 * n2.x) + sky.rgb * smoothstep(0.55, 0.75, n1.x * 0.5 + n2.y * 0.5) * 0.12) * (1.0 - f);
	ROUGHNESS = mix(0.07, 0.8, f);
	METALLIC = 0.15;
	SPECULAR = 0.6;
	ALPHA = clamp(below * 14.0, 0.0, 1.0) * clamp(mix(0.5, 0.94, k) + fres * 0.4 + f, 0.0, 1.0);
}
