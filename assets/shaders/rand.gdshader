shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
// Leuchtender Umriss, damit eine dunkle Gestalt vor Effekten lesbar bleibt.
uniform vec3 col : source_color = vec3(1.0, 0.75, 0.3);
uniform float strength = 1.6;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = col * strength * f;
}
