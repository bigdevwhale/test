shader_type spatial;

#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
#include "slab_joints.gdshaderinc"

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
    // Square 50 cm slabs, joints along and across the walk. The rose band
    // lies between the two distances from the axis in COLOR (tens of metres).
    vec2 p=UV;
    float dist=length(VERTEX);
    const float pitch=.5;
    vec2 tile=p/pitch;
    vec2 index=floor(tile);
    vec2 pixel=.79*fwidth(tile);
    float fade=1.-smoothstep(.13,.74,max(pixel.x,pixel.y));
    float name=weather_seed(index);
    float cover=texture(chips,wp.xz*.202).r;
    float grains=texture(chips,wp.xz*1.584).r;
    float chip=(1.-smoothstep(.391,.524,grains*.61+cover*.39))*fade;
    vec3 profile=slab_joint(tile,pixel,vec2(.0064+.0071*chip),vec2(.021+.006*chip));
    float mortar=profile.z;
    vec2 edge=profile.xy;
    vec3 chips_d=texture(stone,wp.xz*.712).rgb;
    float variance=clamp(dot(chips_d,vec3(.39,.42,.19))-.117,-.114,.316);
    // On the walk to the monument the rose field covers one side only.
    float across_=(index.y+.5)*pitch;
    float side=COLOR.b<.25?abs(across_):COLOR.b<.75?(8.-across_)*.5:(8.+across_)*.5;
    float red=step(COLOR.r*10.,side)*step(side,COLOR.g*10.);
    vec3 cement=mix(vec3(.292,.268,.232),vec3(.304,.188,.15),red);
    vec3 c=cement*(1.005+.23*(name-.5)*fade+variance+.238*(grains-.623));
    c*=.9+.17*smoothstep(.3,.8,cover);
    // Slabs come from several batches: some yellower, some bluer.
    float batch=weather_seed(index+41.7)-.5;
    c*=1.+vec3(.06,.008,-.065)*batch*fade;
    // Larger patches keep a trace of the difference where slabs merge.
    c*=1.+.1*(weather_seed(floor(p/vec2(4.5,2.)))-.5)*fade;
    c*=1.-(.381+.192*chip)*mortar-.097*max(abs(edge.x),abs(edge.y));
    float wet=surface_state.x;
    float pool=smoothstep(.625,.831,cover)*wet*wet*(1.-mortar);
    float frost=surface_state.y;
    vec2 v=texture(relief,wp.xz*.841).xy*2.-1.;
    vec2 slope=v*.428;
    // The bevel on either side of the joint rounds over at walking range.
    slope.x+=dot(edge,vec2(.6843,.72918))*.206;
    slope.y+=dot(edge,vec2(.72918,-.6843))*.206;
    float rough=.82+.129*variance+.042*mortar+.096*batch*fade;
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
