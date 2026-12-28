shader_type spatial;
global uniform float night;
// Horizontal siding and the up/down facade lights visible from across the canal.
void fragment() {
	float u=UV.y*5.812;
	float edge=fwidth(u);
	float line=1.-smoothstep(.0,.088+edge*.33,min(fract(u),1.-fract(u)));
	float shade=(1.-smoothstep(.115,.717,edge))*(.074*fract(u)+.126*line);
	vec3 base=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	ALBEDO=base*(1.-shade);
	ROUGHNESS=.627;
	if(UV.y<9.5) {
		float x=abs(fract(UV.x/3.778)-.5)*3.778;
		float y=abs(mod(UV.y+1.79,3.99)-1.995);
		float shine=(1.-smoothstep(.028+y*.129,.302+y*.552,x))*(1.-smoothstep(.041,2.044,y));
		EMISSION=vec3(.764,.871,.944)*night*shine*(.688-shade);
	}
}
