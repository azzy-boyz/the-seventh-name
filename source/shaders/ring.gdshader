shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float p = 0.0; // telegraph fill or shockwave age
uniform float mode = 0.0;
uniform vec3 col : source_color = vec3(1.0,0.15,0.15);
void fragment(){
	vec2 q=UV*2.0-1.0; float r=length(q); float a=0.0;
	if(mode>1.5){ float e=max(step(0.86,abs(q.x)),step(0.985,abs(q.y))); a=e*0.9+step(1.0-UV.y,p)*0.36+0.10; }
	else if(mode<0.5){ a=step(r,1.0)*(step(0.95,r)*0.95+step(r,p)*0.34+0.10); }
	else { float w=mix(0.35,0.02,p); float jag=0.04*sin(atan(q.y,q.x)*26.0); a=step(p-w,r+jag)*step(r+jag,p)*(1.0-p*p); }
	ALBEDO=col*1.6; ALPHA=a;
}
