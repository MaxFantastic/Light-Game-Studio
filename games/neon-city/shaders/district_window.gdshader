shader_type spatial;
render_mode unshaded,cull_disabled;
// Layered night skyline, with parallax and rain on the pane.
uniform vec3 accent : source_color;
varying vec3 world;
void vertex() {world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 v){return fract(sin(dot(v,vec2(81.9,155.13)))*28713.53);}
void fragment(){
	vec3 dir=normalize(world-CAMERA_POSITION_WORLD);
	vec2 p=vec2(UV.x,1.-UV.y);
	float cloud=sin(13.*p.x+.17*TIME)*.02;
	vec3 sky=mix(vec3(.16,.17,.45),vec3(.009,.024,.085),p.y)+accent*(.18+cloud);
	for(int layer=0;layer<3;layer++){
		float k=float(layer);
		vec2 v=p+dir.xy*vec2(.22,.38)/(k+1.);
		v.x*=21.-5.*k;
		float col=floor(v.x);
		float h=hash(vec2(col,k+3.))*.72+.4-k*.22;
		vec2 q=vec2(fract(v.x),v.y);
		if(q.y<h && q.x<.88){
			vec2 w=q*vec2(8.,25.-4.*k);
			float f=hash(floor(w)+vec2(col,51.*k));
			float lit=step(.43,f)*step(.29,fract(w.y))*step(.41,fract(w.x));
			vec3 tint=mix(vec3(.1,.33,.74),accent,step(.77,f));
			sky=vec3(.014,.027,.08)*(2.-.77*k)+tint*(lit*.38+.018);
			if(h-q.y<.011 && q.x<.34)sky=vec3(.97,.1,.19);
			if(q.x>.845 && mod(col,3.)==0.)sky=accent*.98;
		}
	}
	float streak=hash(vec2(floor(p.x*680.),0.));
	float rain=step(.928,streak)*smoothstep(.85,1.,fract(p.y*5.+streak*13.+TIME*2.9));
	ALBEDO=sky*(.64+.24*abs(dir.x))+rain*.23+accent*.021;
}
