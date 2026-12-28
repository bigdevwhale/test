shader_type spatial;
// Rolled and painted steel sheets. UV is continuous in metres across folds.
#include "ground.gdshaderinc"
varying vec3 world_p;
void vertex() {
    world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
    vec2 p = UV*vec2(8.68,.74);
    vec2 aa = clamp(fwidth(p),vec2(.0001),vec2(1.));
    float face = fract(p.x)-.5;
    float fold = 1.-smoothstep(.114-aa.x,.228+aa.x,abs(face));
    float slope = 1.-smoothstep(.012,.073+aa.x,abs(abs(face)-.16));
    float contact = 1.-smoothstep(.21,1.39,world_p.y-hgt(world_p.xz));
    float wash = texture(noise_tex,UV*vec2(.917,.184)).r;
    float wear = texture(noise_tex,UV*vec2(3.84,.981)).r;
    float chip = texture(noise_tex,UV*vec2(1.19,2.1)).r;
    float fade = 1.-smoothstep(.055,.465,aa.x);
    float mark = smoothstep(.62,.95,wear*.42+chip*.58)*contact;
    float stream = smoothstep(.58,.78,wear*.52+wash*.48);
    float wet = surface_state.x*(.34+.32*contact+.14*stream);
    vec3 col = pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
    col *= (.912+.113*wash+.054*chip)*(1.-.117*stream);
    col *= 1.-(.188*fold+.161*slope)*fade;
    col *= 1.-.285*contact-.153*wet;
    ALBEDO = mix(col,vec3(.132,.043,.018),mark*.73);
    vec2 fine = texture(noise_tex,UV*vec2(6.7,9.3)).rr-.5;
    NORMAL_MAP = vec3(.5+.5*vec2(.669*fade*slope*sign(face),.0)+.054*fine,1.);
    NORMAL_MAP_DEPTH = 1.;
    ROUGHNESS = clamp(.537+.077*chip+.16*contact+.18*mark-.237*wet,.277,.926);
    SPECULAR = .447+.171*wet;
    METALLIC = .086;
    AO = 1.-.236*contact-.118*fold*fade;
    AO_LIGHT_AFFECT = .178;
}
