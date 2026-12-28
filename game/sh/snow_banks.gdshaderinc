// Signed distance outside the edge cleared by a plough, in metres.
// The alpha channel of the real road/roof field is shared with the paths.
uniform sampler2D root_contact : filter_linear, repeat_disable;
global uniform vec2 socket_centre;
float tree_socket(vec2 p){
	vec2 delta=abs(p-socket_centre);
	float rim=max(delta.x,delta.y);
	if(rim>=20.)return .0;
	return textureLod(root_contact,.5+(p-socket_centre)/40.,.0).r*(1.-smoothstep(14.,20.,rim));
}
vec4 snow_layout(vec2 p) {
	if(inner_grid(p))return textureLod(exposure_map,suv(p),0.);
	return textureLod(city_exposure,ouv(p),0.);
}
float edge_metres(float a){
	return (a-.5)*5.3125;
}
bool dense_land(vec2 p){
	if(detail_grid.z<.1)return false;
	bool center=inner_grid(p);
	vec2 org=center?ORG:OUTER_ORG;
	float size=center?100.:200.;
	vec2 tile=org+(floor((p-org)/size)+.5)*size;
	vec2 d=abs(detail_grid.xy-tile);
	return max(d.x,d.y)<size*.5+detail_grid.z+.001;
}

// A soft wind-scoured layer, a slumping ridge of shovelled ice by each path
// and a deeper, uneven windrow at the edge of a motor road.
float snow_depth(vec2 p){
	vec4 geom=snow_layout(p);
	float sky=1.-smoothstep(.007,.041,geom.r);
	if(sky<.001)return .0;
	float small=textureLod(noise_tex,p*.217,.0).r-.5;
	float wind=textureLod(noise_tex,p*vec2(.055,.122)+vec2(.219,.0),.0).r-.5;
	float patch=textureLod(noise_tex,p*.043,.0).r-.5;
	float fringe=edge_metres(geom.a)+.333*small+.193*wind;
	float street=edge_metres(geom.b+.0059);
	float along_road=smoothstep(-1.687,-.549,street);
	float soft=smoothstep(-.379,.411,fringe);
	float furrow=(fringe-.358-.419*wind)/(.416+.176*patch+.123*wind);
	float bank=exp2(-furrow*furrow);
	float turf=.177+.069*small+.106*wind+.127*patch;
	float plough=(.117+.174*along_road+.185*patch+.113*small+.079*wind);
	float compact=mix(.027,.009,along_road)+(.013+.006*along_road)*small;
	compact+=.021*wind+.009*patch-.018*geom.g;
	float dep=mix(max(.002,compact),max(.073,turf),soft)+bank*max(.007,plough);
	// The depressions around trunks survive, even after a heavy snowfall.
	if(soft>.01){
		float hollow=max(shelter(p).b*.437,tree_socket(p)*.862);
		dep*=1.-hollow*soft;
	}
	vec2 avenue=p-vec2(394.1,198.1);
	vec2 local=vec2(dot(avenue,vec2(.731,.682)),dot(avenue,vec2(-.682,.731)));
	if(local.y>24. && local.y<193. && abs(local.x)<3.1){
		float y=abs(mod(local.y,24.)-12.);
		float bed=(1.-smoothstep(1.38,2.84,abs(local.x)))*(1.-smoothstep(8.18,9.96,y));
		dep+=bed*(.194+.061*wind);
	}
	return surface_state.y*sky*dep;
}
vec2 snow_slope(vec2 p,float d){
	if(d>86.)return vec2(.0);
	float r=.203+.408*smoothstep(13.,63.,d);
	vec2 slope=vec2(
		snow_depth(p-vec2(r,.0))-snow_depth(p+vec2(r,.0)),
		snow_depth(p-vec2(.0,r))-snow_depth(p+vec2(.0,r)));
	return slope*(.49/r)*(1.-smoothstep(53.,86.,d));
}
