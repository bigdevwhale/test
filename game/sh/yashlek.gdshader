shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blade : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flakes : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 slope;

void vertex() {
    // UV.x is signed offset from the packed edge. UV.y is the distance
    // to the line most riders take. No local UV seams on the hairpins.
    float grass=smoothstep(.02,.17,UV.x);
    VERTEX.y+=surface_state.y*mix(.019,.059,grass);
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    slope=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
    vec2 p=wp.xz;
    float dist=length(VERTEX);
    vec3 n=normalize(slope);
    vec2 small=p*.694;
    vec2 large=p*.283;
    float micro=texture(aggregate,small).r;
    float var1=texture(aggregate,p*.089).r;
    float var2=texture(aggregate,p.yx*.039).r;
    float edge=UV.x+.132*(micro-.634)+.095*(var1-.611);
    float aa=.014+min(.217,.61*fwidth(edge));
    float verge=smoothstep(-aa,aa,edge);
    float crust=1.-smoothstep(.0,.148+aa,abs(edge-.038));
    float stripe=1.-smoothstep(.39,1.12,UV.y+.184*(var1-.62));
    vec3 base=texture(road,large).rgb;
    float low=1.-smoothstep(3.811,4.369,wp.y);
    float groove=1.-smoothstep(.096,.451,abs(UV.y-.117+.43*(var1-.594)));
    base=mix(base,texture(road,small+vec2(.327,-.006)).rgb,.59);
    base=base*vec3(.468,.522,.617)+vec3(.007,.009,.011);
    base*=.896+.261*var2+.227*(micro-.64)+.086*stripe-.068*groove;
    vec3 green=texture(turf,p*.401).rgb;
    green=mix(green,texture(turf,p.yx*.206).rgb,.546);
    green=season_grass(green*vec3(.193,.39,.255),var2);
    green=mix(green,vec3(.087,.054,.03),.181*smoothstep(.52,.77,var1));
    vec3 c=mix(base,green,verge);
    c=mix(c,vec3(.071,.05,.033),crust*(.167+.392*verge));
    // The lower wet shoulders darken before the rain. Preserve a little
    // of the rolled contour even when the light shines across the track.
    c*=1.-.171*low-.071*crust;
    float rough=.838+.119*(var1-.65)+.076*verge-.039*groove;
    float shine=.117-.063*verge;
    vec2 perturb=(texture(grain,small).xy*2.-1.)*.468;
    perturb=mix(perturb,(texture(blade,p*.401).xy*2.-1.)*.631,verge);
    perturb*=1.-smoothstep(24.,84.,dist);
    float frost=surface_state.y;
    float moisture=smoothstep(.03,.89,surface_state.x);
    if(moisture>.001) {
        float wet=moisture*(1.-.661*verge);
        c*=1.-.394*wet;
        rough=mix(rough,.344+.13*(var2-.571),wet);
        shine+=.107*wet;
        // Only form puddles on the flatter low points between rollers.
        float flatness=smoothstep(.991,.999,n.y);
        float pool=(1.-smoothstep(3.876,4.117,wp.y))*flatness;
        pool*=smoothstep(.551,.862,.58*var1+.42*var2)*wet*wet*(1.-verge);
        perturb*=1.-.312*wet-.628*pool;
        rough=mix(rough,.101+.054*var2,pool);
        shine+=.161*pool;
        if(weather_state.y>.012) {
            vec4 wave=rain_impacts(p,dist,TIME);
            float strength=mix(.072,.985,pool)*(1.-verge)*(1.-frost);
            perturb+=wave.xy*vec2(1.,-1.)*strength;
            EMISSION=caught_light(wave,strength);
            c*=1.-min(.47,.47*wave.w*strength);
        }
    }
    if(frost>.01) {
        vec3 drift=texture(snow,p*.216).rgb;
        float flakes_amt=frost_on(n.y,var2);
        float swept=.986-.289*stripe*(1.-verge);
        flakes_amt*=swept;
        vec3 cover=drift*vec3(1.449,1.543,1.667);
        c=mix(c,cover*(.97+.16*(var1-.61)),flakes_amt);
        rough=mix(rough,.921,flakes_amt);
        shine=mix(shine,.074,flakes_amt);
        vec2 crystals=(texture(flakes,p*.421).xy*2.-1.)*.715;
        perturb=mix(perturb,crystals,flakes_amt);
    }
    n=normalize(n*vec3(1.127,1.,1.127)+vec3(perturb.x,0.,-perturb.y));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ALBEDO=c;
    AO=1.-.176*low;
    ROUGHNESS=clamp(rough,.101,.982);
    SPECULAR=shine;
}
