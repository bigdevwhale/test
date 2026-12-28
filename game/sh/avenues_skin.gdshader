shader_type spatial;
// Rolled sheet, powder-coated lap siding, and the small tile facing on
// Lenina 9 / 11. Coordinates are physical metres, the last colour channel
// selects the cross-section independently of the finish colour.
#include "seasons.gdshaderinc"
varying vec3 wp;
varying float up;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}
void fragment() {
	vec3 paint = pow(clamp(COLOR.rgb, vec3(0.), vec3(1.)), vec3(2.2));
	float moisture = surface_state.x;
	float rough = .526;
	float metal = .135;
	vec2 slope = vec2(0.);
	float occlusion = 1.;
	if (COLOR.a < .27) {
		// Inset mortar on a grid of small ceramic tiles.
		vec2 panel = UV / vec2(.153,.144);
		vec2 aa = clamp(fwidth(panel)*.43,vec2(.002),vec2(.46));
		vec2 v = fract(panel)-.5;
		vec2 joint = smoothstep(vec2(.434)-aa,vec2(.494)+aa,abs(v));
		float visibility = 1.-smoothstep(.163,.412,max(aa.x,aa.y));
		float shade = .872+.195*weather_seed(floor(panel));
		paint *= mix(.974,shade,visibility);
		slope = sign(v) * joint * vec2(.35,-.35) * visibility;
		occlusion -= .42*max(joint.x,joint.y)*visibility;
		metal = .0;
		rough = .684;
	} else {
		bool roofing = COLOR.a > .75 && COLOR.a < .86;
		bool vertical = COLOR.a < .76 || roofing;
		float section = vertical ? UV.x / .116 : UV.y / .153;
		float aa = max(.0018, fwidth(section)*.52);
		float visibility = 1.-smoothstep(.177,.439,aa);
		float t = fract(section);
		if (vertical) {
			float rib = sin(t*6.2831853);
			slope.x = .377 * rib * visibility;
			occlusion -= .112 * (.5+.5*cos(t*6.2831853)) * visibility;
			metal = roofing ? .158 : .298;
			rough = roofing ? .646 : .568;
		} else {
			float lip = 1.-smoothstep(.041-aa,.078+aa,min(t,1.-t));
			slope.y = (.079-.671*lip) * visibility;
			occlusion -= .48 * lip * visibility;
		}
		float seam = weather_seed(vec2(floor(section),floor(UV.x/3.2)));
		paint *= mix(1.,.959+.079*seam,visibility);
	}
	float grain = weather_seed(floor(wp.xz*1.1 + wp.y*.363));
	float snow = frost_on(up,grain);
	NORMAL_MAP = vec3(.5+.5*slope,1.);
	ALBEDO = mix(paint*occlusion*(1.-.145*moisture),vec3(.785,.812,.878),snow);
	AO = occlusion;
	ROUGHNESS = mix(rough-.158*moisture,.907,snow);
	SPECULAR = COLOR.a > .75 && COLOR.a < .86 ? .203 : .281;
	METALLIC = metal*(1.-snow);
}
