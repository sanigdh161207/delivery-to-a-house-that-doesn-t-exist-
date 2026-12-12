shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float intensity = 0.0;
uniform float phase = 0.0;

void fragment() {
	float band = floor(SCREEN_UV.y * 48.0);
	float wave = sin(band * 1.71 + phase * 56.0) + sin(band * 0.51 - phase * 29.0);
	vec2 uv = clamp(SCREEN_UV + vec2(wave * intensity * SCREEN_PIXEL_SIZE.x, 0.0), vec2(0.0), vec2(1.0));
	COLOR = texture(screen_texture, uv);
}
