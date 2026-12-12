shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
uniform sampler2D sprite : source_color, filter_nearest, repeat_disable;

// Temporary rear silhouette. Use the sprite's dark locks as the palette for
// the opposite side of the head. The original texture stays intact for capture.
void fragment() {
	vec4 src = texture(sprite, UV);
	if (src.a < 0.5) {
		discard;
	}
	vec2 p = floor(UV * 128.0);
	float strand = sin(p.x * 8.3) + 0.5 * sin(p.x * 18.0);
	float hem = 63.0 - 1.15 * abs(p.x - 63.0) + 4.0 * strand;
	if (p.y < 30.0 || (p.y < hem && p.x > 51.0 && p.x < 75.0 + strand)) {
		float u = 55.5 + mod(abs(64.0-p.x) + floor(0.5 + sin(p.y * 0.14)), 7.0);
		vec3 lock = texture(sprite, vec2(u, clamp(p.y,15.0,46.0)+0.5)/128.0).rgb;
		src.rgb = min(lock,vec3(0.145,0.10,0.09)) * (0.8 + 0.15 * strand);
	}
	ALBEDO = src.rgb;
	ROUGHNESS = 1.0;
}
