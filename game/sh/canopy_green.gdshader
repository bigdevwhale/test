shader_type spatial;
// Green cellular sheet of a small canopy: light comes through, ribs run down it.
render_mode cull_disabled,depth_draw_never;
global uniform float night;
uniform vec3 tint:source_color=vec3(.05,.5,.36);

void fragment(){
	float rib=sin(UV.y*161.)*(1.-smoothstep(0.,.046,fwidth(UV.y)));
	float glancing=pow(1.-abs(dot(normalize(VIEW),NORMAL)),2.6);
	ALBEDO=tint*(1.+.12*rib);
	ALPHA=clamp(.56+.3*glancing+.03*rib,0.,1.);
	EMISSION=tint*.16*(1.-night);
	ROUGHNESS=.28;
	SPECULAR=.3;
}
