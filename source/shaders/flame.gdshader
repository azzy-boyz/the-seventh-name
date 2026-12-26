shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable; uniform float seed=0.0;
void vertex(){ vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
	vec3 r=normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(r*s.x,0.0),vec4(0.0,s.y,0.0,0.0),vec4(cross(r,vec3(0,1,0)),0.0),MODEL_MATRIX[3]); }
void fragment(){
	vec2 u=vec2(UV.x,1.0-UV.y); float t=TIME*0.55+seed;
	float n=texture(noise,vec2(u.x*0.55+seed,u.y*0.42-t)).r*0.65+texture(noise,vec2(u.x*1.3-seed,u.y*0.9-t*1.7)).r*0.35;
	float shape=1.0-abs(u.x*2.0-1.0)*(0.75+u.y*0.9);
	float h=shape*1.25-u.y*1.05+n*0.75-0.42;
	h*=smoothstep(0.0,0.1,u.x)*smoothstep(1.0,0.9,u.x);
	float a=step(0.06,h);
	vec3 c=vec3(0.75,0.06,0.10); c=mix(c,vec3(1.0,0.28,0.08),step(0.18,h)); c=mix(c,vec3(1.0,0.72,0.25),step(0.36,h));
	ALBEDO=c*1.25; ALPHA=a;
}
