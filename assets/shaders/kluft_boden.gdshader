// Boden der Schattenkluft-Arena nach der Blender-Vorlage (landscape.py: ground_material):
// Aschedecke ueber zerborstenen Schollen, feine dunkle Fugen und die animierten
// Schattenadern (glow_intensity / glow_radius). Weltraum-Voronoi, damit Bodenplatte
// und Felsboden der Kulisse nahtlos ineinander uebergehen.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float glow_intensity = 2.0;
uniform float glow_radius = 18.0;
uniform vec3 glow_center = vec3(-0.5, 0.0, 178.6);
uniform vec4 ash_bright : source_color = vec4(0.235, 0.25, 0.262, 1.0);
uniform vec4 ash_mid : source_color = vec4(0.105, 0.118, 0.130, 1.0);
uniform vec4 crust_lo : source_color = vec4(0.026, 0.031, 0.036, 1.0);
uniform vec4 crust_hi : source_color = vec4(0.150, 0.170, 0.186, 1.0);
uniform vec4 crack_col : source_color = vec4(0.010, 0.012, 0.016, 1.0);
uniform vec4 glow_col : source_color = vec4(0.55, 0.68, 0.86, 1.0);
uniform float still_glow = 0.55;

varying vec3 wpos;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 h22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Wert in etwa -1..1, weiches Rauschen
float snoise(vec2 p) {
	return vnoise(p) * 2.0 - 1.0;
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += vnoise(p) * a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return s;
}

// Vektorrauschen, sanft (etwa -1..1 je Achse); fuer die Verzerrung der Zellkanten
vec2 snoise2(vec2 p) {
	float nx = snoise(p) * 0.65 + snoise(p * 2.03 + vec2(7.7, 3.1)) * 0.35;
	float ny = snoise(p + vec2(41.2, 17.9)) * 0.65 + snoise(p * 2.03 + vec2(5.3, 29.4)) * 0.35;
	return vec2(nx, ny);
}

// x = Abstand zur Zellkante (Zellmitte-Abstand, 0..~0.5), y = Zellton (0..1)
vec2 voronoi(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	float ed = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = h22(n + g);
			vec2 r = g + o - f;
			vec2 dr = r - mr;
			if (dot(dr, dr) > 0.00001) {
				ed = min(ed, dot(0.5 * (mr + r), normalize(dr)));
			}
		}
	}
	return vec2(ed, h21(n + mg));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;

	// ---- Schollen: leicht verworfene Zellkanten (Verzerrung wie im Blender-Shader,
	//      aber in Meter umgerechnet, damit die Fugen klar und nicht marmoriert bleiben)
	vec2 wv = snoise2(p * 0.55) * 0.55;
	vec2 pw = p + wv;
	vec2 big = voronoi(pw * 0.24);
	vec2 small = voronoi(pw * 1.05);
	float tone = fract(sin(dot(floor(pw * 1.05), vec2(12.9898, 78.233))) * 43758.5453);
	// Zellton aus dem Voronoi-Ergebnis der kleinen Schollen (stabiler als Hash auf floor)
	vec2 small2 = voronoi(pw * 1.05 + 0.37);
	tone = small2.y;
	float pat = fbm(p * 0.085 + vec2(3.0, 8.0));
	float grit = vnoise(p * 3.1) * 0.62 + vnoise(p * 11.3 + vec2(3.7, 8.2)) * 0.38;

	// Asche deckt die Schollen teilweise zu
	float ash = smoothstep(0.44, 0.60, pat + (grit - 0.5) * 0.45);
	float fv = grit * 0.75 + tone * 0.35;
	vec3 crust = mix(crust_lo.rgb, crust_hi.rgb, smoothstep(0.30, 0.80, fv));
	vec3 sand = mix(ash_mid.rgb, ash_bright.rgb, smoothstep(0.32, 0.68, grit));
	vec3 col = mix(crust, sand, ash * 0.82);

	// feine Fugen (schmal, in Zelleneinheiten)
	float cs = (1.0 - smoothstep(0.0, 0.030, small.x)) * (1.0 - ash * 0.8);
	float cb = 1.0 - smoothstep(0.0, 0.028, big.x);
	float cr = max(cs * 0.45, cb * 0.80);
	col = mix(col, crack_col.rgb, cr);

	// Kiesel in der Asche
	vec2 peb = voronoi(p * 4.6);
	float pe = (1.0 - smoothstep(0.12, 0.36, peb.x)) * step(0.62, peb.y) * 0.55;
	col = mix(col, mix(crust_lo.rgb, ash_bright.rgb * 0.85, peb.y), pe);

	// ruhiger Geisterschein in einzelnen grossen Spalten (schmal, entlang der groben Fugen)
	float seam = 1.0 - smoothstep(0.0, 0.14, big.x);
	float gm = smoothstep(0.50, 0.66, snoise(p * 0.11 + vec2(4.0, 9.0)) * 0.5 + 0.5);
	float still = gm * seam * still_glow;

	// ---- animierte Schattenadern
	vec2 fw = snoise2(p * 1.1) * 0.30;
	vec2 vo = voronoi((p + fw) * 0.55);
	float edge = vo.x;
	float d = distance(p, glow_center.xz);
	float fall = (1.0 - smoothstep(-5.0, 0.5, d - glow_radius)) * step(0.02, glow_radius);
	float inten = max(glow_intensity, 0.0);
	float flick = 0.93 + 0.07 * sin(TIME * 1.7 + p.x * 0.21 + p.y * 0.16);
	float core = 1.0 - smoothstep(0.012, 0.060, edge);
	float halo = smoothstep(0.030, 0.070, edge) * (1.0 - smoothstep(0.070, 0.135, edge));
	// Fugen dunkeln zuerst nach (wie im Blender-Shader), dann gluht der Kern auf
	float core_k = clamp(core * fall * inten * 0.40, 0.0, 1.0);
	col = mix(col, vec3(0.004, 0.005, 0.007), core_k);

	float em_core = core * fall * clamp(inten * 0.085, 0.0, 1.2) * flick;
	float em_halo = halo * fall * clamp(inten * 0.030, 0.0, 0.6) * flick;
	vec3 em = glow_col.rgb * (em_core + em_halo);
	em += glow_col.rgb * still * (1.0 - 0.6 * core_k);

	// feine Koernung, damit die Flaeche nicht plastikglatt wirkt
	col *= 0.90 + 0.20 * vnoise(p * 17.0);

	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = 0.93;
	SPECULAR = 0.16;
	METALLIC = 0.0;
}
