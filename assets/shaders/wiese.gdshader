shader_type spatial;
// Wiesenboden der Testgegend: dieselbe Graskachel wie oben auf dem Fels (assets/models/felsen),
// in Weltkoordinaten, damit Boden und Felsdecken nahtlos zusammenpassen. An Steilhängen Erde.

uniform sampler2D gras_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gras_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D erde_farbe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D erde_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 gruen : source_color = vec3(0.8, 0.9, 0.68);

varying vec3 welt;
varying vec3 welt_n;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(welt_n);
	vec2 p = welt.xz / 3.0;
	vec3 g = texture(gras_farbe, p).rgb;
	float fleck = texture(gras_farbe, welt.xz / 41.0).g + texture(gras_farbe, welt.zx / 17.0 + 0.37).g;
	g *= mix(0.8, 1.25, smoothstep(0.12, 0.34, fleck)) * gruen;
	vec3 e = texture(erde_farbe, welt.xz * 0.22).rgb * vec3(0.5, 0.45, 0.38);
	float steil = smoothstep(0.86, 0.7, n.y + (fleck - 0.23) * 0.2);
	vec2 tg = texture(gras_normale, p).xy * 2.0 - 1.0;
	vec2 te = texture(erde_normale, welt.xz * 0.22).xy * 2.0 - 1.0;
	vec2 t = mix(tg, te, steil);
	vec3 nn = normalize(n + vec3(t.x, 0.0, -t.y) * 0.8);
	ALBEDO = mix(g, e, steil);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = 0.93;
}
