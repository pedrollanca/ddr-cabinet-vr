shader_type spatial;

uniform bool round_face = true;
uniform vec2 perforations = vec2(42.0);
uniform float finish_value = 1.0;

void fragment() {
	vec2 grid = UV * perforations;
	float cell_coverage = max(length(dFdx(grid)), length(dFdy(grid)));
	float detail = 1.0 - smoothstep(0.24, 0.75, cell_coverage);
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	float radius = length(fract(grid) - vec2(0.5));
	float antialias = min(fwidth(radius), 0.22);
	float metal_mask = smoothstep(0.30 - antialias, 0.37 + antialias, radius);
	float rim = (1.0 - smoothstep(0.33, 0.48, radius)) * detail;
	metal_mask = mix(0.57, metal_mask, detail);
	if (round_face && length(UV - vec2(0.5)) > 0.5) {
		discard;
	}
	ALBEDO = mix(vec3(0.008, 0.010, 0.014), vec3(0.13, 0.15, 0.18) + rim * 0.08, metal_mask) * finish_value;
	METALLIC = 0.53 * metal_mask;
	ROUGHNESS = 0.62;
}
