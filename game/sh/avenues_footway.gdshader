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

void fragment() {
    // Interlocking pavers along both footways of the avenue: about 27 cm,
    // laid on the diagonal, each edge a shallow wave. Beige and rose mixed.
    vec2 p=UV;
    float dist=length(VERTEX);
    const float pitch=.274;
    vec2 tile=vec2(.7071*p.x-.7071*p.y,.7071*p.x+.7071*p.y)/pitch;
    vec2 wave=.085*sin(tile.yx*6.28318);
    tile+=wave;
    vec2 index=floor(tile);
    vec2 pixel=fwidth(p)/pitch;
    vec2 q=fract(tile);
    vec2 joints=min(q,1.-q);
    // The game renders at 62 % and FSR restores it, hence the scale.
    float aa=clamp(.72*.8*max(pixel.x,pixel.y),.004,.289);
    float fade=1.-smoothstep(.11,.42,aa);
    float hairline=.028;
    float gap=min(joints.x,joints.y);
    float mortar=(1.-smoothstep(hairline-.51*aa,hairline+aa,gap))*fade;
    const float pressed=0.;
    float name=weather_seed(index);
    float cover=texture(chips,wp.xz*.202).r;
    float grains=texture(chips,wp.xz*1.584).r;
    vec3 chips_d=texture(stone,wp.xz*.712).rgb;
    float variance=clamp(dot(chips_d,vec3(.39,.42,.19))-.117,-.114,.316);
    float tone=weather_seed(index+17.3);
    vec3 beige=vec3(.392,.352,.292), rose=vec3(.318,.235,.196);
    vec3 cement=mix(beige,rose,mix(.42,smoothstep(.48,.62,tone),.3+.7*fade));
    vec3 c=cement*(.92+.17*name*fade+variance+.238*(grains-.623));
    // Dust and moss settle along the plinth and the lawn edge.
    float rim=COLOR.r;
    c=mix(c,vec3(.17,.178,.108),rim*smoothstep(.42,.75,cover+.3*mortar)*.55);
    c*=1.-.181*pressed-.569*mortar;
    float wet=surface_state.x;
    float pool=smoothstep(.625,.831,cover)*wet*wet*(1.-mortar);
    float frost=surface_state.y;
    vec2 v=texture(relief,wp.xz*.841).xy*2.-1.;
    vec2 slope=v*.428;
    // The bevel on either side of the joint rounds over at walking range.
    vec2 edge=sign(q-.5)*(1.-smoothstep(vec2(hairline),vec2(.032+aa),joints));
    edge=vec2(.7071*edge.x+.7071*edge.y,.7071*edge.y-.7071*edge.x);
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
