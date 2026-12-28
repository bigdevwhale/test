shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Backlit glass at the shelter. Rain tracks stay aligned with gravity.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,n),0.)).xyz;
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	vec2 size = max(fwidth(UV),vec2(.0001));
	vec2 streak_uv = UV * vec2(3.47,.344);
	float dust = texture(noise_tex,streak_uv).r;
	float wet = surface_state.x * smoothstep(.47,.606,dust);
	float frost = surface_state.y * smoothstep(.69,.963,dust);
	float edge = 1.-smoothstep(.0,.118,abs(UV.x-.687));
	float incidence = 1.-abs(dot(VIEW,n));
	float gloss = pow(incidence,2.);
	vec3 reflection = neighbourhood(p,ray,length(VERTEX),min(.18,length(size)*.25));
	NORMAL = n;
	ALBEDO = mix(vec3(.084,.109,.137)*(.82+.24*dust),vec3(.69,.82,.884),frost);
	ALPHA = clamp(.48+.25*gloss+.14*wet+.025*edge+.32*frost,.36,.95);
	ROUGHNESS = .214-.062*wet+.438*frost;
	SPECULAR = .292;
	METALLIC = .165;
	EMISSION = reflection*(.281+.423*gloss)*(1.-.613*frost);
}
