shader_type spatial;
// Felsen: Stein aus der gebackenen Textur (wächst beim Skalieren mit), Gras als Kachel in
// Weltkoordinaten. So sind die Halme bei jeder Größe gleich groß und laufen von Fels zu Fels durch.
render_mode cull_back;

uniform sampler2D farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_maske : filter_linear_mipmap, repeat_enable;
uniform sampler2D gras_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Kantenlänge einer Graskachel in Metern
uniform float gras_meter = 3.0;

varying vec3 welt;
varying vec3 welt_n;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 entpackt(vec2 t) {
	t = t * 2.0 - 1.0;
	return vec3(t, sqrt(max(1.0 - dot(t, t), 0.0)));
}

void fragment() {
	vec3 o = texture(orm, UV).rgb;
	float m = texture(gras_maske, UV).r;
	vec3 stein_n = entpackt(texture(normale, UV).xy);
	stein_n = normalize(mat3(TANGENT, BINORMAL, NORMAL) * stein_n);

	// drei Projektionen, damit auch gekippte Felsen keine verzerrte Wiese bekommen
	vec3 n = normalize(welt_n);
	vec3 b = pow(abs(n), vec3(6.0));
	b /= b.x + b.y + b.z;
	vec3 p = welt / gras_meter;
	vec3 g = texture(gras_farbe, p.zy).rgb * b.x + texture(gras_farbe, p.xz).rgb * b.y + texture(gras_farbe, p.xy).rgb * b.z;
	vec2 tx = texture(gras_normale, p.zy).xy * 2.0 - 1.0;
	vec2 ty = texture(gras_normale, p.xz).xy * 2.0 - 1.0;
	vec2 tz = texture(gras_normale, p.xy).xy * 2.0 - 1.0;
	vec3 gn = n + vec3(0.0, -tx.y, tx.x) * b.x + vec3(ty.x, 0.0, -ty.y) * b.y + vec3(tz.x, -tz.y, 0.0) * b.z;
	gn = normalize((VIEW_MATRIX * vec4(gn, 0.0)).xyz);
	// große Flecken in der Welt, damit sich die Kachel nicht abzeichnet
	float fleck = texture(gras_farbe, welt.xz / 41.0).g + texture(gras_farbe, welt.zx / 17.0 + 0.37).g;
	g *= mix(0.8, 1.2, smoothstep(0.12, 0.34, fleck)) * mix(0.6, 1.0, o.r);

	ALBEDO = mix(texture(farbe, UV).rgb, g, m);
	NORMAL = normalize(mix(stein_n, gn, m));
	ROUGHNESS = mix(o.g, 0.92, m);
	METALLIC = 0.0;
	AO = o.r;
}
