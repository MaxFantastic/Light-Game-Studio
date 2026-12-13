shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/fog.gdshaderinc"
uniform sampler2D artwork : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D env_atlas : filter_linear_mipmap,repeat_disable,hint_default_black;
uniform sampler2D paint_rt:filter_linear,repeat_disable,hint_default_black;
uniform bool vehicle_rt=false;
uniform bool textured=false;
uniform bool lit=false;
uniform bool display=false;
uniform float brightness=1.0;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
// Project a world-space reflection onto one of the six street captures.
vec3 street(vec3 r,float mip){
	vec3 a=abs(r);
	vec2 tile;
	vec2 coord;
	if(a.x>max(a.y,a.z)){
		tile=vec2(step(r.x,0.),0.);
		coord=vec2(sign(r.x)*r.z,-r.y)/a.x;
	}else if(a.y>a.z){
		tile=r.y>0.?vec2(2.,0.):vec2(0.,1.);
		coord=vec2(r.x,-sign(r.y)*r.z)/a.y;
	}else{
		tile=vec2(1.+step(r.z,0.),1.);
		coord=vec2(-sign(r.z)*r.x,-r.y)/a.z;
	}
	float border=exp2(mip)*.0013;
	vec2 uv=tile+clamp(coord*.5+.5,vec2(border),vec2(1.-border));
	return textureLod(env_atlas,uv/vec2(3.,2.),mip).rgb;
}
void fragment(){
	vec3 v=world-CAMERA_POSITION_WORLD;
	float d=length(v);
	vec3 c=COLOR.rgb;
	if(textured)c*=texture(artwork,UV).rgb;
	if(display){
		c*=vec3(.91,.71,.86)*(.92+.08*cos((1.-UV.y)*1160.));
		c+=vec3(.09,.04,.07)*(1.-smoothstep(0.,.021,abs(1.-UV.y-fract(TIME*.071))));
	}
	float f=density(d);
	if(lit){
		c*=brightness*(textured?.88:.97);
		f*=sqrt(f);
	}else{
		vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		vec3 eye=v/d;
		float rim=pow(1.-clamp(dot(-eye,n),0.,1.),3.);
		vec3 refl=reflect(eye,n);
		float finish=UV.x>1.5&&!textured?UV.y:0.;
		float daylight=.41+.42*max(n.y,0.)+.19*abs(n.x);
		float t=exp(-.041*abs(world.y-7.)-.074*abs(abs(world.x)-11.));
		vec3 cool=vec3(.03,.57,.91)*max(0.,dot(n,vec3(-.78,.58,.19)));
		vec3 warm=vec3(.9,.075,.42)*max(0.,dot(n,vec3(.81,.42,-.21)));
		vec3 spill=mix(vec3(.015,.28,.45),vec3(.38,.018,.18),smoothstep(-9.,9.,world.x));
		vec3 bounce=vec3(.94,.35,.118)*exp(-.22*abs(world.x+12.)-.37*abs(world.y-2.2))*smoothstep(3.,12.,world.z);
		if(textured){
			c*=.88;
			c+=street(refl,4.65)*(.047+.132*rim)*smoothstep(4.,21.,world.y);
		}else{
			c*=daylight;
			if(n.y>.7&&abs(world.y-.21)<.004){
				vec2 p=world.xz;
				vec2 edge=abs(fract(p*vec2(1.,.5))-.5);
				float joint=smoothstep(.481,.498,max(edge.x,edge.y));
				c+=street(refl,4.1)*.29;
				c*=1.-.43*joint*(1.-smoothstep(8.,25.,d));
			}
			if(n.y>.82&&world.y>29.&&finish<.1){
				c+=vec3(.031,.055,.071)*smoothstep(0.,1.,.55+.31*sin(world.x+world.z*.24));
			}
			c+=t*(cool+warm)*(.038+.20*finish)*(.8+.2*cos(world.z*.47));
			c+=bounce*(.094+.14*max(-n.x,0.)+.23*max(n.y,0.));
			if(finish>.09){
				float polish=smoothstep(.19,1.,finish);
				float glass=step(.9,finish);
				vec3 env=street(refl,4.7-polish*3.65);
				if(vehicle_rt && finish>.4 && d<44.){
					vec2 screen=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
					vec4 rt=texture(paint_rt,screen);
					vec2 texel=vec2(1.)/vec2(textureSize(paint_rt,0));
					vec2 blur=texel*mix(1.33,.68,polish);
					vec4 taps=texture(paint_rt,screen+blur)+texture(paint_rt,screen-blur)
						+texture(paint_rt,screen+vec2(-blur.x,blur.y))+texture(paint_rt,screen+vec2(blur.x,-blur.y));
					rt=(rt*3.+taps)/7.;
					rt.rgb/=max(rt.a,.35);
					float k=rt.a*mix(.40,.82,polish);
					env=mix(env,rt.rgb*1.12,k);
				}
				c*=1.-.52*glass;
				c+=env*(.042+.20*polish+.16*glass+rim*(.24+.65*polish));
				c+=env*env*(polish*.75+.5*rim);
				float edge=pow(max(0.,dot(refl,vec3(-.8,.6,0.))),32.);
				c+=vec3(.22,.49,.69)*edge*polish;
			}
		}
		c+=t*spill*(.119+.061*sin(world.z*.27)+c.r*.17)*brightness;
		c+=vec3(.013,.018,.04)*smoothstep(20.,100.,world.y);
	}
	vec3 air=haze(v/d)*mix(.65+.35*smoothstep(0.,19.,world.y),1.,smoothstep(90.,200.,d));
	ALBEDO=mix(c,air,f);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
