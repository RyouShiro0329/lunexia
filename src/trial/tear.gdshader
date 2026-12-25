shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// 新版次元斬的裂口、弧光、細線與聚氣線。每一條都是朝向鏡頭的面片，INSTANCE_CUSTOM：x 出現時間、y 亂數、z 寬度、w 種類（0 細線、1 聚氣、2 裂口、3 劈到地面的裂口、4 平躺在地面上的；負數是弧光，數值是彎度）
uniform float now = 0.0;
uniform float gather = 0.0;
uniform float fade = 1.0;           // 單獨一刀砍完後慢慢淡掉
uniform float hush = 0.0;           // 收刀那一聲：全部裂口同時亮起
uniform sampler2D grain : filter_linear, repeat_enable;
varying flat vec4 cu;
varying float dist;
varying float ln;

void vertex() {
	cu = INSTANCE_CUSTOM;
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, ax = (MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	vec3 side = normalize(cross(ax, c - INV_VIEW_MATRIX[3].xyz) + vec3(1e-5));
	float x = VERTEX.x, w = cu.z;
	if (cu.w > 0.5 && cu.w < 1.5) {
		float k = fract(now * 1.5 + cu.y);
		x = k * k - 0.5 + x * 0.30 * k;
		w *= 1.0 - 0.6 * k;
	}
	if (cu.w > 1.5) w *= mix(1.0, length(c - INV_VIEW_MATRIX[3].xyz) / 8.0, 0.8);      // 離鏡頭近的不會變粗擋住畫面
	vec3 p = c + ax * x + side * VERTEX.y * w;      // 弧光的寬度是負的：往另一邊彎
	if (cu.w < 0.0) p += side * sign(w) * (0.25 - x * x) * length(ax) * -cu.w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (cu.w > 2.5) VERTEX *= 1.0 - (cu.w > 3.5 ? min(2.0, length(VERTEX) * 0.26) : min(0.8, length(VERTEX) * 0.2)) * (cu.w > 3.5 ? 1.0 : smoothstep(0.55, 1.0, UV.x)) / length(VERTEX);      // 靠近地面的一段不被草擋住
	dist = -VERTEX.z;
	ln = length(ax);
}

void fragment() {
	float u = UV.x, v = UV.y * 2.0 - 1.0, y = abs(v), age = now - cu.x;
	vec3 silver = vec3(0.80, 0.86, 0.95), c = silver;
	float a = 0.0;
	if (cu.w > 0.5 && cu.w < 1.5) {           // 聚氣
		float k = fract(now * 1.5 + cu.y);
		a = gather * (1.0 - y) * u * sin(3.1416 * k) * 1.3;
		c = mix(silver, vec3(1.0), a);
	} else if (age < 0.0) {
		discard;
	} else if (cu.w > 1.5) {                  // 裂口：先是一道白光劈過去，再往兩邊張開，露出後面的黑
		float run = clamp(age / 0.09, 0.0, 1.0);      // 刀尖走到哪裡，刀痕就只到哪裡
		if (u > run) discard;
		float n = texture(grain, vec2(u * ln * 0.014 + cu.y * 7.0, cu.y * 3.0)).r - 0.5;
		float lens = pow(max(0.0, 1.0 - pow(abs((cu.w > 2.5 && cu.w < 3.5 ? u * 0.8 : u) * 2.0 - 1.0), 1.35)), 1.1);      // 劈到地面的那一端收得鈍一點
		float open = smoothstep(0.03, 0.26, age);
		float hot = exp(-max(0.0, age - u * 0.09) * 14.0) + hush;      // 剛劃過的地方最亮，愈早劃過的愈暗
		float half_w = lens * (0.05 + 0.21 * open) * (1.0 + n * 0.45 * open);
		float d = y - half_w;                 // 小於 0 在裂口裡面
		float line = exp(-abs(d) / max(0.06, fwidth(v) * 0.8)) * smoothstep(0.0, 0.45, lens) * 1.25;
		float glow = exp(-max(d, 0.0) * 5.0) * (0.55 + 0.8 * hot) * smoothstep(0.0, 0.35, lens) * (1.0 - smoothstep(0.7, 1.0, y)) * smoothstep(-0.10, 0.0, d);
		float in_ = smoothstep(0.02, -0.03, d) * open;
		// 裡面的黑空：用螢幕位置取圖，看起來在很遠的後面
		vec2 s = FRAGCOORD.xy / VIEWPORT_SIZE.y;
		float mist = texture(grain, s * 0.09 + 0.2).r * 0.6 + texture(grain, s * 0.23).r * 0.4;
		vec2 cell = floor(s * 90.0);
		float star = step(0.955, fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5)) * smoothstep(0.42, 0.10, length(fract(s * 90.0) - 0.5));
		vec3 deep = mix(vec3(0.004, 0.005, 0.014), vec3(0.07, 0.10, 0.24), smoothstep(0.50, 0.80, mist)) + star * vec3(0.75, 0.85, 1.0);
		float keen = mix(0.16, 1.0, smoothstep(0.25, -0.25, v / max(half_w, 0.02)));      // 一邊是亮刃，另一邊淡掉，才不會像兩條平行線
		float light = clamp((line * (0.95 + hot) + glow) * mix(keen, 1.0, clamp(hot, 0.0, 1.0)), 0.0, 1.0);
		c = mix(deep, mix(silver, vec3(1.0), smoothstep(0.35, 0.9, light)), light);
		c = mix(c, vec3(1.0), clamp(hot * 1.1 - 0.15, 0.0, 1.0) * in_);
		a = max(in_ * 0.42, light * 0.95);      // 裡面半透明，看得到後面的敵人
	} else if (cu.w < 0.0) {                  // 弧光：外緣銳、裡面是刷痕，劈完就散
		float run = clamp(age / 0.09, 0.0, 1.0);
		if (u > run) discard;
		float s = 1.0 - UV.y;                 // 1 在外緣
		float tip = pow(max(0.0, 1.0 - pow(abs(u * 2.0 - 1.0), 2.2)), 0.8);
		float edge = 1.0 - tip;               // 兩頭收成尖
		s = (s - edge) / max(0.02, 1.0 - edge);
		if (s < 0.0) discard;
		float n = texture(grain, vec2(u * ln * 0.022 + cu.y, UV.y * 0.55 + cu.y * 5.0)).r * 0.6 + texture(grain, vec2(u * ln * 0.05, UV.y * 1.3 + 0.3)).r * 0.4;
		float die = smoothstep(0.05, 0.42, age);
		float body = pow(s, 1.6) * (0.35 + 1.05 * n) + smoothstep(0.80, 0.95, s) * 0.6;
		float d = body * (1.0 - smoothstep(0.97, 1.0, s)) - die * (1.1 + 1.6 * (1.0 - n));
		a = smoothstep(0.03, 0.45, d) * 0.95;
		c = mix(vec3(0.50, 0.58, 0.74), silver, smoothstep(0.05, 0.4, d));
		c = mix(c, vec3(1.0), smoothstep(0.42, 0.85, d));
	} else {                                  // 細線：一閃就變淡，留一條若有似無的痕
		if (u > age / 0.04) discard;
		float t = 1.0 - pow(abs(u * 2.0 - 1.0), 3.0);
		float hot = exp(-age * 10.0) + hush * 0.2;
		a = max(0.0, 1.0 - y / max(t, 0.03)) * (0.24 + 1.5 * hot);
		c = mix(silver, vec3(1.0), hot);
	}
	a *= smoothstep(0.8, 2.4, dist);
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
