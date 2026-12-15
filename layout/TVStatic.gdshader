shader_type spatial;

uniform bool powered = true;
uniform bool tuned = false;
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
	vec3 static_light = vec3(.59,.68,.72)*(snow*.52+.095)*mix(.53,1.0,line);
	float glass = 1.0 - step(.295,glass_position.x);
	EMISSION = glass * float(powered) * (tuned ? vec3(.062,.040,.019) : static_light);
	ROUGHNESS = .80;
}
