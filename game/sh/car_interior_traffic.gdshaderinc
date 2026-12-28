// Convex cabin, bonnet and wheels of the nearest actual vehicles. The
// dimensions, paint, grade and lights come from the traffic simulation.
uniform int vehicle_count=0;
uniform vec4 vehicle_frames[3];
uniform vec4 vehicle_sizes[3];
uniform vec4 vehicle_colours[3];
uniform vec4 vehicle_states[3];

// Intersect the convex bonnet and roof independently. This remains stable
// for rays grazing the horizontal bonnet, even on a steep hill.
vec2 vehicle_box(vec3 p,vec3 inv,vec3 half_size){
	vec3 mid=-p*inv;
	vec3 extent=abs(inv)*half_size;
	vec3 lo=mid-extent;
	vec3 hi=mid+extent;
	return vec2(max(max(lo.x,lo.y),lo.z),min(min(hi.x,hi.y),hi.z));
}

void cut_plane(inout vec2 span,vec3 p,vec3 dir,vec3 axis,float boundary) {
	float x=dot(p,axis)-boundary;
	float speed=dot(dir,axis);
	if(speed<.0)span.x=max(span.x,x/max(.00001,-speed));
	else span.y=min(span.y,-x/max(.00001,speed));
}

float vehicle_hit(vec3 p,vec3 dir,vec3 inv,vec3 size,float estate,bool bus) {
	float belt=bus?1.174:.594*size.y;
	float bottom=bus?.316:.167;
	float trim=bus?.156:.124;
	vec2 base=vehicle_box(p-vec3(.0,(bottom+belt)*.5,.0),inv,vec3(size.x,(belt-bottom)*.5,size.z));
	float reach=size.x+size.z-trim;
	for(int i=0;i<2;i++){
		float s=i==0?-1.:1.;
		cut_plane(base,p,dir,vec3(s,.0,1.),reach);
		cut_plane(base,p,dir,vec3(s,.0,-1.),reach);
		cut_plane(base,p,dir,vec3(s,1.,.0),belt+size.x-.072);
		cut_plane(base,p,dir,vec3(.0,1.,s),belt+size.z-.092);
	}
	float hit=base.x<=base.y?base.x:96.;
	float h=size.y-belt;
	vec2 roof=vehicle_box(p-vec3(.0,belt+h*.5,.0),inv,vec3(size.x,h*.5,size.z));
	if(roof.x<min(roof.y,hit)){
		float slope=(bus?.013:.212)*size.x/h;
		float shoulder=(bus?.978:.944)*size.x+belt*slope;
		cut_plane(roof,p,dir,vec3(1.,slope,.0),shoulder);
		cut_plane(roof,p,dir,vec3(-1.,slope,.0),shoulder);
		float front=(bus?.007:.357)*size.z/h;
		float rear=(bus?.008:mix(.32,.157,estate))*size.z/h;
		cut_plane(roof,p,dir,vec3(.0,front,1.),(bus?.986:.53)*size.z+belt*front);
		cut_plane(roof,p,dir,vec3(.0,rear,-1.),(bus?.986:mix(.746,.924,estate))*size.z+belt*rear);
		if(roof.x<=roof.y)hit=min(hit,roof.x);
	}
	float radius=bus?.478:.313;
	for(int axle=0;axle<2;axle++){
		float z=bus?(axle==0?-2.632:3.194):(axle==0?-.606:.606)*size.z;
		vec2 local=p.yz-vec2(radius,z);
		float a=max(.00001,dot(dir.yz,dir.yz));
		float b=dot(dir.yz,local);
		float det=b*b-a*(dot(local,local)-radius*radius);
		if(det<.0)continue;
		vec2 ring=(-b+vec2(-1.,1.)*sqrt(det))/a;
		for(int side_id=0;side_id<2;side_id++){
			float cx=(side_id==0?-1.:1.)*(size.x-.11);
			vec2 cap=(cx-p.x)*inv.x+vec2(-.112,.112)*abs(inv.x);
			float entry=max(cap.x,ring.x);
			if(entry<min(cap.y,ring.y))hit=min(hit,entry);
		}
	}
	return hit;
}

