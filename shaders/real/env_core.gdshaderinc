#include "res://shaders/common.gdshaderinc"
#include "res://shaders/real/lit.gdshaderinc"
// 場景物件（寫實）。參數與 shaders/env_core.gdshaderinc 相同，另外多了 nor（法線＋粗糙度）與 moss_tex
global uniform vec3 player_pos;
global uniform float cine;
global uniform vec4 gust;
global uniform vec3 gust_dir;
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex2 : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D nor : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D nor2 : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform bool has_nor = false;
uniform bool glow = false;
uniform bool flame = false;
uniform bool dark = false;
uniform bool moss = false;
uniform bool baked = false;
uniform bool vbaked = false;
uniform float emit = 0.0;
uniform float wind = 0.0;
uniform float scroll = 0.0;
uniform bool two = false;
uniform vec2 lod = vec2(0.0);
uniform float shrink = 0.0;
uniform float tex_px = 64.0;
varying vec3 w_pos;
varying vec3 w_nor;
varying vec3 tint;
varying vec4 blight;
varying float leaf;
void vertex() {
	vec3 c0 = COLOR.rgb * 2.0;
	tint = mix(vec3(dot(c0, vec3(0.3, 0.59, 0.11))), c0, 0.72);      // 原本的頂點色偏鮮豔，收一點
#ifdef CUTOUT
	tint = pow(tint, vec3(1.35));
#else
	tint *= tint;
#endif
	blight = vbaked ? CUSTOM0 : INSTANCE_CUSTOM;
	leaf = COLOR.a;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wind > 0.0) {
		float s = COLOR.a * wind * (0.6 * sin(TIME * 1.3 + w_pos.x * 0.35 + w_pos.z * 0.27) + 0.35 * sin(TIME * 2.9 + w_pos.x * 1.7 + w_pos.y) + 0.12 * sin(TIME * 6.1 + w_pos.z * 3.1));
		VERTEX += vec3(s, -abs(s) * 0.25, s * 0.6);
		if (gust.w > 0.0) {
			vec2 q = w_pos.xz - gust.xy;
			float l = max(length(q), 0.01), since = gust.z - l / 20.0;
			if (since > 0.0 && l < 13.0) {
				float k = gust.w * COLOR.a * smoothstep(13.0, 5.0, l) * smoothstep(gust_dir.z - 0.12, gust_dir.z + 0.12, dot(q / l, gust_dir.xy)) * smoothstep(0.0, 0.05, since) * exp(-since * 2.6) * (0.35 + 0.65 * cos(since * 7.0));
				VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(q.x / l * k, -abs(k) * 0.55, q.y / l * k);
			}
		}
	}
	float far = distance(MODEL_MATRIX[3].xz, CAMERA_POSITION_WORLD.xz);
	if (shrink > 0.0) VERTEX *= 1.0 - smoothstep(shrink * 0.72, shrink, far);
	if (far < lod.x || (lod.y > 0.0 && far >= lod.y)) VERTEX = vec3(0.0);
	w_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
#ifndef FADE
	vec3 org = MODEL_MATRIX[3].xyz;
	if (cine > 0.5 && PROJECTION_MATRIX[3][3] == 0.0 && dot(org, org) > 0.01 && (VIEW_MATRIX * vec4(org, 1.0)).z > (VIEW_MATRIX * vec4(player_pos, 1.0)).z + 0.2) VERTEX = vec3(0.0);
