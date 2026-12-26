shader_type sky;
uniform sampler2D noise : repeat_enable;
uniform vec3 hor=vec3(0.62,0.10,0.13); uniform vec3 mid=vec3(0.20,0.05,0.18); uniform vec3 top=vec3(0.035,0.025,0.11); uniform vec3 glo=vec3(0.55,0.20,0.05); uniform vec3 halo=vec3(0.55,0.10,0.10);
uniform vec3 ma=vec3(1.0,0.80,0.62); uniform vec3 mb=vec3(0.93,0.55,0.42); uniform vec3 c1=vec3(0.30,0.07,0.17); uniform vec3 c2=vec3(0.13,0.04,0.14);
uniform float aurora=0.0;
uniform vec3 moon = vec3(0.0,0.34,-1.0);
void sky(){
	vec3 d=EYEDIR; float y=d.y;
	vec3 c=mix(hor,mid,smoothstep(0.0,0.22,y));
	c=mix(c,top,smoothstep(0.15,0.75,y));
	c+=glo*exp(-max(y,0.0)*16.0)*0.6;
	vec3 m=normalize(moon); float a=acos(clamp(dot(d,m),-1.0,1.0));
	vec2 uv=d.xz/(max(y,0.0)+0.30)*vec2(0.9,0.55);
	float st=step(0.9975,fract(sin(dot(floor(d*160.0),vec3(12.98,78.23,37.7)))*43758.5));
	c+=st*smoothstep(0.2,0.5,y)*0.6;
	c+=halo*exp(-a*4.5)*0.7;
	float crater=texture(noise,(d.xy-m.xy)*1.5+0.3).r;
	vec3 mc=mix(ma,mb,step(0.58,crater));
	c=mix(c,mc,smoothstep(0.232,0.229,a));
	float n=texture(noise,uv*vec2(0.22,0.6)+vec2(TIME*0.002,0.0)).r*0.7+texture(noise,uv*vec2(0.6,1.5)-vec2(TIME*0.003,0.0)).r*0.3;
	float band=smoothstep(0.02,0.18,y)*smoothstep(0.75,0.35,y);
	float cl=step(0.56,n)*band; float cl2=step(0.62,n)*band;
	c=mix(c,c1,cl*0.8); c=mix(c,c2,cl2*0.85);
	if(aurora>0.01&&y>0.05){ vec2 u=d.xz/(y+0.25); float w=texture(noise,u*0.12+vec2(TIME*0.004,0.0)).r; float b=1.0-abs(fract(u.x*0.35+w*1.6+TIME*0.006)*2.0-1.0); float k=smoothstep(0.70,0.98,b)*smoothstep(0.08,0.3,y)*smoothstep(0.95,0.5,y); k=floor(k*4.0+0.4)/4.0; c+=k*aurora*mix(vec3(0.05,0.5,0.42),vec3(0.35,0.18,0.62),smoothstep(0.25,0.7,y))*0.75; }
	COLOR=c;
}
