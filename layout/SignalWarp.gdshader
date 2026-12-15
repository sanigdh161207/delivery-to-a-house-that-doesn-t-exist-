shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float intensity = 0.0;
uniform float phase = 0.0;
uniform vec2 motion = vec2(0.0);
uniform float injury = 0.0;

void fragment() {
	float band = floor(SCREEN_UV.y * 48.0);
	float wave = sin(band * 1.71 + phase * 56.0) + sin(band * 0.51 - phase * 29.0);
	vec2 uv = clamp(SCREEN_UV + vec2(wave * intensity * SCREEN_PIXEL_SIZE.x, 0.0), vec2(0.0), vec2(1.0));
	COLOR = texture(screen_texture, uv);
	if (injury > 0.0) {
		vec2 step_size = SCREEN_PIXEL_SIZE*2.0;
		vec3 blur = (texture(screen_texture,uv+vec2(step_size.x,0.0)).rgb +
			texture(screen_texture,uv-vec2(step_size.x,0.0)).rgb +
			texture(screen_texture,uv+vec2(0.0,step_size.y)).rgb +
			texture(screen_texture,uv-vec2(0.0,step_size.y)).rgb)*0.25;
		COLOR.rgb = mix(COLOR.rgb,blur,injury);
		COLOR.rgb = mix(COLOR.rgb,vec3(dot(COLOR.rgb,vec3(.3,.59,.11))),injury*.72);
	}
	float blur_amount = clamp(length(motion)*.125,0.0,.32);
	if (blur_amount > .008) {
		vec2 offset = SCREEN_PIXEL_SIZE*motion;
		vec3 taps = (texture(screen_texture,uv-offset).rgb + texture(screen_texture,uv+offset).rgb)*.5;
		if (injury > 0.0) {
			taps = mix(taps,vec3(dot(taps,vec3(.3,.59,.11))),injury*.72);
		}
		COLOR.rgb = mix(COLOR.rgb,taps,blur_amount);
	}
}
