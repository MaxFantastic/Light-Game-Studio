shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
uniform vec3 engine;
void fragment(){
	vec2 p=(UV-.5)*vec2(6.8,9.);
	p.x=abs(p.x);
	float occlusion=.78*exp(-dot(p*p,vec2(.55,.19)));
	vec2 q=abs(p)-vec2(1.22,1.57);
	float thruster=exp(-dot(q*q,vec2(3.8,2.)));
	q=p-vec2(.88,2.61);
	float tail=exp(-dot(q*q,vec2(1.6,2.8)));
	q=p-vec2(.95,-2.84);
	float nose=exp(-dot(q*q,vec2(1.85,1.25)));
	ALBEDO=engine*thruster*.85+vec3(.84,.03,.07)*tail+vec3(.42,.78,.92)*nose;
	ALPHA=max(occlusion,max(.59*thruster,.41*max(nose,tail)))* (1.-smoothstep(42.,85.,length(VERTEX)));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
