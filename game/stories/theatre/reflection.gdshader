shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform sampler2D frame_tex : source_color, filter_linear, repeat_disable;
uniform vec3 mirror_centre;
uniform float running=0.;
uniform float clock=0.;
varying vec3 eye;
varying vec3 water;

void vertex() {
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	water=VERTEX;
}

void fragment() {
	vec3 dir=water-eye;
	float reach=(mirror_centre.z-eye.z)/min(-.05,dir.z);
	vec2 field=(eye.xy+reach*dir.xy-mirror_centre.xy)/vec2(6.08,3.42);
	vec2 p=water.xz;
	float wave=sin(p.y*27.+.34*p.x+clock*2.7)+.42*cos(p.y*43.-3.2*p.x+clock*2.1);
	wave+=.37*sin(115.*p.y+.87*p.x+clock*2.52)+.26*sin(184.*p.y-2.67*p.x-clock*3.4);
	field.y+=wave*.128;
	field.x+=wave*.013+.03*sin(5.2*p.x+9.*p.y+clock*1.22);
	float trim=1.-smoothstep(.45,.52,max(abs(field.x),abs(field.y)));
	float fade=1.-smoothstep(.41,.5,max(abs(UV.x-.5),abs(UV.y-.5)));
	vec3 lamp=texture(frame_tex,.5+field).rgb;
	vec3 softened=.5*(texture(frame_tex,.5+field+vec2(.0,.036)).rgb
			+texture(frame_tex,.5+field-vec2(.0,.036)).rgb);
	ALBEDO=mix(lamp,softened,.67)*vec3(.79,.85,.82);
	ALPHA=.318*running*trim*fade*(.75+.23*sin(160.*p.y+clock*2.1));
}
