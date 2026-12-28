#include "res://shaders/air.gdshaderinc"
#ifdef LAND
#include "res://shaders/land.gdshaderinc"
#endif
// 場景物件。plant：1 草（顏色跟著地點）、2 樹（顏色跟著每棵樹）、3 遠景樹、4 藤蔓（換成同一套綠）、5 布、6 楓樹、7 竹子，0 照貼圖原色。
// LAND：大地圖的草。只擺出平面的圖樣，高度、要不要長都由著色器問地形圖
// cutout＝透空面片，wind＝隨風擺動，glow＝純色發光（火焰、窗），emit＝貼圖發光比例，
// moss＝岩石用世界座標貼圖並長苔，baked＝礦坑道具，光已經算好放在 INSTANCE_CUSTOM（冷光 rgb、火光 a）
global uniform vec3 player_pos;
global uniform float cine;            // 大招運鏡中：比主角靠近鏡頭的東西都不畫
global uniform vec4 lamp;             // 玩家身邊的光：rgb 顏色、a 半徑
global uniform vec4 gust;             // 大招的風壓：xy 原點、z 過了幾秒、w 力道（0＝沒有）
global uniform vec3 gust_dir;         // 風壓的方向與半張角的餘弦
uniform sampler2D tex : source_color, GRAIN, repeat_enable;
uniform sampler2D tex2 : source_color, GRAIN, repeat_enable;
uniform sampler2D grass_tex : source_color, GRAIN, repeat_enable;
uniform bool glow = false;
uniform bool flame = false;
uniform bool dark = false;
uniform bool moss = false;
uniform bool baked = false;
uniform bool vbaked = false;        // 光逐頂點存在 CUSTOM0（併好的大塊道具）
uniform float emit = 0.0;
uniform float wind = 0.0;
uniform float scroll = 0.0;
uniform bool two = false;          // u 大於 8 的部分改用第二張貼圖（樹幹）
uniform vec2 lod = vec2(0.0);       // 每一株自己的顯示距離：x 近端、y 遠端，0＝不限
uniform float shrink = 0.0;         // 大於 0：超過這個距離慢慢縮小到消失（草）
uniform float tex_px = 64.0;
uniform int plant = 0;
uniform sampler2D noise_l : filter_linear_mipmap, repeat_enable;
varying flat vec2 who;              // 植物的顏色：x 地點或每棵樹的隨機值，y 秋色
varying vec3 w_pos;
varying vec3 w_nor;
varying vec3 tint;
varying vec4 blight;
#ifdef OIL
#include "res://shaders/light_o.gdshaderinc"
#endif
void vertex() {
	tint = COLOR.rgb * 2.0;
	blight = vbaked ? CUSTOM0 : INSTANCE_CUSTOM;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	who = vec2(0.0);
	vec3 base = MODEL_MATRIX[3].xyz;
#ifdef LAND
	vec2 land_at = land_uv(base.xz); vec4 face = textureLod(face_tex, land_at, 0.0), form = textureLod(form_tex, land_at, 0.0);
	float dice = h1(vec3(floor(base.xz * 8.0), 2.0)), patch_ = textureLod(noise_l, base.xz / 29.0, 0.0).g, rice = step(0.2, face.a) * step(face.a, 0.7);
	if (face.r > 0.42 + dice * 0.05 || face.g > 0.25 || face.a > 0.7 || length(form.rg - 0.5) > 0.30 || shore_of(form) < 9.0 || (patch_ < 0.46 && dice < 0.8 && rice < 0.5)) VERTEX = vec3(0.0);
	base.y = land_y(base.xz);
	w_pos.y += base.y;
#endif
	if (plant == 1) who.x = textureLod(noise_l, base.xz / 64.0, 0.0).g * 0.62 + textureLod(noise_l, base.zx / 23.0, 0.0).b * 0.38 + (h1(vec3(base.xz, 3.0)) - 0.5) * 0.10;
#ifdef LAND
	who.x = mix(who.x + (face.b * 1.275 - 0.5) * 0.30, 0.61, rice);
	tint *= mix(1.0, 1.25, rice);
#endif
	if (plant > 1) {
		who.x = h1(vec3(floor(base.xz * 8.0), 5.0));
		who.y = step(0.46, h1(vec3(floor(base.xz * 8.0), 9.0)));
	}
	if (wind > 0.0) {
		float s = COLOR.a * wind * (sin(TIME * 1.6 + w_pos.x * 0.5 + w_pos.z * 0.37) + 0.4 * sin(TIME * 3.7 + w_pos.x * 1.7));
		VERTEX += vec3(s, -abs(s) * 0.25, s * 0.6);
		if (gust.w > 0.0) {      // 波前往外跑，掃到的草先整片壓倒，再晃幾下彈回來
			vec2 q = w_pos.xz - gust.xy;
			float l = max(length(q), 0.01), since = gust.z - l / 20.0;
			if (since > 0.0 && l < 13.0) {
				float k = gust.w * COLOR.a * smoothstep(13.0, 5.0, l) * smoothstep(gust_dir.z - 0.12, gust_dir.z + 0.12, dot(q / l, gust_dir.xy)) * smoothstep(0.0, 0.05, since) * exp(-since * 2.6) * (0.35 + 0.65 * cos(since * 7.0));
				VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(q.x / l * k, -abs(k) * 0.55, q.y / l * k);
			}
		}
	}
	float far = distance(MODEL_MATRIX[3].xz, EYE.xz);
	if (shrink > 0.0) VERTEX *= 1.0 - smoothstep(shrink * 0.72, shrink, far);
	if (far < lod.x || (lod.y > 0.0 && far >= lod.y)) VERTEX = vec3(0.0);
#ifdef LAND
	VERTEX *= max(top.w, smoothstep(0.9, 3.4, far));      // 貼著鏡頭的草縮掉，才不會擋住半個畫面
	VERTEX.y += base.y / length(MODEL_MATRIX[1].xyz);
#endif
	w_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// 布篷這種薄片是正反兩張疊在一起：斜俯視時把背對鏡頭的那張往下壓兩公分，不然兩張搶同一個深度會一條條黑
	if (top.w > 0.5 && dot(w_nor, top.xyz) < 0.0) VERTEX -= transpose(mat3(MODEL_MATRIX)) * top.xyz * 0.02 / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
#ifndef FADE
	vec3 org = MODEL_MATRIX[3].xyz;      // 一株一株擺的小東西整株收掉；併成大塊的建物原點在零，改在片元處理
	if (cine > 0.5 && PROJECTION_MATRIX[3][3] == 0.0 && dot(org, org) > 0.01 && (VIEW_MATRIX * vec4(org, 1.0)).z > (VIEW_MATRIX * vec4(player_pos, 1.0)).z + 0.2) VERTEX = vec3(0.0);
#endif
}
void fragment() {
	vec3 n = normalize(w_nor);
	vec4 t;
	if (moss) {
		vec3 b = pow(abs(n), vec3(4.0)); b /= b.x + b.y + b.z;
		vec3 r = texture(tex, w_pos.zy * vec2(1.0, -1.0) / 3.2).rgb * b.x + texture(tex, w_pos.xz / 3.2).rgb * b.y + texture(tex, w_pos.xy * vec2(1.0, -1.0) / 3.2).rgb * b.z;
#ifdef OIL
		float m = smoothstep(0.82, 0.90, n.y * 0.70 + ns(w_pos * 1.7) * 0.34 + ns(w_pos * 9.0) * 0.10) * (baked ? 0.0 : 1.0);
		vec3 g = texture(grass_tex, w_pos.xz / 3.2).rgb * vec3(0.55, 0.72, 0.42);
#else
		vec3 q = floor(w_pos * 24.0) / 24.0;
		float m = step(0.86, n.y * 0.70 + ns(q * 1.7) * 0.42 + (h1(q * 3.1) - 0.5) * 0.10) * (baked ? 0.0 : 1.0);
		vec3 g = herb(texture(grass_tex, w_pos.xz / 3.2).r * 0.9, 0.30, 0.5);
#endif
		t = vec4(mix(r * vec3(0.98, 0.91, 0.88), g, m), 1.0);
	} else {
		t = texture(tex, UV + vec2(0.0, -TIME * scroll));
#ifdef CUTOUT
		if (two) {
			vec4 t2 = texture(tex2, UV);
			t = UV.x > 8.0 ? vec4(t2.rgb, 1.0) : t;
		}
#endif
	}
#ifdef OIL
	leafy = 0.0;
	if (plant == 0) t.rgb = mix(vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))), t.rgb, 0.764);      // 房子、籬笆的顏色跟著草木一起收斂
