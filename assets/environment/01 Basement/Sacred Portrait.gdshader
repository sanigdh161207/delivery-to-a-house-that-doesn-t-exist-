shader_type spatial;

uniform sampler2D portrait : source_color, filter_nearest_mipmap, repeat_disable;

void vertex() {
	// The photo insert has no UVs. Map its authored bounds in local space.
	UV = vec2((0.17157 - VERTEX.x) / 0.33508, (0.26812 - VERTEX.y) / 0.48767);
}

void fragment() {
	ALBEDO = texture(portrait, UV).rgb;
	ROUGHNESS = 0.9;
}
