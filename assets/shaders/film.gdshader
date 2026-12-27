// Vignette und feines Filmkorn, sehr zurückhaltend.
shader_type canvas_item;

void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.38, 0.82, length(d * vec2(1.0, 0.85))) * 0.5;
	float g = fract(sin(dot(FRAGCOORD.xy + fract(TIME * 7.0) * 113.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	float a = v + abs(g) * 0.035;
	COLOR = vec4(vec3(g > 0.0 ? 1.0 : 0.0) * (abs(g) * 0.035 / max(a, 0.001)), a);
}
