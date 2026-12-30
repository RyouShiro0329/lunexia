extends SceneTree
# 把三種樹從側面拍成遠景用的面片貼圖（assets/tex/fartree.res）：紅＝明暗、綠＝樹幹。改了樹或枝葉、樹皮的貼圖，匯入之後再跑一次。
# 要有畫面才拍得到。用法：xvfb-run godot --rendering-method gl_compatibility -s tools/art/bake_far.gd
# 厚塗寫實的另外存在 assets/tex_o/（貼圖大一倍、用平滑的取樣）：後面加 -- oil
# 月霞的五種（assets/tex/fartree_isle.res，順序和 fartree.gdshader 的 SIZE 相同）：後面加 -- isle
const ISLE := [["maple", 11.0, 5.2], ["bamboo", 11.0, 3.6]]
var T := [["spruceA", 16.5, 3.6], ["spruceB", 9.0, 2.4], ["spruceC", 15.0, 4.2]]
const CODE := "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D a : FILTER; uniform sampler2D b : FILTER, repeat_enable;
void fragment() { bool t = UV.x > 8.0; vec4 c = t ? vec4(texture(b, UV).rgb, 1.0) : texture(a, UV); if (c.a < 0.5) discard;
float l = 0.62 + 0.38 * dot(normalize(mat3(INV_VIEW_MATRIX) * NORMAL), normalize(vec3(-0.6, 0.75, 0.3)));
ALBEDO = vec3((t ? dot(c.rgb, vec3(0.75)) : c.r * 1.55) * COLOR.r * 2.0 * l, t ? 1.0 : 0.0, 0.0); }"
func _init() -> void:
	_go()
func _go() -> void:
	var isle := "isle" in OS.get_cmdline_user_args()
	var oil := "oil" in OS.get_cmdline_user_args()
	SceneLook.choose("oil" if oil else "pixel")
	if isle:
		T.append_array(ISLE)
	var W := 192 if oil else 96
	var H := 448 if oil else 224
	var out := Image.create(W * T.size(), H, false, Image.FORMAT_RGBA8)
	var sh := Shader.new()
	sh.code = CODE.replace("FILTER", "filter_linear_mipmap" if oil else "filter_nearest")
	for i in T.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(W, H)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var m := MeshInstance3D.new()
		m.mesh = load(SceneLook.file("models", "env_" + T[i][0]))
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("a", ModelLib.tex("branch"))
		mat.set_shader_parameter("b", ModelLib.tex("bark"))
		m.material_override = mat
		vp.add_child(m)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.keep_aspect = Camera3D.KEEP_HEIGHT
		c.size = T[i][1] + 0.3
		m.scale = Vector3(float(W) / H * (T[i][1] + 0.3) / (T[i][2] * 2.0), 1, 1)      # 面片的寬高比和圖不同，先拉滿
		c.position = Vector3(0, (T[i][1] - 0.3) / 2.0, 30)
		vp.add_child(c)
		c.current = true
		for k in 4:
			await process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i * W, 0))
		vp.queue_free()
	var s := Vector3.ZERO
	var n := 0
	for y in H:
		for x in W * T.size():
			var q := out.get_pixel(x, y)
			if q.a > 0.5:
				s += Vector3(q.r, q.g, q.b)
				n += 1
	s /= maxi(1, n)
	for y in H:
		for x in W * T.size():
			var q := out.get_pixel(x, y)
			out.set_pixel(x, y, Color(q.r, q.g, q.b, 1) if q.a > 0.5 else Color(s.x, 0.0, 0.0, 0))
	out.generate_mipmaps()
	var name_ := "fartree_isle" if isle else "fartree"
	if oil:
		load("res://tools/art/oil/import.gd").press(out, name_)
	else:
		ResourceSaver.save(ImageTexture.create_from_image(out), "res://assets/tex/%s.res" % name_)
	print("遠景樹 ", n)
	quit()
