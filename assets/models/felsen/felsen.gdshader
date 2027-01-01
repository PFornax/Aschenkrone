shader_type spatial;
// Felsen: Steinkörnung und Gras liegen als Kacheln in Weltkoordinaten auf. So sind sie bei jeder
// Skalierung gleich groß und laufen von Fels zu Fels durch. Aus den gebackenen Texturen kommen nur
// die groben Formen: Klüfte, Verschattung und Farbflecken gehören zum Netz und wachsen mit.
render_mode cull_back;

uniform sampler2D grob : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_maske : filter_linear_mipmap, repeat_enable;
uniform sampler2D gras_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stein_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stein_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Kantenlänge einer Kachel in Metern
uniform float stein_meter = 3.3;
uniform float gras_meter = 3.0;
uniform vec3 gras_ton = vec3(1.0);
uniform vec3 stein_ton = vec3(1.0);
// 1 = fertig verformtes Geländestück (vorstadt.gd): ohne Tangenten, COLOR.r = Trampelerde
uniform float gelaende = 0.0;
uniform sampler2D erde_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Durchschnittsfarbe des Steins in "grob" (linear), gibt felsen_gras.py aus
uniform vec3 grob_mittel = vec3(0.1);

varying vec3 welt;
varying flat float riesig; // 0 = Fels in üblicher Größe, 1 = zu Gelände gestreckt
varying vec3 welt_n;

