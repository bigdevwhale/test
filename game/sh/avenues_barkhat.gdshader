shader_type spatial;
// First and second floors are geometrically separate and occupy most of
// the view through the gable. Approximate bounce from the pendant rings
// here, without allocating an omni light for each lamp in the building.
global uniform float night;
uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;
varying vec3 direction;
void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(230.8,.45,-201.3);
	local = vec3(dot(p.xz,vec2(-.044985,-.998988)),p.y,dot(p.xz,vec2(.998988,-.044985)));
	direction = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 plane = abs(direction.y)>.71 ? local.xz : (abs(direction.x)>.7 ? local.zy : local.xy);
	vec2 uv = UV*.73+.04*plane;
	if (abs(direction.y)>.71) uv=plane*.72;
	vec3 grain_n = texture(grain,uv).rgb;
	vec3 wood = texture(oak,uv).rgb;
	float scale = dot(wood,vec3(.29,.585,.125))/.264;
	// alpha distinguishes sawn boards from the velvet seats and ceramics.
	float boards = smoothstep(.55,.78,COLOR.a);
	float fabric = 1.-smoothstep(.19,.36,COLOR.a);
	vec3 dye = pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	vec3 base = dye*mix(1.,.51+clamp(scale,.1,1.82)*.49,boards);
	vec2 stitch = sin(plane*vec2(671.,802.));
	float close_up = 1.-smoothstep(3.,7.,length(VERTEX));
	base *= 1.+.046*close_up*fabric*stitch.x*stitch.y;
	NORMAL_MAP = mix(vec3(.5,.5,1.),grain_n,.63*boards+.128*fabric);
	ROUGHNESS = .64+.23*fabric+.077*boards;
	SPECULAR = .215;
	// Vertical patches of reflected tungsten light under the wall sconces.
	float x = abs(local.x);
	float y = local.y;
	float z = local.z;
	float storey = smoothstep(3.14,3.54,y);
	float row = abs(fract((z+3.46)/3.76+.5)-.5)*3.76;
	float lit = exp(-.83*row*row);
	float edge = 1.-smoothstep(.0,.54,abs(y-3.23));
	float wall = exp(-1.18*abs(x-5.86))*lit;
	float spots = exp(-.7*abs(x-4.16))*lit;
	float table = .69+.44*lit+.39*spots;
	float front = smoothstep(-1.74,-.18,z);
	float spill = mix(.84,1.13,storey)*table+.69*wall;
	float wash = exp(-.28*pow(abs(x-1.11),2.))+.72*exp(-.51*pow(abs(x-6.),2.));
	spill = mix(spill,.163+.24*wash,front);
	vec3 warm = mix(vec3(1.,.745,.458),vec3(1.,.512,.159),storey*.51+.33*wall);
	float intensity = mix(.114,1.47,night*(1.67-.67*night));
	EMISSION = warm*base*intensity*spill*(1.-.56*edge);
	ALBEDO = base;
}
