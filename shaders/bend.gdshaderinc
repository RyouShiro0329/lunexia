// 沿著四個節點的曲線彎曲網格。網格沿 -y 由 0 長到 -bend；b1~b3 是節點位置，b0 固定在原點
uniform float bend = 0.0;
uniform vec3 b1 = vec3(0.0, -0.33, 0.0);
uniform vec3 b2 = vec3(0.0, -0.66, 0.0);
uniform vec3 b3 = vec3(0.0, -1.0, 0.0);
void do_bend(inout vec3 v, inout vec3 n, inout vec3 o) {
	float t = clamp(-v.y / bend, 0.0, 1.0) * 3.0;
	vec3 p0 = vec3(0.0), pa = -b1, pd = b3 * 2.0 - b2;
	vec3 A, B, C, D; float f;
	if (t < 1.0) { A = pa; B = p0; C = b1; D = b2; f = t; }
	else if (t < 2.0) { A = p0; B = b1; C = b2; D = b3; f = t - 1.0; }
	else { A = b1; B = b2; C = b3; D = pd; f = t - 2.0; }
	float f2 = f * f, f3 = f2 * f;
	vec3 c = 0.5 * (2.0 * B + (C - A) * f + (2.0 * A - 5.0 * B + 4.0 * C - D) * f2 + (3.0 * B - A - 3.0 * C + D) * f3);
	vec3 d = 0.5 * ((C - A) + 2.0 * (2.0 * A - 5.0 * B + 4.0 * C - D) * f + 3.0 * (3.0 * B - A - 3.0 * C + D) * f2);
	vec3 y = -normalize(d + vec3(0.0, -0.0001, 0.0));
	vec3 x = normalize(vec3(1.0, 0.0, 0.0) - y * y.x);
	vec3 z = cross(x, y);
	float extra = max(0.0, v.y) - max(0.0, -v.y - bend);
	v = c + x * v.x + z * v.z + y * extra;
	n = x * n.x + y * n.y + z * n.z;
	o = x * o.x + y * o.y + z * o.z;
}
