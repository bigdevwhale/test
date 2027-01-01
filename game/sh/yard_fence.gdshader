shader_type spatial;
render_mode cull_disabled;
#include "seasons.gdshaderinc"
// Fences and gates of the private streets on one flat sheet each. UV runs in
// metres: along the line, and upwards from the ground (negative V). The alpha
// of COLOR holds the kind times 32 plus the height in eighths of a metre.
// 0 profiled sheet, 1 pickets, 2 sheet gate, 3 bars, 4 wrought gate,
// 5 sheet under wrought bars and scrolls, 6 wire net between pipes,
// 7 brick wall with wrought panels, one every 3.2 m.
varying vec3 surface_n;

void vertex(){
	surface_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
}

float band(float x,float mid,float half_,float px){
	return 1.-smoothstep(half_-px*.5,half_+px*.5,abs(x-mid));
}

// Pixel coverage of equally spaced steel wires. Integrate the pulse
// across the pixel so an unresolved opening keeps its share of daylight.
vec2 wire_coverage(vec2 p,vec2 footprint){
	const float width=.072;
	vec2 a=p+.5*width-.5*footprint;
	vec2 b=a+footprint;
	return clamp(((floor(b)-floor(a))*width+min(fract(b),vec2(width))-min(fract(a),vec2(width)))/footprint,0.,1.);
}

