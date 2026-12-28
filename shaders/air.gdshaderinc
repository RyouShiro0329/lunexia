#include "res://shaders/common.gdshaderinc"
#include "res://shaders/grain.gdshaderinc"
// 共用：空氣遠近、植物與地面的上色。場景有兩種畫風：
// 貼圖要換取樣方式的（草木、建物、地形、天空、遠樹、礦坑）一種畫風一支著色器，厚塗寫實的檔名多 _o，開頭定義 OIL；
// 其他的（角色、水、火光、碎屑、調色）只有一支，看共用變數 oil
#ifdef OIL
const float oil = 1.0;
#else
global uniform float oil;             // 0 原本的像素、1 厚塗寫實
#endif
const vec3 SUN_DIR = vec3(-0.614, 0.733, -0.297);
global uniform vec4 top;              // 斜俯視：xyz 從主角指向鏡頭、w 開關。遠近的空氣改由 top_mood 畫
// 遠近從哪裡量：背後鏡頭是眼睛的位置，斜俯視是畫面中心（鏡頭離那裡 60 公尺，見 top_camera.gd）
#define EYE (CAMERA_POSITION_WORLD - top.xyz * (top.w * 60.0))
global uniform vec4 haze;             // 每張地圖的空氣：從幾公尺開始、多濃、多陡、最濃到多少
const vec3 FAR_O = vec3(0.68, 0.74, 0.81);      // 厚塗的空氣：遠處灰藍、往太陽的方向偏米黃
const vec3 GLARE_O = vec3(0.90, 0.87, 0.80);
vec4 oil_air(vec3 v, float d, float k) {
	k = min(k, haze.w);
	float s = max(dot(v / max(d, 0.01), SUN_DIR), 0.0), f = max(dot(normalize(v.xz + 1e-4), normalize(SUN_DIR.xz)), 0.0);
	vec3 c = mix(vec3(0.50, 0.57, 0.65), FAR_O, smoothstep(0.10, 0.95, k));
	return vec4(mix(c, GLARE_O, min(1.0, (f * f * 0.45 + pow(s, 6.0) * 0.75) * 0.4)), k);
}
// 空氣：遠處變成藍紫色，往太陽的方向偏粉。回傳 rgb 顏色、a 濃度。礦坑（x 大於 2960，見 cave.gd 的 DX）是冷色薄霧
vec4 air(vec3 w, vec3 cam) {
	if (top.w > 0.5) return vec4(0.0);
	vec3 v = w - cam;
	float d = length(v);
	if (w.x > 2960.0) return vec4(0.020, 0.052, 0.075, 1.0 - exp(-d * 0.015));
	float k = 1.0 - exp(-pow(max(d - haze.x, 0.0) * haze.y, haze.z));
	if (oil > 0.5) return oil_air(v, d, k * mix(1.0, 0.80, smoothstep(4.0, 40.0, w.y - cam.y)));
	k *= mix(1.0, 0.72, smoothstep(2.0, 26.0, w.y));
	float s = max(dot(normalize(v.xz + 1e-4), normalize(SUN_DIR.xz)), 0.0);
	vec3 c = mix(vec3(0.34, 0.45, 0.62), vec3(0.62, 0.69, 0.86), smoothstep(0.15, 0.95, k));
	c = mix(c, vec3(0.82, 0.72, 0.83), s * s * 0.50);
	return vec4(c, min(k, haze.w));
}
// 不用內建的 FOG：相容渲染模式把太陽光另外疊一次，自訂的霧色會跟著加兩次，遠處變成一片慘白
#define AIR(P, K) { vec4 f_ = air(P, CAMERA_POSITION_WORLD); f_.a *= K; ALBEDO *= 1.0 - f_.a; EMISSION = EMISSION * (1.0 - f_.a) + f_.rgb * f_.a; }
// 斜俯視時，擋在鏡頭與主角之間的東西開一個洞。影子也是正投影，用鏡頭方向分辨
bool top_cut(vec3 w, vec3 eye, vec3 pl, float b) {
	if (top.w < 0.5 || dot(eye, top.xyz) < 0.999) return false;
	vec3 q = w - pl - vec3(0.0, 0.9, 0.0);
	float t = dot(q, top.xyz);
	return t > 0.9 && length(q - top.xyz * t) < 1.9 * (0.72 + 0.5 * b);
}
vec3 grad(float v, vec3 a, vec3 b, vec3 c) { return v < 0.5 ? mix(a, b, v * 2.0) : mix(b, c, v * 2.0 - 1.0); }
#ifdef OIL
const vec3 UP_O = vec3(0.568, 0.619, 0.722);      // 天空照下來的光、地面反上來的光
const vec3 DOWN_O = vec3(0.414, 0.376, 0.320);
const float MAPLE = 0.34;             // 楓樹偏紅多少
// 顏色收斂一點，場景才不會跟角色搶
vec3 keep(vec3 c) { return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.607) * 1.034; }
// 草與樹葉：貼圖的紅是明暗、綠是每一片自己的色差（own）
vec3 herb(float v, float q, float own) {
	q += (own - 0.5) * 0.22 - 0.10;
	vec3 g = grad(v, vec3(0.055, 0.075, 0.030), vec3(0.235, 0.275, 0.105), vec3(0.560, 0.580, 0.290));
	vec3 o = grad(v, vec3(0.090, 0.070, 0.040), vec3(0.400, 0.325, 0.180), vec3(0.760, 0.660, 0.430));
	return keep(mix(g, o, smoothstep(0.40, 0.78, q)));
}
vec3 leaf(float v, float h, float own) {
	vec3 a = grad(v, vec3(0.045, 0.062, 0.036), vec3(0.170, 0.225, 0.110), vec3(0.420, 0.490, 0.260));
	vec3 b = grad(v, vec3(0.060, 0.072, 0.032), vec3(0.240, 0.275, 0.110), vec3(0.540, 0.560, 0.260));
	return keep(mix(a, b, clamp(h * 0.7 + (own - 0.5) * 0.7, 0.0, 1.0)));
}
vec3 autumn(float v, float h, float own) {
	vec3 a = grad(v, vec3(0.120, 0.075, 0.025), vec3(0.480, 0.320, 0.095), vec3(0.850, 0.660, 0.270));
	vec3 b = grad(v, vec3(0.100, 0.022, 0.018), vec3(0.420, 0.105, 0.060), vec3(0.780, 0.330, 0.170));
	return keep(mix(a, b, smoothstep(0.15, 0.75, h + (own - 0.5) * 0.75)));
}
vec3 bamboo(float v, float h) {
	return keep(grad(v, vec3(0.060, 0.085, 0.030), mix(vec3(0.230, 0.300, 0.105), vec3(0.310, 0.340, 0.120), h), vec3(0.620, 0.660, 0.310)));
}
#else
const float MAPLE = 0.24;
// 地面植物：q 是地點決定的 0～1，綠 → 赭黃 → 鏽紅
vec3 herb(float v, float q, float h) {
	vec3 g = grad(v, vec3(0.100, 0.165, 0.135), vec3(0.245, 0.350, 0.175), vec3(0.580, 0.640, 0.320));
	vec3 o = grad(v, vec3(0.170, 0.135, 0.105), vec3(0.430, 0.330, 0.150), vec3(0.760, 0.600, 0.290));
	vec3 r = grad(v, vec3(0.180, 0.095, 0.105), vec3(0.440, 0.205, 0.140), vec3(0.760, 0.400, 0.220));
	return mix(mix(g, o, smoothstep(0.50, 0.62, q)), r, smoothstep(0.68, 0.78, q));
}
// 樹葉：h 是每棵樹自己的 0～1。多數是深藍綠到橄欖綠，少數轉黃、轉紅
vec3 leaf(float v, float h, float own) {
	vec3 a = grad(v, vec3(0.070, 0.150, 0.165), vec3(0.165, 0.330, 0.280), vec3(0.420, 0.590, 0.400));
	vec3 b = grad(v, vec3(0.095, 0.150, 0.120), vec3(0.250, 0.350, 0.190), vec3(0.590, 0.650, 0.340));
	return mix(a, b, h);
}
vec3 autumn(float v, float h, float own) {
	vec3 a = grad(v, vec3(0.140, 0.105, 0.085), vec3(0.400, 0.275, 0.120), vec3(0.760, 0.560, 0.260));
	vec3 b = grad(v, vec3(0.250, 0.060, 0.090), vec3(0.680, 0.160, 0.140), vec3(0.960, 0.370, 0.230));
	return h < 0.4 ? a : b;
}
// 竹子：比別的樹黃、比別的樹亮
vec3 bamboo(float v, float h) {
	return grad(v, vec3(0.120, 0.190, 0.090), mix(vec3(0.340, 0.470, 0.150), vec3(0.440, 0.500, 0.160), h), vec3(0.740, 0.790, 0.360));
}
#endif
