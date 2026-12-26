shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform vec3 col : source_color = vec3(0.8,0.05,0.08);
uniform vec3 trim : source_color = vec3(0.035,0.02,0.06);
uniform vec3 shade : source_color = vec3(0.60,0.52,0.80);
uniform float edge = 0.07;
void fragment(){
	float e = min(UV.x,1.0-UV.x);
	float k = step(edge,e)*step(UV.y,0.975);
	vec3 c = mix(trim,col,k);
	NORMAL = FRONT_FACING?NORMAL:-NORMAL;
	ALBEDO = c; EMISSION = c*shade; ROUGHNESS=1.0;
}
void light(){
	float l = smoothstep(0.0,0.08,dot(NORMAL,LIGHT))*smoothstep(0.25,0.55,ATTENUATION);
	DIFFUSE_LIGHT += l*LIGHT_COLOR/PI;
}
