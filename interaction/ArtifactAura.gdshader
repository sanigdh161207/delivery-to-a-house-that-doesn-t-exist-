shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec4 ink : source_color = vec4(0.87, 0.64, 0.30, 1.0);
uniform float release : hint_range(0.0, 1.0) = 0.0;
uniform bool reduced_motion = false;

void fragment() {
	vec2 p = (UV - vec2(0.5)) / vec2(0.57, 0.89);
	float radius = length(p);
	float phase = TIME * 0.66;
	if (reduced_motion) {
		phase = 0.0;
	}
	float breath = 0.86 + 0.14 * sin(phase);
	float ring = 1.0 - smoothstep(0.002, 0.023, abs(radius - 0.48));
	float radial = exp(-radius * radius * 12.0) * 0.34;
	float angle = atan(p.y, p.x);
	float marks = smoothstep(0.94, 1.0, cos(angle * 12.0));
	marks *= smoothstep(0.47, 0.50, radius) * (1.0 - smoothstep(0.51, 0.54, radius));
	float wave = 1.0 - smoothstep(0.004, 0.04, abs(radius - mix(0.66, 0.24, release)));
	float intensity = (radial + 0.21 * ring + 0.24 * marks) * breath + 0.28 * wave * release;
	COLOR = vec4(ink.rgb, intensity);
}
