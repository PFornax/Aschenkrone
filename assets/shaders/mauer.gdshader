// Mauerziegel mit Höhenkarte (tools/wandhoehe.py). Die Textur liegt fest in der Welt, je Achse eine Lage.
// Auf der Hauptlage wird der Blickstrahl durch die Höhenkarte verfolgt (Parallax Occlusion),
// dadurch stehen die Ziegel vor den Fugen. Ohne Relief sieht die Wand aus wie mit Standardmaterial.
shader_type spatial;
render_mode cull_back;

uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_orh : filter_linear_mipmap, repeat_enable; // Verschattung, Rauheit, Höhe
uniform vec4 a_tint : source_color = vec4(1.0);
uniform float a_scale = 0.28;
uniform float roughness = 0.92;
uniform float depth = 0.03; // Meter zwischen Fuge und Ziegel bei a_scale 0.28

global uniform float gfx_relief; // Schritte des Blickstrahls, 0 = aus

const float FERN = 20.0; // ab hier ist das Relief nicht mehr zu sehen

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
}

// Weltrichtung in Bildrichtung der Lage: 0 = x, 1 = y, 2 = z
vec2 lage(vec3 p, int k) {
	return k == 0 ? vec2(-p.z, -p.y) : (k == 1 ? p.xz : vec2(p.x, -p.y));
}

// Normale der Karte in Weltrichtungen
vec3 normale(vec2 rg, int k, vec3 s) {
	vec3 n = vec3(rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
	return k == 0 ? vec3(n.z * s.x, n.y, -n.x) : (k == 1 ? vec3(n.x, n.z * s.y, -n.y) : vec3(n.x, n.y, n.z * s.z));
}

void fragment() {
	vec3 g = normalize(wn);
	vec3 w = pow(abs(g), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec3 s = vec3(g.x < 0.0 ? -1.0 : 1.0, g.y < 0.0 ? -1.0 : 1.0, g.z < 0.0 ? -1.0 : 1.0);
	int haupt = w.y >= w.x && w.y >= w.z ? 1 : (w.x >= w.z ? 0 : 2);

	vec2 uv = lage(wp, haupt) * a_scale;
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	vec3 ray = wp - CAMERA_POSITION_WORLD;
	float dist = max(length(ray), 0.001);
	ray /= dist;
	float auf = -dot(ray, g);
	float nah = gfx_relief > 0.5 ? 1.0 - smoothstep(FERN * 0.5, FERN, dist) : 0.0;
	// steht die Kamera direkt an der Wand, wird das Relief flacher, sonst verzerrt es
	float tiefe = depth * 0.28 / a_scale * nah * smoothstep(-0.3, 1.2, dist);
	if (auf > 0.02 && tiefe > 0.0005) {
		// Weg entlang der Fläche bis zum Fugengrund; flache Blicke begrenzen, sonst verschmiert das Bild
		vec2 weg = lage(ray + g * auf, haupt) / max(auf, 0.22) * tiefe * a_scale;
		float n = ceil(gfx_relief * mix(1.0, 0.5, auf) * mix(1.0, 0.5, dist / FERN));
		float schritt = 1.0 / n;
		float t = 0.0;
		float unten = 1.0 - textureGrad(a_orh, uv, gx, gy).b;
		float vor = unten;
		for (float i = 0.0; i < n && t < unten; i += 1.0) {
			vor = unten - t;
			t += schritt;
			unten = 1.0 - textureGrad(a_orh, uv + weg * t, gx, gy).b;
		}
		// Schnittpunkt zwischen den letzten beiden Schritten
		float nach = t - unten;
		t -= schritt * clamp(nach / max(nach + vor, 0.0001), 0.0, 1.0);
		uv += weg * max(t, 0.0);
	}

	vec3 a = vec3(0.0);
	vec3 nw = vec3(0.0);
	vec3 orh = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		if (w[k] > 0.01) {
			vec2 u = k == haupt ? uv : lage(wp, k) * a_scale;
			vec2 ux = k == haupt ? gx : dFdx(lage(wp, k)) * a_scale;
			vec2 uy = k == haupt ? gy : dFdy(lage(wp, k)) * a_scale;
			a += textureGrad(a_tex, u, ux, uy).rgb * w[k];
			orh += textureGrad(a_orh, u, ux, uy).rgb * w[k];
			nw += normale(textureGrad(a_nrm, u, ux, uy).rg, k, s) * w[k];
		}
	}
	ALBEDO = a * a_tint.rgb;
	AO = mix(1.0, orh.r, nah);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = clamp(roughness * mix(1.0, orh.g * 1.1, nah), 0.05, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw + g * 0.001, 0.0)).xyz);
}
