shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
void vertex(){
	vec4 pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	pos.xyz += normalize(MODELVIEW_NORMAL_MATRIX * NORMAL) * clamp(-pos.z * 0.006,0.003,0.015);
	POSITION = PROJECTION_MATRIX * pos;
}
void fragment(){ ALBEDO = ink.rgb; }
