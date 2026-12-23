shader_type canvas_item;
render_mode unshaded;
// 介面的形狀與圖示共用這一個著色器和同一張圖集，才能一次畫完。
// 貼圖座標 0～1：圖集裡的圖示。2 以上：用算的形狀，整數部分藏參數，小數部分是在方框裡的位置。
//   x = 2 ×（形狀 + 8 × 粗細 × 4）+ 0.5，y = 2 × 進度 × 250 + 0.5（留半格，免得邊緣剛好踩在整數上）。
//   形狀：1 矩形、2 圓、3 圓環（可只畫一段）、4 菱形

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	if (UV.x < 1.5) {
		COLOR = texture(TEXTURE, UV) * tint;
	} else {
		vec2 c = floor(UV * 0.5);
		vec2 q = (UV - c * 2.0) * 2.0 - 2.0;
		float s = mod(c.x, 8.0);
		vec2 px = max(fwidth(q), vec2(1e-5));
		float a = 1.0;
		if (s > 1.5 && s < 3.5) {
			float d = length(q);
			a = clamp((1.0 - d) / px.x + 0.5, 0.0, 1.0);
			if (s > 2.5) {
				float w = floor(c.x / 8.0) * 0.25;
				a *= clamp((d - 1.0) / px.x + w + 0.5, 0.0, 1.0);
				if (fract(atan(q.x, -q.y) / TAU + 1.0) > c.y / 250.0) {
					a = 0.0;
				}
			}
		} else if (s > 3.5) {
			a = clamp((1.0 - abs(q.x) - abs(q.y)) / (px.x + px.y) * 1.4 + 0.5, 0.0, 1.0);
		}
		COLOR = vec4(tint.rgb, tint.a * a);
	}
}
