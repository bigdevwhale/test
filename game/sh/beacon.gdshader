shader_type spatial;
global uniform float night;
void fragment(){
	float h=fract(UV.y*26.);
	float ribs=1.-smoothstep(.0,.262,abs(h-.5));
	float y=UV.y-.513;
	float light=.19+1.61*exp(-abs(y)*5.);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	ALBEDO=mix(vec3(.041,.062,.074),vec3(.236,.374,.463),f);
	METALLIC=.432;
	ROUGHNESS=.147+.102*ribs;
	EMISSION=vec3(1.,.616,.245)*light*night*(3.92-.948*ribs);
}
