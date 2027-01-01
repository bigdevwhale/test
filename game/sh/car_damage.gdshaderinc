// Row of a damaged car in the fleet atlas. The alpha channel remains
// exclusively for wheel animation, steering, lights and licence plate.
uniform sampler2D damage_table : filter_nearest, repeat_disable;

int damage_row(vec3 raw) {
	return raw.r<0. ? int(floor(-raw.r))-1 : -1;
}

vec4 damage_glass(vec3 raw) {
	int row=damage_row(raw);
	if(row<0 || row>=textureSize(damage_table,0).y) return vec4(0.);
	return texelFetch(damage_table,ivec2(0,row),0);
}

vec4 damage_focus(vec3 raw) {
	int row=damage_row(raw);
	if(row<0 || row>=textureSize(damage_table,0).y) return vec4(0.);
	return texelFetch(damage_table,ivec2(1,row),0);
}

vec3 vehicle_paint(vec3 raw) {
	if(raw.r>=0.) return raw;
	return vec3(2.*fract(-raw.r),raw.g<0.?-1.-raw.g:raw.g,raw.b);
}

// Table columns 0 and 1 are for windows. Column 2 stores individual
// lamps. Column 3 has body dimensions, plus count + tyre radius in W.
// Each following pair is one crease (panel, position, depth, wear)
// and the other car's paint and a stable seed for the scratch pattern.
vec4 damage_data(int row,int column) {
	return texelFetch(damage_table,ivec2(column,row),0);
}

float crease_height(vec4 hit,vec4 size,float seed) {
	float drift=sin(2.73*seed);
	if(hit.x>=1.5) return hit.x>2.5?.414+.032*drift:(abs(hit.y)<.241?.708:.467+.019*drift);
	float radius=fract(size.w);
	float reach=abs(hit.y)-size.z;
	return max(.58+.043*drift,radius+.04+sqrt(max(0.,(radius+.061)*(radius+.061)-reach*reach)));
}

void dent_panel(inout vec3 p,inout vec3 n,vec4 hit,vec4 size,float seed) {
	float depth=hit.z;
	if(depth<.01) return;
	float first=min(depth,1.);
	float extra=depth-first;
	float side=1.-2.*mod(hit.x,2.);
	if(hit.x<1.5) {
		vec3 q=p-vec3(side*(size.y-.028),crease_height(hit,size,seed),hit.y);
		float spread=first+.25*extra;
		vec3 inv=1./vec3(.379,.191+.208*spread,.437+.497*spread+.172*hit.w);
		float s=1.-dot(q*inv,q*inv);
		if(s<=0.) return;
		float phase=dot(q,vec3(3.2,41.,8.15));
		float wave=.793+.207*cos(phase);
		float delta=-side*.022*depth;
		p.x+=delta*s*s*wave;
		vec3 grad=-2.*s*wave*q*inv*inv-.207*s*s*sin(phase)*vec3(3.2,41.,8.15);
		n=normalize(n-grad*(delta*n.x/max(.42,1.+grad.x*delta)));
	} else {
		// Grille, lamps and bumper move together. Fold the bonnet behind
		// the fascia and leave the glass, roof and wheel hubs untouched.
		float inset=size.x-side*p.z;
		float blend=clamp((inset-.258)/.713,0.,1.);
		float upper=side>0.?0.:clamp((p.y-.753)/.251,0.,1.);
		if(blend>=1. || upper>=1.) return;
		float shoulder=1.-smoothstep(0.,1.,upper);
		float bias=clamp(1.23*hit.y/size.y,-1.,1.);
		float tilt=.461*bias/size.y;
		float skew=.921-.427*abs(bias)+tilt*p.x;
		float taper=1.-smoothstep(0.,1.,blend);
		float weight=skew*shoulder*taper;
		float lift=(side>0.?.126:.049)*(first*first+.82*extra);
		vec3 delta=vec3(0.,.63*lift*(p.y-.43),-side*depth*(side>0.?.193:.114));
		vec3 rise=vec3(0.,.63*lift,0.);
		if(p.y>.649 && abs(p.x)<.843) {
			float y=min(1.,(p.y-.649)/.162);
			float x=max(0.,(abs(p.x)-.63)/.213);
			float lid=smoothstep(0.,1.,y);
			float edge=1.-smoothstep(0.,1.,x);
			float phase=12.4*inset+3.46*p.x;
			float fold=lift*(.32+.51*sin(phase));
			delta.y+=lid*edge*fold;
			rise.x-=sign(p.x)*6.*x*(1.-x)*lid*fold/.213;
			rise.y+=6.*y*(1.-y)*edge*fold/.162;
			rise+=vec3(3.46,0.,-12.4*side)*(.51*lift*lid*edge*cos(phase));
		}
		vec3 grad=vec3(tilt*taper*shoulder,-6.*upper*(1.-upper)*skew*taper/.251,
			side*skew*6.*blend*(1.-blend)*shoulder/.713);
		if(hit.x==3. && abs(p.x)>.33 && p.y>.42) {
			float x=min(1.,(abs(p.x)-.33)/.4);
			float y=min(1.,(p.y-.42)/.33);
			float a=smoothstep(0.,1.,x);
			float b=smoothstep(0.,1.,y);
			float guard=1.-.61*a*b;
			grad*=guard;
			grad.x-=weight*.61*b*sign(p.x)*6.*x*(1.-x)/.4;
			grad.y-=weight*.61*a*6.*y*(1.-y)/.33;
			weight*=guard;
		}
		p+=weight*delta;
		rise*=weight/max(.42,1.+weight*rise.y);
		n-=rise*n.y;
		grad-=rise*grad.y;
		n=normalize(n-grad*(dot(delta,n)/max(.42,1.+dot(grad,delta))));
	}
}

void dent_body(inout vec3 p,inout vec3 n,int row,vec4 size) {
	if(p.y<.107 || p.y>1.31) return;
	vec3 source=p;
	vec3 normal=n;
	float best=0.;
	for(int i=0;i<int(size.w);i++) {
		vec4 hit=damage_data(row,4+i*2);
		vec3 q=source;
		vec3 bent=normal;
		float seed=hit.x<1.5?damage_data(row,5+i*2).a:0.;
		if(seed<0.) seed=-1.-seed;
		dent_panel(q,bent,hit,size,seed);
		float move=dot(q-source,q-source);
		if(move>best) {
			p=q;
			n=bent;
			best=move;
		}
	}
}

