// 厚塗寫實的草地與泥土：同一張貼圖用兩種大小、兩個方向疊著鋪，看不出重複。v、h 是那一點的亮度，用來決定草和泥誰蓋過誰
vec3 sod(vec2 p, float dry, out float v) {
	vec3 a = texture(grass_tex, p / 3.1).rgb;
	v = dot(a, vec3(0.3, 0.59, 0.11)) * 1.25;
	vec3 g = mix(mix(a, texture(grass_tex, p.yx / 8.3 + 0.31).rgb, 0.35) * vec3(0.62, 0.72, 0.48), texture(litter_tex, p / 3.7).rgb * vec3(0.72, 0.66, 0.54), smoothstep(0.42, 0.72, dry - 0.10 + (v - 0.45) * 0.35));
	return keep(g * mix(0.62, 1.18, texture(noise_l, p / 17.0).r));
}
vec3 mud(vec2 p, float lit, out float h) {
	vec3 a = texture(dirt_tex, p / 2.9).rgb;
	h = dot(a, vec3(0.3, 0.59, 0.11));
	return mix(a, texture(dirt_tex, p.yx / 9.7 + 0.17).rgb, 0.40) * mix(0.72, 1.12, lit);
}
