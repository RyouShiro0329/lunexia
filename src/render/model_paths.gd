class_name ModelPaths
## 模型檔放在哪個子資料夾。遊戲載入和 tools/import_models.gd 匯入都查這張表。
## 新增模型時，在對應的資料夾那一行加上名稱；沒登記的模型不能匯入，也載入不到。

const ROOT := "res://assets/models"
const PIVOTS := ROOT + "/pivots.json"
const FOLDERS := {
	"player": ["hips", "torso", "head", "armUL", "armUR", "armLL", "armLR", "legUL", "legUR", "legLL", "legLR"],
	"boar": ["b_body", "b_head", "b_fUL", "b_fUR", "b_fLL", "b_fLR", "b_hUL", "b_hUR", "b_hLL", "b_hLR"],
	"weapons": ["sword", "greatsword", "dao", "dagger", "bow", "crossbow", "musket", "shield", "arrow", "bolt"],
	"scenery": ["spruceA", "spruceB", "spruceC", "snag", "stump", "log", "rock1", "rock2", "rock3", "fern", "bush"],
}

## 模型檔的完整路徑；沒登記就回傳空字串
static func path(name: String) -> String:
	for folder in FOLDERS:
		if name in FOLDERS[folder]:
			return "%s/%s/%s.res" % [ROOT, folder, name]
	push_error("模型 %s 沒有登記在 src/render/model_paths.gd" % name)
	return ""
