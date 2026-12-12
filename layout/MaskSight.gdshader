shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_front;

void vertex() {
	VERTEX += NORMAL * 0.011;
}

void fragment() {
	ALBEDO = vec3(0.21, 0.37, 0.56);
	ALPHA = 0.33;
}
