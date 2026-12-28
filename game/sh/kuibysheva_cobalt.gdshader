shader_type spatial;
// Cobalt-coated glass of the polygonal Orfey atrium. Thin external mullions
// are geometry. A secondary, recessed grid suggests the landings behind it.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"

void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL), 0.)).xyz;
	vec2 t = vec2(dot(VIEW,TANGENT), dot(VIEW,BINORMAL));
	float cos_nv = max(.01,dot(VIEW,NORMAL));
	float fresnel = pow(1.-cos_nv,3.);
	vec2 local = fract(UV);
	vec2 edge = min(local,1.-local);
	vec2 blur = max(fwidth(UV),vec2(.0001));
	vec2 frame = smoothstep(.005-blur,.021+blur,edge);
	vec2 pane = UV - t * .57/max(.25,cos_nv);
	float deck = smoothstep(.12,.2,abs(fract(pane.y*.502)-.5));
	float mullion = smoothstep(.04,.081,abs(fract(pane.x*.5)-.5));
	float grain = weather_seed(floor(UV)+floor(p.xz*.008)*.57);
	float runoff = texture(noise_tex,vec2(1.37*UV.x,p.y*.115)).r;
	float wet = surface_state.x * (.32+smoothstep(.603,.792,runoff)*.59);
	float calcite = smoothstep(.58,.814,runoff+.061*grain)*.18;
	vec3 backdrop = vec3(.024,.043,.152)*(.33 + .74*mullion*deck);
	vec2 warp = sin(local*6.283)*.009;
	vec3 reflected = neighbourhood(p,normalize(ray+vec3(warp.x,warp.y,-warp.x*.7)),
		length(VERTEX),min(.18,length(blur)*.28));
	vec3 tint = mix(vec3(.151,.244,.72),vec3(.76,.876,.99),fresnel);
	ALBEDO = mix(vec3(.037,.045,.054),backdrop*(.87+.226*grain),frame.x*frame.y);
	ALBEDO *= 1.-.132*wet;
	ROUGHNESS = .172+.44*(1.-frame.x*frame.y)+calcite-.063*wet;
	METALLIC = .417;
	SPECULAR = .303;
	vec3 light = vec3(.94,.786,.51)*night*night*.145*mullion*deck*step(.542,grain);
	EMISSION = (light+reflected*tint*(.526+.41*fresnel))*frame.x*frame.y;
}
