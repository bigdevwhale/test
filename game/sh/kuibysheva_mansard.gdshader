shader_type spatial;
// Small overlapping shingle courses on the dark market roof.
#include "ground.gdshaderinc"
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 up;
varying vec3 wp;
void vertex() {
    up = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    wp = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
    float d = length(VERTEX);
    vec2 off = vec2(dot(VIEW,TANGENT),-dot(VIEW,BINORMAL))/max(.36,dot(VIEW,NORMAL));
    float relief = (1.-smoothstep(8.,18.,d))*.009;
    float course = fract(UV.y/.164);
    vec2 p = (UV+off*relief*(course-.5)) / vec2(.337,.164);
    float stagger = mod(floor(p.y),2.)*.5;
    p.x += stagger;
    vec2 a = fract(p);
    vec2 aa = max(fwidth(UV / vec2(.337,.164))*.54,vec2(.001));
    float tooth = abs(a.x-.5)*.81;
    float footprint = max(aa.x,aa.y);
    float lip = smoothstep(.711-footprint,.779+footprint,a.y-tooth*.53);
    float edge = 1.-smoothstep(.017-aa.x,.025+aa.x,min(a.x,1.-a.x));
    float under = 1.-smoothstep(.01,.086+footprint,abs(a.y-tooth*.53-.72));
    float level = 1.-smoothstep(.096,.62,footprint);
    float grain = texture(noise_tex,UV*.662).r;
    vec4 chip = texture(aggregate,UV*1.873);
    float runoff = texture(noise_tex,vec2(UV.x*1.086,wp.y*.127)).r;
    float patch = fract(sin(dot(mod(floor(p),129.),vec2(23.725,41.41)))*758.323);
    float raw = .886+.173*grain+.181*(patch-.5)*level+.149*(chip.b-.5);
    float seal = (.328*edge+.463*under+.173*lip)*level;
    vec3 base = pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
    float wet = surface_state.x*(.237+.633*max(up.y,.0));
    vec3 paint = base*raw*(1.-seal)*(1.-wet*.244);
    paint *= 1.-.225*smoothstep(.601,.862,.751*runoff+.249*grain);
    float snow = frost_on(up.y+.04,grain);
    ALBEDO = mix(paint,vec3(.807,.856,.868),snow);
    vec2 tilt = vec2(.127*sign(a.x-.5)*edge,.165*(lip-under))+.139*(chip.xy-.5);
    NORMAL_MAP = vec3(.5+tilt*level,1.);
    NORMAL_MAP_DEPTH = 1.-snow;
    ROUGHNESS = clamp(.767+.132*grain-.31*wet-.126*(chip.a-.5),.37,.96);
    SPECULAR = .292;
    AO = 1.-seal*.48;
}
