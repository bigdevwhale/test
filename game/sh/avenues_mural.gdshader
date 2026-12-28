shader_type spatial;
// Mineral paint, coloured smalt and small mirrored chips share the same
// world-space lighting. UV is true wall distance, irrespective of how
// the panel is split into its inlaid coloured shapes.
#include "seasons.gdshaderinc"

void fragment() {
	vec3 glaze = pow(clamp(COLOR.rgb, vec3(0.), vec3(1.)), vec3(2.2));
	bool paint = COLOR.a > .31 && COLOR.a < .75;
	bool mirror = COLOR.a >= .75;
	float wet = surface_state.x;
	float rough = paint ? .814 : .527;
	float metal = .0;
	float shade = 1.;
	vec2 slope = vec2(0.);
	vec2 uv = UV;
	float age = weather_seed(floor(uv*vec2(4.,1.4)));
	if (paint) {
		vec2 lime = uv*32.;
		vec2 cell = floor(lime);
		float close = 1.-smoothstep(.24,1.13,length(fwidth(lime)));
		slope = (vec2(weather_seed(cell), weather_seed(cell+3.46))-.5)*.136*close;
		shade = 1.+(weather_seed(cell+11.7)-.5)*.124*close;
	} else {
		vec2 cell = uv/(mirror ? .083 : .061);
		if (mirror) {
			cell.x += .474*sin(uv.y*3.47+uv.x*.735);
			cell.y += .438*sin(uv.x*2.85+uv.y);
		}
		vec2 aa = clamp(fwidth(cell)*.56,vec2(.002),vec2(.445));
		float close = 1.-smoothstep(.19,.438,max(aa.x,aa.y));
		cell.x += weather_seed(vec2(floor(cell.y),7.83))*.657;
		vec2 key = floor(cell);
		vec2 local = fract(cell)-.5;
		vec2 border = smoothstep(vec2(.407)-aa,vec2(.49)+aa,abs(local));
		float seam = max(border.x,border.y)*close;
		float grain = weather_seed(key);
		vec2 tilt = vec2(grain,weather_seed(key+vec2(.47,3.8)))-.5;
		slope = (tilt*(mirror ? .71 : .226) - sign(local)*border*.42)*close;
		glaze *= mix(1.,.86+.262*grain,close);
		float dull = mirror ? .18 : .246;
		glaze = mix(glaze,vec3(dull*.828,dull*.794,dull*.743),seam*.52);
		shade = 1.-seam*.31;
		if (mirror) {
			metal = mix(.413,.739,close)*(1.-seam);
			rough = mix(.357,.187+.137*grain,close)+.257*seam;
		} else {
			rough += (.157*grain-.079)*close+.123*seam;
		}
	}
	float damp = (1.-smoothstep(.0,1.54,uv.y))*(.1+.155*age);
	NORMAL_MAP = vec3(.5+.5*slope,1.);
	ALBEDO = glaze*(1.-damp-.098*wet)*shade;
	AO = shade;
	ROUGHNESS = clamp(rough-.091*wet,.145,.941);
	METALLIC = metal;
	SPECULAR = mirror ? .461 : .234;
}
