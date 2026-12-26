// 大地圖（isle.gd）的地形資料：高度是一張浮點圖，由頂點著色器抬高；地表與地形各一張 RGBA
// face：r 路（0.625 以上踩得很實）、g 沙、b 偏紅的程度、a 梯田（0.47）或鹽田（1）
// form：r、g 法線的 x、z，b 離海岸幾公尺（正的是陸地），a 樹有多密
uniform highp sampler2D h_tex : filter_nearest, repeat_disable;
uniform sampler2D face_tex : filter_linear, repeat_disable;
uniform sampler2D form_tex : filter_linear, repeat_disable;
uniform vec3 grid = vec3(577.0, 2.0, 576.0);      // 一邊幾點、一格幾公尺、地圖一半多寬
vec2 land_uv(vec2 p) { return ((p + grid.z) / grid.y + 0.5) / grid.x; }
float land_dot(vec2 p) { ivec2 i = clamp(ivec2(floor((p + grid.z) / grid.y + 0.5)), ivec2(0), ivec2(int(grid.x) - 1)); return texelFetch(h_tex, i.yx, 0).r; }
// 和 isle.gd 的 _terrain 同一種切法：每一格切成兩個三角形
float land_y(vec2 p) {
	vec2 u = (p + grid.z) / grid.y; ivec2 i = clamp(ivec2(floor(u)), ivec2(0), ivec2(int(grid.x) - 2)); u -= vec2(i);
	float b = texelFetch(h_tex, i.yx + ivec2(0, 1), 0).r, c = texelFetch(h_tex, i.yx + ivec2(1, 0), 0).r;
	if (u.x + u.y < 1.0) { float a = texelFetch(h_tex, i.yx, 0).r; return a + (b - a) * u.x + (c - a) * u.y; }
	float d = texelFetch(h_tex, i.yx + ivec2(1, 1), 0).r; return d + (c - d) * (1.0 - u.x) + (b - d) * (1.0 - u.y);
}
float shore_of(vec4 form) { return form.b * 64.0 - 48.0; }
