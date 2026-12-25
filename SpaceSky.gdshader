shader_type sky;

float hash_cell(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float stars(vec3 direction, float scale, float threshold) {
	vec3 p = direction * scale;
	float n = hash_cell(floor(p));
	vec3 center = vec3(0.28 + n * 0.36, 0.66 - n * 0.32, 0.31 + n * 0.38);
	float core = 1.0 - smoothstep(0.03, 0.21, length(fract(p) - center));
	return smoothstep(threshold, 1.0, n) * core;
}

vec3 galaxy(vec3 direction, vec3 center, vec3 tint, float size) {
	vec3 axis = normalize(cross(vec3(0.0, 1.0, 0.0), center));
	vec3 up = cross(center, axis);
	vec2 p = vec2(dot(direction, axis), dot(direction, up) * 2.7) / size;
	float r = length(p);
	float arm = 0.5 + 0.5 * cos(2.0 * atan(p.y, p.x) - 12.0 * r);
	float falloff = exp(-r * 4.1) * (0.48 + arm * 0.52);
	return tint * falloff * smoothstep(0.35, 0.96, dot(direction, center));
}

vec3 planet(vec3 background, vec3 direction, vec3 center, float size, vec3 tint, bool rings) {
	vec3 axis = normalize(cross(vec3(0.0, 1.0, 0.0), center));
	vec3 up = cross(center, axis);
	vec2 p = vec2(dot(direction, axis), dot(direction, up)) / size;
	if (dot(direction, center) <= 0.0) {
		return background;
	}
	vec2 slant = vec2(p.x + p.y * 0.24, p.y - p.x * 0.24);
	float ring_radius = length(slant * vec2(1.0, 3.3));
	float ring_mask = smoothstep(1.21, 1.31, ring_radius) * (1.0 - smoothstep(2.04, 2.20, ring_radius));
	vec3 ring_color = vec3(0.49, 0.34, 0.20) * (0.61 + 0.26 * sin(ring_radius * 38.0));
	float rr = dot(p, p);
	if (rings && (rr >= 1.0 || slant.y < 0.0)) {
		background = mix(background, ring_color, ring_mask);
	}
	if (rr < 1.0) {
		vec3 normal = vec3(p, sqrt(1.0 - rr));
		float daylight = max(0.0, dot(normal, normalize(vec3(-0.68, 0.55, 0.68))));
		float bands = 0.80 + 0.16 * sin(p.y * 22.0 + sin(p.x * 7.0) * 0.8);
		vec3 surface = tint * bands * (0.08 + 0.88 * daylight);
		surface += tint * pow(rr, 5.0) * daylight * 0.16;
		float edge = 1.0 - smoothstep(0.966, 1.0, rr);
		background = mix(background, surface, edge);
		if (rings && slant.y < 0.0) {
			background = mix(background, ring_color, ring_mask);
		}
	}
	return background;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 night = vec3(0.004, 0.007, 0.021);
	float band = exp(-abs(dot(d, normalize(vec3(0.42, 0.80, 0.32)))) * 10.0);
	night += vec3(0.037, 0.020, 0.055) * band * (0.64 + 0.31 * sin(d.x * 12.0 + d.z * 8.0));
	night += galaxy(d, normalize(vec3(-0.69, 0.54, -0.71)), vec3(0.65, 0.32, 0.57), 0.48);
	night += galaxy(d, normalize(vec3(0.76, -0.13, 0.60)), vec3(0.25, 0.42, 0.69), 0.37);
	night += galaxy(d, normalize(vec3(0.17, 0.86, 0.29)), vec3(0.59, 0.46, 0.32), 0.25);
	night += vec3(0.53, 0.70, 1.0) * stars(d, 95.0, 0.84) * 0.62;
	night += vec3(1.0, 0.81, 0.65) * stars(d.zxy + vec3(0.13), 38.0, 0.92) * 1.55;
	night = planet(night, d, normalize(vec3(0.58, 0.33, -0.86)), 0.125, vec3(0.73, 0.45, 0.24), true);
	night = planet(night, d, normalize(vec3(-0.82, 0.10, 0.45)), 0.091, vec3(0.24, 0.52, 0.83), false);
	night = planet(night, d, normalize(vec3(0.31, -0.49, 0.91)), 0.049, vec3(0.64, 0.28, 0.26), false);
	COLOR = night;
}
