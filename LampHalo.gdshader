shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float distance_to_edge = pow(pow(p.x, 3.5) + pow(p.y, 3.5), 1.0 / 3.5);
	float soft_edge = 1.0 - smoothstep(0.18, 1.0, distance_to_edge);
	ALBEDO = tint.rgb;
	ALPHA = 0.28 * soft_edge * soft_edge;
}
