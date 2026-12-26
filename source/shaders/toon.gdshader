shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
uniform vec3 shade : source_color = vec3(0.60,0.52,0.80);
uniform vec3 rim_col : source_color = vec3(1.0,0.45,0.35);
uniform float rim_amt = 0.55;
uniform float flash = 0.0;
uniform vec3 flash_col : source_color = vec3(1.0);
uniform float dissolve = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 b = pow(COLOR.rgb, vec3(2.2));
	if(dissolve>0.001){
		float n = texture(noise, vec2(wp.x+wp.z, wp.y)*0.9).r;
		if(n < dissolve) discard;
		if(n < dissolve+0.09) { b = vec3(0.0); EMISSION = vec3(3.0,0.25,0.12); }
	}
	float kind = UV.x;
	ALBEDO = b;
	float f = 1.0 - clamp(dot(NORMAL, VIEW),0.0,1.0);
	vec3 up = (inverse(VIEW_MATRIX)*vec4(NORMAL,0.0)).xyz;
	float rim = smoothstep(0.62,0.7,f)*smoothstep(-0.2,0.35,up.y+0.25);
	vec3 e = b*shade + rim*rim_col*rim_amt*(b*0.7+0.15);
	if(kind>1.5&&kind<2.5){ e=b*vec3(0.84,0.66,0.70)+rim*rim_col*0.12; }
	if(kind>2.5){ float s=smoothstep(0.55,0.6,fract(dot(up,vec3(1.3,0.9,0.4)))); e += s*0.35*b; }
	if(kind>0.5 && kind<1.5){ e = b*2.6; ALBEDO = vec3(0.0); }
	EMISSION += mix(e, flash_col*1.6, flash);
	ALBEDO *= 1.0-flash;
	ROUGHNESS = 1.0;
}
void light(){
	float n = dot(NORMAL, LIGHT);
	float l = smoothstep(0.02,0.09,n)*smoothstep(0.25,0.55,ATTENUATION);
	DIFFUSE_LIGHT += l*LIGHT_COLOR/PI;
}
