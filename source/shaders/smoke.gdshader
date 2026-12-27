shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable; uniform float seed=0.0;
void vertex(){ vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
	vec3 r=normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(r*s.x,0.0),vec4(0.0,s.y,0.0,0.0),vec4(cross(r,vec3(0,1,0)),0.0),MODEL_MATRIX[3]); }
void fragment(){
	vec2 u=vec2(UV.x,1.0-UV.y); float t=TIME*0.05+seed; float sway=(texture(noise,vec2(seed,u.y*0.35-t*0.6)).r-0.5)*0.55*u.y; float x=u.x+sway-u.y*u.y*0.18;
	float n=texture(noise,vec2(x*0.7+seed,u.y*0.8-t*1.5)).r*0.62+texture(noise,vec2(x*1.8-seed,u.y*2.0-t*2.6)).r*0.38;
	float w=mix(0.12,0.42,sqrt(u.y)); float shape=1.0-smoothstep(w*0.55,w,abs(x-0.5)+(0.5-n)*0.22);
	float a=smoothstep(0.32,0.42,shape*(0.55+n*0.6)); a*=smoothstep(0.0,0.04,u.y)*smoothstep(1.0,0.45,u.y);
	vec3 c=mix(vec3(0.62,0.20,0.10),vec3(0.13,0.09,0.16),smoothstep(0.0,0.38,u.y+(0.5-n)*0.25)); c=mix(c,c*1.7+0.02,step(0.56,n)*0.6);
	ALBEDO=c; ALPHA=a*0.86;
}
