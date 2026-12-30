class_name Pose
## 人形的一個姿勢。手的位置在胸口空間（單位公尺），腳在根空間。

var hp := Vector3.ZERO               ## 骨盆位移
var hr := Quaternion.IDENTITY        ## 骨盆旋轉
var tr := Quaternion.IDENTITY        ## 軀幹旋轉
var ne := Quaternion.IDENTITY        ## 頭旋轉
var r := Vector3.ZERO                ## 右手握點
var l := Vector3.ZERO                ## 左手握點
var rq := Quaternion.IDENTITY        ## 右手武器方位
var lq := Quaternion.IDENTITY
var rp := Vector3(-0.5, -0.3, -1)    ## 右肘方向
var lp := Vector3(0.5, -0.3, -1)
var slip := 0.0                      ## 右手順著長柄往前滑多少公尺（戰錘舉起來時握近一點，砸下去再滑回來）

func copy(o: Pose) -> void:
	hp = o.hp; hr = o.hr; tr = o.tr; ne = o.ne
	r = o.r; l = o.l; rq = o.rq; lq = o.lq; rp = o.rp; lp = o.lp; slip = o.slip

func mix(o: Pose, k: float) -> void:
	hp = hp.lerp(o.hp, k)
	hr = hr.slerp(o.hr, k)
	tr = tr.slerp(o.tr, k)
	ne = ne.slerp(o.ne, k)
	r = r.lerp(o.r, k)
	l = l.lerp(o.l, k)
	rq = rq.slerp(o.rq, k)
	lq = lq.slerp(o.lq, k)
	rp = rp.lerp(o.rp, k)
	lp = lp.lerp(o.lp, k)
	slip = lerpf(slip, o.slip, k)
