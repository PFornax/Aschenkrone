// Himmel: derselbe Farbverlauf wie zuvor, darüber ziehende Wolken, Sterne, Sonnenhof, Wetterleuchten.
shader_type sky;

uniform vec4 sky_top_color : source_color = vec4(0.1, 0.1, 0.2, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(0.5, 0.3, 0.2, 1.0);
uniform vec4 ground_horizon_color : source_color = vec4(0.5, 0.3, 0.2, 1.0);
uniform vec4 ground_bottom_color : source_color = vec4(0.1, 0.07, 0.05, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int quality = 1;
uniform float cover = 0.5;
uniform vec4 cloud_light : source_color = vec4(0.9, 0.6, 0.4, 1.0);
uniform vec4 cloud_dark : source_color = vec4(0.1, 0.08, 0.12, 1.0);
uniform float stretch = 2.0;
uniform float drift = 0.0;
uniform float stars = 0.0;
uniform float flash = 0.0;

float fbm(vec2 p, int n) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < n; i++) {
		s += textureLod(noise_tex, p, 0.0).r * a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(0.31, 0.17);
		a *= 0.5;
	}
	return s / (1.0 - a * 2.0);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float y = clamp(EYEDIR.y, -1.0, 1.0);
	float ang = acos(y);
	float up = 1.0 - ang / (PI * 0.5);
	vec3 col = mix(sky_horizon_color.rgb, sky_top_color.rgb, clamp(1.0 - pow(max(1.0 - up, 0.0), 1.0 / 0.12), 0.0, 1.0));
	if (y < 0.0) {
		col = mix(ground_horizon_color.rgb, ground_bottom_color.rgb, clamp(1.0 - pow(max(1.0 + up, 0.0), 1.0 / 0.02), 0.0, 1.0));
	}
	float sun = 0.0;
	if (LIGHT0_ENABLED) {
		sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		if (quality > 0 && y > -0.02) {
			col += LIGHT0_COLOR * (pow(sun, 24.0) * 0.16 + pow(sun, 220.0) * 0.45);
		}
	}
	if (quality > 0 && y > 0.0) {
		float clear = 1.0 - smoothstep(0.2, 0.75, cover);
		if (stars > 0.0 && !AT_CUBEMAP_PASS) {
			vec3 g = EYEDIR * 220.0;
			vec3 cell = floor(g);
			float h = hash(cell);
			float d = length(fract(g) - 0.5);
			float tw = 0.75 + 0.25 * sin(drift * 900.0 + h * 60.0);
			col += vec3(0.8, 0.86, 1.0) * step(0.9965, h) * smoothstep(0.45, 0.05, d) * stars * (0.35 + clear) * smoothstep(0.02, 0.25, y) * tw;
		}
		if (cover > 0.01) {
			// auf eine flache Decke über dem Kopf abgebildet, am Horizont gestaucht
			vec2 uv = EYEDIR.xz / (y + 0.14);
			uv.x /= stretch;
			uv *= 0.16;
			int n = AT_CUBEMAP_PASS ? 3 : (quality > 1 ? 6 : 4);
			vec2 wind = vec2(drift, drift * 0.35);
			vec2 warp = vec2(fbm(uv * 0.7 + wind * 0.6, 3), fbm(uv * 0.7 + vec2(0.5, 0.3) - wind * 0.4, 3)) - 0.5;
			float d = fbm(uv + warp * 0.55 + wind, n);
			float edge = mix(0.74, 0.24, cover);
			float c = smoothstep(edge - 0.1, edge + 0.16, d);
			// Licht: zur Sonne hin dünner abgetastet, ergibt helle Ränder und dunkle Bäuche
			float lit = 0.5;
			if (quality > 1 && LIGHT0_ENABLED && !AT_CUBEMAP_PASS) {
				vec2 toward = normalize(LIGHT0_DIRECTION.xz + vec2(0.0001)) * 0.035;
				float d2 = fbm(uv + warp * 0.55 + wind + toward, 4);
				lit = clamp(0.5 + (d - d2) * 5.0, 0.0, 1.0);
			}
			float thick = smoothstep(edge, edge + 0.3, d);
			vec3 cc = mix(cloud_light.rgb, cloud_dark.rgb, clamp(thick * 0.85 + 0.2 - lit * 0.45, 0.0, 1.0));
			cc += cloud_light.rgb * pow(sun, 8.0) * (1.0 - thick) * 0.7;
			cc = mix(cc, sky_horizon_color.rgb, pow(1.0 - y, 8.0) * 0.55);
			float fade = smoothstep(0.0, 0.16, y);
			col = mix(col, cc, c * fade * 0.92);
			col += cloud_light.rgb * flash * (0.15 + c * fbm(uv * 0.5 + vec2(flash), 3) * 1.6) * fade;
		}
	}
	COLOR = col;
}
