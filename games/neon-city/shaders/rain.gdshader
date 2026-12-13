shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying float fade;
void vertex(){
	vec3 p=mod(VERTEX+vec3(-.94,-14.,.6)*TIME-CAMERA_POSITION_WORLD,vec3(48.,32.,48.))-vec3(24.,16.,24.);
	p.x+=p.y*.12;
	float d=length(p);
	fade=smoothstep(1.,5.,d)*(1.-smoothstep(6.,25.,d))*step(0.,p.y+CAMERA_POSITION_WORLD.y)*step(abs(p.y),15.4);
	VERTEX=CAMERA_POSITION_WORLD+p;
	VERTEX.y+=UV.y;
}
void fragment(){
	ALBEDO=vec3(.42,.68,1.);
	ALPHA=fade*.17;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
