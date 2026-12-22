shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
// 編號通道：R＝物件編號，G＝零件編號，B＝旗標（1＝敵人紅框）。後製靠它找邊線
global uniform vec3 player_pos;
uniform float obj = 0.0;
uniform float flag = 0.0;
uniform bool per_instance = false;
uniform bool fade = false;
varying float v_obj;
varying vec3 v_world;

void vertex() {
	v_obj = per_instance ? INSTANCE_CUSTOM.r : obj;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fade && fade_cut(v_world, CAMERA_POSITION_WORLD, player_pos, bayer(FRAGCOORD.xy))) discard;
	ALBEDO = to_lin(vec3(v_obj / 255.0, UV.x / 255.0, flag));
}
