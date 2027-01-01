shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "seasons.gdshaderinc"

// The collars, seats, oarlocks, ropes and motor move as one little hull.
// Local water level is 62 mm below the origin of the mooring.
uniform sampler2D rubber : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple : filter_linear_mipmap,repeat_enable;
uniform sampler2D seat_wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
varying vec3 up;

void vertex(){
	p=VERTEX;
	float open=1.-smoothstep(.03,.46,surface_state.z);
	float ride=open*(.51+.49*surface_state.w);
	float roll=.016*ride*sin(TIME*1.781+.56*sin(TIME));
	float pitch=.014*ride*sin(TIME*1.35+.64);
	VERTEX.y+=.018*ride*sin(TIME*1.723)+p.x*roll+p.z*pitch;
	VERTEX.xz-=vec2(roll,pitch)*p.y;
	NORMAL=normalize(NORMAL+vec3(-roll,.0,-pitch)*NORMAL.y);
	up=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec3 albedo=pow(COLOR.rgb,vec3(2.2));
	vec3 n=normalize(up);
	float lift=smoothstep(-.1,.761,n.y);
	float fade=1.-smoothstep(8.,34.,length(VERTEX));
	float seal=COLOR.a;
	vec2 uv=UV;
	vec4 texture_=texture(rubber,uv*2.37);
	float dirt=texture(ripple,p.xz*.687+vec2(.31,.473)*p.y).x;
	float water=1.-smoothstep(-.07,.084,p.y+.077*(dirt-.5));
	float wet=max(water,surface_state.x*(.282+.718*lift));
	float rough=.584;
	vec2 bump=(texture_.xy-.5)*.177;
	float metal=.0;
	float sun=.214;
	float fine=texture_.w-.443;
	if(seal>.9){
		// Woven rubber with a chalky water line on the exposed tubes.
		float line=1.-smoothstep(.001,.018,abs(p.y+.027+.025*(dirt-.469)));
		float stripe=1.-smoothstep(.001,.015,abs(p.y-.127));
		float side=smoothstep(.861,.98,abs(p.x));
		albedo*=.819+.363*dirt+.238*fine;
		albedo=mix(albedo,vec3(.271,.239,.159),line*side*.343);
		albedo*=1.-.19*side*stripe;
		rough=.579+.152*fine+.113*dirt;
	}else if(seal>.71){
		metal=.657;
		rough=.297+.164*fine;
		bump*=.21;
		sun=.63;
	}else if(seal>.42){
		// Safety tape is smoother than rubber but diffuses its highlights.
		rough=.359;
		sun=.337;
		bump*=.62;
		albedo*=1.+.166*fine;
	}else if(seal>.22){
		vec3 fibres=texture(seat_wood,p.zx*vec2(1.47,.924)+p.y*.41).rgb;
		rough=.416;
		albedo*=clamp(.373+fibres*4.454,vec3(.38),vec3(1.931));
	}else{
		// Twisted strands on the grab line.
		float cord=sin(uv.y*1031.+uv.x*416.)*(1.-smoothstep(.001,.005,fwidth(uv.y)));
		rough=.883;
		albedo*=1.+.163*cord;
		bump.x+=.048*cord;
	}
	float frost=frost_on(n.y,dirt);
	float under=1.-smoothstep(-.07,.09,p.y);
	float shaded=1.-smoothstep(.0,.346,abs(p.x)-.372);
	float inside=shaded*(1.-smoothstep(.061,.227,p.y));
	float contact=1.-.364*under-.436*inside;
	albedo*=mix(1.,contact,.47);
	albedo*=1.-.263*wet;
	ALBEDO=mix(albedo,vec3(.753,.785,.814)*(.914+.158*dirt),frost);
	AO=contact;
	SPECULAR=.364+.121*wet;
	METALLIC=metal*(1.-frost);
	ROUGHNESS=mix(mix(rough,.211,.644*wet),.858,frost);
	NORMAL_MAP=vec3(.5+fade*bump,1.);
	RADIANCE=vec4(.0,.0,.0,1.-sun-.17*wet);
}
