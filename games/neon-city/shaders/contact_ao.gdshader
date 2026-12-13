shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;

// Compatibility uses NDC depth in [-1,1]. Sample in view space to keep
// contact radius independent of the screen resolution and the camera pitch.
vec3 position_at(vec2 uv, mat4 inverse){
	float depth=textureLod(scene_depth,uv,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 p=inverse*vec4(vec3(uv,depth)*2.-1.,1.);
#else
	vec4 p=inverse*vec4(uv*2.-1.,depth,1.);
#endif
	return p.xyz/p.w;
}
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 p=position_at(uv,INV_PROJECTION_MATRIX);
	vec3 n=normalize(cross(dFdx(p),dFdy(p)));
	n*=sign(dot(n,-p));
	float sum=0.;
	if(-p.z<68.){
		float radius=clamp(-p.z*.048,.39,1.42);
		vec2 footprint=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])*.5*radius/(-p.z);
		float phi=6.283*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		vec2 dir=vec2(sin(phi),cos(phi));
		for(int i=0;i<12;i++){
			dir=mat2(vec2(-.7374,.6755),vec2(-.6755,-.7374))*dir;
			float t=(float(i)+1.)/12.;
			vec3 v=position_at(uv+dir*footprint*t*t,INV_PROJECTION_MATRIX)-p;
			float d=length(v);
			sum+=max(0.,(dot(v,n)-.008)/max(d,.001)-.078)*(1.-smoothstep(.0,radius,d));
		}
	}
	ALBEDO=vec3(.006,.009,.022);
	ALPHA=min(.59,sum*.127)*(1.-smoothstep(38.,68.,-p.z));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
