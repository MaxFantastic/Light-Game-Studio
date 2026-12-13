shader_type sky;
#include "res://shaders/fog.gdshaderinc"
uniform sampler2D noise_tex:filter_linear_mipmap,repeat_enable;
void sky(){
	vec3 n=EYEDIR;
	vec2 uv=n.xz/max(.045,n.y+.22)*vec2(.18,.27);
	uv+=vec2(TIME*.0016,0.);
	float vapor=.5*texture(noise_tex,uv).r+.27*texture(noise_tex,uv*2.41).r;
	vapor+=.15*texture(noise_tex,uv*5.9).r+.08*texture(noise_tex,uv*13.1).r;
	float clouds=smoothstep(.27,.69,vapor);
	vec3 v=haze(n);
	float light=exp(-4.6*length(n.xy-vec2(-.014,.307)));
	COLOR=v+((clouds-.56)*vec3(.16,.27,.37)+light*vec3(.08,.31,.47)*clouds)*smoothstep(.03,.29,n.y);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	COLOR=max(COLOR,vec3(0.));
	COLOR=mix(COLOR/12.92,pow((COLOR+.055)/1.055,vec3(2.4)),step(vec3(.04045),COLOR));
#endif
}
