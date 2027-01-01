shader_type fog;
// The base of this shallow layer follows the terrain under the player.
// It pools along the wooded shore, with gaps where the air is moving.
// Direction and occlusion come from the scene's volumetric lighting.
uniform sampler2D hills:filter_linear,repeat_disable;
uniform sampler2D woods:filter_linear_mipmap,repeat_disable;
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
uniform vec3 air=vec3(.0); // sun contribution, morning share, lateral drift

void fog(){
	vec2 p=WORLD_POSITION.xz;
	vec2 grid=p+vec2(1100.,1250.);
	vec2 uv=grid/vec2(2600.,2200.);
	vec2 edge=min(grid,vec2(2600.,2200.)-grid);
	float region=smoothstep(.0,24.,min(edge.x,edge.y));
	float h=textureLod(hills,(.5*grid+.5)/vec2(1301.,1101.),.0).r;
	float trees=textureLod(woods,uv,3.).r;
	// Water beyond the swimming beach sits above the terrain there.
	float lake=smoothstep(-12.,28.,min(p.x-502.,904.-p.x))*
		smoothstep(-8.,31.,min(p.y+86.,136.-p.y));
	float wet=lake*(1.-smoothstep(-21.33,-18.48,h));
	float altitude=WORLD_POSITION.y-mix(h,max(h,-21.33),wet);
	vec2 wind=vec2(.914,.405)*air.z*TIME;
	float roll=textureLod(currents,(p-wind)*.0053,1.).r;
	float strand=textureLod(currents,(p+wind*.62+vec2(.96,-1.34)*altitude)*.0123,1.).r;
	float drift=smoothstep(.21,.76,.58*roll+.42*strand);
	float curtain=smoothstep(.048,.684,trees);
	float top=1.46+4.03*drift+3.42*curtain;
	float pool=1.-smoothstep(.0,top,altitude);
	float veil=mix(.0017,.0117,curtain)+.0065*wet;
	float layers=veil*(.24+1.23*drift)*mix(.28,1.,pool);
	layers+=.013*air.y*pool*pool*drift*(.27+.54*wet+.29*curtain);
	vec3 local=(UVW-.5)*2.;
	float rim=(1.-smoothstep(.58,.994,dot(local.xz,local.xz)))*
		(1.-smoothstep(.61,.99,abs(local.y)));
	ALBEDO=mix(vec3(.683,.776,.957),vec3(.964,.919,.827),drift);
	DENSITY=layers*air.x*rim*region*smoothstep(-1.,.04,altitude);
}
