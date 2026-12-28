shader_type spatial;
global uniform float night;
// Narrow translucent inserts behind a painted lattice. U is across a
// 162 mm face, V is the distance below its cap in metres.
void fragment() {
	float u=UV.x-.5;
	float v=UV.y;
	vec2 pair=vec2(4.788*v-u*.713,4.788*v+u*.739);
	vec2 edge=abs(fract(pair+.5)-.5);
	float gap=min(edge.x,edge.y);
	float line=min(gap,abs(fract(3.21*v+u*.168+.5)-.5));
	float aa=max(fwidth(pair.x),fwidth(pair.y));
	float light=smoothstep(.034-aa*.279,.076+aa*.282,line);
	light*=1.-smoothstep(.427,.468,abs(u));
	light=mix(light,.635,smoothstep(.383,.964,aa));
	float warm=COLOR.r;
	vec3 glass=vec3(.817,.868,.743);
	vec3 frame=vec3(.078,.352,.039);
	ALBEDO=mix(frame,glass,light);
	ROUGHNESS=mix(.481,.388,light);
	METALLIC=.133*(1.-light);
	vec3 diode=mix(vec3(.018,.064,.911),vec3(.922,.793,.984),warm);
	EMISSION=diode*(night*3.018*light);
}
