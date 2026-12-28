shader_type spatial;
// Unpaved lane or trodden yard: crushed stone rolled pale in two wandering
// tracks, darker loose stone between them and on the rim, soft hollows.
// UV: metres across from the axis and metres along it. COLOR.r falls from one
// inside to zero on the rim, COLOR.g: one for a lane with tracks, zero for a
// yard, COLOR.b: share of pale stone against bare earth.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
    VERTEX.y+=.02*surface_state.y;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float knot(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f*=f*(3.-2.*f);
    return mix(mix(weather_seed(i),weather_seed(i+vec2(1.,0.)),f.x),mix(weather_seed(i+vec2(0.,1.)),weather_seed(i+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
    // Two turned layers of unlike scale hide the repeat of the picture.
    vec2 p=wp.xz;
    vec2 a=mat2(vec2(.829,.559),vec2(-.559,.829))*p*.37;
    vec2 b=mat2(vec2(.454,-.891),vec2(.891,.454))*p*.143;
    float broad=texture(chips,p.yx*.0231).r;
    float patch_=texture(chips,p*.071+.3).r;
    float fine=texture(chips,p*.83).r;
    float w=smoothstep(.35,.65,texture(chips,p*.113).r);
    vec3 grit=mix(texture(mineral,a).rgb,texture(mineral,b).rgb,.25+.5*w);
    float grain=dot(grit,vec3(.35,.45,.2));

    // The grass enters in tongues, stone thins out over a metre of ground.
    float tongue=.62*knot(p*.43)+.38*knot(p.yx*1.17+9.)-.5;
    float side=1.-COLOR.r+.95*tongue*(1.-.6*COLOR.r);
    float crumb=.45*fine+.35*grain+.2*texture(chips,p.yx*2.3).r;
    if(side>.2+.95*crumb) discard;

    // Rolled tracks, each one fades and comes back.
    float x=UV.x+.35*sin(UV.y*.047)+.5*(knot(vec2(UV.y*.09,3.))-.5);
    float hold=smoothstep(.2,.62,knot(vec2(UV.y*.071,5.+3.*step(0.,x))));
    float track=(1.-smoothstep(.2,.52,abs(abs(x)-.82)+.3*(patch_-.5)))*(.3+.7*hold)*COLOR.g;

    vec3 pale=mix(vec3(.335,.29,.225),vec3(.44,.395,.32),smoothstep(.3,.75,broad));
    vec3 c=pale*mix(.74,1.02,mix(.55,track,COLOR.g));
    c=mix(vec3(.215,.17,.12),c,clamp(COLOR.b+.6*(patch_-.5),0.,1.));
    c*=mix(.42,.62,track)+mix(1.42,.98,track)*grain;
    // Hollows with a soft outline, off the tracks more than on them.
    float hollow=smoothstep(.62,.8,knot(p*.47+21.)+.2*(patch_-.5))*(1.-.35*track);
    c*=1.-.3*hollow;
    c=mix(c,vec3(.205,.165,.115)*(.45+1.3*grain),.72*smoothstep(-.02,.55,side));
    float wet=surface_state.x;
    float frost=surface_state.y;
    float pool=hollow*wet*wet*COLOR.r;
    c*=1.-.42*wet-.1*pool;
    vec2 slope=(texture(relief,a).xy*2.-1.)*mix(.95,.5,track)*(1.-.85*pool);
    float rough=.94-.3*wet-.4*pool;
    if(frost>.008) {
        float thick=clamp(frost*(.86+.3*(patch_-.5)-.12*track),0.,1.);
        c=mix(c,texture(snow,p*.219).rgb*vec3(1.4,1.5,1.6),thick);
        slope*=1.-.7*thick;
        rough=mix(rough,.91,thick);
    }
    NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
    ALBEDO=c;
    SPECULAR=.16+.25*pool;
    ROUGHNESS=clamp(rough,.1,.95);
}