void vertex() {
	riesig = max(gelaende, smoothstep(2.5, 8.0, length(MODEL_MATRIX[0].xyz)));
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 entpackt(vec2 t) {
	t = t * 2.0 - 1.0;
	return vec3(t, sqrt(max(1.0 - dot(t, t), 0.0)));
}

// Kachel von drei Seiten, damit auch gekippte Felsen nicht verzerren. Seiten ohne Anteil (b = 0)
// werden nicht gelesen: das sind auf fast jedem Bildpunkt zwei von dreien.
vec3 kachel(sampler2D t, vec3 p, vec3 b) {
	vec3 f = vec3(0.0);
	if (b.x > 0.0) {
		f += texture(t, vec2(p.z, -p.y)).rgb * b.x;
	}
	if (b.y > 0.0) {
		f += texture(t, p.xz).rgb * b.y;
	}
	if (b.z > 0.0) {
		f += texture(t, vec2(p.x, -p.y)).rgb * b.z;
	}
	return f;
}

// Neigung der Kachel als Vektor in der Welt
vec3 neigung(sampler2D t, vec3 p, vec3 b) {
	vec3 f = vec3(0.0);
	if (b.x > 0.0) {
		vec2 x = texture(t, vec2(p.z, -p.y)).xy * 2.0 - 1.0;
		f += vec3(0.0, x.y, x.x) * b.x;
	}
	if (b.y > 0.0) {
		vec2 y = texture(t, p.xz).xy * 2.0 - 1.0;
		f += vec3(y.x, 0.0, -y.y) * b.y;
	}
	if (b.z > 0.0) {
		vec2 z = texture(t, vec2(p.x, -p.y)).xy * 2.0 - 1.0;
		f += vec3(z.x, z.y, 0.0) * b.z;
	}
	return f;
}

void fragment() {
	vec3 o = texture(orm, UV).rgb;
	float m = texture(gras_maske, UV).r;
	vec3 n = normalize(welt_n);
	// stark gestreckt weicht die geglättete Normale von der Fläche ab, die Kachel liefe sonst in Streifen
	vec3 flaeche = normalize(cross(dFdx(welt), dFdy(welt)));
	n = normalize(mix(n, flaeche * sign(dot(flaeche, n) + 1e-5), riesig * 0.75));
	vec3 b = pow(abs(n), vec3(6.0));
	b /= b.x + b.y + b.z;
	// Seiten unter 2 % Anteil weich auslaufen lassen, damit kachel() sie überspringen kann
	b = max(b - 0.02, 0.0);
	b /= b.x + b.y + b.z;

	// große Flecken in der Welt, damit sich die Kachel nicht abzeichnet
	float fleck = texture(gras_farbe, welt.xz / 41.0).g + texture(gras_farbe, welt.zx / 17.0 + 0.37).g;
	float e = gelaende > 0.5 ? smoothstep(0.35, 0.7, COLOR.r + (fleck - 0.25) * 0.8) : 0.0;
	// an gestreckten Steilwänden wächst nichts
	float steil = mix(1.0, smoothstep(0.35, 0.6, n.y), riesig);

	const vec3 HELL = vec3(0.2126, 0.7152, 0.0722);
	vec3 p1 = welt / stein_meter;
	vec3 p2 = welt.zyx / (stein_meter * 0.37) + 0.31;
	vec3 p3 = welt / (stein_meter * 4.7) + 0.17;
	// Mitten im Gras ist vom Stein nichts zu sehen, auch nicht über die Körnung am Rand
	bool nur_gras = m > 0.95 && steil >= 1.0 && e <= 0.0;
	float korn = 0.3;
	if (!nur_gras) {
		// Stein: zwei Größen übereinander, damit sich die Kachel nicht abzeichnet
		korn = dot(kachel(stein_farbe, p1, b), HELL) * 0.55 + dot(kachel(stein_farbe, p2, b.zyx), HELL) * 0.45;
		if (riesig > 0.0) {
			// am Gelände zusätzlich grobe Bänke und Risse, dafür die weit gedehnte Backtextur zurücknehmen
			korn = mix(korn, korn * 0.6 + dot(kachel(stein_farbe, p3, b), HELL) * 0.4, riesig);
		}
	}
	// Grasrand entlang der Körnung ausfransen, damit er auch riesig gezogen nicht verschwimmt
	m = clamp((m - 0.5) * 4.0 + 0.5 + (0.3 - korn) * 2.0, 0.0, 1.0) * smoothstep(0.02, 0.2, m) * steil;
	float erdig = e * smoothstep(0.55, 0.8, n.y);
	m = max(m, erdig);

	vec3 stein = vec3(0.0);
	vec3 stein_n = NORMAL;
	if (m < 1.0) {
		stein = mix(vec3(0.026, 0.028, 0.032), vec3(0.158, 0.162, 0.167), smoothstep(0.16, 0.46, korn * 0.75 + 0.125));
		stein *= stein_ton * mix(clamp(texture(grob, UV).rgb / grob_mittel, 0.3, 2.4), vec3(1.0), riesig * 0.65);
		if (gelaende < 0.5) {
			stein_n = mat3(TANGENT, BINORMAL, NORMAL) * entpackt(mix(texture(normale, UV, 1.0).xy, vec2(0.5), riesig * 0.7));
		}
		vec3 fein = neigung(stein_normale, p1, b) + 0.6 * neigung(stein_normale, p2, b.zyx).zyx;
		if (riesig > 0.0) {
			fein += 1.3 * riesig * neigung(stein_normale, p3, b);
		}
		stein_n = normalize(stein_n + (VIEW_MATRIX * vec4(fein * 0.8, 0.0)).xyz);
	}

	vec3 g = vec3(0.0);
	vec3 gn = stein_n;
	if (m > 0.0) {
		vec3 p = welt / gras_meter;
		g = kachel(gras_farbe, p, b);
		gn = normalize((VIEW_MATRIX * vec4(n + neigung(gras_normale, p, b), 0.0)).xyz);
		g *= mix(0.8, 1.2, smoothstep(0.12, 0.34, fleck)) * mix(0.6, 1.0, o.r) * gras_ton;
		if (e > 0.0) {
			vec3 erde = kachel(erde_farbe, welt / 4.5, b) * vec3(0.5, 0.45, 0.4) * mix(0.7, 1.1, korn * 2.0);
			g = mix(g, erde, e);
		}
	}
	ALBEDO = mix(stein, g, m);
	NORMAL = normalize(mix(stein_n, gn, m));
	ROUGHNESS = mix(o.g, 0.92, m);
	METALLIC = 0.0;
	AO = o.r;
}
