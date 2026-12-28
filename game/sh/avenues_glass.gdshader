shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
// Clear display glass and the mirrors on 50 Let Pobedy. The displays behind
// the clear panes are modelled, so the merchandise moves relative to its
// rear wall as the observer walks past. Keep reflections continuous across
// the mullions and use the same neighbourhood probe as adjacent windows.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
void fragment() {
	vec3 v = normalize(VIEW);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec2 p = vec2(dot(wp.xz,vec2(.673,.74)),wp.y);
	float damp = surface_state.x;
	float dirt = texture(noise_tex, p*vec2(.338,.18)).r;
	float lines = texture(noise_tex, p*vec2(4.72,.239)).r;
	vec2 slope = .0038 * (vec2(lines,dirt)-.5) + .0021*sin(vec2(8.65,7.17)*p);
	vec3 n = normalize(NORMAL+slope.x*TANGENT+slope.y*BINORMAL);
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-v,n);
	float incidence = max(.0,dot(n,v));
	float glancing = pow(1.-incidence,4.1);
	vec3 reflected = neighbourhood(wp,ray,length(VERTEX),min(.133,.118*length(fwidth(UV))));
	float mirror = step(.58,COLOR.r);
	vec2 edge = min(UV,vec2(1.)-UV);
	float rim = 1.-smoothstep(.0,.053,min(edge.x,edge.y));
	float smudge = max(.0,lines-.38)*(.121+.27*damp)*(.18+.82*rim);
	float frost = smoothstep(.47,.80,surface_state.y)*rim*(.2+.65*dirt);
	vec3 tint = mix(vec3(.884,.967,1.),vec3(.474,.616,.664),mirror);
	vec3 base = reflected*tint*(.48+.38*glancing+.16*mirror)+vec3(.016,.023,.027);
	base += mirror*vec3(.148,.105,.047)*night*smoothstep(.639,.728,COLOR.g);
	ALBEDO = mix(base,vec3(.613,.661,.718),min(.95,smudge+frost));
	ALPHA = mix(.29+.558*glancing+.312*frost+.073*rim,.973,mirror);
}
