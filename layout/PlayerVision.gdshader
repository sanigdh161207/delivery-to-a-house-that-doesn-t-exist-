shader_type canvas_item;
render_mode unshaded;

uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform float injury = 0.0;
uniform float tension : hint_range(0.0, 1.0) = 0.0;
uniform float hit_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 hit_direction = vec2(0.0, 1.0);

void fragment() {
	vec2 screen_edge = (UV - vec2(0.5)) * vec2(1.0, 1.38);
	float onset = mix(0.33, 0.20, darkness) - tension * 0.045;
	float outer_edge = mix(0.85, 0.70, darkness);
	float radius = length(screen_edge);
	float edge = smoothstep(onset, outer_edge, radius);
	float strength = mix(0.22 + tension * 0.14, 0.46 + tension * 0.24, darkness);
	float toward_hit = max(0.0, dot(screen_edge / max(radius, 0.001), hit_direction));
	float hit = hit_strength * smoothstep(0.22, 0.70, radius) * mix(0.28, 0.62, toward_hit);
	float shade = clamp(edge * strength + injury * (0.10 + 0.53 * edge),0.0,0.92) * (1.0 - hit);
	float opacity = shade + hit;
	vec3 tint = (shade * vec3(0.001, 0.0015, 0.003) + hit * vec3(0.56, 0.022, 0.033)) / max(opacity, 0.001);
	COLOR = vec4(tint, opacity);
}
