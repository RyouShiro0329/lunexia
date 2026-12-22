// 共用：雜訊、網點、色彩空間
float h1(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float ns(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
float bayer(vec2 fc) { ivec2 p = ivec2(fc) & ivec2(3); return (BAYER[p.y * 4 + p.x] + 0.5) / 16.0; }
vec3 to_lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 to_srgb(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }
// 擋住鏡頭與玩家之間視線的樹葉用網點鏤空
bool fade_cut(vec3 world, vec3 cam, vec3 pl, float b) {
	vec3 cp = pl + vec3(0.0, 1.0, 0.0) - cam; float L = length(cp); vec3 d = cp / L, cf = world - cam; float t = dot(cf, d);
	if (t < L - 0.7 && length(cf - d * t) < (1.5 * t / L + 0.2) * (0.75 + 0.5 * b)) return true;
	return length(cf) < 3.0 + 2.5 * b;
}
// 定案的光影分階：6 階加網點，暗部偏冷紫、亮部偏暖黃
vec3 ramp(vec3 b, float L, float by) {
	L += (by - 0.5) * 0.17; L = floor(L * 6.0 + 0.5) / 6.0;
	vec3 lo = b * vec3(0.36, 0.34, 0.43), hi = b * 1.2 + vec3(0.07, 0.055, 0.01);
	return L < 0.5 ? mix(lo, b, clamp(L / 0.5, 0.0, 1.0)) : mix(b, hi, clamp((L - 0.5) / 0.4, 0.0, 1.0));
}