#endif
	if (plant == 5) {      // 布：白的偏舊麻色，紅的壓深、織上菱格花紋
#ifdef OIL
		vec2 k = abs(mod(vec2(UV.x + UV.y, UV.x - UV.y) * 26.0 + 5.0, 10.0) - 5.0);
		float lace = smoothstep(0.75, 0.40, min(k.x, k.y));
#else
		vec2 k = floor(UV * 26.0);
		float lace = step(min(mod(k.x + k.y, 10.0), mod(k.x - k.y, 10.0)), 0.5);
#endif
		t.rgb *= tint.r > tint.g * 2.0 ? mix(vec3(0.62, 0.72, 0.80), vec3(0.95, 2.40, 1.50), lace) : vec3(0.72, 0.62, 0.50);
	}
#ifdef CUTOUT
#ifdef OIL
	leafy = plant == 0 || UV.x > 8.0 ? 0.0 : 1.0;
#endif
	if (plant == 1) t.rgb = herb(t.r, who.x, t.g);
	else if (plant == 2 && UV.x < 8.0) t.rgb = UV.y > 0.5 && who.y > 0.5 ? autumn(t.r, who.x, t.g) : leaf(t.r, who.x, t.g);
	else if (plant == 6 && UV.x < 8.0) t.rgb = autumn(t.r, who.x * 0.7 + MAPLE, t.g);
