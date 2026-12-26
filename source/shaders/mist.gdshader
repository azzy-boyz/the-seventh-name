shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable; uniform vec3 col : source_color = vec3(0.4,0.25,0.5); uniform float amt=0.35;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 q=wp.xz; float n=texture(noise,q*0.018+vec2(TIME*0.006,TIME*0.003)).r*0.6+texture(noise,q*0.05-vec2(TIME*0.011,0.0)).r*0.4;
	float a=smoothstep(0.42,0.72,n); a=floor(a*3.0+0.35)/3.0; float d=length(wp-CAMERA_POSITION_WORLD); a*=smoothstep(3.0,11.0,d); ALBEDO=col; ALPHA=a*amt; }
