shader_type canvas_item;
render_mode unshaded;
// World metres in the east/south axes used by the walker. All four zoom
// levels are continuous. Old cartographic PNGs are kept out of this pass.
uniform vec2 focus;
uniform vec2 span;
uniform sampler2D height_tex : filter_linear,repeat_disable;
uniform sampler2D outer_height : filter_linear,repeat_disable;
uniform sampler2D splat1 : filter_linear_mipmap,repeat_disable;
uniform sampler2D splat2 : filter_linear_mipmap,repeat_disable;
uniform sampler2D city_splat1 : filter_linear_mipmap,repeat_disable;
uniform sampler2D city_splat2 : filter_linear_mipmap,repeat_disable;
uniform sampler2D linden : filter_linear_mipmap,repeat_disable;
uniform sampler2D park_family : filter_linear_mipmap,repeat_disable;
uniform sampler2D park_surface : filter_linear,repeat_disable;
uniform sampler2D shore_surface : filter_linear_mipmap,repeat_disable;
uniform sampler2D city_light : filter_linear,repeat_disable;
uniform sampler2D skylight : filter_linear,repeat_disable;
uniform sampler2DArray plot : filter_linear_mipmap,repeat_disable;
uniform vec2 plot_origin;
uniform float local_lod=0.;
// The corner map is read by street light after dark.
uniform vec3 lamp=vec3(1.);
// 1 draws the graphite version for the corner of the screen.
uniform float slate=0.;
const vec2 ORG=vec2(-1100.,-1250.);
const vec2 WIDTH=vec2(2600.,2200.);
const vec2 OUTER=vec2(-3100.,-1850.);
const vec2 TOTAL=vec2(8400.,7000.);
float contour(float h,float radius){
	float aa=max(.008,fwidth(h));
	float v=abs(fract(h-.5)-.5);
	return (1.-smoothstep(.0,aa*radius,v))*(1.-smoothstep(.14,.37,aa));
}
float altitude(vec2 p){
	return textureLod(outer_height,((p-OUTER)*.25+.5)/vec2(2101.,1751.),0.).r;
}
float edge(vec2 p,vec2 origin,vec2 size){
	vec2 d=min(p-origin,origin+size-p);
	return min(d.x,d.y);
}
float scatter(vec2 p){
	return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}
