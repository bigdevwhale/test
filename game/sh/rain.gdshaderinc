// All distances in metres, all ages in seconds. Rain hits are attached to
// ground cells. Reuse exactly the same event for the crown and both wave
// fronts so they cannot slide past one another while the camera moves.
global uniform float night;
const float RAIN_SPACING=.524;
const vec2 SECOND_SHEET=vec2(8.713,-62.41);

vec4 rain_event(vec2 cell, float clock, float rain){
	float seed=weather_seed(cell);
	float tick=clock*(1.145+.46*seed)+seed*13.53;
	vec2 sequence=cell+mod(floor(tick),281.)*vec2(8.719,-14.639);
	float dice=weather_seed(sequence+.173);
	float size=.52+.48*weather_seed(sequence+7.82);
	float live=smoothstep(dice,dice+.074,rain*1.074);
	vec2 origin=vec2(weather_seed(sequence+5.23),weather_seed(sequence-19.12));
	return vec4((origin-.5)*.686,fract(tick)/(1.145+.46*seed),live*size);
}

// The two signed components are surface slopes, then crest and trough
// light. Filter across the projected pixel instead of sampling noisy white
// rings from the distance at grazing incidence.
vec4 rain_wave(vec2 uv,vec2 cell,float clock,float flux,float pixel) {
	vec4 event=rain_event(cell,clock,flux);
	vec2 d=uv-cell-event.xy;
	float r2=dot(d,d);
	if(r2>.253 || event.w<.001 || event.z>.715)return vec4(.0);
	float age=event.z;
	float r=sqrt(max(.0000001,r2));
	float front=.022+age*(.846-.28*age);
	float trail=.071+.037*age;
	float s=r-front;
	float bend=dot(d,vec2(-.9,.357));
	s+=.0048*sin(42.*bend-11.*age)*sin(32.*d.y+12.*age);
	float fade=event.w*(1.-smoothstep(.143,.687,age))*(1.-smoothstep(.397,.496,r));
	float line=.0067+.0078*age;
	float width=sqrt(pixel*pixel+line*line);
	float filter_=line/width;
	vec3 x=(s+vec3(.0,trail,trail*1.78))/width;
	vec3 pulse=exp2(-x*x);
	vec3 factors=vec3(1.,.616,.302);
	factors.yz*=smoothstep(vec2(.01,.08),vec2(.127,.263),vec2(age));
	float facing=dot(d/r,vec2(.644,.765));
	float ring=dot(pulse,factors)*filter_*(.655+.337*facing);
	float derivative=dot(pulse*x,factors)*filter_*filter_;
	float trough=exp2(-pow((abs(s+.032)*.753)/width,2.))*filter_;
	float rim=(1.-smoothstep(.021,.071,r))*(1.-smoothstep(.014,.093,age));
	return vec4(.292*derivative*d/r,ring+rim*1.84,trough+max(.0,-derivative))*fade;
}

vec4 rain_sheet(vec2 uv,float clock,float flux,float pixel){
	vec2 cell=floor(uv);
	vec4 wave=rain_wave(uv,cell,clock,flux,pixel);
	wave+=rain_wave(uv,cell+vec2(1.,0.),clock,flux,pixel);
	wave+=rain_wave(uv,cell+vec2(0.,1.),clock,flux,pixel);
	wave+=rain_wave(uv,cell+vec2(1.),clock,flux,pixel);
	return wave;
}

vec4 rain_impacts(vec2 p,float dist,float clock) {
	float rain=weather_state.y;
	if(rain<.012 || dist>31.)return vec4(.0);
	float pixel=clamp(.65*max(length(dFdx(p)),length(dFdy(p))),.0002,.104);
	vec4 wave=rain_sheet(p/RAIN_SPACING,clock,rain,pixel/RAIN_SPACING);
	if(dist<15.2){
		vec4 detail=rain_sheet(p.yx/.347+SECOND_SHEET,clock*1.271,
			rain*rain*.874,pixel/.347);
		wave+=detail.yxzw*.781*(1.-smoothstep(8.,15.2,dist));
	}
	return wave*(1.-smoothstep(11.,31.,dist));
}

vec3 caught_light(vec4 wave,float exposure) {
	vec3 light=mix(vec3(.096,.121,.146),vec3(.009,.014,.025),night);
	return light*wave.z*exposure;
}
