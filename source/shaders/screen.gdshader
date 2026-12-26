shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float lines=0.0; uniform float invert=0.0; uniform float slow=0.0; uniform float gray=0.0; uniform float hurt=0.0; uniform float low=0.0; uniform float ab=0.0; uniform float cool=0.0;
float h(float n){ return fract(sin(n)*43758.5453); }
void fragment(){
	vec2 q=SCREEN_UV-0.5; vec2 a2=vec2(q.x*SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,q.y); float r=length(a2);
	vec3 c=texture(scr,SCREEN_UV).rgb;
	if(ab>0.001){ vec2 o=q*0.022*ab; c.r=texture(scr,SCREEN_UV+o).r; c.b=texture(scr,SCREEN_UV-o).b; }
	c=mix(c,c*c*(3.0-2.0*c),0.35); c*=mix(vec3(1.03,0.99,0.98),vec3(0.95,1.02,1.05),cool);
	if(slow>0.001){ vec2 o=q*0.012*slow; c=vec3(texture(scr,SCREEN_UV+o).r,c.g,texture(scr,SCREEN_UV-o).b); float g=dot(c,vec3(0.3,0.59,0.11)); c=mix(c,vec3(g*0.75,g*0.9,g*1.35),0.7*slow); }
	c=mix(c,vec3(dot(c,vec3(0.3,0.59,0.11))),gray);
	float an=atan(a2.y,a2.x); float id=floor((an+3.1416)*26.0); float t=floor(TIME*18.0);
	float k=step(0.62,h(id+t*7.0)); float w=abs(fract((an+3.1416)*26.0)-0.5);
	float ln=k*step(w,0.42*smoothstep(0.42+0.25*h(id*3.0+t),1.1,r));
	c=mix(c,vec3(1.0,0.96,0.95),ln*lines);
	if(invert>0.001){ float g=dot(c,vec3(0.3,0.59,0.11)); vec3 bw=vec3(step(g,0.30)); bw=mix(vec3(0.05,0.0,0.04),vec3(1.0,0.97,0.95),bw); c=mix(c,bw,invert); }
	float v=smoothstep(0.35,0.95,r);
	c=mix(c,vec3(0.75,0.0,0.06),v*clamp(hurt+low*(0.45+0.2*sin(TIME*6.0)),0.0,0.9));
	c*=1.0-v*0.28;
	COLOR=vec4(c,1.0);
}
