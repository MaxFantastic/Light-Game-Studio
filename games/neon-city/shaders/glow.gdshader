shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,skip_vertex_transform,fog_disabled;
#include "res://shaders/fog.gdshaderinc"
varying vec2 coord;
void vertex(){
	vec4 p=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	p.xy+=UV;
	coord=sign(UV);
	COLOR.rgb*=1.-density(length(p.xyz));
	VERTEX=p.xyz;
}
void fragment(){
	float k=max(0.,1.-length(coord));
	ALBEDO=COLOR.rgb;
	ALPHA=k*k*k;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	ALBEDO=max(ALBEDO,vec3(0.));
	ALBEDO=mix(ALBEDO/12.92,pow((ALBEDO+.055)/1.055,vec3(2.4)),step(vec3(.04045),ALBEDO));
#endif
}
