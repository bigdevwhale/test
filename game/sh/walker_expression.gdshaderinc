// The skin, lash strips and the inner lip island share a rotated UV
// chart. All offsets are in metres in the resident's neutral head frame.
void play_expression(inout vec3 p,inout vec3 n,vec2 uv,float own,vec4 performance,
		vec4 brows,vec4 cheek,float closure,float elevation,vec2 phoneme,float smile,float eye_y,float head_scale) {
	float across=abs(uv.y-.49962);
	float side=sign(p.x);
	float upper=1.-smoothstep(.300,.305,uv.x);
	float eyelid=1.-smoothstep(.012,.021,abs(across-.047));
	float band=1.-smoothstep(.006,.021,abs(uv.x-.301));
	float rim=eyelid*band;
	float brow=(1.-smoothstep(.004,.019,abs(uv.x-.273)))*(1.-smoothstep(.015,.037,abs(across-.049)));
	float outer=smoothstep(.026,.068,across);
	// The same side tends to lead a smile, lift its eyebrow first
	// and narrow that eye slightly. Keep left/right timing common at
	// full closure so even a blink in mid-syllable still seals.
	float dominant=sin(own*13.571);
	float ease=sin(own*35.718);
	float arch=1.+.27*side*dominant;
	float curiosity=arch*performance.y+.63*side*cheek.y;
	float lift=.00061*smile+.00231*curiosity+.00427*brows.x;
	lift+=.00083*dominant*side*(.35+.65*outer)+.00084*ease;
	lift+=mix(.00326*brows.y-.00314*brows.z,.00174*side*cheek.y-.00088*brows.z,outer);
	// A frown gathers the inner brows. Keep the two lid margins together
	// at full closure, including a blink while looking up or smiling.
	p.x-=side*.00268*brow*brows.z*(1.-.75*outer);
	float follow=elevation*mix(.005,.012,upper);
	float pinch=mix(.00174,-.00126,upper)*brows.w;
	float openness=.00032*ease+.00019*dominant*side;
	// Let the upper lid rest against the iris. The outer third of
	// the lower lid rounds as it approaches the corner.
	float neutral=mix(.00023-.37*openness,-.00015+openness,upper);
	neutral+=.00029*outer*(1.-upper)-.00025*upper*(1.-outer);
	// The open eye varies by several millimetres between residents.
	// Approach a shared curved seam relative to the measured eye centre
	// instead of sliding both lids a fixed distance past one another.
	float along=clamp((across-.047)*54.,-1.,1.);
	float seam=-.00294+.00166*along*along+.00057*along;
	float edge=mix(.00008,-.00066,upper);
	float close=clamp(seam+edge-eye_y,-.009,.0031);
	float margin=1.-smoothstep(.0064,.0124,abs(uv.x-.301));
	close=mix(mix(.00164,-.00457,upper),close,margin);
	p.y+=brow*lift+mix(follow+pinch+neutral,close,closure)*rim;
	p.z+=rim*((.00051+.00109*upper)*closure+.00042*brows.w)+brow*brows.z*.00093;
	n.y+=.112*brow*lift*clamp((.273-uv.x)*6400.,-48.,48.);

	// Raising the lip draws the cheek towards the outside corner of the
	// eye. The mound is broad, the dimple at the corner is quite local.
	float jaw=phoneme.x;
	float width=phoneme.y;
	float roundness=max(0.,-width)*(.31+.69*jaw);
	float upper_lip=(1.-smoothstep(.006,.026,abs(uv.x-.396)))*(1.-smoothstep(.004,.025,across));
	float corner=(1.-smoothstep(.009,.032,abs(uv.x-.403)))*(1.-smoothstep(.004,.025,abs(across-.025)));
	float cheekbone=(1.-smoothstep(.006,.045,abs(uv.x-.347)))*(1.-smoothstep(.007,.044,abs(across-.063)));
	float crease=(1.-smoothstep(.004,.021,abs(uv.x-.378)))*(1.-smoothstep(.004,.027,abs(across-.035)));
	float alar=(1.-smoothstep(.004,.019,abs(uv.x-.359)))*(1.-smoothstep(.003,.015,abs(across-.016)));
	float pull=clamp(smile+.58*cheek.y*side-.46*brows.z,-.6,1.25)*(1.-.33*jaw);
	float apple=max(.0,cheek.x+.26*side*cheek.y);
	float compression=cheek.w*(1.-jaw);
	p.x+=side*(.00125*cheekbone*apple+.00071*alar*(jaw+.66*brows.z));
	p.y+=.00408*cheekbone*apple+.00213*crease*pull+.00104*alar*(smile+.59*jaw);
	float gather=(1.-smoothstep(.007,.032,abs(across-.052)))*(1.-smoothstep(.0,.017,abs(uv.x-.317)));
	p.y+=.00073*gather*apple*(1.-closure);
	p.z+=.00094*gather*apple;
	p.z+=.00265*cheekbone*apple-.00151*corner*pull+.00069*crease*apple;
	n.xy+=clamp(vec2((across-.063)*side,.347-uv.x)*3.9,vec2(-.12),vec2(.12))*cheekbone*apple;

	// The mandible carries the whole lower face. The lips can round,
	// stretch or press independently of its hinge and of each other.
	float lower=smoothstep(.404,.408,uv.x);
	float mandible=lower*(1.-smoothstep(.457,.508,uv.x))*(1.-smoothstep(.021,.094,across));
	float chin=smoothstep(.412,.455,uv.x);
	float fall=mandible*jaw*mix(.0102,.0079,chin)*head_scale;
	// The vertical aperture is parabolic on an open vowel and narrows
	// towards the centre on rounded vowels. Avoid a square lower lip.
	float gap=clamp(across/(.024-.006*roundness),.0,1.);
	float bow=max(.0,1.-gap*gap);
	float curve=mix(bow,1.-smoothstep(.0,.022,across),.31+.46*roundness);
	fall*=mix(.081+.919*curve,1.,smoothstep(.411,.447,uv.x));
	float lips=(1.-smoothstep(.006,.021,abs(uv.x-.406)))*(1.-smoothstep(.011,.029,across));
	p.y+=upper_lip*(.00132*jaw+.00105*cheek.z+.00062*pull-.00084*roundness)*head_scale;
	p.y-=.00095*jaw*(1.-bow)*corner*head_scale;
	// In repose the corners may droop or turn up. When the risorius
	// draws them back, the peak lift sits just outside the lip seam.
	float at_rest=(.00072*ease+.00058*dominant*side-.00185)*head_scale;
	float grin=smoothstep(.04,.77,pull)*pull;
	float turn=smoothstep(.003,.026,across)*(1.-smoothstep(.031,.067,across));
	turn*=1.-smoothstep(.007,.041,abs(uv.x-.405));
	p.y+=corner*((.0034*pull-.00102*roundness-.00038*jaw)*head_scale+at_rest)-fall;
	p+=vec3(.39*side,1.,-.28)*turn*(.0029*grin+.00072*pull)*head_scale;
	// The seam ends inside a shallow crease, below the cheek it pulls.
	float end_fold=smoothstep(.014,.024,across)*(1.-smoothstep(.027,.042,across));
	end_fold*=1.-smoothstep(.004,.020,abs(uv.x-.405));
	p.y-=.00082*end_fold*(1.-.42*grin)*head_scale;
	p.y+=.00082*compression*lips*(2.*lower-1.)*head_scale;
	float stretch=smoothstep(.0,.024,across)*(1.-smoothstep(.024,.043,across));
	stretch*=1.-smoothstep(.013,.034,abs(uv.x-.405));
	p.x+=side*(corner*(.00285*pull-.00048)+stretch*(.00315*width-.0015*roundness))*head_scale;
	p.z+=lips*(.0041*roundness-.00125*compression-.00105*cheek.z)*head_scale;
	p.z-=mandible*jaw*(.00145+.0023*chin)*head_scale;
	n.y+=.062*mandible*jaw-.045*corner*pull;
	n=normalize(n);
}