vec3 vehicle_paint(vec3 p,vec3 ray,vec3 size,vec4 paint,vec4 state,float estate,bool bus) {
	float belt=bus?1.174:.594*size.y;
	float f=clamp((p.y-belt)/(size.y-belt),.0,1.);
	float front_limit=bus?.986:.53-f*.357;
	float rear_limit=bus?.986:mix(.746-f*.32,.924-f*.157,estate);
	float shoulder=bus?.978:.944-f*.212;
	float edge_x=abs(p.x)-size.x*(f>.0?shoulder:1.);
	float edge_z=abs(p.z)-size.z*(f>.0?(p.z>.0?front_limit:rear_limit):1.);
	float edge_y=p.y-(f>.0?size.y:belt);
	vec3 n=normalize(max(vec3(edge_x,edge_y,edge_z)+.094,vec3(.0001))*vec3(sign(p.x),1.,sign(p.z)));
	if(f>.0 && !bus)n=normalize(n+vec3(.0,.37+.61*abs(n.z),.0));
	float front=step(.0,p.z);
	float rx=abs(p.x)/size.x;
	float rz=abs(p.z)/size.z;
	float face=smoothstep(.90,.99,rz);
	float shine=1.-clamp(-dot(n,ray),.0,1.);
	float direct=.39+.66*max(.0,n.y)+.24*max(.0,-dot(n,ray));
	vec3 c=paint.rgb*direct+vec3(.086,.098,.112)*shine*shine;
	vec3 glow=vec3(.0);
	float glass=smoothstep(belt+.018,belt+.054,p.y)*(1.-smoothstep(size.y-.116,size.y-.061,p.y));
	if(glass>.0) {
		float post=1.-smoothstep(.017,.046,abs(p.z+.252));
		if(bus)post=1.-smoothstep(.034,.079,abs(fract(p.z*.714)-.5));
		float edge=smoothstep(.65,.84,rx);
		float frame=edge*max(post,1.-smoothstep(.036,.11,abs(n.x)));
		vec3 pane=mix(vec3(.021,.029,.035),vec3(.126,.159,.178),max(.0,n.y));
		pane*=.658+.341*smoothstep(belt+.04,size.y-.112,p.y);
		if(bus && rz>.91)pane*=.67+.33*smoothstep(.022,.056,abs(p.x));
		if(!bus && abs(n.z)>.41) {
			float off=abs(p.x)-.372;
			float backrest=1.-smoothstep(.168,.206,length(vec2(off,f*.514)));
			float head=1.-smoothstep(.072,.103,length(vec2(off,(f-.365)*.495)));
			float seat=max(backrest,head);
			float strip=1.-smoothstep(.034,.12,f);
			float mirror=(1.-smoothstep(.081,.121,abs(p.x)))*smoothstep(.72,.79,f);
			pane*=1.-.58*max(max(seat,strip),mirror);
			pane+=vec3(.135,.144,.158)*smoothstep(.38,.72,f)*(1.-seat)*(1.-mirror)*.472;
		}
		c=mix(c,pane,glass*(1.-frame));
	}
	float radius=bus?.478:.313;
	float axle=bus?(p.z>.0?3.194:-2.632):sign(p.z)*size.z*.606;
	float tyre=length(vec2(p.y-radius,p.z-axle));
	if(tyre<radius+.026 && rx>.72) {
		float hub=(1.-smoothstep(.53,.67,tyre/radius))*smoothstep(.956,.99,rx)*smoothstep(.2,.53,abs(ray.x));
		c=mix(vec3(.009,.011,.013),vec3(.174,.182,.193),hub);
		c*=.47+.53*smoothstep(.0,.26,p.y);
	}
	if(face>.01 && p.y<belt+.02){
		float y=p.y/(bus?1.32:1.);
		float grille=step(.227,y)*step(y,.698)*(1.-smoothstep(.402,.48,rx+.28*(y-.574)))*front;
		float sill=1.-smoothstep(.232,.309,y);
		float fog=smoothstep(.55,.706,rx)*(1.-smoothstep(.843,.928,rx))*(1.-smoothstep(.043,.079,abs(y-.364)));
		c=mix(c,vec3(.023,.026,.028)*(.867+.31*sin(y*119.)),max(max(grille,fog),sill));
		float badge=1.-smoothstep(.009,.021,abs(length(vec2(p.x,y-.632))-.047));
		c=mix(c,vec3(.42,.456,.483),badge*front);
		float plate=(1.-smoothstep(.245,.315,abs(p.x)))*(1.-smoothstep(.043,.074,abs(y-.485)));
		c=mix(c,vec3(.57,.56,.517),plate);
		float lamp=smoothstep(.46,.529,rx)*(1.-smoothstep(.918,.973,rx))*(1.-smoothstep(.051,.092,abs(y-.647-.081*(rx-.66))));
		float bulb=1.-smoothstep(.026,.068,length(vec2(abs(rx-.697)-.083,y-.648)));
		vec3 lens=mix(vec3(.396,.017,.007),mix(vec3(.047,.057,.068),vec3(.362,.392,.418),bulb),front);
		c=mix(c,lens,lamp*.89);
		lamp*=mix(1.,.226+.965*bulb,front);
		vec3 power=mix(vec3(.78,.015,.006)*(.52*night+state.y),vec3(2.64,2.24,1.73)*(.072+.928*night),front);
		if(abs(state.z)>.037 && sign(state.z)==sign(p.x) && rx>.797 && sin(TIME*7.7+state.w*1.337)>.0)
			power=vec3(2.25,.573,.031);
		glow=power*lamp*face;
	}
	return c*(1.-.938*night)+glow;
}

