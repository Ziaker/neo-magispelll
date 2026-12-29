shader_type spatial;
// Giz apagado com a mao, atras de um texto escrito na mesa.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"
uniform vec2 quad = vec2(1.0);
uniform float shown = 1.0;
uniform float crisp = 0.0;     // 1 = cobre o retangulo inteiro, com a beirada so um pouco irregular
uniform float front = 0.12;
varying vec2 at;
void vertex() {
	at = VERTEX.xy;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	vec2 e = quad * 0.5 - abs(at);
	float edge = min(e.x, e.y) + (vnoise(at * 3.0) - 0.5) * 0.25;
	ALBEDO = vec3(0.03, 0.035, 0.043) * 0.1;
	float whole = smoothstep(0.0, 0.03, min(e.x / quad.x, e.y / quad.y) + (vnoise(at * 9.0) - 0.5) * 0.02);
	ALPHA = crisp > 0.5 ? whole * min(shown * 1.3, 1.0) : mix(0.90, 0.98, step(1.0, front)) * smoothstep(0.02, 0.22, edge) * min(shown * 1.3, 1.0);
}
