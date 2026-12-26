shader_type canvas_item;
#include "tone.gdshaderinc"
// 減少閃光：把這一格調完色的 3D 畫面縮成一百多格寬，每一格是一小塊畫面的平均。平均要在線性亮度下算，存回去時再轉成平常的顏色才不會斷層
void fragment() {
	vec2 cell = fwidth(UV);
	vec3 c = vec3(0.0);
	for (int i = 0; i < 25; i++) {
		vec2 o = (vec2(float(i % 5), float(i / 5)) - 2.0) / 5.0;
		vec2 p = round((UV + o * cell) / TEXTURE_PIXEL_SIZE) * TEXTURE_PIXEL_SIZE;      // 剛好取在四個像素的交界：半透明的東西是一點一點的網格，取歪了會全亮或全暗
		c += pow(max(tone(textureLod(TEXTURE, p, 0.0).rgb), vec3(0.0)), vec3(2.2));
	}
	COLOR = vec4(pow(c / 25.0, vec3(1.0 / 2.2)), 1.0);
}
