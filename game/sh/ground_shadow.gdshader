shader_type spatial;
render_mode unshaded;
uniform sampler2D height_tex:filter_linear,repeat_disable;
uniform sampler2D outer_height:filter_linear,repeat_disable;

void vertex(){
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 q=(p+vec2(1100.,1250.))*.5;
	bool town=all(greaterThanEqual(q,vec2(.0)))&&all(lessThanEqual(q,vec2(1300.,1100.)));
	float y=town ? textureLod(height_tex,(q+.5)/vec2(1301.,1101.),.0).r :
		textureLod(outer_height,((p+vec2(3100.,1850.))*.25+.5)/vec2(2101.,1751.),.0).r;
	VERTEX.y=y-.053-5.*UV2.x;
}
