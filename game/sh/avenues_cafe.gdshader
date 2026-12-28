shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
// The opening-hours photo shows a Ferris wheel reflected over the
// bumper-car pavilion. Intersect the actual planes of these two landmarks
// instead of stamping an image on the door. Distances are in world metres.
float band(float x,float edge,float aa){
	return 1.-smoothstep(edge,edge+aa,abs(x));
}
vec3 panorama(vec3 origin,vec3 ray,vec3 sky,float spread){
	vec3 n=vec3(.5605,0.,.8282);
	float t=dot(vec3(-.71,32.964,-211.64)-origin,n)/max(.001,dot(ray,n));
	if(t<.5 || t>260.)return sky;
	vec3 p=origin+t*ray-vec3(-.71,32.964,-211.64);
	vec2 q=vec2(dot(p.xz,vec2(.8282,-.5605)),p.y);
	float r=length(q);
	float aa=clamp(spread*t,.076,.99);
	float a=atan(q.x,-q.y);
	float spacing=6.2831853/16.;
	float turn=TIME*(6.2831853/94.);
	float angle=round((a-turn)/spacing)*spacing+turn;
	float rim=band(r-11.35,.13,aa)+.74*band(r-10.74,.095,aa);
	float spoke=band(sin(a-angle)*r,.066,aa)*band(r,10.94,aa);
	float pole=band(abs(q.x)+q.y*.426,.219,aa)*step(q.y,0.)*step(-14.21,q.y);
	float wheel=max(max(rim,spoke*.69),max(pole,band(r,.86,aa)));
	vec2 j=q-11.35*vec2(sin(angle),-cos(angle));
	float gondola=band(j.x,.96,aa)*band(j.y+.846,1.204,aa);
	vec3 steel=mix(vec3(.576,.594,.563),vec3(.628,.573,.418),night);
	vec3 col=mix(sky,steel,min(.87,.86*wheel));
	vec3 cabin=mix(vec3(.64,.66,.68),vec3(.106,.152,.19),band(j.y+.621,.416,aa));
	col=mix(col,cabin*(1.-.49*night),gondola);
	// The dark blue long roof sits in front of the bottom third of the rim.
	vec3 roof=vec3(20.34,27.23,-251.68);
	vec3 side=vec3(-.3174,0.,.9483);
	float d=dot(ray,side);
	float z=dot(origin-roof,side);
	float tx=(-6.17-z)/max(.001,d);
	if(tx>0. && tx<t){
		vec3 hit=origin+tx*ray-roof;
		float h=tx*spread;
		float across=band(dot(hit,vec3(.9483,0.,.3174)),12.57,h);
		float edge=band(hit.y+1.52,.194,h);
		float panel=band(hit.y+.821,.637,h);
		float post=band(mod(hit.x+.225,2.073)-1.036,.046,h);
		float screen=band(hit.y+3.33,1.679,h);
		vec3 body=mix(vec3(.037,.132,.332),vec3(.463,.541,.528),edge);
		col=mix(col,body*(1.-.87*night),.92*across*max(panel,max(edge,screen*post)));
	}
	return col;
}
void fragment(){
	vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 g=vec2(dot(p.xz,vec2(.7844,.6202)),p.y);
	float dirt=texture(noise_tex,g*vec2(.76,.54)).r;
	float streak=texture(noise_tex,g*vec2(4.87,.36)).r;
	float frost=smoothstep(.57,.87,surface_state.y);
	vec3 n=normalize(NORMAL+.002*(dirt-.5)*BINORMAL+.0011*(streak-.5)*TANGENT);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-normalize(VIEW),n);
	float dist=length(VERTEX);
	vec3 sky=neighbourhood(p,ray,dist,.015);
	float angle=pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
	float blur=length(fwidth(ray))*.63+.000127;
	if(dist<36. && ray.z>.31 && ray.x<-.066){
		sky=mix(sky,panorama(p,ray,sky,blur),1.-smoothstep(24.,36.,dist));
	}
	float wet=surface_state.x;
	vec2 jamb=min(UV,vec2(1.)-UV);
	float mist=(1.-smoothstep(.0,.109,min(jamb.x,jamb.y)))*(.047+.37*frost)*dirt;
	vec3 clear=sky*vec3(.731,.795,.792)+vec3(.012,.017,.024);
	ALBEDO=mix(clear,vec3(.386,.431,.41),mist+.046*wet*streak);
	ALPHA=clamp(.441+.409*angle+.102*streak+.469*mist-.179*night,.264,.931);
}
