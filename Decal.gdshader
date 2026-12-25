shader_type spatial;

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 backlight = vec2(0.0);

void fragment() {
	vec4 ink = texture(artwork, UV);
	if (ink.a < 0.5) {
		discard;
	}
	ALBEDO = ink.rgb * 0.82;
	ROUGHNESS = 0.43;
	SPECULAR = 0.25;
	float lit = mix(backlight.x, backlight.y, smoothstep(0.43, 0.57, UV.x));
	float diffuser = 0.72 + 0.28 * sin(UV.y * PI);
	EMISSION = ink.rgb * (0.20 + lit * 1.35 * diffuser);
}
