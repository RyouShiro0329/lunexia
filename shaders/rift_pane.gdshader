shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// 碎成玻璃的那一張畫面。CUSTOM0：碎片中心 xyz、延遲；CUSTOM1：轉軸 xyz、轉速；UV2：x 離邊緣多近（0 在邊上）、y 亂數；COLOR.r：這一邊是不是真的砍過（不是就不描亮，才不會像突然多出刀痕）
uniform sampler2D shot : filter_linear, repeat_disable;
uniform float now = -1.0;           // 小於 0 是還沒碎，看起來就是原本的畫面
uniform vec3 down = vec3(0.0, -1.0, 0.0);
uniform float floor_d = 100.0;      // 地面在玻璃中心下方多遠，碎片落到地面就停住
varying vec3 nn;
varying float fly;

void vertex() {
	float t = max(0.0, now - CUSTOM0.w);
	float room = max(0.0, floor_d - dot(CUSTOM0.xyz, down));
	float land = sqrt(room / 7.5);
	vec3 c = CUSTOM0.xyz, ax = normalize(CUSTOM1.xyz), o = VERTEX - c;
	float tw = min(t, land);
	float w = CUSTOM1.w * tw * (1.0 + tw), cs = cos(w), sn = sin(w);
	o = o * cs + cross(ax, o) * sn + ax * dot(ax, o) * (1.0 - cs);
	nn = vec3(0.0, 0.0, 1.0) * cs + cross(ax, vec3(0.0, 0.0, 1.0)) * sn + ax * ax.z * (1.0 - cs);
	vec2 out_ = c.xy / max(0.6, length(c.xy));
	vec3 v = vec3(out_ * (1.2 + 2.6 * UV2.y), 0.4 - 3.4 * fract(UV2.y * 7.3));
	o *= 0.985 - 0.985 * smoothstep(0.55, 1.05, t + 0.5 * smoothstep(0.0, 0.15, t - land));      // 最後縮小消失，不用半透明
	vec3 go = v * t + down * 7.5 * t * t;
	go -= down * max(0.0, dot(go, down) - room);
	vec3 p = c + o + go;
	fly = t;
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 c = texture(shot, UV).rgb;
	float go = smoothstep(0.0, 0.05, fly);
	float rim = (1.0 - smoothstep(0.0, 0.05, UV2.x)) * COLOR.r;
	float glint = pow(max(0.0, abs(dot(normalize(nn + vec3(0.0, 0.0, 1e-4)), normalize(vec3(0.35, 0.45, 0.82))))), 22.0);
	c = mix(c, c * vec3(0.86, 0.94, 1.08) + vec3(0.02, 0.03, 0.05), go);
	c += vec3(0.80, 0.88, 1.0) * glint * go * 0.55;
	c = mix(c, vec3(0.88, 0.93, 1.0), rim * go * 0.7);
	ALBEDO = c;
	ALPHA = 1.0;
}
