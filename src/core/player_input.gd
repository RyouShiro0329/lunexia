class_name PlayerInput
## 一名玩家這一格的操作。本機玩家由 LocalInput 填，之後連線玩家由網路填。
## 只放「按住了什麼」和短暫的按鍵緩衝，方便日後原樣傳送。

var move := Vector2.ZERO     ## x 向右、y 向前，相對於 cam_yaw
var cam_yaw := 0.0
var aim_yaw := NAN           ## 瞄準的正前方。NAN 是跟著鏡頭（背後鏡頭）；斜俯視是搖桿或人面對的方向
var tapped := false          ## 攻擊鍵剛被按下去過。同一格裡按下又放開，attack 看不出來（斜俯視試玩用）
var attack := false          ## 攻擊鍵是否按住
var block := false           ## 格擋鍵是否按住
var roll := 0.0              ## 以下幾個是按下後保留的緩衝秒數
var item := 0.0              ## 藥品鍵點一下：喝蜜鹽角
var swap := 0.0
var jump := 0.0
var use := 0.0               ## 剝取腳邊的屍體
var pose := 0.0              ## 長按副手鍵：換架式
var tend := false            ## 藥品鍵按住：處理傷口
var eye := 0.0               ## 魔眼（按一下開、再按一下關）

var ult := false             ## 核心技能鍵是否按住
var art := -1                ## 剛按下第幾格招式（0~3），-1 是沒有
var held := -1               ## 第幾格招式的鍵還按著（0~3），-1 是都沒按。按住是準備、放開才出手的招靠它（見 Holds）

func tick(dt: float) -> void:
	roll = maxf(0.0, roll - dt)
	item = maxf(0.0, item - dt)
	swap = maxf(0.0, swap - dt)
	jump = maxf(0.0, jump - dt)
	eye = maxf(0.0, eye - dt)
	pose = maxf(0.0, pose - dt)
	use = maxf(0.0, use - dt)

## 瞄準的正前方
func ahead() -> Vector2:
	return Vector2.from_angle(PI / 2.0 - (cam_yaw if is_nan(aim_yaw) else aim_yaw))

## 把搖桿方向轉成世界座標的 (x, z)
func world_move() -> Vector2:
	var s := sin(cam_yaw)
	var c := cos(cam_yaw)
	return Vector2(s * move.y - c * move.x, c * move.y + s * move.x)
