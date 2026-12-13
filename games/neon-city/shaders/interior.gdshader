shader_type spatial;
render_mode unshaded;
uniform vec3 accent : source_color;
uniform vec3 secondary : source_color;
varying vec3 p;
varying vec3 normal_world;
varying vec3 world;
void vertex(){
	p=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float stripe(float a,float w){
	return 1.-smoothstep(w,w+.025,abs(a));
}
void fragment(){
	vec3 n=normalize(normal_world);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 r=reflect(-eye,n);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float led=smoothstep(.73,.98,max(max(base.r,base.g),base.b));
	float fresnel=pow(1.-clamp(dot(eye,n),0.,1.),3.);
	float left=exp(-.24*length(p-vec3(-4.,2.,-.4)));
	float right=exp(-.21*length(p-vec3(3.,1.5,-8.)));
	float top=exp(-abs(p.x)*.25);
	vec3 key=mix(secondary,accent,smoothstep(-6.,0.,p.z));
	float down=clamp(.53+.5*n.y+.15*n.z+.14*n.x,.08,1.);
	vec3 light=vec3(.28,.35,.53)+accent*(1.36*left+.28)+secondary*right*1.32+top*.29;
	vec3 metal=base*light*down;
	metal+=.026*(accent*left+secondary*right)*down;
	metal*=.84+.16*sin(1.47*p.x+.6*p.z);
	metal*=.58+.42*smoothstep(0.,2.,p.y+max(n.y,0.));
	metal+=.082*pow(max(0.,1.-abs(abs(p.x)-2.72)*.28),4.)*key;
	metal+=key*(.014+.23*fresnel)*(.36+.64*abs(r.y));
	float strip=pow(max(0.,dot(r,normalize(vec3(.25,.65,-.59)))),28.);
	metal+=strip*vec3(.19,.24,.3);
	if(p.y<.016 && n.y>.9){
		vec2 tile=fract(p.xz/vec2(1.2,1.6));
		float seam=min(min(tile.x,1.-tile.x),min(tile.y,1.-tile.y));
		vec3 projected=p+r*(5.6-p.y)/max(.04,r.y);
		float reflectors=exp(-abs(abs(projected.x)-2.75)*2.4);
		float crossbar=exp(-abs(fract((projected.z+2.)/3.)-.5)*15.);
		float cap=smoothstep(0.,1.,(11.-abs(projected.z+1.5))*.36);
		metal+=key*(.27*reflectors+.092*crossbar)*cap*(.24+fresnel);
		metal+=.05*key*exp(-abs(abs(p.x)-1.45)*3.);
		metal*=.45+.55*smoothstep(.0,.013,seam);
		float d1=length(max(abs(p.xz-vec2(-3.82,-.55))-vec2(1.44,.55),0.));
		float d2=length(max(abs(p.xz-vec2(3.2,-8.24))-vec2(1.48,.54),0.));
		metal*=.17+.83*smoothstep(.0,1.21,min(d1,d2));
	}
	ALBEDO=mix(metal,base*(1.08+.075*sin(3.*TIME+p.y)),led);
}
