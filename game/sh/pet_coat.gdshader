shader_type spatial;
render_mode cull_disabled;

// One animal's current pose. The last two weights are mostly zero.
uniform vec4 frames[96];
uniform vec4 base_color : source_color;
uniform vec4 mantle : source_color;
uniform vec4 bib : source_color;
uniform vec4 collar : source_color;
uniform vec4 iris : source_color;
uniform vec4 pattern; // breed, markings, coat seed, eye line
uniform vec4 expression; // blink, pant, eye direction
varying vec3 rest;
varying vec3 masks;
varying flat float slot;

void vertex() {
	rest = VERTEX;
	slot = floor(255.0 * CUSTOM2.x + .5);
	masks = CUSTOM2.yzw;
	if (slot >= 6. && slot < 10.) {
		// The eyes disappear under the upper lid with a thin dark crease left.
		VERTEX.y = mix(VERTEX.y, pattern.w - .011, expression.x * (slot == 9. ? .923 : 1.));
		VERTEX.z -= slot == 9. ? .0 : .012 * expression.x;
	}
	if (slot == 13.) VERTEX.z -= (1. - expression.y) * .084;
	ivec4 ids = 3 * ivec4(CUSTOM0 * 255. + .5);
	vec4 r0 = frames[ids.x] * CUSTOM1.x;
	vec4 r1 = frames[ids.x+1] * CUSTOM1.x;
	vec4 r2 = frames[ids.x+2] * CUSTOM1.x;
	for (int k = 1; k < 4; k++) {
		if (CUSTOM1[k] < .003) break;
		r0 += frames[ids[k]] * CUSTOM1[k];
		r1 += frames[ids[k]+1] * CUSTOM1[k];
		r2 += frames[ids[k]+2] * CUSTOM1[k];
	}
	vec4 p = vec4(VERTEX, 1.);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)));
	// Keep the filtered sun penumbra off the animal's own coat.
	if (abs(PROJECTION_MATRIX[3].w) > .001) {
		vec3 ray = normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX -= ray*min(.762, max(.0,VERTEX.y-.05)*.89);
	}
}

