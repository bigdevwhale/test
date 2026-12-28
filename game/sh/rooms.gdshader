shader_type spatial;
// Front curtain, a volume of air, a far wall, and the exterior reflection.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D far_wall : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 world_p;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

vec3 rear(vec2 uv,vec2 slopes,float id,float variant){
	// One square cell is the full width and height of the rear wall.
	// Use a box intersection for the side wall, floor and ceiling.
	vec2 start=vec2(.5,.46)+(uv-.5)*vec2(.52,.548);
	vec2 dir=-slopes;
	vec2 size=(step(vec2(.0),dir)-start)*(step(vec2(.0),dir)*2.-1.);
	vec2 span=size/max(abs(dir),vec2(.0001));
	float back=1.069+.223*variant;
	float travel=min(back,min(span.x,span.y));
	vec2 point=start+travel*dir;
	float cell=mod(4.*id+floor(variant*9.),9.);
	vec2 index=vec2(mod(cell,3.),floor(cell/3.));
	vec2 xy=clamp(point,.0,1.);
	vec2 sheet=(index+.029+.942*xy)/3.;
	vec3 wall=textureGrad(far_wall,sheet,dFdx(uv)*.184,dFdy(uv)*.184).rgb;
	vec3 side=mix(vec3(.304,.233,.198),vec3(.401,.388,.312),variant);
	float floor_=smoothstep(.988,1.,point.y);
	float ceiling=1.-smoothstep(.0,.01,point.y);
	side=mix(side,vec3(.511,.493,.472),ceiling);
	side=mix(side,vec3(.14,.071,.036),floor_);
	float boards=abs(fract((point.x+travel*.084)*28.)-.5);
	side*=1.-.162*floor_*(1.-smoothstep(.016,.052,boards));
	float moulding=1.-smoothstep(.006,.011,abs(point.y-.953));
	side*=1.-moulding*.63;
	vec3 interior=mix(side,wall,smoothstep(back-.048,back,travel));
	float shade=.542+.447*smoothstep(.03,1.,travel);
	return interior*shade;
}

void fragment() {
	float id = clamp(floor(COLOR.r*9.),.0,8.);
	float incidence=clamp(dot(NORMAL,VIEW),.0,1.);
	float dist=length(VERTEX);
	vec2 slope=vec2(dot(VIEW,TANGENT),-dot(VIEW,BINORMAL))/max(.185,incidence);
	vec2 sheet=vec2(mod(id,3.),floor(id/3.));
	vec2 slide=UV-slope*(.058+.073*COLOR.g);
	vec2 point=clamp(slide,.0,1.);
	// The same nine photographs are hung differently in every flat: mirrored,
	// lowered on the rail, washed out by the sun or bought in another colour.
	float flat_a=fract(COLOR.g*13.7+COLOR.b*5.3);
	float flat_b=fract(COLOR.g*7.9+COLOR.b*31.1);
	vec2 hung=vec2(flat_a>.5?1.-point.x:point.x,point.y*mix(1.,.79,flat_b*flat_b));
	vec3 room=textureGrad(atlas,(sheet+.038+.924*hung)/3.,dFdx(UV)*.308,dFdy(UV)*.308).rgb;
	float grey=dot(room,vec3(.299,.587,.114));
	vec3 dye=mix(vec3(1.09,.98,.83),vec3(.87,1.,1.12),flat_a);
	room=mix(room,grey*dye,.03+.71*flat_b*flat_b)*(.71+.62*flat_a);
	vec2 edge=min(UV,1.-UV);
	float ao=.428+.572*smoothstep(.002,.11,min(edge.x,edge.y));
	float light=clamp(dot(room,vec3(.299,.587,.114)),.0,1.);
	float interior_id=COLOR.b;
	float parted=1.-smoothstep(.022,.072,light);
	if(id==.0 || id==3. || id==4.)parted=0.;
	if(id==6.)parted*=.23;
	float curtain=1.-smoothstep(.478,.605,abs(slide.x-.5));
	parted*=curtain*(1.-smoothstep(24.,63.,dist));
	if(dist<64.){
		vec3 inside=rear(UV,slope,id,interior_id);
		room=mix(room,inside*.76,parted*.874);
	}
	float lit=smoothstep(COLOR.g,COLOR.g+.117,night*.573);
	vec3 glow=mix(vec3(.781,.869,1.),vec3(1.,.51,.218),smoothstep(.075,.639,COLOR.b));
	float corner=clamp(1.-incidence,.0,1.);
	float fresnel=.051+.658*pow(corner,4.52);
	float depth=1.-smoothstep(6.,29.,dist);
	vec2 ripple=sin(UV*vec2(8.41,7.352)+vec2(COLOR.b,COLOR.g)*6.28);
	// No two sashes hang in one plane, so each pane returns another piece of sky.
	vec2 sag=(vec2(flat_a,flat_b)-.5)*vec2(.049,.037)+(step(.5,UV.x)-.5)*vec2(.013,-.009);
	vec3 n=normalize(NORMAL+sag.x*TANGENT+sag.y*BINORMAL+.0029*(TANGENT*ripple.x+BINORMAL*ripple.y));
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float blur=min(.168,.48*length(fwidth(UV)));
	vec3 reflected=neighbourhood(world_p,ray,dist,blur);
	float warm=.466+.275*COLOR.g;
	float weather=weather_state.y;
	float mist=smoothstep(.19,.835,surface_state.y);
	float dirt=texture(noise_tex,UV*vec2(.72,.138)).r;
	float smudge=depth*mix(.064,.217,weather)*smoothstep(.353,.75,dirt);
	float frost=mist*(1.-smoothstep(.0,.146,min(edge.x,edge.y)))*(.29+.615*dirt);
	ALBEDO=room*warm*ao*(1.-.763*corner)*(.829-.386*lit)+vec3(.153,.166,.183)*smudge;
	ALBEDO=mix(ALBEDO,vec3(.584,.601,.644),frost);
	ROUGHNESS=.238+.136*smudge+.335*frost-.067*weather;
	SPECULAR=.212;
	METALLIC=.0;
	// The OBB ray above already returns the sky when it does not hit a building.
	RADIANCE=vec4(.0,.0,.0,.987);
	vec3 indoor=glow*lit*(room*2.466+.035)*ao*(1.-fresnel);
	EMISSION=(indoor+reflected*(fresnel+.061+.063*COLOR.b)*ao*(1.-.423*lit))*(1.-.61*frost);
	AO=ao;
	if(COLOR.a<.85){
		vec2 aa=clamp(fwidth(UV)*.38,vec2(.002),vec2(.081));
		vec2 frame=min(UV,1.-UV);
		frame.x=min(frame.x,abs(UV.x-.465)+.016);
		if(COLOR.a>.52)frame.y=min(frame.y,abs(UV.y-.281)+.022);
		float bar = 1.-min(smoothstep(.031-aa.x,.041+aa.x,frame.x),smoothstep(.033-aa.y,.046+aa.y,frame.y));
		float trim=mix(.497,.657,COLOR.b);
		ALBEDO=mix(ALBEDO*(.7+.335*COLOR.g),vec3(trim,trim*.98,trim*.938),bar);
		ROUGHNESS=mix(ROUGHNESS,.526,bar);
		METALLIC*=1.-bar;
		EMISSION*=1.-bar;
	}
}
