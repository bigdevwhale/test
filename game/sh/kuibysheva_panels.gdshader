shader_type spatial;
// Faced precast concrete. UV spans one panel, with no reset at openings.
#include "ground.gdshaderinc"
#include "relief.gdshaderinc"
uniform sampler2D surface_depth : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_p;
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
    float distance_ = length(VERTEX);
    vec2 g = UV * vec2(3.08,2.88);
    vec2 turn = g * vec2(1.75,.39);
    float weather = texture(noise_tex,turn*.277).r;
    float stain = texture(noise_tex,turn*vec2(1.71,.23)).r;
    float dust = .57*weather + .43*stain;
    float faded = smoothstep(.3,.88,dust);
    vec2 face = g*.467;
    vec2 dx = dFdx(face),dy = dFdy(face);
    vec3 eye = vec3(dot(VIEW,TANGENT),dot(VIEW,NORMAL),-dot(VIEW,BINORMAL));
    face = relief_projection(surface_depth,face,dx,dy,eye,.0042,distance_);
    float raw = textureGrad(cement,face,dx,dy).r;
    vec4 chip = texture(aggregate,g*1.41);
    vec2 rough_face = textureGrad(pores,face,dx,dy).xy-.5;

    // The seams were later filled and painted. Their two uneven margins
    // have opposite normals. Reduce their contrast at oblique angles.
    float distortion = (texture(noise_tex,g*vec2(3.61,1.4)).r-.5)*.0034;
    vec2 joint_uv = fract(UV+.5+distortion)-.5;
    vec2 width = vec2(.0056,.0065);
    vec2 aa = clamp(fwidth(UV)*.44,vec2(.00005),vec2(.11));
    vec2 crease = 1.-smoothstep(width-aa,width+aa,abs(joint_uv));
    vec2 fade = 1.-smoothstep(vec2(.0036),vec2(.052),aa);
    vec2 edge = (1.-smoothstep(width,2.67*width+aa,abs(joint_uv)))*fade;
    crease *= fade;
    float seal = max(crease.x,crease.y);
    float channel = max(edge.x,edge.y);
    vec2 slope = sign(joint_uv)*(edge-crease)*vec2(-.437,.456);
    vec2 grid = floor(UV);
    float batch = fract(sin(dot(mod(grid,199.),vec2(7.493,53.113)))*169.441);
    float stripe = smoothstep(.372,.762,.485*dust+.515*weather);
    float detail = 1.-smoothstep(8.,46.,distance_);
    vec2 unit = g/vec2(.048,.048);
    float grout = 1.-smoothstep(.42,.50,max(abs(fract(unit.x)-.5),abs(fract(unit.y)-.5)));
    grout = mix(1.,grout,1.-smoothstep(.03,.13,max(fwidth(unit.x),fwidth(unit.y))));
    float veneer = .863+.137*grout;
    float deposit = smoothstep(.649,.894,weather*.32+stain*.68);
    float upper = 1.-smoothstep(.002,.086,abs(joint_uv.y));
    float lower = 1.-smoothstep(.002,.092,abs(joint_uv.x));
    float rainmark = smoothstep(.271,.843,stain*.57+weather*.43)*(.52*upper+.36*lower);
    float chalk = .809+.181*clamp(raw*9.8,.25,1.52);
    vec3 albedo = pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
    albedo *= veneer*chalk*(.931+.099*batch)*(.963+.054*chip.b);
    albedo *= mix(vec3(1.),vec3(.76,.741,.686),faded*.55+stripe*.45);
    albedo *= vec3(1.)-vec3(.303,.319,.347)*(deposit+.74*rainmark);
    albedo = mix(albedo,albedo*.56,channel);
    albedo = mix(albedo,vec3(.204,.191,.171)*(.75+.42*dust),seal*.76);

    float height = world_p.y - hgt(world_p.xz);
    float damp = 1.-smoothstep(.25,1.82,height);
    float film = clamp(surface_state.x*(.12+.31*damp),0.,1.);
    float shade = shelter(world_p.xz).g*(1.-smoothstep(1.3,9.37,height));
    float contact = 1.-.32*channel-.34*damp-.22*shade-.17*rainmark;
    albedo *= 1.-.34*damp-.22*film;
    vec2 tile = fract(unit)-.5;
    vec2 bevel = sign(tile) * smoothstep(vec2(.386),vec2(.481),abs(tile))*.132;
    bevel *= 1.-smoothstep(.03,.13,max(fwidth(unit.x),fwidth(unit.y)));
    vec2 normal_ = slope + ((1.-seal)*(.713*rough_face+bevel)+.29*(chip.xy-.5))*detail;
    NORMAL_MAP = vec3(clamp(.5+.5*normal_,vec2(.01),vec2(.99)),1.);
    NORMAL_MAP_DEPTH = 1.;
    ROUGHNESS = clamp(.75+.106*stain-.102*chip.a-.318*film,.31,.98);
    SPECULAR = .303+.091*film;
    AO = clamp(contact,.21,1.);
    AO_LIGHT_AFFECT = .162;
    ALBEDO = albedo;
}
