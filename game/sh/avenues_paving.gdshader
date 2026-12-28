shader_type spatial;

#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flake : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
    VERTEX.y+=.034*surface_state.y;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float ornamental(vec2 uv) {
    // Radial fluting and four pairs of narrow, recessed petals
    // are pressed into the 40 cm tiles of the central square.
    vec2 k=abs(uv-.5);
    float ax=max(k.x,k.y);
    float bx=min(k.x,k.y);
    vec2 p=vec2(ax,bx);
    float spine=abs(ax-bx)*.7071;
    vec2 q=(p-vec2(.31,.111))/vec2(.17,.064);
    float petal=abs(length(q)-1.)*.079;
    float flute=abs(ax-bx-.389+1.602*(bx-.155)*(bx-.155))*.62;
    flute=max(flute,.155-bx);
    return min(petal,min(spine,flute));
}

void fragment() {
    // UV is measured in metres along and across the actual avenue.
    vec2 p=UV;
    float dist=length(VERTEX);
    bool rose=COLOR.a<.84 && COLOR.a>.61;
    bool bricks=COLOR.a<.37;
    bool floral=COLOR.a>.84;
    vec2 size=bricks?vec2(.192,.097):vec2(.4,.4);
    vec2 tile=p/size;
    if(rose) {
        size=vec2(.216);
        tile=vec2(.736*p.x-.677*p.y,.677*p.x+.736*p.y)/size;
    }
    if(bricks)tile.x+=.5*mod(floor(tile.y),2.);
    vec2 index=floor(tile);
    vec2 pixel=fwidth(tile);
    vec2 q=fract(tile);
    vec2 joints=min(q,1.-q);
    float aa=clamp(.65*max(pixel.x,pixel.y),.004,.289);
    float fade=1.-smoothstep(.085,.365,aa);
    float hairline=bricks?.035:.011;
    float gap=min(joints.x,joints.y);
    float mortar=(1.-smoothstep(hairline-.51*aa,hairline+aa,gap))*fade;
    float pressed=.0;
    if(floral)pressed=(1.-smoothstep(.003,.006+aa,ornamental(q)))*fade;
    float name=weather_seed(index);
    float cover=texture(chips,wp.xz*.202).r;
    float grains=texture(chips,wp.xz*1.584).r;
    vec3 chips_d=texture(stone,wp.xz*.712).rgb;
    float variance=clamp(dot(chips_d,vec3(.39,.42,.19))-.117,-.114,.316);
    vec3 cement=vec3(.377,.338,.323);
    if(rose) {
        float red=mix(.5,mod(index.x+index.y,2.),fade);
        cement=mix(vec3(.402,.374,.333),vec3(.334,.206,.174),red);
    }
    if(bricks)cement=vec3(.324,.302,.277);
    vec3 c=cement*(.92+.135*name+variance+.238*(grains-.623));
    c*=1.-.181*pressed-.569*mortar;
    float wet=surface_state.x;
    float pool=smoothstep(.625,.831,cover)*wet*wet*(1.-mortar);
    float frost=surface_state.y;
    vec2 v=texture(relief,wp.xz*.841).xy*2.-1.;
    vec2 slope=v*.428;
    // The bevel on either side of the joint rounds over at walking range.
    vec2 edge=sign(q-.5)*(1.-smoothstep(vec2(hairline),vec2(.032+aa),joints));
    if(rose)edge=vec2(.736*edge.x+.677*edge.y,.736*edge.y-.677*edge.x);
    slope.x+=dot(edge,vec2(.6843,.72918))*fade*.238;
    slope.y+=dot(edge,vec2(.72918,-.6843))*fade*.238;
    float rough=.82+.129*variance+.042*mortar;
    float gloss=.163;
    if(wet>.015) {
        c*=1.-wet*.325-.116*pool;
        slope*=1.-.229*wet-.705*pool;
        rough-=wet*.386+.291*pool;
        gloss+=.105*wet+.098*pool;
        if(weather_state.y>.012) {
            vec4 impacts=rain_impacts(wp.xz,dist,TIME);
            float strength=mix(.102,.948,pool)*(1.-frost);
            slope+=impacts.xy*vec2(1.,-1.)*strength;
            c*=1.-.31*impacts.w*strength;
            EMISSION=caught_light(impacts,strength);
        }
    }
    if(frost>.008) {
        float thick=clamp(frost*(.89+.31*(cover-.58)+.257*mortar),.0,1.);
        vec3 ice=texture(snow,p*.219).rgb*vec3(1.46,1.58,1.674);
        vec2 crystals=texture(flake,p*.981).xy*2.-1.;
        c=mix(c,ice,thick);
        slope=mix(slope,crystals*.635,thick);
        rough=mix(rough,.913,thick);
        gloss=mix(gloss,.127,thick);
    }
    vec3 n=normalize(vec3(slope.x,1.,-slope.y));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ALBEDO=c;
    SPECULAR=gloss;
    AO=1.-(.31*mortar+.127*pressed)*(1.-frost);
    ROUGHNESS=clamp(rough,.097,.948);
}
