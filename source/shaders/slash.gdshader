shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float p = 0.0;
uniform vec3 col : source_color = vec3(1.0,0.12,0.2);
void fragment(){
	float x=UV.x;
	float head=p*2.8; float tail=(p-0.32)*1.65;
	float body=(1.0-smoothstep(head-0.08,head,x))*smoothstep(tail-0.12,tail+0.22,x+0.12*step(p,0.32));
	float w=sin(3.14159*clamp(x,0.0,1.0));
	float y=UV.y;
	float edge=1.0-pow(w,0.7)*mix(0.92,0.45,p);
	float m=smoothstep(edge,edge+0.10,y)*step(y,0.985);
	float streak=0.65+0.35*step(0.35,fract(sin(floor(y*22.0)*91.7)*43758.5+x*0.6));
	float core=smoothstep(0.88,0.93,y);
	ALBEDO=mix(mix(col*0.55,col*1.7,smoothstep(0.45,0.85,y)),vec3(1.5,1.35,1.3),core);
	ALPHA=body*m*streak*mix(0.55,1.0,core);
}