void fragment(){
	float code=floor(COLOR.a*255.+.5);
	float kind=floor(code/32.);
	float high=(code-kind*32.)/8.;
	float x=UV.x;
	float y=-UV.y;
	float px=max(fwidth(x)*.68,.0005);
	float py=max(fwidth(y)*.68,.0005);
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	vec3 c=paint;
	float tilt=0.;
	float rough=.52;
	float metal=0.;
	float shade=1.;
	bool cut=false;
	if(kind<.5||kind>1.5&&kind<2.5){
		// Trapezoid ribs of the sheet, 20 cm apart, one sheet is 1.15 m wide.
		float f=fract(x/.2);
		float near=1.-smoothstep(.05,.13,px);
		tilt=(smoothstep(.30,.34,f)*(1.-smoothstep(.44,.48,f))-smoothstep(.80,.84,f)*(1.-smoothstep(.94,.98,f)))*.95*near;
		shade*=mix(1.,1.-.2*smoothstep(.42,.5,f)*(1.-smoothstep(.8,.9,f)),near);
		float seed=weather_seed(vec2(floor(x/1.15),floor(high*8.)));
		shade*=.94+.1*seed;
		if(kind<.5){
			float post=band(fract(x/2.5),.0,.012,px/2.5)+band(fract(x/2.5),1.,.012,px/2.5);
			if(!FRONT_FACING){
				post=max(post*1.6,max(band(y,.35,.022,py),band(y,high-.3,.022,py)));
			}else post=0.;
			shade*=1.-.45*clamp(post,0.,1.);
		}else{
			// Two leaves: the gap, the frame and the handles.
			float gap=band(x,0.,.012,px);
			float frame=max(band(abs(x),.055,.028,px),max(band(y,.12,.03,py),band(y,high-.05,.03,py)));
			shade*=1.-.3*frame;
			shade*=1.-.85*gap;
			float handle=band(abs(x),.12,.03,px)*band(y,1.02,.09,py);
			c=mix(c,vec3(.42),handle);
			if(y<.05)cut=true;
		}
		shade*=1.-.3*band(y,high,.025,py);
		metal=.05;
	}else if(kind<1.5){
		float step_=.135;
		float i=floor(x/step_);
		float f=abs(fract(x/step_)-.5)*step_;
		float s=weather_seed(vec2(i,high));
		float top=high-.05*s-max(0.,f-.0)*.7;
		bool slat=f<.046;
		bool rail=abs(y-.3)<.034||abs(y-high+.3)<.034;
		bool post=abs(fract(x/2.5+.5)-.5)*2.5<.038;
		if(px<.055)cut=!(slat&&y<top||rail||post&&y<high-.06);
		else{
			// Farther away the gaps average to a darker, lower screen.
			cut=y>high-.04;
			shade*=.74;
		}
		shade*=.86+.24*s;
		if(!slat)shade*=.8;
		rough=.82;
	}else if(kind<3.5){
		float f=abs(fract(x/.13)-.5)*.13;
		bool bar=f<.011&&y<high-.02;
		bool rail=abs(y-.24)<.02||abs(y-high+.16)<.02;
		bool wall=y<.2;
		if(px<.028)cut=!(bar||rail||wall);
		else cut=!(rail||wall)&&fract(dot(floor(FRAGCOORD.xy),vec2(.5,.25)))>.24;
		if(wall){c=vec3(.23,.21,.19);rough=.9;}
		if(y>high)cut=true;
	}else if(kind>6.5){
		// Yellow sheet behind curved bars, brick on both sides of it.
		float u=fract(x/3.2)*3.2-1.6;
		float w=abs(u);
		float arch=high-.12-.5*max(0.,w-.35);
		bool open_=w<.95&&y>.28&&y<arch;
		if(open_){
			float r1=abs(length(vec2(w-1.15,(y-high*.55)*.8))-.72);
			float r2=abs(length(vec2(w,(y-high*.55)*.55))-.26);
			float bars=min(min(r1,r2),min(abs(w-.95),min(abs(y-.3),abs(arch-y))));
			bars=min(bars,w);
			c=mix(paint,vec3(.012),(1.-smoothstep(.012,.012+px,bars))*(1.-smoothstep(.05,.14,px)*.6));
		}else{
			vec2 lay=vec2(x/.26,y/.1);
			lay.x+=.5*mod(floor(lay.y),2.);
			vec2 e=abs(fract(lay)-.5);
			float joint=max(smoothstep(.43,.47,e.x),smoothstep(.38,.46,e.y))*(1.-smoothstep(.02,.07,px));
			c=mix(vec3(.27,.105,.062)*(.8+.4*weather_seed(floor(lay))),vec3(.30,.27,.23),joint*.8);
			rough=.88;
		}
		if(y>high-.05)c=vec3(.03,.028,.027);
	}else if(kind>5.5){
		// Negative U belongs to spans with real rails. The lighter distant
		// runs carry their own folded edges on the double-sided sheet.
		bool framed=x<0.;
		vec2 link=vec2(x+y,x-y)/.083;
		vec2 span=max(fwidth(link),vec2(.0001));
		float close=1.-smoothstep(.04,.18,max(span.x,span.y));
		link+=.021*close*sin(link.yx*6.283185);
		vec2 wire=wire_coverage(link,span);
		float fill=wire.x+wire.y-wire.x*wire.y;
		bool pipe=!framed&&(abs(y-high+.03)<.028||abs(y-high+.24)<.02||abs(y-.12)<.02);
		float grain=fract(52.9829*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
		fill*=1.-smoothstep(1.05,3.8,max(span.x,span.y));
		cut=!pipe&&((!framed&&y>high-.1)||grain>=fill);
		if(pipe)c=mix(paint,vec3(.11,.13,.14),.3);
		else{
			vec2 edge=fract(link+.5)-.5;
			tilt=clamp((wire.x>wire.y?edge.x:edge.y)*23.,-.68,.68)*close;
			c=mix(paint,vec3(.18,.19,.175),.19);
		}
		rough=.46;
		metal=.31;
	}else if(kind>4.5){
		float bar=band(fract(x/.17),.5,.05,px/.17);
		vec2 q=vec2(fract(x/2.5)-.5,(y-high*.52)/2.5);
		float a=atan(q.y,q.x);
		float r=length(q);
		float rose=1.-smoothstep(.006,.012,min(abs(r-.13-.045*cos(a*4.)),min(abs(r-.05),abs(abs(q.x)-.33+.3*q.y*q.y))));
		float arch=high-.16*(1.-cos(x*6.2832/2.5))*.5;
		float edge=band(y,arch-.03,.03,py)+band(y,.12,.03,py)+band(fract(x/2.5),.0,.014,px/2.5)+band(fract(x/2.5),1.,.014,px/2.5);
		cut=y>arch;
		c=mix(paint,vec3(.012,.013,.012),clamp(max(max(bar*.55,rose),edge),0.,1.)*(1.-smoothstep(.04,.12,px)*.6));
	}else{
		// Wrought leaves: sheet below, bars with scrolls above, arched top.
		float w=abs(x);
		float arch=high-.32+.3*sqrt(max(0.,1.-w*w/3.6));
		bool sheet=y>.12&&y<high*.5;
		bool bar=abs(fract(x/.14)-.5)*.14<.011;
		vec2 q=vec2(fract(x/.42)-.5,(y-high*.7)/.42);
		bool ring=abs(length(q)-.36)<.045;
		bool rail=abs(y-.1)<.03||abs(y-high*.5)<.025||abs(y-arch)<.03||abs(y-high*.5-.12)<.012;
		bool edge=w<.03;
		cut=y>arch+.03||y<.06||!(sheet||edge||(px<.05?(bar||ring||rail):fract(dot(floor(FRAGCOORD.xy),vec2(.5,.25)))<.5));
		if(sheet){
			float r=abs(length(vec2(fract(x/.8)-.5,(y-high*.29)/.8))-.24);
			shade*=1.-.3*(1.-smoothstep(.01,.03,r));
		}else shade*=.8;
		if(edge)shade*=.6;
	}
	if(cut)discard;
	// Splashed earth along the foot of the sheet, faded paint above.
	// The sun takes a tenth of the colour, most of it near the top.
	float grey=dot(c,vec3(.3,.59,.11));
	c=mix(c,vec3(grey)*1.04,(.08+.07*smoothstep(.3,1.6,y))*step(.02,grey));
	float at=x*.9;
	float drift=mix(weather_seed(vec2(floor(at),7.)),weather_seed(vec2(floor(at)+1.,7.)),smoothstep(0.,1.,fract(at)));
	float splash=y+.24*drift+.06*weather_seed(vec2(floor(x*9.),3.));
	float soil=1.-smoothstep(.08,.56,splash);
	c=mix(c*shade,vec3(.17,.14,.105),soil*.62);
	float wet=surface_state.x;
	c*=1.-.16*wet;
	rough=mix(rough,.3,wet*.6);
	float ice=(1.-smoothstep(.06,.22,y))*smoothstep(.2,.7,surface_state.y);
	c=mix(c,vec3(.7,.75,.8),ice);
	vec3 n=NORMAL;
	n=normalize(n+TANGENT*tilt*.62);
	NORMAL=n;
	ALBEDO=c;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.3;
}
