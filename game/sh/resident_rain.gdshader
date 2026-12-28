shader_type spatial;
render_mode cull_disabled;
global uniform vec4 weather_state;

varying flat vec3 ink;
varying flat float pattern;
varying float panel;
varying vec3 local_point;

void vertex() {
	// Quadratic interpolation through closed, half-tension and open. Cloth,
	// all eight ribs and the sliding runner share exactly the same weights.
	float t=min(1.,fract(INSTANCE_CUSTOM.a)/.995);
	float a=(1.-t)*(1.-2.*t);
	float b=4.*t*(1.-t);
	float c=t*(2.*t-1.);
	VERTEX=CUSTOM0.xyz*a+CUSTOM1.xyz*b+VERTEX*c;
	NORMAL=normalize(CUSTOM2.xyz*a+CUSTOM3.xyz*b+NORMAL*c);
	panel=COLOR.a;
	ink=INSTANCE_CUSTOM.rgb;
	pattern=floor(INSTANCE_CUSTOM.a);
	local_point=VERTEX;
	if (abs(PROJECTION_MATRIX[3].w)>.001) {
		vec3 light=normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX-=light*(.78/max(.02,length(MODEL_MATRIX[1].xyz)));
	}
}

float stripe(float v,float width,float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(fract(v+.5)-.5));
}

void fragment() {
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 colour=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float close=1.-smoothstep(3.2,10.,length(VERTEX));
	float rough=UV.x;
	float wet=weather_state.y;
	if (panel<.125) {
		vec2 q=UV2;
		vec2 grid=fwidth(q);
		float side=fract(q.x);
		float radial=q.y;
		float alternate=mod(floor(q.x),2.);
		float seam=stripe(q.x,.005,max(.0002,grid.x*.61));
		float edge=smoothstep(.977,.982,radial);
		float fibre=sin(1005.*local_point.x+441.*local_point.z)*sin(1433.*radial);
		fibre*=close*(1.-smoothstep(.42,1.3,172.*grid.y));
		colour=ink;
		vec3 pale=vec3(.76,.696,.543);
		if (pattern<.5) {
			// A contrasting double row of edge stitching.
			float ring=1.-smoothstep(.004,.006,abs(abs(radial-.924)-.013));
			colour=mix(colour,pale,.61*ring*close);
		} else if (pattern<1.5) {
			colour=mix(colour,pale,.259*alternate);
			colour*=1.-.276*smoothstep(.887,.891,radial);
		} else if (pattern<2.5) {
			// Staggered small dots on the outer two thirds.
			vec2 cells=vec2(8.,11.)*q;
			cells.x+=mod(floor(cells.y),2.)*.5;
			float dot_mark=1.-smoothstep(.091,.142,length(fract(cells)-.5));
			colour=mix(colour,pale,.667*dot_mark*close*smoothstep(.25,.36,radial));
		} else if (pattern<3.5) {
			vec2 tartan=local_point.xz*8.;
			vec2 aa=max(vec2(.001),fwidth(tartan)*.56);
			float lines=stripe(tartan.x,.114,aa.x)+stripe(tartan.y,.114,aa.y);
			colour*=1.-.23*lines;
			float stitch=max(stripe(tartan.x-.196,.018,aa.x),stripe(tartan.y+.196,.018,aa.y));
			colour=mix(colour,pale,.46*stitch*close);
		} else if (pattern<4.5) {
			float border=smoothstep(.814,.82,radial)*(1.-smoothstep(.943,.949,radial));
			colour=mix(colour,pale,.85*border);
		}
		float edge_light=.32*seam*close+.23*edge;
		float belly=sin(side*3.141593);
		colour*=.945+.089*belly+.052*fibre-edge_light;
		colour*=FRONT_FACING?1.:.668;
		rough-=wet*.133+fibre*.044;
		BACKLIGHT=colour*.231;
	} else if (panel<.36) {
		colour*=ink;
	} else if (panel<.65) {
		// Dark soft-touch handles and varnished ash crooks.
		float grain=sin(local_point.x*689.+local_point.y*23.+sin(local_point.z*123.));
		colour=mod(pattern,2.)<.5?vec3(.258,.105,.041)*(1.+.118*grain*close):vec3(.029,.026,.027);
	}
	ALBEDO=colour;
	METALLIC=UV.y;
	ROUGHNESS=clamp(rough,.16,.96);
	SPECULAR=.26+.227*wet;
	RADIANCE=vec4(vec3(.0),.739*(1.-METALLIC));
	NORMAL=n;
}
