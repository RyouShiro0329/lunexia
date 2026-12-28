// 模型工作台換顏色用。遊戲裡不會定義 DYE，這一段就不存在
#ifdef DYE
uniform sampler2D zones : filter_nearest, repeat_disable, hint_default_black;      // 每一格屬於哪件裝備，0 是身體
uniform vec3 pal[6];            // 身體的六種主要顏色
uniform vec4 pal_to[6];         // 換成什麼顏色；w：0 沒改、1 改了、2 以上是閃一下讓人看是哪裡
uniform vec3 item[8];           // 每件裝備原本的平均色
uniform vec4 item_to[8];
uniform vec3 shade = vec3(0.0, 1.0, 1.0);      // 整隻的色調：色相轉多少（弧度）、鮮豔度、亮度
float luma(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
// 把 r 這種顏色換成 to，布紋和毛流的明暗留著。to 和 r 一樣時完全不變
vec3 redye(vec3 c, vec3 r, vec4 to) {
	float lr = max(luma(r), 0.03), lt = max(luma(to.rgb), 0.01);
	float l = luma(c) / lr;
	vec3 rest = (c - r * l) * clamp(lt / lr, 0.3, 1.4);
	vec3 o = max(to.rgb * pow(max(l, 0.0), lt > lr ? mix(1.0, lr / lt, 0.65) : 1.0) + rest, vec3(0.0));
	float f = max(to.w - 1.0, 0.0);
	return mix(o, vec3(1.0, 0.45, 0.15), f * 0.75);
}
vec3 toned(vec3 c) {
	float y = luma(c), a = cos(shade.x), b = sin(shade.x);
	vec3 d = c - y;
	vec3 k = vec3(0.57735);
	d = d * a + cross(k, d) * b + k * dot(k, d) * (1.0 - a);      // 繞著灰色軸轉
	return max((vec3(y) + d * shade.y) * shade.z, vec3(0.0));
}
vec3 dye_part(vec3 c, vec2 uv) {
	int z = int(texture(zones, uv).r * 255.0 + 0.5);
	if (z > 0) return item_to[z].w > 0.0 ? redye(c, item[z], item_to[z]) : c;
	float sum = 0.0, y = luma(c);
	float w[6];
	for (int i = 0; i < 6; i++) {
		float yp = luma(pal[i]);
		vec3 d = vec3((y - yp) * 0.55, (c.r - y) - (pal[i].r - yp), (c.b - y) - (pal[i].b - yp));
		w[i] = exp(-dot(d, d) * 420.0) + 1e-6;
		sum += w[i];
	}
	vec3 o = vec3(0.0);
	for (int i = 0; i < 6; i++) o += (pal_to[i].w > 0.0 ? redye(c, pal[i], pal_to[i]) : c) * w[i] / sum;
	return o;
}
vec3 dye(vec3 c, vec2 uv) { return toned(dye_part(c, uv)); }
#endif
