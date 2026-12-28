shader_type spatial;
uniform float time_in_cycle;
const int led[10] = int[10](63,6,91,79,102,109,125,7,127,111);
float digit(vec2 p,int n){
	if(abs(p.x)>.43 || abs(p.y)>.805)return 0.;
	int m=led[clamp(n,0,9)];
	float x=abs(p.x);
	float y=abs(p.y);
	int horizontal=y<.29 ? 64 : p.y<0. ? 1 : 8;
	int vertical=p.y<0. ? (p.x>0.?2:32) : (p.x>0.?4:16);
	float bar=length(vec2(max(0.,x-.195),min(y,abs(y-.63))));
	float post=length(vec2(x-.302,max(abs(y-.317)-.189,0.)));
	float h=(horizontal&m)>0?bar:1.;
	float v=(vertical&m)>0?post:1.;
	return 1.-smoothstep(.064,.102,min(h,v));
}
void fragment(){
	// Each approach uses the same clock as the cars that wait in front of it.
	float t=mod(time_in_cycle+22.*step(.5,COLOR.r),44.);
	bool green=t<18.;
	bool amber=t>=18. && t<20.5;
	vec2 p=vec2(UV.x,3.*UV.y);
	int slot=int(floor(p.y));
	vec2 local=fract(p)-.5;
	float spot=1.-smoothstep(.361,.415,length(local));
	vec3 hue=slot==0?vec3(1.,.04,.015):(slot==1?vec3(1.,.486,.07):vec3(.039,.961,.588));
	bool active=slot==0?(!amber && !green):(slot==2?green:amber || t>42.5);
	float level=active?spot:0.;
	if(slot==1 && t<42.5 && !amber){
		int value=int(ceil(green ? 18.-t : 44.-t));
		vec2 k=local*vec2(2.36,2.38);
		if(value>9){
			value=k.x<0.?value/10:value%10;
			k.x-=sign(k.x)*.495;
		}
		hue=green?vec3(.079,.99,.719):vec3(.971,.084,.013);
		level=digit(k,value);
	}
	float grain=.96+.04*cos(p.x*145.)*cos(p.y*145.);
	ALBEDO=vec3(.011,.013,.014)+hue*(spot*.035+.186*level);
	EMISSION=hue*level*3.1*grain;
	ROUGHNESS=.227;
}
