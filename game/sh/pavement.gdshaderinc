#include "slab_joints.gdshaderinc"
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;

// The survey scan contains one red band across each square. Estimating
// neutral luminance from both pigments leaves joints and chips intact.
// Real red borders are laid out separately on the individual paths.
float neutral_paver(vec3 scan) {
	return clamp(dot(scan,vec3(1.2,-.53,-.154)),.025,.293);
}

// One 2 m square spans twenty 10 cm cells. Both halves of each brick
// share one ID in world space, including across repeat seams.
float paver_tone(vec2 uv) {
	vec2 cell=floor(uv*20.);
	float pair=mod(cell.x-cell.y,4.);
	cell-=vec2(float(pair==0.),float(pair==1.));
	return weather_seed(cell)-.5;
}

// Distinct dyes per plate, a low mineral bloom, lost corners and
// shallow settling on the worn joints. All distances are in metres.
vec3 laid_surface(vec2 tile,vec2 pitch,vec2 footprint,vec4 chips,vec3 tone,
		float weight,inout vec3 colour) {
	vec2 pixel=footprint/pitch;
	float show=1.-smoothstep(.13,.74,max(pixel.x,pixel.y));
	vec2 id=floor(tile);
	float shade=(weather_seed(id)-.5)*show;
	float dye=(weather_seed(id+83.57)-.5)*show;
	float wear=dot(tone,vec3(.338,.194,.284))+.184*chips.b;
	float chip=smoothstep(.616,.716,wear+.224*(chips.b-.5))*show;
	float groove=.0031+.0024*(wear-.5)+.0063*chip;
	vec3 lip=slab_joint(tile,pixel,vec2(groove)/pitch,vec2(.0106+.0063*chip)/pitch);
	float seam=lip.z;
	float salt=smoothstep(.514,.676,wear+.214*shade);
	float fleck=chips.a-.445;
	float rim=max(abs(lip.x),abs(lip.y));
	vec3 slab=colour*(1.+.236*shade+.252*(wear-.5)+.142*fleck);
	slab*=1.+vec3(.117,.026,-.119)*dye;
	slab=mix(slab,vec3(.411,.383,.339),.195*salt);
	slab*=1.-(.498+.184*chip)*seam-.182*rim;
	colour=mix(colour,slab,weight);
	return vec3(lip.xy*(.157+.073*chip),seam);
}

// The Black Rotunda apron is a separate mesh but meets a terrain street.
// Share the weathered binder, final grit contrast and dust on both sides.
vec3 weathered_road(vec3 tr,vec2 p,float n1,float n2,float n3) {
	// A second, sub-metre aggregate field is independent of the large cracks.
	float distress=smoothstep(.267,.661,n1*.241+n2*.581+n3*.178);
	float fractured=1.-smoothstep(.039,.086,dot(tr,vec3(.32,.54,.14)));
	tr=mix(vec3(.104,.103,.101)*(.936+.132*n1),tr,.155+.287*distress+.341*fractured);
	tr *= (.94+.3*(n2-.5))*vec3(1.571,1.574,1.593);
	// Bitumen ages unevenly: old bleached lanes, darker overlays, oil and dust.
	float lane_age=textureLod(noise_tex,p*.0137+vec2(.31,.77),0.).r;
	float stain=smoothstep(.57,.79,n1*.52+n3*.27+lane_age*.21);
	tr=mix(tr,vec3(.196,.186,.167),.07+.19*smoothstep(.36,.71,lane_age*.6+n1*.4));
	tr*=mix(.585,.735,smoothstep(.29,.66,lane_age*.71+n2*.29))*(1.-.15*stain);
	return tr;
}

vec3 road_finish(vec3 stone,vec3 plain,float road,float n1,float n2,float n3) {
	float fill=mix(.15,.472,smoothstep(.34,.63,n1*.55+n2*.45));
	return mix(stone,plain*(.83+.21*n3),road*fill);
}

const vec3 DRY_DUST=vec3(2.32,2.16,1.9);

