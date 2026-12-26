shader_type spatial;
render_mode cull_back, unshaded, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
void fragment(){ vec4 t = texture(tex,UV); ALBEDO=t.rgb*tint; ALPHA=t.a; }
