shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 整張圖照原樣貼上去，不和底下混色
void fragment() { COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0); }
