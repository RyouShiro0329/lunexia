shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// 地面與草在編號通道裡只負責遮擋
void fragment() { ALBEDO = vec3(0.0); }
