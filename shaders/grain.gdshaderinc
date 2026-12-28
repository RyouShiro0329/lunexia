// 兩種畫風的差別：像素版的貼圖不平滑、邊緣是硬的，厚塗寫實相反。畫風怎麼分見 air.gdshaderinc
#ifdef OIL
#define GRAIN filter_linear_mipmap
#define STEPS(X) (X)
#define EDGE(A, X) smoothstep(A - 0.07, A + 0.07, X)
#define CELL vec3(0.0)
#else
#define GRAIN filter_nearest_mipmap
#define STEPS(X) (floor((X) * 3.0 + 0.5) / 3.0)
#define EDGE(A, X) step(A, X)
#define CELL floor(w_pos * 20.0)
#endif
