vec3 haze(vec3 ray){
	float h=max(0.,ray.y);
	float az=ray.x+.19*ray.z;
	vec3 sky=mix(vec3(.083,.205,.39),vec3(.34,.127,.32),smoothstep(-.18,.58,az));
	sky+=vec3(.052,.17,.23)*exp(-abs(az+.2)*3.7)*smoothstep(.025,.28,h);
	sky=mix(sky,vec3(.079,.098,.245),smoothstep(.16,.77,h));
	return mix(sky,vec3(.026,.04,.094),smoothstep(.5,.98,h));
}
float density(float d){return 1.-exp(-pow(max(0.,d-5.)*.00458,1.52));}
