shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.0032;
uniform vec3 col : source_color = vec3(0.035,0.02,0.06);
uniform float dissolve = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear;
varying vec3 wp;
void vertex(){
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float d = -(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).z;
	VERTEX += normalize(NORMAL)*width*UV.y*clamp(d*0.62,0.9,5.0);
}
void fragment(){
	if(dissolve>0.001 && texture(noise, vec2(wp.x+wp.z, wp.y)*0.9).r < dissolve+0.03) discard;
	ALBEDO = col;
}
