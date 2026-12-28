shader_type spatial;
render_mode blend_mix, depth_draw_never;
// The first and last ten metres of a lane fade over the ground map.
#define FIRST_METRES
#include "res://game/sh/yard_lane.gdshaderinc"
