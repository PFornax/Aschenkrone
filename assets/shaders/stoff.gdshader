shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Umhang und Mantelschöße der Assassinenrüstung. Die Punkte kommen aus cloth_sim.gd, dazwischen
// legt der Shader eine glatte Fläche (Catmull-Rom), daraus entstehen auch die Normalen.
// UV2 = Lage im Gitter: x von Spalte zu Spalte, y von unten (0) nach oben (1).

uniform vec3 punkte[64];
uniform int spalten = 7;
uniform int zeilen = 7;
uniform sampler2D farbe : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normalen : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;

vec3 p(int z, int s) {
	return punkte[z * spalten + s];
}

// Punkt mit fortgesetztem Rand
vec3 q(int z, int s) {
	if (s < 0) {
		return 2.0 * p(z, 0) - p(z, 1);
	}
	if (s >= spalten) {
		return 2.0 * p(z, spalten - 1) - p(z, spalten - 2);
	}
	return p(z, s);
}

vec4 gew(float t) {
	float t2 = t * t;
	float t3 = t2 * t;
	return 0.5 * vec4(-t + 2.0 * t2 - t3, 2.0 - 5.0 * t2 + 3.0 * t3, t + 4.0 * t2 - 3.0 * t3, -t2 + t3);
}

vec4 abl(float t) {
	float t2 = t * t;
	return 0.5 * vec4(-1.0 + 4.0 * t - 3.0 * t2, -10.0 * t + 9.0 * t2, 1.0 + 8.0 * t - 9.0 * t2, -2.0 * t + 3.0 * t2);
}

vec3 reihe(int z, int s, vec4 g) {
	return q(z, s - 1) * g.x + q(z, s) * g.y + q(z, s + 1) * g.z + q(z, s + 2) * g.w;
}

vec3 reihe_rand(int z, int s, vec4 g) {
	if (z < 0) {
		return 2.0 * reihe(0, s, g) - reihe(1, s, g);
	}
	if (z >= zeilen) {
		return 2.0 * reihe(zeilen - 1, s, g) - reihe(zeilen - 2, s, g);
	}
	return reihe(z, s, g);
}

void vertex() {
	float x = clamp(UV2.x, 0.0, 1.0) * float(spalten - 1);
	float y = clamp(1.0 - UV2.y, 0.0, 1.0) * float(zeilen - 1);
	int s = min(int(x), spalten - 2);
	int z = min(int(y), zeilen - 2);
	vec4 gx = gew(x - float(s));
	vec4 dx = abl(x - float(s));
	vec4 gy = gew(y - float(z));
	vec4 dy = abl(y - float(z));
	vec3 a = reihe_rand(z - 1, s, gx);
	vec3 b = reihe_rand(z, s, gx);
	vec3 c = reihe_rand(z + 1, s, gx);
	vec3 d = reihe_rand(z + 2, s, gx);
	VERTEX = a * gy.x + b * gy.y + c * gy.z + d * gy.w;
	vec3 ab = a * dy.x + b * dy.y + c * dy.z + d * dy.w;
	vec3 quer = reihe_rand(z - 1, s, dx) * gy.x + reihe_rand(z, s, dx) * gy.y + reihe_rand(z + 1, s, dx) * gy.z + reihe_rand(z + 2, s, dx) * gy.w;
	vec3 t = normalize(quer + vec3(1e-6, 0.0, 0.0));
	vec3 n = cross(-ab, t);
	n = length(n) > 1e-6 ? normalize(n) : vec3(0.0, 0.0, 1.0);
	TANGENT = t;
	NORMAL = n;
	BINORMAL = cross(t, n);
}

void fragment() {
	vec4 f = texture(farbe, UV);
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = f.rgb;
	ALPHA = f.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	AO = o.r;
	ROUGHNESS = o.g;
	METALLIC = o.b;
	NORMAL_MAP = texture(normalen, UV).rgb;
}
