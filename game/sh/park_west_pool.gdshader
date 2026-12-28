shader_type spatial;
render_mode depth_draw_always;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform bool reflections = true;

varying vec3 wp;
varying vec2 basin;

#include "res://game/sh/reflection.gdshaderinc"

void vertex() {
    wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    basin = VERTEX.xz;
}

void fragment() {
    // Spring discharge hits off-centre, just before the timber deck.
    float rim = length(basin);
    if (rim > 3.27) { discard; }
    vec2 d = basin - vec2(.27, -1.869);
    float radius = max(.001, length(d));
    float far = length(VERTEX);
    vec2 a = texture(ripples, wp.xz * .38 + TIME * vec2(.022, -.039)).xy - .5;
    vec2 b = texture(ripples, wp.zx * 1.24 + TIME * vec2(-.045, -.019)).yx - .5;
    vec4 rain = rain_impacts(wp.xz, far, TIME);
    float flow = 1. - smoothstep(.027, .345, season_mix.w);
    float amplitude = flow * (1.-smoothstep(.15, 2.71, radius)) / (1. + 2.35*radius);
    float front = 33.84*radius - TIME*14.77 + a.x*.437;
    vec2 radial = normalize((MODEL_MATRIX * vec4(d.x, 0., d.y, 0.)).xz);
    vec2 slope = rain.xy*.95 + (.07 * a + .039 * b) * (.8 + surface_state.w);
    slope += amplitude * radial * (.18 * sin(front) + .054 * sin(front*1.65 + b.y*2.7));
    float bubble = 1. - smoothstep(.013, .174, radius + .035*sin(TIME*8.95+a.y));
    float foam = amplitude * (.47 * bubble + .172 * smoothstep(.84, .99, sin(front)));
    float grain = texture(noise_tex, wp.xz*.617).r;
    float ice = smoothstep(.036, .664, surface_state.z + .16*(grain-.5));
    ice *= smoothstep(-.71, .72, radius + (1.-flow)*.88 + .47*(grain-.5));
    slope = mix(slope, a*.009, ice);
    NORMAL = normalize((VIEW_MATRIX * vec4(slope.x,1.,slope.y,0.)).xyz);
    float depth = max(.0, scene_depth(SCREEN_UV,INV_PROJECTION_MATRIX) + VERTEX.z);
    vec2 offset = slope * .052 * smoothstep(.0,.32, depth);
    vec2 sample_uv = clamp(SCREEN_UV+offset,vec2(.002),vec2(.998));
    if (scene_depth(sample_uv,INV_PROJECTION_MATRIX) < -VERTEX.z) { sample_uv=SCREEN_UV; }
    vec3 floor_ = textureLod(screen_tex,sample_uv,.37).rgb;
    vec3 through = exp(-vec3(1.37, .98, 1.29) * depth);
    float shadow = 1.-.44*(1.-smoothstep(.74, 1.23, abs(basin.y+.722)));
    ALBEDO = vec3(.035,.06,.053)*(1.-through);
    EMISSION = floor_*through*vec3(.872,.917,.82)*shadow*(1.-min(.3,rain.w*.46));
    EMISSION += foam*vec3(.71,.799,.802)*mix(1.,.181,night) + caught_light(rain,.821);
    ROUGHNESS = .071;
    SPECULAR = .447;
    if (ice>.001) {
        float drift = texture(noise_tex, wp.xz*.16).r;
        float snow = smoothstep(.134,.613, .67*drift+.33*grain+surface_state.y*.91-.778);
        vec3 frost = mix(vec3(.114,.185,.217)*(.54+drift+grain*.32),
                         vec3(.75,.81,.86)*(.817+grain*.33), snow);
        ALBEDO = mix(ALBEDO, frost, ice);
        EMISSION *= 1.-ice;
        ROUGHNESS = mix(ROUGHNESS, .226+.587*snow, ice);
    }
    if (reflections && ice<.8 && far<31.) {
        RADIANCE = reflected_scene(VERTEX, reflect(-VIEW,NORMAL), PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
    }
}
