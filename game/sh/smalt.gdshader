shader_type spatial;
// Glazed mosaic tile, with pale grout and tiny changes of angle at the edges.
// Blend projections at seams on the curved legs, heads and tentacles.
varying vec3 pos;
varying vec3 n;
float hash(vec2 p) {
	vec3 b = fract(p.xyx * vec3(.1031,.1030,.0973));
	b += dot(b,b.yzx+33.33);
	return fract((b.x+b.y)*b.z);
}
vec3 tiled(vec2 q){
	q += vec2(sin(q.y*.112)*.49,cos(q.x*.096)*.19);
	q.x+=mod(floor(q.y),2.)*.13;
	float grain=hash(floor(q));
	vec2 edge=abs(fract(q)-.5);
	float d=max(edge.x,edge.y);
	float w=min(.5,.36*max(fwidth(q).x,fwidth(q).y));
	float fade=1.-smoothstep(.078,.375,w);
	float joint=mix(.106,smoothstep(.424-w,.474+w,d),fade);
	float bevel=smoothstep(.327-w,.409+w,d)*(1.-joint)*fade;
	return vec3(joint,(grain-.5)*fade,bevel);
}
void vertex(){
	pos=VERTEX;
	n=NORMAL;
}
void fragment(){
	vec3 weights=pow(abs(n),vec3(6.));
	weights/=max(.001,dot(weights,vec3(1.)));
	vec3 grid=(pos-vec3(612.,-20.,95.))*34.1;
	vec3 tile=weights.x*tiled(grid.zy)+weights.y*tiled(grid.xz)+weights.z*tiled(grid.xy);
	vec3 glaze=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*(1.+.374*tile.y+.164*tile.z);
	ALBEDO=mix(glaze,vec3(.513,.471,.414),tile.x*.734);
	ROUGHNESS=.255+.094*tile.y+.537*tile.x;
	SPECULAR=.536-.327*tile.x;
}
