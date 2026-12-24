// 月色刀光（Reap.GLOW）的層次，照《龍之谷》由外往內：外緣冰藍、中段天藍、內側藍紫，最亮處白。其他顏色不受影響
const vec3 MOON = vec3(0.4, 0.737, 0.98);      // 和 Reap.GLOW 同一個顏色
bool moonlit(vec3 c) { return c.b > 0.05 && distance(c / c.b, MOON / MOON.b) < 0.05; }      // 調暗過的也算
vec3 moonlight(float y, float d, float dim) {
	vec3 c = mix(vec3(0.29, 0.53, 0.97), vec3(0.30, 0.68, 1.0), smoothstep(0.30, 0.66, y));
	c = mix(c, vec3(0.60, 0.92, 1.0), smoothstep(0.66, 0.90, y));
	return mix(c, vec3(1.0), smoothstep(0.62, 1.0, d)) * dim / MOON.b;
}