#endif
}
void fragment() {
	vec3 n = normalize(w_nor);
	vec4 t;
	float ro = 0.85, ao = 1.0;
	if (moss) {
		vec3 b = pow(abs(n), vec3(4.0)); b /= b.x + b.y + b.z;
		vec2 u0 = w_pos.zy * vec2(1.0, -1.0) / 2.6, u1 = w_pos.xz / 2.6, u2 = w_pos.xy * vec2(1.0, -1.0) / 2.6;
		vec3 r = texture(tex, u0).rgb * b.x + texture(tex, u1).rgb * b.y + texture(tex, u2).rgb * b.z;
		vec3 s0 = texture(nor, u0).rgb, s1 = texture(nor, u1).rgb, s2 = texture(nor, u2).rgb;
		vec3 g = n;
		n = normalize(n + (vec3(0.0, 1.0 - s0.y * 2.0, s0.x * 2.0 - 1.0) * b.x + vec3(s1.x * 2.0 - 1.0, 0.0, 1.0 - s1.y * 2.0) * b.y + vec3(s2.x * 2.0 - 1.0, 1.0 - s2.y * 2.0, 0.0) * b.z) * 1.5);
		float m = smoothstep(0.50, 0.72, g.y * 0.55 + n.y * 0.2 + ns(w_pos * 1.7) * 0.35) * (baked ? 0.0 : 1.0);
		t = vec4(mix(lin(r), lin(texture(grass_tex, w_pos.xz / 1.7).rgb) * 0.8, m), 1.0);
		ao = 0.55 + 0.45 * clamp(g.y * 0.6 + 0.7, 0.0, 1.0);
	} else {
		t = texture(tex, UV + vec2(0.0, -TIME * scroll));
		t.rgb = lin(t.rgb);
#ifdef CUTOUT
		if (two && UV.x > 8.0) {
			t = vec4(lin(texture(tex2, UV).rgb), 1.0);
			n = bump(n, w_pos, UV, texture(nor2, UV).xy * 2.0 - 1.0, 1.0);
		}
#endif
		if (has_nor) {
			vec3 s = texture(nor, UV).rgb;
			n = bump(n, w_pos, UV, s.xy * 2.0 - 1.0, 1.0);
			ro = s.b;
		}
	}
#ifdef CUTOUT
	if (flame) {
		vec2 p = UV;
		float sd = floor(w_pos.x * 1.3) * 3.1 + floor(w_pos.z * 1.3) * 7.7;
		float n1 = ns(vec3(p.x * 4.2 + sd, p.y * 4.0 + TIME * 3.4, sd + TIME * 0.6)), n2 = ns(vec3(p.x * 9.0, p.y * 8.0 + TIME * 5.6, sd));
		float x = abs(p.x - 0.5 + (n1 - 0.5) * 0.34 * (1.0 - p.y)) * 2.0;
		float w = (p.y > 0.86 ? 1.0 - (p.y - 0.86) * 3.0 : 1.0) * pow(clamp(p.y + 0.06, 0.0, 1.0), 0.85);
		float f = w * (0.60 + 0.55 * n1) - x + (n2 - 0.5) * 0.45 * (1.0 - p.y * 0.6);
		if (f < 0.10 + 0.22 * ign(FRAGCOORD.xy)) discard;
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.75, 0.13, 0.015), vec3(1.9, 1.05, 0.34), smoothstep(0.12, 0.62, f)) * K * 1.8;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	} else {
	vec2 dx = dFdx(UV) * tex_px, dy = dFdy(UV) * tex_px;
	float lv = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (!flame && UV.y > -0.05 && UV.y * float(textureSize(tex, 0).y) < 1.5 * exp2(max(lv - 1.0, 0.0)) * (float(textureSize(tex, 0).y) / tex_px)) discard;      // 貼圖上下相接，面片頂端會混到根部的顏色變成一條虛線
	float edge = abs(dot(normalize(cross(dFdx(w_pos), dFdy(w_pos))), normalize(CAMERA_POSITION_WORLD - w_pos)));      // 面片側對鏡頭時會變成一條線，不畫
	if (t.a * (1.0 + lv * 0.42) * (two && UV.x > 8.0 ? 1.0 : smoothstep(0.06, 0.26, edge)) < 0.5) discard;
#endif
#ifdef FADE
	if (PROJECTION_MATRIX[3][3] == 0.0 && fade_cut(w_pos, CAMERA_POSITION_WORLD, player_pos, ign(FRAGCOORD.xy))) discard;
	if (cine > ign(FRAGCOORD.xy) && PROJECTION_MATRIX[3][3] == 0.0 && VERTEX.z > (VIEW_MATRIX * vec4(player_pos + vec3(0.0, 0.6, 0.0), 1.0)).z + 0.6) discard;
#endif
	vec3 c = dark ? vec3(0.0) : t.rgb * tint;
	FOG = haze(w_pos, CAMERA_POSITION_WORLD);
	if (dark) FOG = vec4(0.0);
	if (glow) { ALBEDO = vec3(0.0); EMISSION = lin(vec3(1.0, 0.72, 0.38)) * K * 1.5; }
	else if (baked) {
		float fl = 0.90 + 0.10 * sin(TIME * 8.0 + w_pos.x * 0.9 + sin(TIME * 13.0) * 0.7);
		float pd = 1.0 - clamp(length(w_pos - player_pos - vec3(0.0, 1.0, 0.0)) / lamp.a, 0.0, 1.0);
		vec3 L = cave_light(blight.rgb * (0.80 + 0.30 * n.y), blight.a * (0.72 + 0.28 * n.y), fl, lamp.rgb * pd * pd, vec3(0.0));
		ALBEDO = vec3(0.0);
		EMISSION = c * mix(lin(L) * 1.6, vec3(1.0), emit) * K;
	} else {
#ifdef CUTOUT
		if (two && UV.x > 8.0) ao = 0.6;
		else { c *= 1.35; ao = 1.7; }
#endif
		ALBEDO = c * K;
		EMISSION = c * hemi(n.y) * ao * K + c * emit * K;
	}
	ROUGHNESS = clamp(ro * 0.6 + 0.4, 0.35, 1.0);
	SPECULAR = 0.18;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
#ifdef CUTOUT
	SPECULAR = 0.12;
	}
#endif
}
#ifdef CUTOUT
void light() {      // 葉子會透光：背光面也亮，逆光時更明顯
	float nl = dot(NORMAL, LIGHT);
	float through = pow(clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (clamp(nl * 0.65 + 0.35, 0.0, 1.0) + vec3(0.50, 0.58, 0.20) * through * 0.45) / PI;
}
#endif