// Check only actual vehicle pixels against the city's block table. A
// crossing on the far side of a building must stay behind its facade.
bool occluded_vehicle(vec3 wp,vec3 ray,float distance_m){
	for(int i=0;i<building_count;i++){
		vec4 frame=wall_frames[i];
		vec4 bounds=wall_bounds[i];
		vec2 delta=wp.xz-frame.xy;
		vec2 across=vec2(-frame.w,frame.z);
		vec3 p=vec3(dot(delta,frame.zw),dot(delta,across),wp.y-bounds.z-.5*bounds.w);
		vec3 d=vec3(dot(ray.xz,frame.zw),dot(ray.xz,across),ray.y);
		vec3 inv=(step(vec3(.0),d)*2.-1.)/max(abs(d),vec3(.0001));
		vec2 at=vehicle_box(p,inv,vec3(bounds.xy,bounds.w*.5));
		if(at.x>.87 && at.x<min(distance_m,at.y))return true;
	}
	return false;
}

vec3 reflect_traffic(vec3 wp,vec3 ray,vec3 backdrop){
	float nearest=43.;
	vec3 result=backdrop;
	for(int i=0;i<vehicle_count;i++){
		vec4 frame=vehicle_frames[i];
		vec4 info=vehicle_sizes[i];
		vec4 paint=vehicle_colours[i];
		vec4 state=vehicle_states[i];
		vec3 size=info.xyz;
		vec2 forward=vec2(cos(frame.z),sin(frame.z));
		vec3 axis=normalize(vec3(forward.x,state.x,forward.y));
		vec3 side_axis=vec3(forward.y,frame.w,-forward.x);
		side_axis=normalize(side_axis-axis*dot(side_axis,axis));
		mat3 to_local=transpose(mat3(side_axis,cross(axis,side_axis),axis));
		vec3 origin=to_local*(wp-vec3(frame.x,info.w,frame.y));
		vec3 dir=to_local*ray;
		vec3 inv=(step(vec3(.0),dir)*2.-1.)/max(abs(dir),vec3(.0001));
		vec3 half_extent=vec3(size.x+.009,size.y*.5,size.z);
		vec3 mid=(vec3(.0,half_extent.y,.0)-origin)*inv;
		vec3 reach=half_extent*abs(inv);
		vec3 a=mid-reach;
		vec3 b=mid+reach;
		float t=max(max(a.x,a.y),a.z);
		float end=min(min(min(b.x,b.y),b.z),nearest);
		if(dir.y<-.01){
			float ground=-origin.y/dir.y;
			vec2 local=(origin+dir*ground).xz;
			float gap=length(max(abs(local)-size.xz*.896,vec2(.0)));
			if(ground<nearest && gap<.74 && !occluded_vehicle(wp,ray,ground)){
				float shadow=(1.-smoothstep(.0,.74,gap))*(1.-smoothstep(31.,39.,ground));
				result*=1.-.54*shadow;
			}
		}
		if(t>=end || t<.24)continue;
		bool bus=paint.w==2.;
		float estate=(paint.w==1. || paint.w==3.)?1.:0.;
		t=vehicle_hit(origin,dir,inv,size,estate,bus);
		if(t<end && t>.0 && !occluded_vehicle(wp,ray,t)) {
			float fade=(1.-smoothstep(31.,39.,t))*(1.-weather_state.w*.58);
			result=mix(result,vehicle_paint(origin+t*dir,dir,size,paint,state,estate,bus),fade);
			nearest=t;
		}
	}
	return result;
}
