shader_type spatial;
// Narrow footpath trodden in the grass: pale sandy earth with fine gravel.
// COLOR.r is one along the middle and zero on the edge of the strip.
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
    vec3 c=vec3(.385,.312,.215)*(.72+.62*grain);
    c*=.88+.2*smoothstep(.3,.8,cover)+.1*(broad-.5);
    // Crumbs of turf along both sides.
    float rim=1.-smoothstep(.0,.3+.35*cover,COLOR.r);
    c=mix(c,vec3(.115,.128,.052)*(.7+.7*grain),.6*rim);
    float wet=surface_state.x;
    float frost=surface_state.y;
    float pool=smoothstep(.62,.8,cover)*wet*wet*COLOR.r;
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
