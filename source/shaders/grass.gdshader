shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, unshaded, shadows_disabled;
uniform vec3 who = vec3(0.0); uniform sampler2D noise : repeat_enable; uniform float cool = 0.0;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float h=UV.y*UV.y;
	float g=texture(noise,wp.xz*0.02+vec2(TIME*0.035,TIME*0.02)).r-0.45;
	vec3 w=vec3(g*0.9+sin(TIME*2.2+wp.x*1.7+wp.z)*0.05,0.0,g*0.5);
	vec2 d=wp.xz-who.xz; float l=length(d); float p=(1.0-smoothstep(0.2,1.5,l))*step(abs(who.y),1.0);
	w.xz+=d/max(l,0.05)*p*0.8; w.y-=p*0.28;
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(w*h,0.0)).xyz;
}
void fragment(){
	float n=texture(noise,wp.xz*0.05+0.4).r; vec3 b=pow(COLOR.rgb,vec3(2.2));
	float dap=smoothstep(0.46,0.54,texture(noise,wp.xz*0.028+vec2(TIME*0.004,0.0)).r);
	b*=mix(0.42,1.0,smoothstep(0.0,0.75,UV.y))*mix(0.75,1.6,dap)*(0.85+0.3*step(0.5,n));
	ALBEDO=b+vec3(0.10,0.13,0.05)*smoothstep(0.8,1.0,UV.y)*dap;
}