// The generated aggregate has millimetre-scale chips. A softer second
// scale belongs to the scan, using its large cracks and worn binder.
const float ROAD_CHIPS=.826;

// Maintenance cuts are assigned to a few large cells. Each cut has a coarse
// saw line and a thin tar seal. Only the carriageway receives a repair.
vec2 resurfaced(vec2 p,float wear,float dist,float jitter){
	if(wear<.02 || dist>75.)return vec2(0.);
	vec2 aligned=vec2(dot(p,vec2(.731,.682)),dot(p,vec2(-.682,.731)));
	if(p.y<17. && p.y> -17. && abs(p.x)<169.){
		aligned=vec2(dot(p,vec2(.999,.044)),dot(p,vec2(-.044,.999)));
	}
	vec2 cell=aligned/7.42;
	vec2 id=floor(cell);
	float name=weather_seed(id);
	if(name<.752)return vec2(0.);
	float breadth=weather_seed(id.yx+1.723);
	vec2 offset=vec2(weather_seed(id+2.996),weather_seed(id.yx-2.331));
	vec2 local=(fract(cell)-.5)*7.42-(offset-.5)*vec2(1.38,1.66);
	if(name>.89)local=local.yx;
	vec2 size=vec2(.397+.572*name+.814*breadth,.389+1.22*offset.y);
	if(name>.957)size=vec2(2.59,.437+.468*breadth);
	vec2 rect=abs(local)-size;
	float d=max(rect.x,rect.y)+.076*(jitter-.5);
	float aa=clamp(dist*.0011,.005,.135);
	float fly=wear*(1.-smoothstep(41.,75.,dist));
	float seal=(1.-smoothstep(.013,.029+aa,abs(d)))*fly;
	float inlay=(1.-smoothstep(-aa,aa,d))*fly;
	return vec2(inlay,seal);
}

void grit_at(vec2 p, float dist, float hard, float tiles, float wheel, float rim, float lane, float dirt,
			inout vec3 colour, inout vec2 slope, inout float rough){
	float street=hard*lane;
	// Street asphalt on the panoramas of 2025 has a fine even grain, slabs keep the coarse one.
	vec4 stone=texture(aggregate,p/mix(.9667,ROAD_CHIPS,hard));
	float strength=stone.a-.447;
	float variant=texture(noise_tex,p*vec2(.061,.099)).r;
	float fine=texture(noise_tex,p*3.54).r;
	vec2 patch=resurfaced(p,street,dist,.49*fine+.51*stone.b);
	// Silica, limestone and dark bitumen grains. Polishing reveals more stone
	// at the wheel tracks. Gravel and dust accumulate just inside a kerb.
	float stone_work=clamp(tiles*(1.-hard),0.,1.);
	float wear=clamp(hard*.66+stone_work*.312+dirt*.465,0.,1.);
	float coats=clamp(wheel*.682+patch.r*.195,0.,1.);
	float near=1.-smoothstep(5.5,26.,dist);
	vec3 chip=vec3(.513,.471,.42)*(1.-.26*patch.r);
	colour*=1.-hard*(.189-.146*variant+.047*wheel);
	// A strip of embedded grit stays warm along the gutter. Rubber and
	// polished binder follow the city's measured wheel tracks.
	colour*=mix(vec3(1.),vec3(.785,.792,.819),coats*(.29+.52*variant));
	rough-=.071*coats;
	colour*=1.+wear*(.876*strength+.078*(fine-.5))*near;
	colour=mix(colour,chip,near*smoothstep(.328,.571,strength)*hard*.17);
	colour=mix(colour,vec3(.288,.236,.177)*(.65+.633*stone.a),hard*rim*(.279+.162*variant));
	colour=mix(colour,vec3(.068,.067,.065)*(.28+1.41*stone.a),.661*patch.x);
	colour*=1.-.376*patch.y;
	rough-=.108*coats+.186*patch.y+.052*patch.x;
	rough+=near*wear*(.23*strength+.058*(stone.b-.49));
	slope*=1.-near*(hard*.754+stone_work*.152);
	slope+=near*wear*(stone.rg*2.-1.)*(.598-.117*coats);
}
