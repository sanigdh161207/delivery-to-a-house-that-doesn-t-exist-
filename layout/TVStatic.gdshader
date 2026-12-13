shader_type spatial;

uniform bool powered = true;
varying vec2 glass_position;

void vertex() {
	glass_position = VERTEX.xy;
}

float noise(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}

void fragment() {
	vec2 pixel = floor(glass_position*630.0);
	float snow = noise(pixel+floor(TIME*13.0));
	float line = step(.16,fract(pixel.y*.34));
	ALBEDO = vec3(.045,.053,.061);
	EMISSION = float(powered) * vec3(.49,.61,.70)*(snow*.17+.035)*mix(.40,1.0,line);
	ROUGHNESS = .80;
}
