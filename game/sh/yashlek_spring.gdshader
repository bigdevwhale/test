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

// Small, separate bubbles rise beside the submerged elbow and travel
// outwards together. Radius slows as the current spreads. Each bubble has
// a dark meniscus and a short arc of reflected sky, fading before re-seeding.
vec2 spring_bubbles(vec2 p,float pixel,float seconds) {
    vec2 accum=vec2(0.);
    for(int sheet=0;sheet<2;sheet++) {
        float s=float(sheet);
        float spacing=.0247-.009*s;
        vec2 g=p/spacing;
        g+=vec2(.16*sin(1.34*seconds+g.y*.46+s),.14*cos(1.68*seconds+.51*g.x));
        g+=vec2(7.13,-13.32)*s;
        vec2 cell=floor(g);
        float h=weather_seed(cell);
        float age=fract(seconds*(.71+.61*h)+h*11.);
        float pulse=smoothstep(.0,.11,age)*(1.-smoothstep(.72,1.,age));
        vec2 home=vec2(.5)+(vec2(weather_seed(cell-1.42),weather_seed(cell+24.14))-.5)*.352;
        vec2 q=home*spacing+cell*spacing;
        vec2 axis=p/max(.002,length(p));
        vec2 v=g*spacing-q-axis*(age-.5)*spacing*.294;
        float rad=(.084+.117*h)*spacing*(.78+.22*pulse);
        float dist=length(v);
        float blur=max(.0004,pixel*.67);
        float inside=1.-smoothstep(rad-blur,rad+blur,dist);
        float rim=1.-smoothstep(.00037,.00074+blur,abs(dist-rad));
        float crown=1.-smoothstep(.0,.64*rad+blur,length(v+vec2(-.34,.47)*rad));
        float energy=pulse*smoothstep(.11,.37,h);
        accum+=vec2(rim*.36+crown*.96,inside*.48+rim*.16)*energy;
    }
    return accum;
}

void fragment() {
    vec2 d=at;
    float r=length(d);
    vec2 axis=d/max(.002,r);
    float pixel=max(length(dFdx(d)),length(dFdy(d)));
    float ice=smoothstep(.22,.824,surface_state.z);
    float moving=1.-ice*smoothstep(.13,.74,r);
    float phase=43.*r-6.02*TIME+.59*sin(9.*at.x+5.*at.y-2.42*TIME);
    // Offset a second family of waves towards the hidden inlet. The
    // faster capillary ripples persist close to the pipe in winter, too.
    float echo=length(d+vec2(.026,.011)*sin(TIME*1.52));
    float crest=sin(77.*echo-9.83*TIME+.86*sin(phase*.421));
    float focus=exp(-5.4*r);
    float parts=.64+.36*sin(32.*at.y+28.*at.x-1.56*TIME);
    vec2 concentric=axis*(.033*cos(phase)+(.013+.031*focus)*crest);
    concentric+=.021*focus*vec2(sin(99.*d.y+3.26*TIME),cos(89.*d.x-5.31*TIME));
    concentric*=moving*exp(-1.272*r)*(1.-smoothstep(.016,.073,pixel));
    vec4 wave=rain_impacts(wp.xz,length(VERTEX),TIME);
    vec2 tilt=concentric+wave.xy*.84;
    vec3 local=normalize(vec3(tilt.x,1.,tilt.y));
    vec3 n=normalize(mat3(MODEL_MATRIX)*local);
    vec3 view_dir=normalize(CAMERA_POSITION_WORLD-wp);
    vec3 ray=reflect(-view_dir,n);
    vec3 glint=reflected(ray*mat3(MODEL_MATRIX),at);
    float fresnel=pow(1.-clamp(dot(view_dir,n),.0,1.),3.);
    vec3 below=refract(-view_dir,n,.751)*mat3(MODEL_MATRIX);
    vec2 floor_xz=d+below.xz*(.107/max(.41,-below.y));
    vec3 aggregate=texture(bed,floor_xz*.55+tilt*.088,.77).rgb;
    float band=1.-smoothstep(.063,.172+.047*parts,r);
    vec2 bubbles=vec2(.0);
    if (r<.248 && pixel<.007)
        bubbles=spring_bubbles(d,pixel,TIME)*band*(1.-smoothstep(.002,.007,pixel));
    float caustic=.5+.5*crest*sin(phase-.61);
    vec3 color=mix(aggregate*vec3(.184,.227,.259),vec3(.013,.029,.037),.525);
    color*=1.+(.63*caustic-.192)*exp(-1.84*r)*moving;
    color*=.73+.27*smoothstep(.05,.17,length(floor_xz));
    color=mix(color,glint,.155+.584*fresnel);
    color=mix(color,vec3(.17,.256,.281),1.-moving);
    color*=1.-.541*smoothstep(1.782,1.937,r);
    color=mix(color,vec3(.187,.317,.348),(.48+.184*crest)*band);
    color*=1.-min(.486,bubbles.y);
    color=mix(color,vec3(.612,.755,.769),min(.897,bubbles.x));
    ALBEDO=color;
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ROUGHNESS=mix(.379,.138+.126*band,moving);
    SPECULAR=.303;
    EMISSION=caught_light(wave,.747);
}
