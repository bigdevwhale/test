// The same orthogonal grid runs through the two fans at the end of
// Shashina. Round clay inserts sit in a second row of concave blocks.
void osipenko_pavers(vec2 entry,float dist,vec3 ray,float broad,float fine,
		float weight,inout vec3 c,inout vec3 dn,inout float rough,inout float cavity) {
	vec2 uv=(entry-vec2(.274,6.426))/.344;
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	if(weight<.003 || abs(entry.x-.49)>20.9 || entry.y< -8.37 || entry.y>14.1)return;
	float neck=1.-smoothstep(2.35,2.52,abs(entry.x-.618));
	float yard=smoothstep(3.13,3.55,entry.y);
	weight*=max(neck,yard)*smoothstep(-8.37,-7.42,entry.y)*(1.-smoothstep(13.517,13.858,entry.y));
	if(weight<.003)return;
	// The sawn faces reveal the same fine aggregate as the alley kerbs.
	// Use a single world-space texture across the seams and avoid a new
	// sampler. A tile cut from another batch keeps its own colour cast.
	vec2 stone_uv=uv*.385;
	vec2 du=dx*.385, dv=dy*.385;
	float tile_grit=textureGrad(h_gravel,stone_uv,du,dv).r;
	vec2 pores=textureGrad(n_gravel,stone_uv,du,dv).xy-.5;
	float px=max(length(dx),length(dy));
	float aa=clamp(.373*px,.001,.071);
	float visible=1.-smoothstep(.238,.817,px);
	float near_=1.-smoothstep(.046,.207,px);
	vec2 local=fract(uv+.5)-.5;
	const float rim=.377;
	float radius=length(local);
	if(dist<10. && detail_grid.w>.5) {
		// At an oblique angle a 7 mm deep edge has a visible inner wall.
		float cut=1.-smoothstep(.003,.035,abs(radius-rim));
		vec2 view=tilted(ray.xz,vec2(.7071068,.7071068))/max(.32,ray.y);
		uv-=.0203*view*cut*(1.-smoothstep(4.,10.,dist));
		local=fract(uv+.5)-.5;
		radius=length(local);
	}
	vec2 cell=floor(uv+.5);
	float tone=weather_seed(cell);
	float pale=weather_seed(floor(uv)+vec2(19.,11.));
	float edge=abs(radius-rim);
	float seam=min(abs(local.x),abs(local.y));
	float disk=1.-smoothstep(rim-aa,rim+aa,radius);
	float joint=1.-smoothstep(.003,.018+aa,edge);
	float slot=(1.-smoothstep(.002,.012+aa,seam))*(1.-disk);
	float recess=max(joint,slot)*near_;
	vec2 radial=local/max(.0001,radius);
	vec2 from_corner=.5-abs(local);
	float key=1.-smoothstep(.118-aa,.127+aa,from_corner.x+from_corner.y);
	float bloom=.0;
	vec2 sculpt=vec2(0.);
	if(near_>.01 && radius<.356) {
		float phi=atan(local.y,abs(local.x)+.0001);
		float hub=smoothstep(.047,.079,radius)*(1.-smoothstep(.298,.324,radius));
		float ticks=sin(24.*phi+.258);
		bloom=hub*smoothstep(.63,.971,ticks)*near_;
		sculpt=vec2(-radial.y,radial.x)*sign(local.x)*cos(24.*phi+.258)*.061*hub;
	}
	vec3 red=mix(vec3(.268,.143,.122),vec3(.439,.231,.182),tone);
	vec3 block=mix(vec3(.307,.268,.217),vec3(.481,.405,.305),pale);
	block*=1.-.195*key;
	float abrasion=smoothstep(.431,.706,(tile_grit+.33*fine)*.754);
	float wear=smoothstep(.497,.817,broad*.337+fine*.456+pale*.206+abrasion*.143);
	vec3 bed=mix(block,red,disk);
	bed=mix(bed,vec3(.519,.455,.364),.266*wear);
	float bead=smoothstep(.009,.013,edge)*(1.-smoothstep(.013,.029,edge));
	bed*=.752+.176*fine+.273*tile_grit-.519*recess+near_*.177*bead-.187*bloom;
	// Irregular weathered paste is strongest on the pale concave blocks.
	float pits=1.-smoothstep(.187,.351,tile_grit-.061*wear);
	bed*=1.-pits*(.366-.149*disk)*visible;
	bed+=vec3(.074,.05,.034)*abrasion*visible*(1.-disk);
	bed=mix(bed,bed.bgr,.047*wear);
	bed=mix(vec3(.352,.251,.201)*(.917+.179*broad),bed,visible);
	vec2 cut_normal=radial*sign(rim-radius)*(1.-smoothstep(.002,.033+aa,edge));
	vec2 slot_normal=abs(local.x)<abs(local.y) ? vec2(-sign(local.x),0.) : vec2(.0,-sign(local.y));
	cut_normal+=slot_normal*slot*.739;
	vec2 tilt=(cut_normal*.234+sculpt)*near_+pores*(.327-.111*disk)*visible;
	vec3 carved=world_normal(vec3(.5+tilt.x,.5-tilt.y,1.),vec2(.7071068,.7071068));
	carved.xy+=(dn.xy-.5)*.118;
	c=mix(c,bed,weight);
	dn=mix(dn,carved,weight);
	rough=mix(rough,.839+.054*(fine-.5)-.058*disk+.132*recess+.088*(.5-tile_grit),weight);
	cavity=mix(cavity,1.-.397*recess-.088*bloom,weight);
}
