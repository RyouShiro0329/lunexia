#include "res://shaders/common.gdshaderinc"
// 共用：空氣遠近、植物與地面的上色
const vec3 SUN_DIR = vec3(-0.614, 0.733, -0.297);
global uniform vec4 haze;             // 每張地圖的空氣：從幾公尺開始、多濃、多陡、最濃到多少
// 空氣：遠處變成藍紫色，往太陽的方向偏粉。回傳 rgb 顏色、a 濃度。礦坑（x 大於 2960，見 cave.gd 的 DX）是冷色薄霧
vec4 air(vec3 w, vec3 cam) {
	vec3 v = w - cam;
	float d = length(v);
	if (w.x > 2960.0) return vec4(0.020, 0.052, 0.075, 1.0 - exp(-d * 0.015));
	float k = 1.0 - exp(-pow(max(d - haze.x, 0.0) * haze.y, haze.z));
	k *= mix(1.0, 0.72, smoothstep(2.0, 26.0, w.y));
	float s = max(dot(normalize(v.xz + 1e-4), normalize(SUN_DIR.xz)), 0.0);
	vec3 c = mix(vec3(0.34, 0.45, 0.62), vec3(0.62, 0.69, 0.86), smoothstep(0.15, 0.95, k));
	c = mix(c, vec3(0.82, 0.72, 0.83), s * s * 0.50);
	return vec4(c, min(k, haze.w));
}
// 不用內建的 FOG：相容渲染模式把太陽光另外疊一次，自訂的霧色會跟著加兩次，遠處變成一片慘白
#define AIR(P, K) { vec4 f_ = air(P, CAMERA_POSITION_WORLD); f_.a *= K; ALBEDO *= 1.0 - f_.a; EMISSION = EMISSION * (1.0 - f_.a) + f_.rgb * f_.a; }
vec3 grad(float v, vec3 a, vec3 b, vec3 c) { return v < 0.5 ? mix(a, b, v * 2.0) : mix(b, c, v * 2.0 - 1.0); }
// 地面植物：q 是地點決定的 0～1，綠 → 赭黃 → 鏽紅
vec3 herb(float v, float q) {
	vec3 g = grad(v, vec3(0.100, 0.165, 0.135), vec3(0.245, 0.350, 0.175), vec3(0.580, 0.640, 0.320));
	vec3 o = grad(v, vec3(0.170, 0.135, 0.105), vec3(0.430, 0.330, 0.150), vec3(0.760, 0.600, 0.290));
	vec3 r = grad(v, vec3(0.180, 0.095, 0.105), vec3(0.440, 0.205, 0.140), vec3(0.760, 0.400, 0.220));
	return mix(mix(g, o, smoothstep(0.50, 0.62, q)), r, smoothstep(0.68, 0.78, q));
}
// 樹葉：h 是每棵樹自己的 0～1。多數是深藍綠到橄欖綠，少數轉黃、轉紅
vec3 leaf(float v, float h) {
	vec3 a = grad(v, vec3(0.070, 0.150, 0.165), vec3(0.165, 0.330, 0.280), vec3(0.420, 0.590, 0.400));
	vec3 b = grad(v, vec3(0.095, 0.150, 0.120), vec3(0.250, 0.350, 0.190), vec3(0.590, 0.650, 0.340));
	return mix(a, b, h);
}
vec3 autumn(float v, float h) {
	vec3 a = grad(v, vec3(0.140, 0.105, 0.085), vec3(0.400, 0.275, 0.120), vec3(0.760, 0.560, 0.260));
	vec3 b = grad(v, vec3(0.250, 0.060, 0.090), vec3(0.680, 0.160, 0.140), vec3(0.960, 0.370, 0.230));
	return h < 0.4 ? a : b;
}
// 竹子：比別的樹黃、比別的樹亮
vec3 bamboo(float v, float h) {
	return grad(v, vec3(0.120, 0.190, 0.090), mix(vec3(0.340, 0.470, 0.150), vec3(0.440, 0.500, 0.160), h), vec3(0.740, 0.790, 0.360));
}
