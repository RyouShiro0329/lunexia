shader_type canvas_item;
// 減少閃光：每次只把現在的畫面淡淡疊上去一點，留下來的就是最近大約半秒的平均
uniform float rate = 1.0;
void fragment() {
	COLOR = vec4(textureLod(TEXTURE, UV, 0.0).rgb, rate);
}
