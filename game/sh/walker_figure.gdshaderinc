// Pedestrians: skeleton in a texture, dyes in a palette, fabrics in layers.
// skin: three texels per bone. Rows of an outfit: walk, stand, sit, one info row.
// INSTANCE_CUSTOM.y: person*16+dye, +256 per season, +1024 umbrella, +2048 seated;
// its fraction opens the umbrella.
uniform sampler2D skin : filter_linear, repeat_disable;
uniform sampler2D fabric : source_color,filter_nearest,repeat_disable;
uniform sampler2DArray skins : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2DArray cloths : filter_linear_mipmap,repeat_enable;
uniform vec2 span;
uniform float walk_rows;
uniform float stand_rows;
uniform float sit_rows;
uniform float people;
uniform float dyes;
global uniform float foliage_phase;
varying vec3 tint;
varying vec3 second;
varying vec3 plain;
varying flat vec2 cloth;
varying flat float blink;
varying float hem;
varying float shut;

mat4 bone_at(float j,float walk,float stand,float pace) {
	float x=j*3.+.5;
	vec4 a=vec4(0.),b=vec4(0.),c=vec4(0.);
	if (pace>.001) {
		a=textureLod(skin,vec2(x*span.x,walk),0.)*pace;
		b=textureLod(skin,vec2((x+1.)*span.x,walk),0.)*pace;
		c=textureLod(skin,vec2((x+2.)*span.x,walk),0.)*pace;
	}
	if (pace<.999) {
		float k=1.-pace;
		a+=textureLod(skin,vec2(x*span.x,stand),0.)*k;
		b+=textureLod(skin,vec2((x+1.)*span.x,stand),0.)*k;
		c+=textureLod(skin,vec2((x+2.)*span.x,stand),0.)*k;
	}
	return mat4(a,b,c,vec4(0.,0.,0.,1.));
}
void vertex() {
	float id=floor(INSTANCE_CUSTOM.y);
	float seated=step(2048.,id);
	id-=2048.*seated;
	float carrying=step(1024.,id);
	id-=1024.*carrying;
	float season=floor(id/256.);
	id-=256.*season;
	float person=floor(id/16.)+season*people;
	float pace=INSTANCE_CUSTOM.z;
	float slope=INSTANCE_CUSTOM.w;
	float block=walk_rows+stand_rows+sit_rows+4.;
	float first=person*block;
	float info=(first+block-.5)*span.y;
	float walk=(first+fract(INSTANCE_CUSTOM.x)*walk_rows+.5)*span.y;
	float own=fract(id*.6180340+.17);
	float idle=fract(TIME*(.13+.05*own)+own);
	float stand=(first+walk_rows+1.+(seated>.5?stand_rows+1.+idle*sit_rows:idle*stand_rows)+.5)*span.y;
	vec4 joint=floor(CUSTOM0*255.+.5);
	vec4 load=CUSTOM1;
	float head=dot(vec4(equal(joint,vec4(4.))),load)+.4*dot(vec4(equal(joint,vec4(3.))),load);
	vec3 rest=VERTEX;
	if (carrying>.5) joint+=vec4(7.)*vec4(greaterThanEqual(joint,vec4(14.)))*vec4(lessThanEqual(joint,vec4(16.)));
	if (head>.01) {
		// Unsynchronised glances to the sides while the body keeps its course.
		vec3 pivot=textureLod(skin,vec2(.5*span.x,info),0.).xyz;
		float turn=(.16*sin(TIME*.83+own*41.)+.09*sin(TIME*.37+own*17.))*head;
		mat2 glance=mat2(vec2(cos(turn),-sin(turn)),vec2(sin(turn),cos(turn)));
		VERTEX.xz=pivot.xz+glance*(VERTEX.xz-pivot.xz);
		NORMAL.xz=glance*NORMAL.xz;
	}
	if (joint.x==23. && load.x>.5) {
		// Close the fingers around the handle of the umbrella.
		vec3 knuckle=textureLod(skin,vec2(1.5*span.x,info),0.).xyz;
		float curl=2.35*smoothstep(-.012,.062,knuckle.y-VERTEX.y);
		vec2 axle=knuckle.xy+vec2(.020,.0);
		mat2 bend=mat2(vec2(cos(curl),sin(curl)),vec2(-sin(curl),cos(curl)));
		VERTEX.xy=axle+bend*(VERTEX.xy-axle);
		NORMAL.xy=bend*NORMAL.xy;
	}
	if (joint.x==24.) {
		float open=fract(INSTANCE_CUSTOM.y);
		float edge=smoothstep(.03,.095,length(VERTEX.xz))*step(.514,VERTEX.y);
		VERTEX.y-=length(VERTEX.xz)*.68*(1.-open)*edge;
		VERTEX.xz*=1.-edge*(1.-open)*.909;
	}
	mat4 m=bone_at(joint.x,walk,stand,pace)*load.x;
	if (load.y>.003) m+=bone_at(joint.y,walk,stand,pace)*load.y;
	if (load.z>.003) m+=bone_at(joint.z,walk,stand,pace)*load.z;
	if (load.w>.003) m+=bone_at(joint.w,walk,stand,pace)*load.w;
	// Rows were stored, so multiply from the left.
	VERTEX=(vec4(VERTEX,1.)*m).xyz;
	NORMAL=normalize((vec4(NORMAL,0.)*m).xyz);
	VERTEX.y+=slope*VERTEX.z*(1.-smoothstep(.05,.75,rest.y));
	hem=VERTEX.y;
	if (abs(PROJECTION_MATRIX[3].w)>.001) {
		// Soft sun shadows look for blockers with a few samples over a wide
		// radius. A blocker closer than a forearm is missed by some of them,
		// and the body gets a dotted shadow of itself. Move the caster along
		// the ray instead: the shadow on the ground stays where it is, and
		// the baked occlusion covers the lost contact on the figure.
		vec3 light=normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX-=light*min(.78,max(0.,hem-.50*seated)*.92);
	}
	cloth=UV2;
	float row=(id+.5)*dyes;
	tint=textureLod(fabric,vec2((UV2.y+.5)/16.,row),0.).rgb;
	float other=UV2.y<.5||UV2.y>8.5?1.:3.;
	second=textureLod(fabric,vec2((other+.5)/16.,row),0.).rgb;
	plain=CUSTOM2.gba;
	COLOR=vec4(CUSTOM2.r,0.,0.,1.);
	float tempo=.17+.12*own;
	shut=1.-smoothstep(.013,.10,abs(fract(TIME*tempo+own*7.)-.5)/tempo);
}
vec3 bumped(vec3 n,vec3 p,vec2 uv,vec2 xy,float strength) {
	// Cotangent frame from screen derivatives.
	vec3 px=dFdx(p),py=dFdy(p);
	vec2 ux=dFdx(uv),uy=dFdy(uv);
	vec3 a=cross(py,n),b=cross(n,px);
	vec3 t=a*ux.x+b*uy.x;
	vec3 s=a*ux.y+b*uy.y;
	float k=inversesqrt(max(max(dot(t,t),dot(s,s)),1.e-20));
	return normalize(n+(t*xy.x-s*xy.y)*k*strength);
}
