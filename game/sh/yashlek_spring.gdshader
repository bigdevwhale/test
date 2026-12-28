shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
uniform sampler2D bed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec2 at;

void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    at=VERTEX.xz;
}

// The retaining wall is offset along -z and curves into the sides of
// the basin. Reflect its lower stone face, slatted guard, the spout and
// the sky analytically in the water. Use local space to follow the bend.
vec3 reflected(vec3 ray, vec2 hit) {
    vec3 sky=mix(vec3(.091,.157,.202),vec3(.317,.49,.688),ray.y);
    vec3 railing=vec3(.021,.028,.027);
    float bend=ray.x*ray.x*.226;
    float b=.452*hit.x*ray.x-ray.z;
    float c=-(hit.y+4.25)+.226*hit.x*hit.x;
    float t=(-2.*c)/max(.001,b+sqrt(max(.0,b*b-4.*bend*c)));
    vec3 pt=vec3(hit.x,.22,hit.y)+t*ray;
    if(abs(pt.x)<4.778 && ray.z<.02 && pt.y<2.524) {
        float aa=min(.041,.008+.01*t);
        float bars=abs(fract(pt.x*7.287+.17)-.5)*.1372;
        float cage=1.-smoothstep(.007,.017+aa,bars);
        cage=max(cage,1.-smoothstep(.026,.043+aa,abs(pt.y-2.434)));
        if(pt.y<1.46) sky=vec3(.159,.153,.144)*(.68+.25*pt.y);
        else sky=mix(sky,railing,cage);
    }
    // Project the ray onto each pipe section and check its distance.
    float p=max(.0,dot(ray.xy,vec2(-hit.x,.354))/max(.0001,dot(ray.xy,ray.xy)));
    vec3 ray_pos=vec3(hit.x,.0,hit.y)+p*ray;
    if(ray_pos.z<-.119 && ray_pos.z>-3.981) {
        float barrel=length(ray_pos.xy-vec2(.0,.345));
        sky=mix(sky,railing,1.-smoothstep(.051,.078,barrel));
    }
    float q=max(.0,-dot(ray.xz,hit)/max(.0001,dot(ray.xz,ray.xz)));
    if(q*ray.y<.348) {
        float radius=length(hit+q*ray.xz);
        sky=mix(sky,vec3(.217,.216,.213),1.-smoothstep(.054,.072,radius));
    }
    return sky;
}

void fragment() {
    vec2 d=at;
    float r=length(d);
    vec2 axis=d/max(.002,r);
    float ice=smoothstep(.22,.824,surface_state.z);
    float moving=1.-ice*smoothstep(.13,.74,r);
    float phase=43.*r-6.02*TIME+.59*sin(9.*at.x+5.*at.y-2.42*TIME);
    vec2 concentric=axis*(.029*cos(phase)+.013*sin(phase*1.637));
    concentric*=moving*exp(-1.272*r);
    vec4 wave=rain_impacts(wp.xz,length(VERTEX),TIME);
    vec2 tilt=concentric+wave.xy*.84;
    vec3 local=normalize(vec3(tilt.x,1.,tilt.y));
    vec3 n=normalize(mat3(MODEL_MATRIX)*local);
    vec3 view_dir=normalize(CAMERA_POSITION_WORLD-wp);
    vec3 ray=reflect(-view_dir,n);
    vec3 glint=reflected(ray*mat3(MODEL_MATRIX),at);
    float fresnel=pow(1.-clamp(dot(view_dir,n),.0,1.),3.);
    vec3 aggregate=texture(bed,at*.592+tilt*.149).rgb;
    float froth=(1.-smoothstep(.056,.142,r))*(.594+.321*sin(phase*2.293));
    vec3 color=mix(aggregate*vec3(.124,.158,.17),vec3(.013,.029,.037),.637);
    color=mix(color,glint,.155+.584*fresnel);
    color=mix(color,vec3(.17,.256,.281),1.-moving);
    color=mix(color,vec3(.381,.497,.49),froth);
    color*=1.-.541*smoothstep(1.782,1.937,r);
    ALBEDO=color;
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ROUGHNESS=mix(.379,.147,moving);
    SPECULAR=.303;
    EMISSION=caught_light(wave,.747);
}
