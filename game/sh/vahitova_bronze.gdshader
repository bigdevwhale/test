shader_type spatial;
// Curved bronze glass at Shashina 54. Each facet has a separate normal.
// Use the same live building map and cloud cover as the other windows.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"

void fragment() {
	vec3 position = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float cosine = clamp(dot(VIEW,NORMAL),.016,1.);
	float fresnel = pow(1.-cosine,3.8);
	vec2 local = fract(UV);
	vec2 border = min(local,1.-local);
	vec2 footprint = max(fwidth(UV),vec2(.0001));
	vec2 seal = smoothstep(.003-footprint,.021+footprint,border);
	float pane = seal.x*seal.y;
	vec2 mist_coord = vec2(dot(position.xz,vec2(.471,.39)),position.y*.126);
	float marks = texture(noise_tex,mist_coord).r;
	float wet = smoothstep(.24,.81,marks)*surface_state.x;
	float frost = (1.-smoothstep(.0,.137,border.y))*surface_state.y*.271;
	vec2 buckle = .0076*sin(local*6.283)+vec2(.0004,.0002)*(marks-.5);
	vec3 dir = normalize(ray+vec3(buckle.x,buckle.y,-buckle.x*.736));
	vec3 reflected = neighbourhood(position,dir,length(VERTEX),min(.18,length(footprint)*.3));
	vec2 incidence = vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
	vec2 depth = UV-.563*incidence/max(.27,cosine);
	float deck = smoothstep(.032,.21,abs(fract(depth.y*.5)-.5));
	float post = smoothstep(.005,.089,abs(fract(depth.x*.333)-.5));
	float grain = weather_seed(floor(UV)+1.146);
	vec3 film = mix(vec3(1.,.817,.732),vec3(.868,.922,.943),fresnel);
	vec3 glow = vec3(.926,.623,.333)*(.078+.161*grain)*deck*post*night;
	ALBEDO = mix(vec3(.016,.039,.037),vec3(.061,.047,.044)*(.52+.28*deck*post),pane)+frost*.161;
	ROUGHNESS = clamp(.151+frost+.017*marks-.048*wet+.272*(1.-pane),.08,.72);
	METALLIC = .417;
	SPECULAR = .292;
	RADIANCE = vec4(.0,.0,.0,.983);
	EMISSION = pane*(reflected*film*(.797+.194*fresnel)+glow)*(1.-frost);
}
