// 厚塗寫實的打光：連續的明暗，凹凸已經畫在貼圖裡；葉子從背面透光。leafy 是 0～1
varying float leafy;
void light() {
	float nl = dot(NORMAL, LIGHT);
	float l = mix(pow(clamp(nl, 0.0, 1.0), 0.80), clamp(nl * 0.55 + 0.45, 0.0, 1.0), leafy);
	vec3 thru = ALBEDO * leafy * pow(max(dot(-LIGHT, VIEW), 0.0), 3.0) * 1.98;
	DIFFUSE_LIGHT += (vec3(l) + thru) * ATTENUATION * LIGHT_COLOR / PI;
}
