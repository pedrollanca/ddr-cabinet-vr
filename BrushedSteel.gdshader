shader_type spatial;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// Long, narrow variations run in the direction of the brushed finish.
	vec2 brush = UV * vec2(12.0, 360.0);
	float detail = 1.0 - smoothstep(0.4, 1.25, fwidth(brush.y));
	float fibers = mix(0.5, grain(floor(brush)), detail);
	float broad = 0.5 + 0.5 * sin(UV.y * 112.0 + UV.x * 1.8);
	float variation = 0.83 + 0.075 * fibers + 0.05 * broad;
	ALBEDO = vec3(0.52, 0.55, 0.58) * variation;
	METALLIC = 0.61;
	ROUGHNESS = 0.47 + 0.09 * fibers;
	SPECULAR = 0.50;
	EMISSION = vec3(0.014, 0.016, 0.020) * variation;
}
