// The player's body with painted textures; it dissolves when the camera gets too close.
shader_type spatial;
render_mode diffuse_burley;

#define SEE_THROUGH
#include "res://assets/shaders/hero.gdshaderinc"