#ifdef OIL
	if (plant == 2 && UV.x < 8.0 && UV.y < 0.5) t.rgb *= 1.45;      // 針葉本來就深，提亮才看得到枝條
#endif
	if (plant == 7) t.rgb = UV.x < 8.0 ? bamboo(t.r, who.x) : vec3(0.36, 0.44, 0.20) * (0.45 + 1.1 * dot(t.rgb, vec3(0.4)));
	else if (plant == 4) t.rgb = leaf(clamp(dot(t.rgb, vec3(0.45, 1.05, 0.35)), 0.0, 1.0), 0.75, 0.5);
	else if (plant == 3) {
		bool red = UV.x > 0.667 && who.y > 0.5;
		t.rgb = t.g > 0.55 ? vec3(0.42, 0.28, 0.24) * (0.4 + t.r) : (red ? autumn(t.r, who.x, 0.5) : leaf(t.r, who.x, 0.5));
	}
	if (flame) {
#ifdef OIL
		vec2 p = UV;
#else
		vec2 p = floor(UV * vec2(11.0, 17.0)) / vec2(11.0, 17.0);
#endif
		float sd = floor(w_pos.x * 1.3) * 3.1 + floor(w_pos.z * 1.3) * 7.7;
		float n1 = ns(vec3(p.x * 4.2 + sd, p.y * 4.0 + TIME * 3.4, sd + TIME * 0.6)), n2 = ns(vec3(p.x * 9.0, p.y * 8.0 + TIME * 5.6, sd));
		float x = abs(p.x + 0.045 - 0.5 + (n1 - 0.5) * 0.30 * (1.0 - p.y)) * 2.0;
		float w = (p.y > 0.86 ? 1.0 - (p.y - 0.86) * 3.0 : 1.0) * pow(clamp(p.y + 0.06, 0.0, 1.0), 0.75);
		float f = w * (0.72 + 0.55 * n1) - x + (n2 - 0.5) * 0.35 * (1.0 - p.y * 0.6);
		if (f < 0.10) discard;
		ALBEDO = vec3(0.0);
#ifdef OIL
		EMISSION = mix(mix(vec3(0.70, 0.16, 0.04), vec3(1.0, 0.50, 0.12), smoothstep(0.10, 0.34, f)), vec3(1.0, 0.90, 0.58), smoothstep(0.34, 0.75, f));
#else
		EMISSION = f > 0.62 ? vec3(1.0, 0.97, 0.78) : (f > 0.40 ? vec3(1.0, 0.80, 0.30) : (f > 0.22 ? vec3(1.0, 0.52, 0.13) : vec3(0.82, 0.24, 0.10)));
#endif
		AIR(w_pos, 0.35)
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	} else {
	vec2 dx = dFdx(UV) * tex_px, dy = dFdy(UV) * tex_px;
	float lv = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));      // 越遠葉片越容易消失，用倍率補回來
	if (t.a * (1.0 + lv * 0.35) < 0.5) discard;
#endif
#ifdef FADE
	if (PROJECTION_MATRIX[3][3] == 0.0 && fade_cut(w_pos, CAMERA_POSITION_WORLD, player_pos, bayer(FRAGCOORD.xy))) discard;
	if (top_cut(w_pos, normalize(INV_VIEW_MATRIX[2].xyz), player_pos, bayer(FRAGCOORD.xy))) discard;
	if (cine > bayer(FRAGCOORD.xy) && PROJECTION_MATRIX[3][3] == 0.0 && VERTEX.z > (VIEW_MATRIX * vec4(player_pos + vec3(0.0, 0.6, 0.0), 1.0)).z + 0.6) discard;
#endif
	if (glow && top_cut(w_pos, normalize(INV_VIEW_MATRIX[2].xyz), player_pos, bayer(FRAGCOORD.xy))) discard;      // 燈芯跟著燈一起消失
	vec3 c = dark ? vec3(0.0) : t.rgb * tint;
	if (glow) { ALBEDO = vec3(0.0); EMISSION = tint * 1.15; }
	else if (baked) {
		float fl = 0.86 + 0.14 * sin(TIME * 8.0 + w_pos.x * 0.9 + sin(TIME * 13.0) * 0.7);
		float pd = 1.0 - clamp(length(w_pos - player_pos - vec3(0.0, 1.0, 0.0)) / lamp.a, 0.0, 1.0);
		vec3 L = cave_light(blight.rgb * (0.80 + 0.30 * n.y), blight.a * (0.72 + 0.28 * n.y), fl, lamp.rgb * pd * pd, CELL);
		ALBEDO = vec3(0.0);
		EMISSION = c * mix(L, vec3(1.0), emit);
	} else {
		ALBEDO = c * (1.0 - emit * 0.6);
		EMISSION = c * emit * 0.7;
#ifdef OIL
		EMISSION += c * mix(DOWN_O, UP_O, n.y * 0.5 + 0.5);
#endif
	}
	AIR(w_pos, dark ? 0.6 : 1.0)
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
#ifdef CUTOUT
	}
#endif
}
