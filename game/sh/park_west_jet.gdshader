shader_type spatial;
render_mode cull_back, depth_draw_never;
#include "res://game/sh/seasons.gdshaderinc"
global uniform float night;
varying float flight;
varying float froth;

void vertex() {
    // Drop 1.264 m at 9.81 m/s². Horizontal speed 0.79 m/s.
    float t = clamp(.5 - VERTEX.y, 0., 1.);
    float phase = t * 57.8 - TIME * 113.8;
    vec2 axis = normalize(vec2(.401, 2.528 * t));
    float twist = .055 * sin(phase * .37 - t) + .014 * sin(phase * 1.07);
    vec2 around = NORMAL.xz;
    float rough = sin(phase) * around.x + sin(phase*.567 + around.y * 1.7);
    // Volume continuity narrows the core until it starts to break up.
    float r = .024 * sqrt(axis.x) + .005 * t;
    r *= 1. + (.035 + .132 * t) * rough;
    vec3 outwards = vec3(around.x, axis * around.y);
    vec3 dir = vec3(0., -axis.y, axis.x);
    VERTEX = vec3(t*t*.24*twist, -1.264*t*t, .401*t) + r * outwards;
    NORMAL = normalize(outwards + dir * (.14 + t * .16) * rough);
    flight = t;
    froth = rough*.25 + .5;
}

void fragment() {
    float flow = 1. - smoothstep(.027, .345, season_mix.w);
    if (flow < .005) { discard; }
    float rim = pow(1. - max(dot(VIEW, NORMAL), .0), 2.);
    float flicker = .57 + .27*sin(flight*82.1 - TIME*161.7 + froth*5.);
    float air = clamp(froth * .83 + flight * flicker * .57, 0., 1.);
    ALBEDO = mix(vec3(.104,.153,.168), vec3(.703,.807,.843), air);
    EMISSION = vec3(.155,.184,.198) * (rim + air) * mix(1.,.28,night);
    ROUGHNESS = .061 + air * .12;
    SPECULAR = .71;
    ALPHA = (.49 + .21 * air + .22 * rim) * flow;
}
