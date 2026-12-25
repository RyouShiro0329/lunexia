shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/real/lit.gdshaderinc"
// 水面（寫實）：細波紋、斜看反射天空、直看見底，靠岸有薄薄的白沫
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform sampler2D sky : filter_linear, repeat_enable;
uniform vec2 flow = vec2(0.10, 0.02);
uniform vec3 tint = vec3(1.0);
uniform float cave = 0.0;
varying vec3 w_pos;
varying float mid;
void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = COLOR.r;
}
float hgt(vec2 p) { return texture(ripple, p / 5.0 + flow * TIME * 1.1).r * 0.6 + texture(ripple, p.yx / 2.3 - flow * TIME * 1.7 + 0.37).g * 0.4 + texture(ripple, p / 0.9 + flow.yx * TIME * 2.6).r * 0.12; }
void fragment() {
	vec2 p = w_pos.xz;
	float h0 = hgt(p), hx = hgt(p + vec2(0.05, 0.0)), hz = hgt(p + vec2(0.0, 0.05));
	vec3 n = normalize(vec3((h0 - hx) * 1.9, 1.0, (h0 - hz) * 1.9));
	vec3 v = normalize(CAMERA_POSITION_WORLD - w_pos);
	float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, n); r.y = abs(r.y);
	float az = atan(r.x, -r.z) / TAU;
	vec3 s = textureLod(sky, vec2(az + 0.4075, 1.0 - clamp(asin(clamp(r.y, 0.0, 1.0)) / (0.5 * PI), 0.02, 0.99)), 0.0).rgb;
	vec3 refl = mix(vec3(0.05, 0.075, 0.05), s * s * 2.2, smoothstep(0.10, 0.75, r.y + (h0 - 0.5) * 0.5));      // 低角度映出的是樹林
	vec3 deep = mix(vec3(0.075, 0.095, 0.070), vec3(0.018, 0.050, 0.052), smoothstep(0.15, 0.9, mid));
	float foam = smoothstep(0.20, 0.02, mid + (h0 - 0.5) * 0.55) * smoothstep(0.42, 0.62, texture(ripple, p / 1.1 + flow * TIME * 1.4).r) * 0.55;
	vec3 c = mix(deep * tint, refl, fr);
	c = mix(c, vec3(0.62, 0.66, 0.66), foam);
	ALBEDO = vec3(0.02) * (1.0 - cave);
	EMISSION = c * mix(1.0, 0.12, cave) * K;
	FOG = haze(w_pos, CAMERA_POSITION_WORLD);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = clamp(mix(0.45, 0.92, smoothstep(0.05, 0.7, mid)) + fr * 0.6 + foam, 0.0, 1.0);
}
