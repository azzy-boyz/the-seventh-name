shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled;
uniform float p = 0.0; uniform float seed = 0.0;
uniform vec3 col : source_color = vec3(1.0,0.5,0.3);
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]); }
void fragment(){
	vec2 q=UV*2.0-1.0; float r=length(q); float a=atan(q.y,q.x)+seed;
	float k=pow(abs(sin(a*2.0)),0.35)*0.72+0.28*abs(sin(a*7.0+seed*3.0));
	float edge=mix(0.35,1.0,sqrt(p))*(1.0-k*0.88);
	float hole=smoothstep(0.35,1.0,p)*0.8;
	float m=step(r,edge)*step(edge*hole,r);
	ALBEDO=mix(vec3(1.8),col*1.6,smoothstep(0.0,0.8,r/max(edge,0.01))); ALPHA=m;
}
