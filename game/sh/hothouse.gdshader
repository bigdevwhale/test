shader_type spatial;
render_mode cull_disabled;
// Whitish clouded film of the greenhouse in Bazarny lane: the frame, the beds and
// the far sheets show through. Dust and dew make it denser in drifts.
varying vec3 at;
void vertex() {
	at=VERTEX;
}
void fragment() {
	float rib=sin(UV.x*90.)*(1.-smoothstep(.0,.03,fwidth(UV.x)));
	float cloud=.5+.25*sin(dot(at.xz,vec2(1.1,.7))+1.7*at.y)+.25*sin(at.y*2.9+dot(at.xz,vec2(-.6,1.3)));
	ALBEDO=mix(vec3(.60,.66,.655),vec3(.74,.77,.75),cloud)*(1.+.04*rib);
	BACKLIGHT=vec3(.2,.215,.21);
	ROUGHNESS=.38;
	SPECULAR=.4;
	float edge=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
	ALPHA=mix(.36,.52,cloud)+.3*edge*edge;
}
