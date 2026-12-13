shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D vapor:filter_linear_mipmap,repeat_enable;
varying float seed;
void vertex(){
	seed=MODEL_MATRIX[3].z;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float h=1.-UV.y;
	vec2 p=vec2(UV.x+seed,UV.y+TIME*.36);
	float f=texture(vapor,p*.26).r;
	float streak=texture(vapor,p*vec2(.53,.16)+vec2(.11*f,TIME*.09)).r;
	float x=UV.x-.5+h*(.135*sin(4.*h+seed+TIME*3.)+f-.51);
	float mask=1.-smoothstep(.01,.12+.36*h,abs(x));
	float w=smoothstep(.0,.16,h)*(1.-smoothstep(.12,.96,h));
	ALBEDO=vec3(1.,.78,.58);
	ALPHA=.315*mask*w*smoothstep(.28,.72,.4*f+.6*streak)*(1.-smoothstep(9.,22.,length(VERTEX)));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
