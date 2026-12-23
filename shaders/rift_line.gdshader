shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// 次元斬的斬光與聚氣線。每一條是朝向鏡頭的細長面片，INSTANCE_CUSTOM：x 出現時間、y 亂數、z 寬度、w 種類（0 斬光、1 聚氣；負數是彎月形，數值是彎度）
uniform float now = 0.0;
uniform float brk = 0.0;            // 收刀後碎開的進度
uniform float gather = 0.0;         // 聚氣的強度
varying flat vec4 cu;
varying float dist;

void vertex() {
	cu = INSTANCE_CUSTOM;
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, ax = (MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 side = normalize(cross(ax, c - cam) + vec3(1e-5));
	float x = VERTEX.x, w = cu.z;
	if (cu.w > 0.5) {
		float k = fract(now * 1.5 + cu.y);
		x = k * k - 0.5 + x * 0.30 * k;
		w *= 1.0 - 0.6 * k;
	} else {
		w *= 1.0 + 2.6 * brk;
	}
	vec3 p = c + ax * x + side * VERTEX.y * w;
	if (cu.w < 0.0) p += side * (0.25 - x * x) * length(ax) * -cu.w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	dist = -VERTEX.z;
}

void fragment() {
	float y = abs(UV.y * 2.0 - 1.0), u = UV.x;
	vec3 edge = vec3(0.60, 0.63, 0.69);      // 所有刀痕同一種銀白
	float a;
	if (cu.w > 0.5) {
		float k = fract(now * 1.5 + cu.y);
		a = gather * (1.0 - y) * u * sin(3.1416 * k) * 1.5;
	} else {
		float age = now - cu.x;
		if (age < 0.0 || u > age / 0.055) discard;
		float taper = 1.0 - pow(abs(u * 2.0 - 1.0), 3.0);
		y /= max(taper, 0.03);
		if (y > 1.0) discard;
		float hot = exp(-age * 9.0);
		if (cu.w < 0.0) {      // 彎月：外緣銳利、內側漸淡
			float s = UV.y;
			a = (1.0 - y) * 0.2 + smoothstep(1.0, 0.0, s) * (0.42 + 1.3 * hot) * (0.75 + 0.25 * sin(u * 60.0 + s * 9.0)) + step(s, 0.16) * (0.7 + hot);
		} else a = (1.0 - y) * (0.34 + 1.6 * hot) + step(y, 0.22 + 0.25 * hot) * (0.62 + hot);
		a *= step(brk * 1.15, fract(sin(floor(u * 26.0) * 12.99 + cu.y * 78.2) * 43758.5)) * (1.0 - brk * 0.4) * (1.0 + 1.4 * brk);
	}
	a *= smoothstep(1.2, 3.2, dist);
	if (cu.w < 0.0) {      // 月弧多一道金屬般的亮帶
		float sheen = smoothstep(0.10, 0.0, abs(UV.y - 0.34 - 0.10 * sin(u * 5.0 + cu.y * 6.3)));
		a += sheen * 0.30 * (1.0 - brk);
	}
	// 用混色而不是疊亮，在草地或岩壁上都是同一種銀白。（blend_premul_alpha 在 WebGL 編譯會失敗，不要用）
	ALBEDO = mix(edge * 1.3, vec3(1.0), clamp(a * 1.2 - 0.35, 0.0, 1.0));
	ALPHA = clamp(a * 1.1, 0.0, 1.0);
}
