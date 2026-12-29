shader_type canvas_item;
render_mode unshaded, blend_disabled;
// grade.gdshader 平常用得到的部分：重擊的色散、受傷泛紅、低血量褪色、暗角、色調、網點。
// 次元斬、魔眼、黑白反轉、減少閃光都沒開的時候，算出來和它一模一樣，整個畫面的每個像素卻少算一半以上（TopView 負責換）。
#include "tone.gdshaderinc"
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float dark = 0.0;
uniform float punch = 0.0;
uniform vec2 dots = vec2(0.0);
// 和 grade.gdshader 的 BAYER 表同樣的數字，用算的，手機查表比較慢
float net(vec2 a) { a = mod(a, 4.0); vec2 b = floor(a * 0.5); return fract(a.x * 0.5 + a.y * a.y * 0.75) + fract(b.x * 0.5 + b.y * b.y * 0.75) * 0.25; }
void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q * vec2(1.0, 0.86));
	vec3 c = texture(TEXTURE, UV).rgb;
	if (punch > 0.01) {
		vec2 o = q * punch * 0.03;
		c.r = texture(TEXTURE, UV + o).r;
		c.b = texture(TEXTURE, UV - o).b;
	}
	if (low > 0.0) c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), low * 0.45);
	float v = smoothstep(0.34, 0.80, r);
	c *= 1.0 - v * 0.26;
	if (hurt + low > 0.0) c += vec3(0.62, 0.05, 0.05) * v * (hurt + low * 0.35 * (0.7 + 0.3 * sin(TIME * 5.0)));
	c = tone(c) * (1.0 - smoothstep(0.30, 0.85, r) * 0.19 * oil);
	if (dots.x > 0.0) c = floor(c * 26.0 + net(floor(UV * dots)) + 0.03125) / 26.0;
	COLOR = vec4(c * (1.0 - dark), 1.0);
}
