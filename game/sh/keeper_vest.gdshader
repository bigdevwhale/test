shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"

// UV is the tailor's pattern, in fractions of the height of this resident.
// The arm influence in plain.r separates a sleeve from the side seam.
float stripe(float d,float width,float aa) {
	return 1.-smoothstep(max(.0,width-aa),width+aa,abs(d));
}

void fragment() {
	vec2 p=UV;
	float x=abs(p.x);
	float y=p.y;
	float z=(plain.g-.5)*.5;
	float front=smoothstep(.013,.034,z);
	float hemline=.556+.004*cos(31.*p.x-.56)+.0017*sin(58.*z);
	float neck=mix(.827,.733,front)+x*mix(.73,1.88,front)-y;
	float side=mix(.158,.096,smoothstep(.687,.781,y))-x;
	float arm=(.31-plain.r)*.079;
	float border=min(min(y-hemline,neck),min(side,arm));
	if (border<.0)discard;
	float pixel=clamp(max(fwidth(p.x),fwidth(y))*.59,.00014,.014);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float rim=1.-clamp(dot(n,VIEW),.0,1.);
	float trim=stripe(border,.0042,pixel);
	float shoulder=stripe(x-.066,.0137,pixel)*smoothstep(.644,.653,y);
	float reflective=max(max(stripe(y-.608,.0144,pixel),stripe(y-.677,.0143,pixel)),shoulder);
	float stitch=stripe(border-.0069,.00061,pixel);
	// A topstitched zip, two dark sliders, the facing on the breast pocket.
	float zip=stripe(x,.0056,pixel)*front;
	float teeth=stripe(x,.00164,pixel)*front;
	float pull=stripe(x-.002,.0028,pixel)*stripe(y-.725,.0067,pixel)*front;
	float pocket=front*stripe(p.x-.032,.0197,pixel);
	float flap=stripe(y-.707,.0052,pixel)*pocket;
	float patch=stripe(y-.716,.0062,pixel)*pocket;
	vec3 ink=vec3(.018,.029,.039);
	vec3 dye=mix(vec3(.956,.151,.014),vec3(.638,.801,.037),step(.5,mod(round(garment.w),2.)));
	vec3 colour=mix(dye,vec3(.46,.51,.50),reflective);
	colour=mix(colour,ink,max(max(trim,zip),patch));
	colour=mix(colour,vec3(.745,.79,.77),max(pull,teeth)*.71);
	colour*=1.-.29*flap-.22*stitch;
	float close=1.-smoothstep(2.1,6.8,length(VERTEX));
	float weave=sin(2518.*(p.x+.12*p.y))*sin(1764.*(p.y-.071*p.x));
	float ribs=sin(117.*p.x+84.*p.y+6.*sin(y*35.));
	colour*=1.+.071*weave*close+.023*ribs;
	float ao=clamp(.52+.57*COLOR.r,.49,1.);
	float tape=reflective*(1.-max(trim,zip));
	NORMAL=n;
	ALBEDO=colour*ao;
	ROUGHNESS=mix(.87,.41,tape);
	SPECULAR=.21+.29*tape;
	EMISSION=vec3(.058,.067,.061)*tape*pow(1.-rim,3.);
	BACKLIGHT=dye*.039;
	RADIANCE=vec4(vec3(.0),.74-.34*tape);
}
