shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 col : source_color = vec3(1.0,0.15,0.25);
void fragment(){ float a=pow(1.0-UV.x,1.4)*smoothstep(0.0,0.5,UV.y); float k=smoothstep(0.8,0.9,UV.y); ALBEDO=mix(col*1.3,vec3(1.6),k); ALPHA=a*mix(0.55,0.95,k); }
