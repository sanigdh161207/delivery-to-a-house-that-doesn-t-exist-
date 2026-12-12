shader_type canvas_item;
render_mode unshaded;
uniform float beam = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shade = smoothstep(0.16, 2.12, dot(p,p)) * 0.44;
	vec2 d = (UV - vec2(0.664,0.674)) * vec2(1.77778,1.0);
	float bloom = beam * 0.48 * exp(-11.5 * length(d));
	COLOR = vec4(mix(vec3(0.014,0.006,0.034), vec3(1.0,0.68,0.4), bloom/(shade+bloom+0.001)), shade+bloom);
}
