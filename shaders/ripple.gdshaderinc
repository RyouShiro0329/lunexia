// 厚塗寫實的水：用雜訊圖的斜度當波紋，看得斜的地方映出天空，看得直的地方看進水裡
vec3 ripple(sampler2D map, vec2 p, vec2 run, float steep) {
	vec2 a = texture(map, p / 5.3 + run * 0.6).rg - 0.5, b = texture(map, p.yx / 2.1 - run.yx * 0.9 + 0.37).gb - 0.5;
	return normalize(vec3((a.x + b.x * 0.6) * steep, 1.0, (a.y + b.y * 0.6) * steep));
}
vec3 mirror(vec3 deep, vec3 n, vec3 v) {
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 r = reflect(-v, n);
	vec3 sky = mix(vec3(0.70, 0.74, 0.76), vec3(0.30, 0.43, 0.58), pow(clamp(r.y, 0.0, 1.0), 0.6));
	return mix(deep, sky, f) + vec3(1.0, 0.90, 0.72) * smoothstep(0.985, 0.999, dot(r, SUN_DIR)) * 0.55;
}
