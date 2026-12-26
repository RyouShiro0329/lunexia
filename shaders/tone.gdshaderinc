// 整個畫面的色調。grade.gdshader 用來調色，calm_now.gdshader 也要用同一份，量到的亮度才是玩家看到的
vec3 tone(vec3 c) {
	// 暗部偏藍紫、亮部偏暖，過鮮豔的綠壓低一點
	c = pow(max(c, vec3(0.0)), vec3(0.85));
	float y = dot(c, vec3(0.3, 0.59, 0.11));
	float gr = clamp((c.g - max(c.r, c.b)) * 3.0, 0.0, 1.0);
	c = mix(c, vec3(y), 0.06 + 0.20 * gr);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.45);
	c += vec3(0.020, 0.016, 0.044) * (1.0 - smoothstep(0.0, 0.45, y)) + vec3(0.030, 0.012, -0.014) * smoothstep(0.45, 1.0, y);
	return c;
}
