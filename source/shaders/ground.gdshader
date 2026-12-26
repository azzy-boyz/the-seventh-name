shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D noise : repeat_enable;
varying vec3 wp;
float h1(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
float px(float z){ return 7.0*sin((z-20.0)*3.14159/80.0)*step(20.0,z)*step(z,180.0); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 q=wp.xz; float r=length(q);
	float n=texture(noise,q*0.035).r; float n2=texture(noise,q*0.16).r;
	float row=floor(q.y/1.5); vec2 u=vec2((q.x+mod(row,2.0)*1.1)/2.2,q.y/1.5); vec2 f=fract(u); vec2 id=floor(u);
	float seam=min(min(f.x,1.0-f.x)*2.2,min(f.y,1.0-f.y)*1.5)+(n2-0.5)*0.05;
	vec3 stone=mix(vec3(0.17,0.15,0.26),vec3(0.25,0.22,0.35),floor(h1(id)*4.0)/3.0);
	stone*=0.88+0.18*step(0.55,n2);
	stone=mix(vec3(0.06,0.045,0.11),stone,step(0.035,seam));
	stone+=vec3(0.05,0.04,0.06)*step(seam,0.075)*step(0.035,seam);
	// great seal in the centre
	float ring=step(abs(r-6.0),0.16)+step(abs(r-5.5),0.05);
	float d=abs(q.x)+abs(q.y); ring+=step(abs(d-3.3),0.12);
	ring*=step(0.32,n2);
	stone=mix(stone,vec3(0.42,0.05,0.10),clamp(ring,0.0,1.0)*0.85);
	float snow=step(0.60-smoothstep(11.0,20.0,r)*0.38,n*0.72+n2*0.28);
	snow=max(snow,step(20.3+n2*0.8,r));
	vec3 sc=mix(vec3(0.36,0.38,0.52),vec3(0.44,0.46,0.61),step(0.5,n2));
	vec3 c=mix(stone,sc,snow);
	float cool=smoothstep(40.0,150.0,q.y);
	vec3 far=mix(vec3(0.16,0.07,0.2),vec3(0.03,0.09,0.17),cool);
	float pd=abs(q.x-px(q.y)); float wid=2.6+n2*1.1;
	for(int i=0;i<3;i++){ vec2 cc=vec2(px(60.0+45.0*float(i)),60.0+45.0*float(i)); pd=min(pd,max(0.0,length(q-cc)-8.6)); }
	float on=step(20.5,q.y)*step(q.y,186.0);
	if(on>0.5){
		vec3 s1=mix(vec3(0.36,0.38,0.52),vec3(0.44,0.46,0.61),step(0.5,n2)); s1*=mix(vec3(1.0),vec3(0.86,1.08,1.08),cool);
		vec2 g=q*0.9; vec2 gi=floor(g+0.35*vec2(n2,n)); vec2 gf=fract(g+0.35*vec2(n2,n)); float gs=min(min(gf.x,1.0-gf.x),min(gf.y,1.0-gf.y));
		vec3 cob=mix(vec3(0.15,0.13,0.23),vec3(0.24,0.21,0.33),floor(h1(gi)*4.0)/3.0)*mix(vec3(1.0),vec3(0.75,1.05,1.05),cool); cob=mix(vec3(0.05,0.045,0.10),cob,step(0.07,gs));
		c=mix(s1,cob,step(pd,wid)); c=mix(c,s1*0.8,step(wid,pd)*step(pd,wid+0.16));
	}
	c=mix(c,far,smoothstep(26.0,58.0,abs(q.x))); c=mix(c,far,smoothstep(28.0,62.0,-q.y)); c=mix(c,far,smoothstep(232.0,265.0,q.y));
	vec3 em=vec3(0.50,0.42,0.72); vec3 refl=vec3(0.0);
	vec2 lq=q-vec2(0.0,205.0); float lr=length(lq);
	if(q.y>183.0||lr<24.0){
		float a1=texture(noise,q*0.045+0.31).r; float a2=texture(noise,q*0.075+0.77).r;
		float ck=min(abs(a1-0.5)*7.0,abs(a2-0.46)*6.0)+n2*0.10;
		vec3 ice=mix(vec3(0.05,0.17,0.27),vec3(0.09,0.29,0.38),step(0.5,n)); ice=mix(ice,vec3(0.14,0.40,0.47),step(0.68,n*0.6+n2*0.4));
		ice=mix(ice,vec3(0.55,0.85,0.88),step(ck,0.11)); ice=mix(ice,vec3(0.03,0.09,0.17),step(ck,0.20)*step(0.11,ck)*0.6);
		float rr=step(abs(lr-6.0),0.10)+step(abs(lr-6.5),0.04); ice=mix(ice,vec3(0.45,0.85,0.95),clamp(rr*step(0.4,n2),0.0,1.0)*0.7);
		float sn=step(0.70-smoothstep(15.0,24.0,lr)*0.45,n*0.7+n2*0.3);
		c=mix(ice,mix(vec3(0.36,0.46,0.58),vec3(0.46,0.58,0.68),step(0.5,n2)),sn); c=mix(c,vec3(0.03,0.09,0.17),smoothstep(28.0,58.0,lr)); em=vec3(0.42,0.56,0.78);
		vec3 vd=normalize(wp-CAMERA_POSITION_WORLD); vec3 rf=vec3(vd.x+(n2-0.5)*0.05,-vd.y,vd.z); float ma=acos(clamp(dot(rf,normalize(vec3(0.0,0.36,1.0))),-1.0,1.0));
		refl=(1.0-sn)*(smoothstep(0.255,0.245,ma)*vec3(0.42,0.62,0.66)+exp(-ma*3.0)*vec3(0.05,0.18,0.22)+step(0.62,n)*step(0.0,rf.z)*vec3(0.0,0.03,0.05));
	}
	ALBEDO=c; EMISSION=c*em+refl; ROUGHNESS=1.0;
}
void light(){
	float l=smoothstep(0.02,0.09,dot(NORMAL,LIGHT))*smoothstep(0.25,0.55,ATTENUATION);
	DIFFUSE_LIGHT+=l*LIGHT_COLOR/PI;
}
