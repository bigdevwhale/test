shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cement : source_color,filter_linear_mipmap_anisotropic;
varying vec3 local_point;
varying vec3 surface_normal;
void vertex(){
	local_point=VERTEX;
	surface_normal=NORMAL;
}
void fragment(){
	vec2 p=local_point.xz;
	vec2 panel=p/vec2(4.4,3.98);
	float dist=max(abs(fract(panel.x)-.5),abs(fract(panel.y)-.5));
	float gap=(1.-smoothstep(.16,.42,fwidth(dist)))*smoothstep(.496-fwidth(dist)*.35,.499+fwidth(dist)*.21,dist);
	vec3 a=texture(cement,p*.328).rgb;
	vec3 b=texture(cement,p.yx*.187-vec2(.157,.261)).rgb;
	float t=dot(a*.412+b*.588,vec3(3.43));
	float tilt=clamp(4.*(1.-surface_normal.y),0.,1.);
	float wear=1.-smoothstep(.017,.244,abs(local_point.y-.16));
	vec3 hue=mix(vec3(.475,.481,.467),vec3(.343,.361,.356),tilt*.61+wear*.28);
	vec2 band=vec2(length(p-vec2(2.97,-2.012)),local_point.y);
	float line=1.-smoothstep(.023,.026+fwidth(band.x)*.58,abs(band.x-.644));
	hue=mix(hue,vec3(.881,.584,.102),line*.94);
	ALBEDO=hue*(.712+.273*t)*(1.-.317*gap);
	ROUGHNESS=mix(.74,.52,tilt);
	SPECULAR=.341;
	if(!FRONT_FACING)NORMAL=-NORMAL;
}
