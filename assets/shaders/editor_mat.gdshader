// Material aus dem Level-Editor: eigene oder vorhandene Texturen, skalier- und drehbar,
// mit Normal-, Rauheits-, Metall-, Verschattungs- und Höhenkarte (Parallax Occlusion).
shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D height_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform int rough_channel = 0;
uniform int ao_channel = 0;
uniform int height_channel = 0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = 0.9;
uniform float metallic = 0.0;
uniform float normal_strength = 1.0;
uniform float height_scale = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform float uv_rotation = 0.0;
uniform bool triplanar = true;
// Nur für bewegte Objekte im Spiel: Projektion in Objekt-Koordinaten statt Welt-Koordinaten,
// damit die Textur beim Bewegen und Drehen mit dem Objekt geht. Im Editor bleibt sie aus.
uniform bool follow_object = false;

varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
varying vec3 ln;
varying vec3 mc0;
varying vec3 mc1;
varying vec3 mc2;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	ln = NORMAL;
	mc0 = MODEL_MATRIX[0].xyz;
	mc1 = MODEL_MATRIX[1].xyz;
	mc2 = MODEL_MATRIX[2].xyz;
	// Objekt-Koordinaten in Metern: die Achsenlängen gleichen die Skalierung aus
	vec3 ls = max(vec3(length(mc0), length(mc1), length(mc2)), vec3(0.0001));
	lp = VERTEX * ls;
}

mat2 rot() {
	float c = cos(uv_rotation);
	float s = sin(uv_rotation);
	return mat2(vec2(c, s), vec2(-s, c));
}

vec2 xf(vec2 uv) {
	return rot() * (uv * uv_scale) + uv_offset;
}

float pick(vec4 v, int c) {
	return c == 0 ? v.r : (c == 1 ? v.g : (c == 2 ? v.b : v.a));
}

// Blickstrahl im Kartenraum durch die Höhenkarte verfolgen
vec2 parallax(vec2 uv, vec3 view_t, vec2 gx, vec2 gy) {
	if (height_scale <= 0.0001) {
		return uv;
	}
	float nz = max(abs(view_t.z), 0.2);
	vec2 way = -view_t.xy / nz * height_scale;
	const int N = 24;
	float step_ = 1.0 / float(N);
	float t = 0.0;
	float below = 1.0 - pick(textureGrad(height_tex, uv, gx, gy), height_channel);
	float prev = below;
	for (int i = 0; i < N && t < below; i++) {
		prev = below - t;
		t += step_;
		below = 1.0 - pick(textureGrad(height_tex, uv + way * t, gx, gy), height_channel);
	}
	float after = t - below;
	t -= step_ * clamp(after / max(after + prev, 0.0001), 0.0, 1.0);
	return uv + way * max(t, 0.0);
}

void fragment() {
	vec3 alb = vec3(0.0);
	float rgh = 0.0;
	float met = 0.0;
	float ao = 0.0;
	if (triplanar) {
		vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);
		vec3 pos = follow_object ? lp : wp;
		vec3 g = follow_object ? normalize(ln) : normalize(wn);
		vec3 view = view_w;
		if (follow_object) {
			view = normalize(vec3(dot(view_w, mc0), dot(view_w, mc1), dot(view_w, mc2)));
		}
		vec3 w = pow(abs(g), vec3(6.0));
		w /= (w.x + w.y + w.z);
		vec3 nsum = vec3(0.0);
		for (int k = 0; k < 3; k++) {
			if (w[k] < 0.01) {
				continue;
			}
			float s = g[k] < 0.0 ? -1.0 : 1.0;
			vec3 t = k == 0 ? vec3(0.0, 0.0, -s) : (k == 1 ? vec3(1.0, 0.0, 0.0) : vec3(s, 0.0, 0.0));
			vec3 b = k == 1 ? vec3(0.0, 0.0, s) : vec3(0.0, -1.0, 0.0);
			vec3 n = k == 0 ? vec3(s, 0.0, 0.0) : (k == 1 ? vec3(0.0, s, 0.0) : vec3(0.0, 0.0, s));
			vec2 base = vec2(dot(pos, t), dot(pos, b));
			vec2 uv = xf(base);
			vec2 gx = dFdx(uv);
			vec2 gy = dFdy(uv);
			vec3 vt = vec3(rot() * (vec2(dot(view, t), dot(view, b)) * uv_scale), dot(view, n));
			uv = parallax(uv, vt, gx, gy);
			alb += textureGrad(albedo_tex, uv, gx, gy).rgb * w[k];
			rgh += pick(textureGrad(rough_tex, uv, gx, gy), rough_channel) * w[k];
			met += textureGrad(metal_tex, uv, gx, gy).r * w[k];
			ao += pick(textureGrad(ao_tex, uv, gx, gy), ao_channel) * w[k];
			vec2 nm = textureGrad(normal_tex, uv, gx, gy).rg * 2.0 - 1.0;
			nm = transpose(rot()) * nm * normal_strength;
			float nz = sqrt(max(0.0, 1.0 - dot(nm, nm)));
			nsum += (t * nm.x + b * nm.y + n * nz) * w[k];
		}
		vec3 nb = normalize(nsum);
		if (follow_object) {
			nb = normalize(mat3(mc0, mc1, mc2) * nb);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
	} else {
		vec2 uv = xf(UV);
		vec2 gx = dFdx(uv);
		vec2 gy = dFdy(uv);
		vec3 vt = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
		vt.xy = rot() * (vt.xy * uv_scale);
		uv = parallax(uv, vt, gx, gy);
		alb = textureGrad(albedo_tex, uv, gx, gy).rgb;
		rgh = pick(textureGrad(rough_tex, uv, gx, gy), rough_channel);
		met = textureGrad(metal_tex, uv, gx, gy).r;
		ao = pick(textureGrad(ao_tex, uv, gx, gy), ao_channel);
		NORMAL_MAP = textureGrad(normal_tex, uv, gx, gy).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	ALBEDO = alb * tint.rgb;
	ROUGHNESS = clamp(rgh * roughness, 0.02, 1.0);
	METALLIC = clamp(met * metallic, 0.0, 1.0);
	AO = ao;
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = emission * emission_energy;
}
