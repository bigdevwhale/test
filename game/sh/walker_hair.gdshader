shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"

float strand_grain(vec2 p) {
	return fract(52.9829*fract(dot(p,vec2(.06711,.00584))));
}
varying vec3 fibre;
varying float skin_gloss;
void fragment() {
	vec4 t=texture(cloths,vec3(UV,cloth.x));
	float dist=length(VERTEX);
	float mip=max(0.,log2(max(.001,max(fwidth(UV.x),fwidth(UV.y))*1024.*.62)));
	float a=t.a*(1.+min(mip,4.)*.168);
	bool shadow=abs(PROJECTION_MATRIX[3].w)>.001;
	float threshold=shadow?.46:.223+.219*fract(strand_grain(FRAGCOORD.xy)+foliage_phase);
	vec3 dir=dFdy(VERTEX)*dFdx(UV.x)-dFdx(VERTEX)*dFdy(UV.x);
	if (a<threshold) discard;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float near=1.-smoothstep(4.,12.,dist);
	n=bumped(n,VERTEX,UV,(t.gb-.5)*2.,.98*near);
	vec3 up=VIEW_MATRIX[1].xyz;
	vec3 sweep=up-n*dot(up,n);
	vec3 strand=dir*inversesqrt(max(1.e-18,dot(dir,dir)));
	vec3 comb=sweep+strand*sign(dot(strand,sweep))*.11;
	fibre=comb*inversesqrt(max(1.e-15,dot(comb,comb)));
	float ao=max(.52,COLOR.r);
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	// Soft sheen follows neighbouring fibres. Tone down the blown-out halo
	// at the tips, preserve colour in graduated grey and light blond hair.
	float freq=1.-smoothstep(.00084,.003,fwidth(UV.x));
	float fibres=sin(UV.x*2518.+sin(93.*UV.y))*sin(UV.x*1671.+32.*UV.y);
	float clump=sin(UV.x*241.+.58*sin(UV.y*42.))*.075+sin(UV.x*421.+.36*cos(UV.y*21.))*.059;
	float intensity=.276+1.38*t.r+near*(.137*fibres*freq+clump*.65);
	skin_gloss=clamp(intensity*.9,.12,1.35)*(.87+.13*freq);
	vec3 hue=mix(tint,vec3(dot(tint,vec3(.3,.58,.12))),.105);
	NORMAL=n;
	ALBEDO=(hue+vec3(.0042,.0027,.0018))*max(.12,intensity)*(.32+.68*ao)*(1.+.21*edge*edge);
	ROUGHNESS=.49+.147*(1.-t.r);
	SPECULAR=.194;
	RADIANCE=vec4(0.,0.,0.,.89);
	BACKLIGHT=hue*.106;
	AO=ao;
	AO_LIGHT_AFFECT=.34;
}

// Longitudinal sheen on a bundle of hair, with a warmer, broader secondary
// reflection. Both lobes turn with the original strands and use real shadows.
void light() {
	float nl=dot(NORMAL,LIGHT);
	vec3 lamp=LIGHT_COLOR*(ATTENUATION/PI);
	DIFFUSE_LIGHT+=lamp*(max(.0,nl+.115)*.875+.12*max(.0,-nl));
	vec3 h=normalize(LIGHT+VIEW);
	float tangent=dot(h,fibre);
	float nh=max(.0,dot(NORMAL,h));
	float sheen=exp2(-15.*tangent*tangent)*.018;
	float low=exp2(-7.*tangent*tangent)*.017;
	float side=1.-abs(dot(NORMAL,VIEW));
	float across=.28+.72*nh*nh;
	float open=.42+.42*nl+.29*side*side;
	SPECULAR_LIGHT+=lamp*skin_gloss*open*across*(vec3(.89,.936,.962)*sheen+vec3(1.,.763,.573)*low);
}
