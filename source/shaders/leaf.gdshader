shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap;
uniform float sway = 1.0;
uniform vec3 shade : source_color = vec3(0.40,0.66,0.62);
uniform vec3 back : source_color = vec3(1.0,0.86,0.45);
varying vec3 wp;
void vertex(){
	vec3 o=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float t=TIME*1.3+wp.x*0.35+wp.z*0.28; float k=sway*(0.4+UV2.x);
	VERTEX+=vec3(sin(t)*0.06+sin(t*2.7+wp.y*2.0)*0.025,sin(t*1.9+wp.x)*0.03,cos(t*0.8)*0.05)*k;
}
void fragment(){
	vec4 t=texture(tex,UV);
	float d=length(wp-CAMERA_POSITION_WORLD);
	float a=t.a*(1.0+clamp(d*0.018,0.0,0.7)); // keeps far leaves from thinning out
	if(a<0.45||(d<2.6&&fract(dot(floor(FRAGCOORD.xy),vec2(0.75,0.5)))>(d-1.0)/1.6)) discard;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 b=pow(COLOR.rgb,vec3(2.2))*mix(0.62,1.25,smoothstep(0.55,0.95,t.r));
	ALBEDO=b; EMISSION=b*shade*0.62; ROUGHNESS=1.0;
	float f=1.0-clamp(dot(NORMAL,VIEW),0.0,1.0); EMISSION+=b*back*smoothstep(0.72,0.8,f)*0.35;
}
void light(){
	float n=dot(NORMAL,LIGHT);
	float l=smoothstep(-0.12,-0.04,n)*0.42+smoothstep(0.34,0.42,n)*0.72;
	DIFFUSE_LIGHT+=l*LIGHT_COLOR*ATTENUATION/PI;
}
