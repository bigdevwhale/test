uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec4 stone=texture(aggregate,p/mix(.9667,.437,hard));
	float strength=stone.a-.447;
	float variant=texture(noise_tex,p*vec2(.061,.099)).r;
	float fine=texture(noise_tex,p*3.54).r;
	vec2 patch=resurfaced(p,street,dist,.49*fine+.51*stone.b);
	// Silica, limestone and dark bitumen grains. Polishing reveals more stone
	// at the wheel tracks. Gravel and dust accumulate just inside a kerb.
	float stone_work=clamp(tiles*(1.-hard),0.,1.);
	float wear=clamp(hard*.56+stone_work*.312+dirt*.465,0.,1.);
	float coats=clamp(wheel*.682+patch.r*.195,0.,1.);
	float near=1.-smoothstep(5.5,26.,dist);
	vec3 chip=vec3(.513,.471,.42)*(1.-.26*patch.r);
	colour*=1.-hard*(.221-.155*variant+.044*wheel);
	colour*=1.+wear*(.876*strength+.078*(fine-.5))*near;
	colour=mix(colour,chip,near*smoothstep(.328,.571,strength)*hard*.17);
	colour=mix(colour,vec3(.288,.236,.177)*(.65+.633*stone.a),hard*rim*(.279+.162*variant));
	colour=mix(colour,vec3(.068,.067,.065)*(.28+1.41*stone.a),.661*patch.x);
	colour*=1.-.376*patch.y;
	rough-=.108*coats+.186*patch.y+.052*patch.x;
	rough+=near*wear*(.23*strength+.058*(stone.b-.49));
	slope*=1.-near*(hard*.44+stone_work*.152);
	slope+=near*wear*(stone.rg*2.-1.)*(.654-.121*coats);
}
