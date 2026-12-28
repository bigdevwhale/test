shader_type spatial;
// Footpath trodden in a lawn: dark packed earth with a ragged rim and turf
// left inside. UV.y runs from -1 to 1 across the strip, the ground shows
// through where the grass has won.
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

void fragment() {
    float cover=texture(chips,wp.xz*.141).r;
    float broad=texture(chips,wp.zx*.037).r;
    vec3 grit=texture(mineral,wp.xz*.83).rgb;
    float grain=dot(grit,vec3(.35,.45,.2));
    float fine=texture(chips,wp.zx*.53).r;
    float side=abs(UV.y);
    float bare=.54+.75*(broad-.5)+.5*(cover-.5)+.28*(fine-.5)-side;
    // Islands of turf where few people step.
    bare-=.6*smoothstep(.5,.66,texture(chips,wp.xz*.083+vec2(.37,.11)).r)*smoothstep(.02,.3,side+.25*fine);
    if(bare<.0)discard;
    vec3 c=vec3(.178,.134,.082)*(.62+.76*grain);
    c*=.86+.24*smoothstep(.3,.8,cover)+.16*(broad-.5);
    float rim=1.-smoothstep(.0,.2,bare);
    c=mix(c,vec3(.098,.112,.046)*(.7+.7*grain),.62*rim);
    float wet=surface_state.x;
    float frost=surface_state.y;
    float pool=smoothstep(.62,.8,cover)*wet*wet*(1.-rim);
    c*=1.-.42*wet-.1*pool;
    vec2 slope=(texture(relief,wp.xz*.83).xy*2.-1.)*.7*(1.-.8*pool);
    float rough=.93-.3*wet-.33*pool;
    if(frost>.008) {
        float thick=clamp(frost*(.86+.3*(cover-.5)),0.,1.);
        c=mix(c,texture(snow,wp.xz*.219).rgb*vec3(1.4,1.5,1.6),thick);
        slope*=1.-.7*thick;
        rough=mix(rough,.91,thick);
    }
    vec3 n=normalize(vec3(slope.x,1.,-slope.y));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ALBEDO=c;
    SPECULAR=.16+.2*pool;
    ROUGHNESS=clamp(rough,.12,.95);
}
