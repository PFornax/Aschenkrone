// Bodenziegel: Farbe, Normalen und Höhenkarte aus tools/blender/bodenziegel.py.
// Auf begehbaren Flächen wird der Blickstrahl durch die Höhenkarte verfolgt (Parallax Occlusion),
// dadurch liegen die Fugen sichtbar tiefer. Darüber die zweite Schicht je Biom wie in boden.gdshader.
shader_type spatial;
render_mode cull_back;

uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_orh : filter_linear_mipmap, repeat_enable; // Verschattung, Rauheit, Höhe
uniform sampler2D b_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 a_tint : source_color = vec4(1.0);
uniform vec4 b_tint : source_color = vec4(1.0);
uniform vec4 c_tint : source_color = vec4(1.0);
uniform float a_scale = 0.2;
uniform float b_scale = 0.17;
uniform float cover = 0.0;
uniform float soft = 0.12;
uniform float roughness = 0.92;
uniform float nstr = 1.0;
uniform float wet = 0.0;
uniform float depth = 0.07; // Meter zwischen Höhe 0 und 1 bei a_scale 0.2

global uniform float gfx_wet;
global uniform float gfx_relief; // Schritte des Blickstrahls, 0 = aus

const float FERN = 22.0; // ab hier ist das Relief nicht mehr zu sehen

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 normale(vec2 xy) {
	vec3 n = vec3(xy * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
	n.xy *= nstr;
	return n;
}

void fragment() {
	vec3 w = pow(abs(wn), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec2 uv = wp.xz * a_scale;
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);

	vec3 ray = wp - CAMERA_POSITION_WORLD;
	float dist = length(ray);
	ray /= dist;
	float tiefe = depth * 0.2 / a_scale * (1.0 - smoothstep(FERN * 0.5, FERN, dist));
	if (gfx_relief > 0.5 && wn.y > 0.9 && ray.y < -0.02 && tiefe > 0.0005) {
		// flache Blicke begrenzen, sonst verschmiert das Bild
		vec2 weg = ray.xz / max(-ray.y, 0.22) * tiefe * a_scale;
		float n = ceil(gfx_relief * mix(1.0, 0.5, -ray.y) * mix(1.0, 0.5, dist / FERN));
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

	vec3 a = textureGrad(a_tex, uv, gx, gy).rgb;
	vec3 orh = textureGrad(a_orh, uv, gx, gy).rgb;
	vec3 na = normale(textureGrad(a_nrm, uv, gx, gy).rg);
	// Die Karte liegt fest in der Welt, daher die Normale direkt in Weltrichtungen
	vec3 nw = vec3(na.x, na.z * sign(wn.y), -na.y);
	if (w.y < 0.99) {
		vec2 uz = wp.xy * a_scale;
		vec2 ux = wp.zy * a_scale;
		vec3 nz = normale(texture(a_nrm, uz).rg);
		vec3 nx = normale(texture(a_nrm, ux).rg);
		a = a * w.y + texture(a_tex, uz).rgb * w.z + texture(a_tex, ux).rgb * w.x;
		orh = orh * w.y + texture(a_orh, uz).rgb * w.z + texture(a_orh, ux).rgb * w.x;
		nw = nw * w.y + vec3(nz.x, -nz.y, nz.z * sign(wn.z)) * w.z + vec3(nx.z * sign(wn.x), -nx.y, nx.x) * w.x;
	}

	float m = 0.0;
	vec3 base = a * mix(a_tint.rgb, c_tint.rgb, smoothstep(0.35, 0.65, texture(noise_tex, wp.xz * 0.041 + vec2(0.71, 0.13)).r));
	if (cover > 0.0) {
		// große und kleine Flecken
		float n1 = texture(noise_tex, wp.xz * 0.023).r;
		float n2 = texture(noise_tex, wp.xz * 0.11 + vec2(0.37, 0.61)).r;
		float n = n1 * 0.62 + n2 * 0.38 + (dot(a, vec3(0.33)) - 0.25) * -0.35;
		m = smoothstep(1.0 - cover - soft, 1.0 - cover + soft, n) * smoothstep(0.4, 0.9, wn.y);
		base = mix(base, texture(b_tex, wp.xz * b_scale).rgb * b_tint.rgb, m);
	}
	ALBEDO = base;
	AO = mix(orh.r, 1.0, m * 0.5);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = clamp(roughness * mix(orh.g * 1.2, 1.0, m), 0.05, 1.0);
	nw = normalize(mix(nw, wn, m * 0.5));
	// Nässe: dunkler, glänzender Stein, das Wasser steht zuerst in den Fugen
	float nass = wet * gfx_wet * smoothstep(0.6, 0.95, wn.y);
	if (nass > 0.0) {
		float pool = smoothstep(0.56, 0.68, texture(noise_tex, wp.xz * 0.063 + vec2(0.19, 0.83)).r + (0.75 - orh.b) * 0.25);
		ALBEDO *= mix(1.0, mix(0.82, 0.5, pool), nass);
		ROUGHNESS = mix(ROUGHNESS, mix(0.28, 0.04, pool), nass);
		nw = normalize(mix(nw, wn, pool * nass));
		SPECULAR = mix(0.5, 0.62, nass);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
