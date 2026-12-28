shader_type spatial;
// PROTOTIPO da tela de fim. Palavra riscada a giz numa superficie do mundo: deitada na mesa, em pe ou numa carta.
// Aparece da esquerda para a direita e some em graos, como giz2d.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);  // canto de cima e tamanho, nas medidas da malha
uniform float em = 1.0;        // altura da letra
uniform float drawn = 1.0;
uniform float gone = 0.0;
uniform float front = 0.0;
uniform float lift = 0.0;      // estes a carta e quem manda
uniform float bend = 0.0;
uniform float reveal = 1.0;
uniform float burn = 0.0;
varying vec2 at;
void vertex() {
	float b = boil(TIME);
	at = VERTEX.xy / em;
	VERTEX.xy += (vec2(vnoise(at * 2.6 + b * 3.1), vnoise(at * 2.6 + 40.0 + b * 2.3)) - 0.5) * 0.045 * em;
	float y = VERTEX.y / 0.715;
	VERTEX.z += bend * (y * y - 0.33);
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	p.y += lift;
	POSITION = in_front(PROJECTION_MATRIX, VIEW_MATRIX * p, front);
}
void fragment() {
	vec2 u = vec2(at.x * em - box.x, box.y - at.y * em) / box.zw;
	float grain = vnoise(at * 7.0);
	float dust = vnoise(at * 25.0 + 9.0);
	float shown = drawn * reveal;
	if (u.x + (u.y - 0.5) * 0.06 + (grain - 0.5) * 0.05 > shown * 1.14 - 0.06 || max(gone, burn) * 1.02 > grain * 0.65 + dust * 0.35 + 0.01) {
		discard;
	}
	// Falhas finas do giz, na direcao do risco.
	ALBEDO = ink.rgb * mix(0.84, 1.0, smoothstep(0.22, 0.40, vnoise(vec2(at.x + at.y, (at.x - at.y) * 6.0) * 8.0 + 3.0)));
}
