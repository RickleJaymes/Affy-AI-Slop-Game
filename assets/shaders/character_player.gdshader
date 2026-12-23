// The player's body: like everyone else's, but it dissolves when the camera gets too close.
shader_type spatial;
render_mode diffuse_burley;

#define SEE_THROUGH
#include "res://assets/shaders/character.gdshaderinc"
