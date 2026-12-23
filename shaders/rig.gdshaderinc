// 整隻角色併成一個網格：CUSTOM0.x 的整數部分是零件編號，bones 每三個 vec4 是一個零件的 3×4 矩陣（根空間）
uniform vec4 bones[66];
void do_rig(inout vec3 v, inout vec3 n, inout vec3 o, float id) {
	int b = int(id) * 3;
	vec4 a0 = bones[b], a1 = bones[b + 1], a2 = bones[b + 2], p = vec4(v, 1.0);
	v = vec3(dot(a0, p), dot(a1, p), dot(a2, p));
	n = vec3(dot(a0.xyz, n), dot(a1.xyz, n), dot(a2.xyz, n));
	o = vec3(dot(a0.xyz, o), dot(a1.xyz, o), dot(a2.xyz, o));
}
