shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"

// The rear of each illuminated letter is bare galvanised steel. Mesh-space
// normals, unlike view-space normals, identify the two faces at any angle.
global uniform float night;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying float facing;
varying float up;
varying vec2 plate;
varying vec3 world_p;

void vertex() {
	facing=NORMAL.z;
	up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	plate=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float front=smoothstep(.70,.97,facing);
	float back=smoothstep(.70,.97,-facing);
	vec2 uv=(world_p.xy+world_p.zy*vec2(.21,.03))*.447;
	float zinc=texture(noise_tex,uv).r;
	float coat=texture(noise_tex,uv*3.86).r;
	vec2 cells=plate*vec2(18.,18.);
	vec2 footprint=fwidth(cells);
	float aa=clamp(.54*max(footprint.x,footprint.y),.016,.26);
	float resolve=1.-smoothstep(.064,.624,max(footprint.x,footprint.y));
	// LED pitch is measured relative to the 1.08 m cap height. Blend to
	// areal luminance as soon as the diode row is smaller than a pixel.
	float core=1.-smoothstep(.086-aa,.086+aa,length(fract(cells+.5)-.5));
	float bezel=1.-smoothstep(.149-aa,.149+aa,length(fract(cells+.5)-.5));
	float light=mix(.035,core,resolve);
	float rim=mix(.065,bezel,resolve);
	float wet=surface_state.x*(.26+.64*max(up,0.));
	float frost=frost_on(up,zinc);
	vec3 aluminium=vec3(.292,.307,.318)*(.69+.44*zinc+.235*coat);
	vec3 acrylic=mix(vec3(.222,.008,.007),vec3(.519,.018,.009),front);
	acrylic*=.83+.28*coat;
	vec3 base=mix(acrylic,aluminium,back)*(1.-.78*front*rim);
	ALBEDO=mix(base*(1.-.109*wet),vec3(.801,.836,.874),frost);
	METALLIC=mix(.124,.512,back)*(1.-frost);
	ROUGHNESS=mix(mix(.522,.649,back)-.17*wet,.84,frost);
	SPECULAR=.214+.094*wet;
	RADIANCE=vec4(0.,0.,0.,.675);
	// A red rim remains visible at dusk, even at grazing angles. The back
	// plate and its brackets never glow.
	vec3 emit=vec3(1.,.008,.003)*(1.55+1.31*front);
	emit+=vec3(15.,.818,.096)*light;
	EMISSION=emit*night*front*(1.-frost)+vec3(.231,.005,.002)*night*(1.-front)*(1.-back);
}
