shader_type spatial;
// Escurece a mesa e as maos, mas nao o que voa por cima de tudo.
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
#include "res://shaders/chalk.gdshaderinc"
uniform float amount = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), 99.0);
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = amount;
}