// Small printed trees, one drawing for each octave of zoom.
float copse(vec2 p,float cell,float mpp){
	vec2 id=floor(p/cell);
	float odd=scatter(id+7.3);
	vec2 q=(fract(p/cell)-.5)*cell/mpp+(vec2(scatter(id),scatter(id.yx+3.1))-.5)*9.;
	float crown=abs(length(q*vec2(1.15,1.)+vec2(0.,2.))-3.5);
	float mark=max(1.-smoothstep(.45,1.25,crown),(1.-smoothstep(.4,1.1,abs(q.x)))*step(1.5,q.y)*step(q.y,6.));
	return mark*step(.3,odd);
}
void fragment(){
	vec2 p=focus+(UV-.5)*span;
	vec2 os=(p-OUTER)/TOTAL;
	vec2 u=(p-ORG)/WIDTH;
	float mpp=length(dFdx(p));
	float lod=max(.0,log2(max(.001,mpp)));
	float h=altitude(p);
	float city=edge(p,ORG,WIDTH);
	vec3 masks=textureLod(city_splat1,os,max(.0,lod-1.)).rgb;
	vec3 cover=textureLod(city_splat2,os,max(.0,lod-1.)).rgb;
	vec2 detail=textureLod(city_light,os,.0).rg;
	if(city>=.0){
		float a=smoothstep(.0,5.,city);
		h=mix(h,textureLod(height_tex,((p-ORG)*.5+.5)/vec2(1301.,1101.),.0).r,a);
		masks=mix(masks,textureLod(splat1,u,lod).rgb,a);
		cover=mix(cover,textureLod(splat2,u,lod).rgb,a);
		detail=mix(detail,textureLod(skylight,u,.0).rg,a);
		if(mpp<2.33){
			float close=1.-smoothstep(.66,2.32,mpp);
			vec2 org=vec2(-164.,-66.);
			vec2 dims=vec2(326.,154.);
			float influence=close*smoothstep(.0,2.,edge(p,org,dims));
			if(influence>.0)masks=mix(masks,textureLod(linden,(p-org)/dims,clamp(log2(8.*mpp),.0,4.)).rgb,influence);
			org=vec2(-52.,-392.);dims=vec2(192.,236.);
			influence=close*smoothstep(.0,2.,edge(p,org,dims));
			if(influence>.0)masks.g=mix(masks.g,textureLod(park_family,(p-org)/dims,clamp(log2(8.*mpp),.0,4.)).r,influence);
			org=vec2(316.,-180.);dims=vec2(584.,320.);
			influence=close*smoothstep(.0,2.,edge(p,org,dims));
			if(influence>.0){
				vec2 walk=textureLod(shore_surface,(p-org)/dims,clamp(log2(4.*mpp),.0,3.)).rg;
				masks.g=mix(masks.g,walk.r,influence*walk.g);
			}
			org=vec2(126.,-240.);dims=vec2(244.,204.);
			influence=close*smoothstep(.0,2.,edge(p,org,dims))*(1.-smoothstep(-133.,-104.,p.y)*smoothstep(291.,319.,p.x));
			if(influence>.0)masks.g=mix(masks.g,textureLod(park_surface,(p-org)/dims,0.).r,influence);
		}
	}
	float soil=.0;
	if(local_lod>.0){
		vec2 cell=p/48.;
		vec2 d=abs(cell-plot_origin);
		float a=1.-smoothstep(3.55,3.985,max(d.x,d.y));
		if(a>.0){
			vec2 q=mod(floor(cell),8.);
			vec4 court=textureLod(plot,vec3((fract(cell)*288.+2.)/292.,q.x+q.y*8.),max(.0,log2(6.*mpp)));
			soil=court.b*a*local_lod;
			court.r-=min(court.r,court.b);
			masks=masks*(1.-court.a*a*local_lod)+court.rgb*a*local_lod;
		}
	}
	float slope=.5*(altitude(p+vec2(12.,9.))-altitude(p-vec2(12.,9.)));
	float s=clamp(slope*.138,-.238,.322);
	float wild=1.-smoothstep(.126,.92,cover.g);
	float forest=clamp(cover.r*.74+.33*wild+detail.g*.22,.0,1.);
	vec3 ground=mix(vec3(.910,.908,.893),vec3(.752,.805,.700),smoothstep(.12,.88,forest));
	ground*=1.+s*.5;
	float trees=smoothstep(.037,.417,detail.g);
	ground-=vec3(.115,.060,.120)*trees*(1.-smoothstep(.75,5.5,mpp));
	ground-=vec3(.030,.034,.036)*detail.r;
	float octave=log2(max(.01,mpp)*25.);
	float near_cell=exp2(floor(octave));
	float wood=smoothstep(.62,.9,forest)*(1.-smoothstep(.05,.3,masks.r+masks.g+masks.b))*(1.-smoothstep(.1,.3,cover.b));
	if(wood>.0){
		float trunks=mix(copse(p,near_cell,mpp),copse(p,near_cell*2.,mpp),smoothstep(.55,1.,fract(octave)));
		ground=mix(ground,vec3(.36,.44,.34),trunks*wood*.5);
	}
	float ink=contour(h/12.,1.43)+.49*contour(h/4.,1.);
	ground=mix(ground,vec3(.50,.51,.48),clamp(ink*(.10+.30*forest),.0,1.));
	float shore=smoothstep(.331,.719,cover.b);
	ground=mix(ground,vec3(.68,.765,.805),shore*.8);
	vec3 hard=vec3(.995,.995,.990);
	vec3 stroll=vec3(.972,.970,.960);
	float path=smoothstep(.142,.81,masks.g);
	float road=smoothstep(.148,.716,masks.r);
	float track=smoothstep(.205,.692,masks.b);
	ground=mix(ground,mix(stroll,vec3(.80,.79,.76),soil),track*.65);
	// A thin pen edge holds pale paths on pale ground.
	float rim=max(smoothstep(.05,.2,masks.g)*(1.-path),smoothstep(.05,.2,masks.r)*(1.-road));
	ground=mix(ground,vec3(.52,.53,.53),rim*.55*(1.-smoothstep(1.2,4.,mpp)));
	ground=mix(ground,stroll,path*.9);
	ground=mix(ground,hard,road);
	float grid=max(contour(p.x*.002,1.08),contour(p.y*.002,1.08));
	float outside=edge(p,OUTER,TOTAL);
	vec3 paper=vec3(.840,.840,.828)-grid*.05;
	ground=mix(paper,ground,smoothstep(-1.,1.,outside));
	vec2 edge_dist=min(UV,1.-UV);
	float shadow=(1.-smoothstep(.0,.12,edge_dist.x))*.05+(1.-smoothstep(.0,.19,edge_dist.y))*.05;
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
	ground-=vec3(.075,.085,.085)*grid*smoothstep(.61,4.,mpp);
	if(slate>.0){
		vec3 dark=mix(vec3(.190,.201,.214),vec3(.205,.252,.222),smoothstep(.12,.88,forest));
		dark=mix(dark,vec3(.235,.325,.385),shore);
		dark=mix(dark,vec3(.335,.348,.365),max(track*.45,path*.85));
		dark=mix(dark,vec3(.400,.415,.435),road);
		ground=mix(ground,dark,slate);
	}
	COLOR=vec4((ground*(1.-shadow)+grain*.019)*lamp,1.);
}
