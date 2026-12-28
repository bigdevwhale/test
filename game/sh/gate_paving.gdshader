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

// Irregular stones about a quarter of a metre across: distance to the joint
// in x, a number of the stone in y, direction from its middle in zw.
vec4 cobble(vec2 p) {
    vec2 cell=floor(p);
    float first=9.,second=9.,id=0.;
    vec2 away=vec2(0.);
    for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++) {
        vec2 g=cell+vec2(float(i),float(j));
        vec2 q=g+.5+.44*(vec2(weather_seed(g),weather_seed(g+17.3))-.5)-p;
        float d=length(q);
        if(d<first) { second=first;first=d;id=weather_seed(g+5.1);away=-q; }
        else if(d<second) second=d;
    }
    return vec4(second-first,id,away);
}

void fragment() {
    vec2 p=UV;
    float dist=length(VERTEX);
    float cover=texture(chips,wp.xz*.202).r;
    float grains=texture(chips,wp.xz*1.584).r;
    vec3 chips_d=texture(stone,wp.xz*.712).rgb;
    float variance=clamp(dot(chips_d,vec3(.39,.42,.19))-.117,-.114,.316);
    // The game renders at 62 % and FSR restores it, hence the scale.
    float grain_px=.62*max(length(fwidth(p)),.0005);
    vec3 c;
    float mortar;
    vec2 tilt=vec2(0.);
    float edge_=2.45+.12*(cover-.5);
    if(COLOR.r<.5) {
        // Bricks of the promenade square, faded to a pale brownish red.
        vec2 tile=p/vec2(.2,.1);
        tile.x+=.5*mod(floor(tile.y),2.);
        vec2 index=floor(tile);
        vec2 q=fract(tile);
        vec2 joints=min(q,1.-q)*vec2(.2,.1);
        float aa=clamp(.8*grain_px,.0006,.04);
        vec2 line=(1.-smoothstep(vec2(.003-aa*.5),vec2(.003+aa),joints))*(1.-smoothstep(.012,.035,aa));
        float fade=1.-smoothstep(.01,.045,aa);
        mortar=max(line.x,line.y);
        c=mix(vec3(.352,.232,.188),vec3(.33,.27,.228),.55*weather_seed(index+3.7)*fade+.25*cover);
        c*=1.005+.16*(weather_seed(index)-.5)*fade+variance+.2*(grains-.623);
        c*=1.-.3*mortar;
    } else if(p.y<edge_) {
        vec4 k=cobble(p*vec2(3.3,3.7));
        float px=grain_px*3.5;
        float fade=1.-smoothstep(.25,.9,px);
        mortar=mix(.26,1.-smoothstep(.09-px*.5,.2+px,k.x),fade);
        c=vec3(.392,.366,.312)*(1.+.3*(k.y-.5)*fade+variance*.8+.2*(grains-.62));
        // Earth and short grass grow in the joints.
        float green=smoothstep(.42,.7,texture(chips,wp.xz*.093).r+.18*(grains-.5));
        vec3 gap=mix(vec3(.17,.145,.108),vec3(.105,.142,.05),green);
        c=mix(c,gap,mortar*.88);
        tilt=k.zw*(1.-mortar)*fade*.55;
    } else {
        bool slab=p.y<5.1;
        float pitch=slab?.5:.3;
        vec2 tile=p/pitch;
        vec2 index=floor(tile);
        vec2 q=fract(tile);
        vec2 joints=min(q,1.-q);
        float aa=clamp(.8*grain_px/pitch,.003,.4);
        vec2 line=(1.-smoothstep(vec2(.014-aa*.5),vec2(.014+aa),joints))*(1.-smoothstep(.1,.4,aa));
        float fade=1.-smoothstep(.11,.42,aa);
        mortar=max(line.x,line.y);
        // Grey bands run slantwise through the rose field.
        float band=step(fract((p.x+p.y*1.1)/5.4),.26);
        float curb=step(p.y,5.4);
        vec3 tint=slab?vec3(.375,.348,.296):mix(vec3(.33,.212,.168),vec3(.27,.254,.226),max(band,curb));
        c=tint*(1.005+.2*(weather_seed(index)-.5)*fade+variance+.22*(grains-.623));
        c*=1.-.24*mortar;
    }
    c*=.9+.17*smoothstep(.3,.8,cover);
    float wet=surface_state.x;
    float pool=smoothstep(.625,.831,cover)*wet*wet*(1.-mortar);
    float frost=surface_state.y;
    vec2 v=texture(relief,wp.xz*.841).xy*2.-1.;
    vec2 slope=v*.428;
    slope+=tilt;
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
    AO=1.-.1*mortar*(1.-frost);
    ROUGHNESS=clamp(rough,.097,.948);
}
