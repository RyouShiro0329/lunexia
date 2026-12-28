uniform vec4 bones[66];
uniform vec4 roll[2];          // 左、右上臂：肩膀在靜止時的位置、上臂繞著自己轉了多少
uniform float upper = 0.2;     // 上臂多長
// CUSTOM1：x 是三個零件編號（a + b*32 + c*1024），y、z 是前兩個的比重，
// w 是皮膚（0 或 1）加上兩倍的擺動量（0～50，尾巴、翅膀、耳朵用）
vec3 spin(vec3 q, float a) {
	float c = cos(a), s = sin(a);
	return vec3(c * q.x + s * q.z, q.y, c * q.z - s * q.x);
}
void do_skin(inout vec3 v, inout vec3 n, vec4 c) {
	int k = int(c.x + 0.5);
	int i0 = (k % 32) * 3, i1 = ((k / 32) % 32) * 3, i2 = (k / 1024) * 3;
	float w2 = 1.0 - c.y - c.z;
	vec4 a = bones[i0] * c.y + bones[i1] * c.z + bones[i2] * w2;
	vec4 b = bones[i0 + 1] * c.y + bones[i1 + 1] * c.z + bones[i2 + 1] * w2;
	vec4 d = bones[i0 + 2] * c.y + bones[i1 + 2] * c.z + bones[i2 + 2] * w2;
	vec4 p = vec4(v, 1.0);
	// 手臂翻轉時，肩頭的皮不跟著轉，越往手肘轉得越多，肩膀才不會被擰成尖角
	int arm = i0 == 27 || i1 == 27 || i2 == 27 ? 0 : (i0 == 36 || i1 == 36 || i2 == 36 ? 1 : -1);
	vec3 off = vec3(0.0);
	if (arm >= 0) {
		int j = arm == 0 ? 27 : 36;
		float w = (i0 == j ? c.y : 0.0) + (i1 == j ? c.z : 0.0) + (i2 == j ? w2 : 0.0);
		vec3 o = roll[arm].xyz;
		float g = -roll[arm].w * (1.0 - smoothstep(-0.05, 0.85, (o.y - v.y) / upper));
		vec3 dv = (spin(v - o, g) + o - v) * w;
		vec3 dn = (spin(n, g) - n) * w;
		off = vec3(dot(bones[j].xyz, dv), dot(bones[j + 1].xyz, dv), dot(bones[j + 2].xyz, dv));
		n = vec3(dot(a.xyz, n), dot(b.xyz, n), dot(d.xyz, n)) + vec3(dot(bones[j].xyz, dn), dot(bones[j + 1].xyz, dn), dot(bones[j + 2].xyz, dn));
	} else {
		n = vec3(dot(a.xyz, n), dot(b.xyz, n), dot(d.xyz, n));
	}
	n = normalize(n);
	v = vec3(dot(a, p), dot(b, p), dot(d, p)) + off;
	float sw = floor(c.w * 0.5) / 50.0;
	v += vec3(sin(TIME * 2.3 - sw * 2.2) * 0.16, sin(TIME * 1.7 - sw * 1.6) * 0.03, cos(TIME * 1.5 - sw * 2.0) * 0.04) * sw;
}
