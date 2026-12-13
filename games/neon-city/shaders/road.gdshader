shader_type spatial;
render_mode unshaded,fog_disabled;
#include "res://shaders/fog.gdshaderinc"
uniform sampler2D reflection:filter_linear,repeat_disable;
uniform sampler2D noise_tex:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool traced=false;
uniform float wet=1.;
uniform vec2 turnaround;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float band(float x,float w){
	float blur=clamp(fwidth(x)*.6,.003,.35);
	return 1.-smoothstep(w-blur,w+blur,abs(x));
}
void fragment(){
	vec2 p=world.xz;
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	float d=distance(world,CAMERA_POSITION_WORLD);
	vec3 a=texture(noise_tex,p/12.).rgb;
	vec3 b=texture(noise_tex,p*vec2(.095,.51)).rgb;
	float puddle=smoothstep(.31,.69,a.r*.76+b.g*.24);
	float rough=mix(.34,1.,puddle);
	float glint=texture(noise_tex,p*.47+vec2(0.,TIME*.075)).b;
	vec2 offset=vec2((a.g-.5)*.008+(b.b-.5)*.006,(b.g-.5)*.092+(a.b-.5)*.035);
	uv+=(offset+wet*.0027*(glint-.5))*rough*(.5+.5*smoothstep(.5,6.,d));
	vec2 spread=vec2(.0019,.014)*rough;
	if(traced)spread*=.72;
	vec3 mirror=.25*texture(reflection,uv).rgb;
	mirror+=(texture(reflection,uv+spread).rgb+texture(reflection,uv-spread).rgb)*.19;
	mirror+=(texture(reflection,uv+spread*2.5).rgb+texture(reflection,uv-spread*2.5).rgb)*.125;
	mirror+=(texture(reflection,uv+spread*4.7).rgb+texture(reflection,uv-spread*4.7).rgb)*.06;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if(!traced)mirror=1.055*pow(max(mirror,vec3(.0)),vec3(.416667))-.055;
#endif
	if(traced)mirror*=vec3(1.10,1.16,1.19);
	float x=abs(p.x);
	float segment=mod(p.y+14.,44.);
	float crosswalk=band(segment-2.,1.42)*band(mod(x+.5,1.)-.5,.27)*step(x,9.);
	float dashed=band(mod(p.y+2.,8.)-4.,1.65);
	float paint=band(x-4.84,.074)*dashed+band(x-9.28,.09)+band(x-8.98,.048);
	paint+=band(segment-4.5,.17)*step(x,9.);
	float intact=smoothstep(6.,8.,segment)*smoothstep(1.,4.,44.-segment);
	vec3 lines=vec3(.84,.92,1.)*(crosswalk+paint*intact)+vec3(1.,.63,.31)*band(x-.17,.047)*intact;
	// End the median before the U-turn. Wrap lane paint around the return bay.
	float end_z=max(turnaround.x-p.y,p.y-turnaround.y);
	float r=length(vec2(x,end_z));
	float straight=1.-smoothstep(-.16,.16,end_z);
	lines*=straight;
	float arc=band(r-4.84,.08)+.62*band(r-5.18,.04);
	float kerb=band(r-9.20,.095)+.62*band(r-8.92,.04);
	float island=band(r-.22,.06);
	lines+=((arc+kerb)*vec3(.82,.92,1.)+island*vec3(1.,.63,.31))*(1.-straight);
	float arrow=band((p.y>0.?-p.x:p.x)+abs(end_z-3.)*.81,.13)*band(end_z-3.,.85);
	lines+=arrow*vec3(.99,.79,.38)*(1.-straight);
	vec3 base=(vec3(.04,.054,.092)+lines*(.15+.34*a.g))*(.42+a.b*.68+a.r*.4);
	float grazing=1.-abs(ray.y);
	vec3 color=base+mirror*(.23+.47*grazing*grazing)*(1.12+.27*b.b-.295*puddle)*(.62+.38*wet);
	vec2 lamp=vec2(x-8.15,mod(world.z+3.2,19.)-9.5);
	color+=vec3(.039,.097,.138)*exp(-dot(lamp*lamp,vec2(.107,.064)));
	// Soft bounce from the paper lanterns and the large LED facade.
	float market=exp(-abs(world.z-11.)*.051-.39*abs(world.x+10.));
	float screen=exp(-abs(world.z-7.)*.074-.29*abs(world.x-11.));
	color+=(vec3(.24,.069,.025)*market+vec3(.16,.014,.083)*screen)*(.6+.56*b.r);
	ALBEDO=mix(color+vec3(.012,.018,.022)*a.b,haze(ray)*.64,density(d));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
