shader_type spatial;
render_mode unshaded;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex(){
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment(){
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize(world_normal);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
	vec3 r = reflect(-eye,n);
	float lit = clamp(dot(n,vec3(-.42,.77,.46))*.45+.65,.22,1.1);
	float fresnel = pow(1.-clamp(dot(eye,n),0.,1.),3.);
	vec3 reflected = mix(vec3(.37,.09,.22),vec3(.04,.28,.50),smoothstep(-.15,.55,r.x));
	float band = pow(max(0.,1.-abs(r.y-.18)*3.),4.);
	vec3 metal = base*lit*vec3(.87,1.,1.12) + reflected*(.014+fresnel*.19+band*.14);
	metal += vec3(.12,.24,.36)*pow(max(0.,dot(r,normalize(vec3(.23,.4,-.85)))),30.);
	float brightest = max(max(base.r,base.g),base.b);
	float led = smoothstep(.64,.91,brightest);
	vec3 color = mix(metal,base*(1.45+.16*sin(TIME*3.+world_pos.y)),led);
	float haze = smoothstep(23.,190.,length(CAMERA_POSITION_WORLD-world_pos))*.76;
	ALBEDO = mix(color,vec3(.052,.095,.207),haze);
}
