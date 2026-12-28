shader_type spatial;
render_mode cull_disabled, depth_draw_never;
global uniform float night;
uniform vec3 body=vec3(.023,.24,.397);
uniform float solid=.507;
// Blue twin-wall polycarbonate with fine parallel ribs and softened reflections.
void fragment() {
	vec3 v=normalize(VIEW);
	vec3 r=(INV_VIEW_MATRIX * vec4(reflect(-v,NORMAL),0.)).xyz;
	float glancing=pow(max(1.-abs(dot(v,NORMAL)),.0),2.65);
	float light=smoothstep(-.17,.23,r.y+.026*sin(26.*atan(r.x,r.z)));
	float rib=sin(UV.y*161.)*(1.-smoothstep(.0,.046,fwidth(UV.y)));
	vec3 sky=mix(vec3(.023,.037,.048),vec3(.243,.375,.511),light);
	vec3 tint=body+vec3(.109,.192,.204)*glancing;
	ALBEDO=tint*(1.+.139*rib);
	ALPHA=min(solid+.273*glancing,.96)+rib*.034;
	ROUGHNESS=.255;
	SPECULAR=.316;
	EMISSION=.113*sky*(1.-night)+night*vec3(.012,.061,.084);
}
