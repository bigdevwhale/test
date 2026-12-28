shader_type spatial;
// Stairs to the White Rotunda: 100 x 200 mm blocks laid lengthwise, every second
// column shifted by half a block, and metre-long precast nosings. UVs in metres.
uniform sampler2D body : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying float up;
void vertex() {
	wp = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up = step(.8, NORMAL.y);
}
void fragment() {
	vec2 cell = mix(vec2(1.,1.),vec2(.103,.206),up);
	vec2 uv = UV/cell;
	uv.y += .5*mod(floor(uv.x),2.)*up;
	vec2 block = floor(uv);
	vec2 df = fract(uv);
	vec2 d = min(df,1.-df)*cell;
	float seam = min(d.x,mix(.51,d.y,up));
	float relief = 1.-smoothstep(.0008,.006,seam);
	float fade = 1.-smoothstep(.04,.54,.72*length(fwidth(UV/cell)));
	vec2 edge = (1.-smoothstep(vec2(.0),vec2(.009),d))*sign(df-.5);
	float tone = fract(52.982*fract(dot(block,vec2(.06711056,.00583715))));
	float plant = smoothstep(.47,1.1,abs(sin(wp.x*.37+wp.z*.43)));
	vec2 stone_uv = vec2(wp.x+wp.y*.97,wp.z-wp.y*.656);
	vec3 grain = texture(body,stone_uv*.879).rgb;
	vec3 patina = texture(body,stone_uv*.301).rgb;
	float base = dot(vec3(.26,.65,.09),grain*1.718+patina*.902);
	vec3 grey = pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*clamp(.489+base,.42,1.33);
	grey *= mix(1.,.817+.277*tone,fade);
	grey *= mix(vec3(1.),vec3(.895,.898,.741),plant*(1.-smoothstep(.132,.57,base)));
	ALBEDO = grey*(1.-relief*fade*.59);
	ROUGHNESS = .899;
	NORMAL_MAP = texture(detail,stone_uv*.88).rgb;
	NORMAL_MAP.xy += edge*vec2(.226,-.226)*fade;
	NORMAL_MAP_DEPTH = .885;
}
