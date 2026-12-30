// 厚塗寫實的瀑布：一絲一絲往下衝的水。m 是公尺（x 橫、y 往下），回傳這一點的水多厚，大約 0.2～0.8
float strands(sampler2D map, vec2 m, float t) {
	m.x += (texture(map, vec2(m.x / 9.0, m.y / 40.0 - t * 0.05)).b - 0.5) * 0.6;
	return texture(map, vec2(m.x / 3.4, m.y / 34.0 - t * 0.22)).r * 0.60 + texture(map, vec2(m.x / 5.0 + 0.4, m.y / 11.0 - t * 0.70)).g * 0.40;
}
vec3 torrent(float w) {      // 薄的地方透出後面濕暗的石頭，厚的地方泛白
	return mix(mix(vec3(0.19, 0.23, 0.25), vec3(0.50, 0.56, 0.58), smoothstep(0.34, 0.52, w)), vec3(0.88, 0.91, 0.92), smoothstep(0.50, 0.72, w));
}
