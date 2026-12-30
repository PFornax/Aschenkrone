// Verwitterte Mauerziegel mit Höhenkarte (tools/mauerziegel.py). Die Textur liegt fest in der Welt, je Achse eine Lage.
// Auf der Hauptlage wird der Blickstrahl durch die Höhenkarte verfolgt (Parallax Occlusion),
// dadurch stehen die Ziegel vor den Fugen. Moos und große Schmutzflecken richten sich nach der Weltposition, damit die Kachel nicht auffällt.
shader_type spatial;
render_mode cull_back;

uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_orh : filter_linear_mipmap, repeat_enable; // Verschattung, Rauheit, Höhe, Halt für Moos
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 a_tint : source_color = vec4(1.0);
uniform float a_scale = 0.28;
uniform float roughness = 0.92;
uniform float depth = 0.055; // Meter zwischen Höhe 0 und 1 bei a_scale 0.28
uniform float moos = 1.0;
uniform float schmutz = 1.0;
// Nur für bewegte Objekte im Spiel: Projektion in Objekt-Koordinaten statt Welt-Koordinaten,
// damit die Textur beim Bewegen und Drehen mit dem Objekt geht. Im Editor bleibt sie aus.
uniform bool follow_object = false;

global uniform float gfx_relief; // Schritte des Blickstrahls, 0 = aus

const float FERN = 20.0; // ab hier ist das Relief nicht mehr zu sehen

varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
varying vec3 ln;
varying vec3 mc0;
varying vec3 mc1;
varying vec3 mc2;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	ln = NORMAL;
	mc0 = MODEL_MATRIX[0].xyz;
	mc1 = MODEL_MATRIX[1].xyz;
	mc2 = MODEL_MATRIX[2].xyz;
	// Objekt-Koordinaten in Metern: die Achsenlängen gleichen die Skalierung aus
	vec3 ls = max(vec3(length(mc0), length(mc1), length(mc2)), vec3(0.0001));
	lp = VERTEX * ls;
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
	vec3 g = normalize(follow_object ? ln : wn);
	vec3 pos = follow_object ? lp : wp;
	vec3 w = pow(abs(g), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec3 s = vec3(g.x < 0.0 ? -1.0 : 1.0, g.y < 0.0 ? -1.0 : 1.0, g.z < 0.0 ? -1.0 : 1.0);
	int haupt = w.y >= w.x && w.y >= w.z ? 1 : (w.x >= w.z ? 0 : 2);

	vec2 uv = lage(pos, haupt) * a_scale;
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	vec3 ray_w = wp - CAMERA_POSITION_WORLD;
	float dist = max(length(ray_w), 0.001);
	ray_w /= dist;
	vec3 ray = ray_w;
	if (follow_object) {
		ray = normalize(vec3(dot(ray_w, mc0), dot(ray_w, mc1), dot(ray_w, mc2)));
	}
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
	vec4 orh = vec4(0.0);
	for (int k = 0; k < 3; k++) {
		if (w[k] > 0.01) {
			vec2 u = k == haupt ? uv : lage(pos, k) * a_scale;
			vec2 ux = k == haupt ? gx : dFdx(lage(pos, k)) * a_scale;
			vec2 uy = k == haupt ? gy : dFdy(lage(pos, k)) * a_scale;
			a += textureGrad(a_tex, u, ux, uy).rgb * w[k];
			orh += textureGrad(a_orh, u, ux, uy) * w[k];
			nw += normale(textureGrad(a_nrm, u, ux, uy).rg, k, s) * w[k];
		}
	}
	// Schmutz: große, senkrecht verlaufene Schatten
	vec2 fl = lage(pos, haupt);
	vec2 zug = haupt == 1 ? vec2(1.0) : vec2(1.0, 0.35);
	float n1 = texture(noise_tex, fl * zug * 0.09 + vec2(0.37, 0.61)).r;
	float n2 = texture(noise_tex, fl * zug * 0.31 + vec2(0.13, 0.29)).r;
	float dreck = smoothstep(0.42, 0.72, n1 * 0.65 + n2 * 0.35) * schmutz;
	ALBEDO = a * a_tint.rgb * mix(vec3(1.0), vec3(0.45, 0.42, 0.36), dreck);
	// Moos: kleine Flecken, zuerst in Fugen und auf Vorsprüngen
	float m1 = texture(noise_tex, fl * 0.27 + vec2(0.71, 0.13)).r;
	float m2 = texture(noise_tex, fl * 1.3 + vec2(0.53, 0.07)).r;
	float ort = smoothstep(0.47, 0.66, m1 * 0.6 + m2 * 0.4) * moos;
	float mo = smoothstep(0.66, 0.84, ort * 0.72 + orh.a * 0.55) * step(0.01, ort);
	vec3 gruen = mix(vec3(0.026, 0.038, 0.011), vec3(0.074, 0.101, 0.028), clamp(m2 * 0.7 + dot(a, vec3(0.6)), 0.0, 1.0));
	ALBEDO = mix(ALBEDO, gruen * mix(vec3(1.0), a_tint.rgb * 1.2, 0.3), mo * 0.88);
	nw = mix(nw, g, mo * 0.35);
	AO = mix(1.0, orh.r, max(nah, 0.35));
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = clamp(max(roughness * orh.g * 1.1, mo), 0.05, 1.0);
	vec3 nn = nw + g * 0.001;
	if (follow_object) {
		nn = mat3(mc0, mc1, mc2) * nn;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
