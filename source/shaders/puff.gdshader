shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float p=0.0; uniform float seed=0.0; uniform vec4 col : source_color = vec4(0.8,0.8,0.95,0.8);
void vertex(){ float s=length(MODEL_MATRIX[0].xyz)*(0.6+p*0.9); MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2],MODEL_MATRIX[3]); }
void fragment(){ vec2 q=UV*2.0-1.0; float a=atan(q.y,q.x); float r=length(q); float e=0.72+0.13*sin(a*3.0+seed)+0.09*sin(a*5.0-seed*2.0); vec2 h=q-vec2(0.25,-0.3)*p*1.5; float m=step(r,e)*step(p*1.15,length(h)+0.12); ALBEDO=mix(col.rgb*0.72,col.rgb,step(q.y,-0.05+0.2*sin(q.x*4.0+seed))); ALPHA=m*col.a; }