float hash3(vec3 p) {
	p = fract(p * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}
float patch(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	vec3 a = vec3(1.,0.,0.);
	float lo = mix(mix(hash3(i),hash3(i+a),f.x),mix(hash3(i+a.yxz),hash3(i+a+a.yxz),f.x),f.y);
	i.z += 1.;
	float hi = mix(mix(hash3(i),hash3(i+a),f.x),mix(hash3(i+a.yxz),hash3(i+a+a.yxz),f.x),f.y);
	return mix(lo,hi,f.z);
}

void fragment() {
	float breed = pattern.x;
	float kind = pattern.y;
	float seed = pattern.z;
	float distance_to_eye = length(VERTEX);
	float fine = 1. - smoothstep(2.6, 8., distance_to_eye);
	bool cat = breed > 3.5;
	vec3 fur = base_color.rgb;
	vec3 n = NORMAL;
	float dull = .841;
	float shine = .137;
	float occlusion = masks.b;
	float edge = 1. - clamp(dot(VIEW, n), 0., 1.);
	bool hair = slot < 3. || slot == 16.;
	if (hair) {
		float dark = masks.r;
		float pale = masks.g;
		float cheek = pattern.w - rest.y;
		
		float texture_line = .0;
		float fleck = .5;
		if (fine > .0) {
			fleck = patch(rest*19.+seed);
			vec3 fibre = vec3(rest.x*213., rest.y*76.-rest.z*96., rest.z*102.);
			float face = smoothstep(.637,.891,rest.z);
			fibre = mix(fibre,vec3(rest.x*207.+rest.y*21.,rest.y*134.,rest.z*72.),face);
			texture_line = (patch(fibre+fleck*2.)-.5)*fine;
			dark += (fleck-.5)*.291 + texture_line*.257;
			pale += (fleck-.5)*.218 + texture_line*.177;
		}
		float shade = smoothstep(.226,.843,dark);
		float light = smoothstep(.237,.734,pale);
		if (slot == 16.) {
			float s = masks.r;
			light = (breed == 3. || breed == 2.) ? smoothstep(.71,.804,s) : .0;
			shade = breed == 1. ? .66+.31*s : .218;
			if (cat) {
				shade = kind == 4. ? smoothstep(.14,.41,s) : .21;
				if (kind < 2.5) shade += (.61*smoothstep(.22,.764,sin(s*51.+.5))+smoothstep(.85,.96,s))*fine;
			}
		} else if (slot == 1. || slot == 2.) {
			light = .0;
			shade = slot == 2. ? .42 : (breed == 1. ? .823 : .22);
			if (cat) shade = kind == 4. ? .982 : .357;
		} else if (cat) {
			// Stripes turn on the flank, ring around each leg and meet at the forehead.
			if (kind < 2.5) {
				float ripple = patch(rest*29.+vec3(seed))*2.17 + texture_line*1.51;
				float angle = rest.z*57.+3.29*sin(rest.y*9.+rest.x*6.+seed)+fleck*2.7+patch(rest*6.)*3.71+ripple;
				float legs = smoothstep(.217,.866,sin(rest.y*61.+rest.z*6.+fleck*2.+ripple));
				float torso = smoothstep(.077,.948,sin(angle));
				float forehead = smoothstep(.52,.766,rest.z)*smoothstep(-.162,-.05,-cheek);
				float narrow = abs(rest.x)*128.+sin(rest.y*26.)*1.94+rest.y*7.+fleck*1.813+ripple;
				float brow = smoothstep(.15,.927,sin(narrow))*smoothstep(-.01,.058,-cheek);
				float side = .58*smoothstep(.22,.91,sin(rest.y*118.+abs(rest.x)*54.+ripple))*smoothstep(.053,.151,abs(rest.x));
				brow = mix(brow, side, smoothstep(-.027,.023,cheek));
				float bands = mix(mix(legs,torso,smoothstep(.28,.477,rest.y)),brow,forehead);
				float flecks = (.28+.39*fleck)*bands*smoothstep(.009,.17,rest.y);
				shade = .53*shade+flecks*fine+.059;
				light *= .71;
			} else if (kind == 3.) {
				// Calico islands with uneven edges.
				float pie = patch(rest*3.94+seed);
				shade = smoothstep(.317,.433,pie+texture_line*.06);
				light = max(light,smoothstep(.553,.656,pie+texture_line*.084));
			} else if (kind == 4.) {
				shade = max(shade*.44, max(smoothstep(.716,.975,rest.z), 1.-smoothstep(.114,.318,rest.y)));
				light = .0;
			}
		} else if (breed == 1.) {
			shade = max(shade, smoothstep(.761,.945,rest.z));
		} else if (breed == 0.) {
			light *= mix(.698,.25,smoothstep(.678,.913,rest.z));
		}
		fur = mix(base_color.rgb, mantle.rgb, clamp(shade,0.,1.));
		fur = mix(fur, bib.rgb, light);
		if (slot == 1.) fur = mix(fur, vec3(.352,.152,.116), masks.r*.84);
		fur *= .86 + .384*texture_line + .108*(fleck-.5);
		fur += (sqrt(max(fur,vec3(.002)))+.022) * pow(edge,3.) * .122;
		n = normalize(n+.087*texture_line*vec3(.71,.42,.49));
		BACKLIGHT = fur*.107;
	} else if (slot == 4.) {
		fur = cat && kind != 4. ? vec3(.446,.159,.119) : vec3(.018,.014,.013);
		fur *= 1.-.768*masks.r-.21*masks.g;
		dull = .42;
		shine = .39;
	} else if (slot >= 6. && slot < 9.) {
		vec2 uv = masks.rg*2.-1.-expression.zw;
		// A dark upper lid and a broken ring of lighter radial flecks.
		float ring = atan(uv.y,uv.x+.0001);
		float iris_light = .612-.318*uv.y+.076*sin(ring*23.+6.*length(uv));
		iris_light += .074*sin(ring*41.+length(uv)*16.);
		iris_light *= cat ? .92 : .528;
		fur = iris.rgb*iris_light;
		float pupil = length(uv*vec2(cat ? 2.67 : 1.53,cat ? 1.158 : 1.31));
		float surround = smoothstep(.724,.945,length(uv));
		fur = mix(fur,vec3(.004,.006,.007),max(surround,1.-smoothstep(.798,1.05,pupil)));
		float glint = .737*(1.-smoothstep(.034,.164,distance(uv,vec2(.241,.289))));
		glint += .38*(1.-smoothstep(.021,.082,distance(uv,vec2(-.371,-.286))));
		fur += vec3(.713,.781,.83)*glint;
		fur = mix(fur,vec3(.012,.008,.006),expression.x);
		dull = .211;
		shine = .225;
	} else if (slot == 10.) {
		fur = vec3(.076,.056,.043);
	} else if (slot == 11.) {
		fur = mix(collar.rgb, vec3(.69,.568,.416), .63*masks.g);
		dull = .661;
	} else if (slot == 12.) {
		fur = vec3(.631,.441,.214);
		METALLIC = .727;
		dull = .462;
	} else if (slot == 13.) {
		fur = vec3(.522,.122,.121);
		dull = .434;
	} else if (slot == 14.) {
		fur = vec3(.398,.349,.291);
	} else if (slot == 15.) {
		fur = mix(mix(base_color.rgb,bib.rgb,.447),vec3(.018,.009,.009),masks.r);
		if (breed == 1.) fur = mix(mantle.rgb,vec3(.012,.008,.007),masks.r);
		fur *= .811;
	} else {
		fur = vec3(.013,.009,.009);
	}
	ALBEDO = fur*(.32+.68*occlusion);
	AO = occlusion;
	AO_LIGHT_AFFECT = .23;
	ROUGHNESS = dull;
	SPECULAR = shine;
	NORMAL = n;
}

