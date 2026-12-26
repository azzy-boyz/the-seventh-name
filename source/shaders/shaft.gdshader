shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec3 col : source_color = vec3(0.4,0.8,0.9); uniform float seed=0.0;
void fragment(){ float x=abs(UV.x*2.0-1.0); float a=(1.0-smoothstep(0.55,1.0,x))*smoothstep(0.0,0.25,UV.y)*(1.0-smoothstep(0.55,1.0,UV.y)); a*=0.65+0.35*sin(TIME*0.5+seed+UV.x*7.0); ALBEDO=col; ALPHA=a*0.13; }
