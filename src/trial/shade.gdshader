shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_always, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/rig.gdshaderinc"
// 新版次元斬揮刀的殘影：和一般殘影一樣，只是畫在暗幕上面
uniform vec3 col : source_color = vec3(0.55, 0.75, 1.0);
uniform float k = 0.0;
void vertex() { vec3 o = vec3(0.0); do_rig(VERTEX, NORMAL, o, CUSTOM0.x); }
void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.2);
	if ((1.0 - k) * (0.35 + 0.65 * rim) < bayer(FRAGCOORD.xy)) discard;
	ALBEDO = mix(col, vec3(1.0), rim * 0.6);
	ALPHA = 1.0;
}
