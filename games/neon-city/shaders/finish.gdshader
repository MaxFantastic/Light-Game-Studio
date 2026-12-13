shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float power=1.;
uniform bool smooth_edges=true;
float contrast(vec3 c){return abs(dot(c,vec3(.27,.57,.16)));}
vec3 halo(vec2 p,float level){
	vec3 c=textureLod(screen_tex,p,level).rgb;
	return c*smoothstep(.29,.88,max(c.r,max(c.g,c.b)));
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 c=textureLod(screen_tex,uv,0.).rgb;
	if(smooth_edges){
		vec2 step_uv=SCREEN_PIXEL_SIZE*.65;
		vec3 a=textureLod(screen_tex,uv+vec2(step_uv.x,0.),0.).rgb;
		vec3 b=textureLod(screen_tex,uv-vec2(step_uv.x,0.),0.).rgb;
		vec3 d=textureLod(screen_tex,uv+vec2(0.,step_uv.y),0.).rgb;
		vec3 e=textureLod(screen_tex,uv-vec2(0.,step_uv.y),0.).rgb;
		vec2 edge=vec2(contrast(a-b),contrast(d-e));
		c=mix(c,(a+b+d+e)*.25,.54*smoothstep(.025,.28,min(edge.x,edge.y)));
	}
	vec3 bloom=halo(uv,1.)*.077+halo(uv,2.6)*.158+halo(uv,4.4)*.26+halo(uv,5.9)*.235;
	c+=bloom*power;
	c=c*1.067+vec3(.014,.011,.01);
	c-=.38*max(vec3(0.),c-.735);
	c=mix(vec3(dot(c,vec3(.27,.57,.16))),c,.95);
	c*=1.-.56*pow(dot(uv-.5,uv-.5),1.38);
	COLOR=vec4(c,1.);
}
