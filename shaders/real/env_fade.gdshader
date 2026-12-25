shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
#define FADE
#include "res://shaders/real/env_core.gdshaderinc"
