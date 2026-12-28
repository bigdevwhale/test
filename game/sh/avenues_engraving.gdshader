shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"

uniform sampler2D etched : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;

void fragment() {
    float etched_area=texture(etched,UV).r;
    float grain=texture(mineral,UV*3.1).r;
    vec2 grid=UV*vec2(8.,3.);
    vec2 aa=fwidth(grid)*.47;
    vec2 local=abs(fract(grid)-.5);
    vec2 lines=smoothstep(vec2(.493,.497)-aa,vec2(.497,.499)+aa,local);
    float gap=max(lines.x,lines.y)*(1.-smoothstep(.119,.579,max(aa.x,aa.y)));
    float unit=weather_seed(floor(grid));
    vec3 graphite=vec3(.0076,.0077,.0084)*(.584+.67*grain+.149*unit);
    vec3 etch=vec3(.125,.128,.132)*etched_area*(.352+1.123*grain);
    ALBEDO=mix(graphite+etch,vec3(.051,.049,.048),gap*.625);
    float wet=surface_state.x;
    SPECULAR=.167-.098*etched_area+.053*wet;
    ROUGHNESS=clamp(.318+.371*etched_area+.084*grain-.156*wet,.176,.87);
    AO=.851+.125*etched_area;
}
