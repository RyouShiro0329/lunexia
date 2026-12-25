// 寫實畫風的共用光照。相容渲染模式不做色彩空間轉換，所以這裡自己來：
// 材質先轉成線性，場景以「實際亮度的一半」輸出（10 位元畫面能存到兩倍亮），最後在 real/grade 壓回螢幕色。
global uniform vec4 lamp;
vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
const float K = 0.5;
const vec3 SKY_UP = vec3(0.62, 0.74, 0.92);       // 陰影裡的天光偏藍
const vec3 SKY_DN = vec3(0.30, 0.27, 0.20);     // 地面反彈的光偏暖
vec3 hemi(float y) { return mix(SKY_DN, SKY_UP, clamp(y * 0.5 + 0.5, 0.0, 1.0)) * 1.65; }
const vec3 SUN = vec3(-0.6134, 0.7321, -0.2968);
// 空氣感：遠處泛藍灰、朝太陽的方向泛金，低處比較濃。礦坑（x 大於 120）改成冷暗的霧
vec4 haze(vec3 w, vec3 cam) {
	vec3 v = w - cam;
	float d = length(v);
	vec3 r = v / max(d, 0.001);
	float s = pow(max(dot(r, SUN), 0.0), 5.0), s2 = max(dot(normalize(r.xz + 0.0001), normalize(SUN.xz)), 0.0);
	float k = (1.0 - exp(-max(d - 14.0, 0.0) * 0.0019)) * mix(1.0, 0.45, smoothstep(2.0, 26.0, w.y));
	vec3 c = mix(vec3(0.27, 0.37, 0.48), vec3(0.52, 0.47, 0.38), s2 * s2 * 0.55) + vec3(0.5, 0.38, 0.2) * s;
	if (w.x > 120.0) return vec4(vec3(0.010, 0.020, 0.028) * K, 1.0 - exp(-d * 0.018));
	return vec4(c * K, clamp(k, 0.0, 0.72));
}
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
float hash21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// 沒有切線的模型，用畫面微分求出貼圖方向再套法線
vec3 bump(vec3 n, vec3 p, vec2 uv, vec2 t, float k) {
	vec3 dp1 = dFdx(p), dp2 = dFdy(p);
	vec2 d1 = dFdx(uv), d2 = dFdy(uv);
	vec3 a = cross(dp2, n), b = cross(n, dp1);
	vec3 T = a * d1.x + b * d2.x, B = a * d1.y + b * d2.y;
	float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	return normalize(n + (T * t.x - B * t.y) * m * k);
}
