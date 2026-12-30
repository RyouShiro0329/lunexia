class_name SceneLook
## 場景的兩種畫風，設定裡可以隨時換（主人 2026-12-28 決定）：厚塗寫實、原本的像素。
## 地形、道路、擺設、碰撞兩種完全相同，差別在貼圖（assets/tex_o）、樹與農舍的模型（assets/models_o）、著色器（檔名多 _o）與這裡的光。

const NAMES := [["oil", "厚塗寫實"], ["pixel", "原本的像素"]]
## sun 太陽的顏色、power 多強、shadow 影子多深、amb 四周的光、dim 多強；haze 是空氣：從幾公尺開始、多濃、多陡、最濃到多少
const LIGHT := {
	"oil": {"sun": Color(1.0, 0.93, 0.82), "power": 1.345, "shadow": 0.88, "amb": Color(0.86, 0.90, 1.0), "dim": 0.878,
		"haze": {"hunt": Vector4(9.0, 0.0110, 1.20, 0.90), "tsukika": Vector4(20.0, 0.0030, 1.05, 0.86)}},
	"pixel": {"sun": Color(1.0, 0.84, 0.66), "power": 1.78, "shadow": 0.88, "amb": Color(0.61, 0.66, 0.88), "dim": 0.92,
		"haze": {"hunt": Vector4(5.0, 0.0168, 1.30, 0.94), "tsukika": Vector4(14.0, 0.0034, 1.05, 0.90)}}}

static var id := "pixel"

static func oil() -> bool:
	return id == "oil"

static func light(k: String) -> Variant:
	return LIGHT[id][k]

## 換成這個畫風。已經擺好的場景要另外重蓋（GameWorld.relook）
static func choose(look: String) -> void:
	id = look if LIGHT.has(look) else "oil"
	RenderingServer.global_shader_parameter_set("oil", 1.0 if oil() else 0.0)
	ModelLib.restyle()

## 這個畫風用的檔案：厚塗有另外做的就用厚塗的，沒有就兩種共用
static func file(kind: String, name: String) -> String:
	var o := "res://assets/%s_o/%s.res" % [kind, name]
	return o if oil() and ResourceLoader.exists(o) else "res://assets/%s/%s.res" % [kind, name]

static func shader(name: String) -> Shader:
	return load("res://shaders/%s%s.gdshader" % [name, "_o" if oil() else ""])
