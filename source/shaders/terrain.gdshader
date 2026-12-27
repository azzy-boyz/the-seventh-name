shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D noise : repeat_enable; uniform vec3 vil; uniform vec3 org;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; }
float px(float z){ return 8.0*sin(-z*3.14159/47.5)*step(-95.0,z)*step(z,0.0); }
void fragment(){
	vec3 l=wp-org; vec2 q=l.xz; float n=texture(noise,q*0.035).r; float n2=texture(noise,q*0.16).r; float up=normalize(wn).y;
	vec3 g=mix(vec3(0.06,0.15,0.13),vec3(0.10,0.22,0.16),step(0.5,n2)); g=mix(g,vec3(0.13,0.12,0.15),step(n,0.38));
	vec3 rock=mix(vec3(0.15,0.14,0.22),vec3(0.23,0.21,0.30),step(0.5,texture(noise,vec2(q.x*0.12+q.y*0.05,l.y*0.35)).r));
	vec3 c=mix(rock,g,step(0.70+(n2-0.5)*0.22,up));
	float dv=length(wp.xz-vil.xz);
	float pd=abs(q.x-px(q.y)); pd=min(pd,max(0.0,length(q-vec2(0.0,1.5))-3.4)); pd=min(pd,max(0.0,dv-15.0));
	vec3 dirt=mix(vec3(0.24,0.18,0.19),vec3(0.32,0.25,0.23),step(0.52,n2)); dirt=mix(dirt,vec3(0.17,0.13,0.16),step(0.63,n));
	c=mix(c,dirt,step(pd,2.0+n2*1.4)); 
	c=mix(c,c*vec3(0.62,0.5,0.5),step(dv,19.0)*step(0.60,n*0.6+n2*0.4));
	float fire=smoothstep(62.0,12.0,dv)*(0.86+0.14*sin(TIME*7.0+n*9.0)*sin(TIME*4.3));
	ALBEDO=c; EMISSION=c*mix(vec3(0.50,0.52,0.78),vec3(1.5,0.72,0.42),fire); ROUGHNESS=1.0;
}
void light(){ float l=smoothstep(0.02,0.09,dot(NORMAL,LIGHT))*smoothstep(0.25,0.55,ATTENUATION); DIFFUSE_LIGHT+=l*LIGHT_COLOR/PI; }
