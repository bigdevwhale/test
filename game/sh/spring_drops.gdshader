shader_type spatial;
render_mode cull_back, depth_draw_never;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/spring_flow.gdshaderinc"
global uniform float night;

varying vec2 droplet;

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float clock=TIME;
	float height=discharge.y;
	float energy=clamp(height*.74,.37,1.);
	float scale=.57+.43*energy;

	vec3 position;
	vec3 velocity;
	float diameter=(.00168+.00544*seed.z*seed.z)*scale;
	float elongation;
	float coverage;
	if(seed.w<.31) {
		// Parcels peel off tangentially towards the end of the fall.
		float start=.34+.51*seed.x;
		float remaining=spring_flight()*(1.-start);
		float phase=clock/(remaining*1.61)+seed.y;
		float u=min(1.,fract(phase)*1.61);
		float angle=TAU*(seed.y+floor(phase)*.381966);
		vec2 radial=vec2(cos(angle),sin(angle));
		float t=start+(1.-start)*u;
		vec2 slip=radial*(spring_radius(start)+(.021+.038*seed.z)*u);
		position=spring_axis(t,clock)+vec3(slip.x,.0,slip.y);
		velocity=vec3(.0,-2.*height*t,discharge.x)/spring_flight();
		elongation=diameter*1.35+.00223*length(velocity);
		coverage=smoothstep(.03,.24,u)*(1.-smoothstep(.816,.994,u));
	} else {
		// Re-emit at the lip of the short-lived depression, with some
		// momentum carried forward from the spout. Derive time in the
		// air from launch velocity, so each bead lands on the surface.
		float up=(.537+1.063*seed.x*seed.x)*sqrt(energy);
		float life=2.*up/9.81;
		float interval=1.16+.63*seed.z;
		float phase=clock/(life*interval)+seed.y;
		float u=min(1.,fract(phase)*interval);
		float angle=TAU*(seed.y+floor(phase)*.618034);
		vec2 radial=vec2(cos(angle),sin(angle));
		float age=life*u;
		vec2 throw_dir=radial*(.177+.537*seed.z)*sqrt(energy)+vec2(.0,.104);
		vec2 base=spring_wobble(1.,clock-age)+radial*.018;
		vec2 delta=base+throw_dir*age;
		position=vec3(delta.x,-height+age*(up-4.905*age),discharge.x+delta.y);
		velocity=vec3(throw_dir.x,up-9.81*age,throw_dir.y);
		elongation=diameter*(1.+.331*seed.y)+.00367*length(velocity);
		coverage=smoothstep(.007,.112,u)*(1.-smoothstep(.853,1.,u));
	}
	vec3 y=normalize(velocity);
	vec3 x=normalize(cross(y,vec3(.0,.0,1.))+.00001);
	vec3 z=cross(x,y);
	mat3 orientation=mat3(x,y,z);
	vec3 axes=vec3(diameter,elongation,diameter);
	VERTEX=position+orientation*(VERTEX*axes)*sqrt(coverage);
	NORMAL=normalize(orientation*(NORMAL/axes));
	droplet=vec2(coverage,seed.y);
}

void fragment() {
	float open=spring_open();
	float dist=length(VERTEX);
	float coverage=droplet.x*open*(1.-smoothstep(8.,23.,dist));
	if(coverage<.01) discard;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=spring_sky(ray,night);
	float rim=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	float glint=smoothstep(.341,.939,ray.y);
	vec3 daylight=vec3(.49,.6,.686)*mix(1.,.108,night);
	ALBEDO=vec3(.044,.067,.083);
	float spark=smoothstep(.15,.826,ray.y+.36*ray.x);
	EMISSION=sky*(.37+.73*rim)+daylight*(.071+.884*glint+.75*spark+.11*droplet.y);
	SPECULAR=.0;
	ROUGHNESS=.35;
	ALPHA=coverage*(.786+.124*rim+.09*glint);
}

void light() {
	vec3 lamp=LIGHT_COLOR*(ATTENUATION/PI);
	DIFFUSE_LIGHT+=lamp*(.19+.45*max(.0,dot(NORMAL,LIGHT)));
	vec3 h=normalize(LIGHT+VIEW);
	SPECULAR_LIGHT+=spring_limit(lamp*.82*pow(max(.0,dot(h,NORMAL)),23.),1.56);
}
