shader_type canvas_item;
// Letra riscada a giz na interface: aparece da esquerda para a direita e some em graos.
#include "res://shaders/chalk.gdshaderinc"
uniform float drawn = 1.0;     // quanto ja foi escrito
uniform float gone = 0.0;
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);  // canto e tamanho do que e escrito, em pixels
uniform float down = 0.0;      // 1 = escrito de cima para baixo
varying vec2 at;
void vertex() {
	float b = boil(TIME);
	at = VERTEX;
	VERTEX += (vec2(vnoise(VERTEX * 0.021 + b * 3.1), vnoise(VERTEX * 0.021 + 40.0 + b * 2.3)) - 0.5) * 5.0;
}
void fragment() {
	vec2 u = (at - box.xy) / box.zw;
	float order = mix(u.x + (u.y - 0.5) * 0.06, u.y, down);
	float grain = vnoise(at * 0.055);
	float dust = vnoise(at * 0.21 + 9.0);
	COLOR.a *= step(order + (grain - 0.5) * 0.05, drawn * 1.08 - 0.03) * step(gone * 1.02, grain * 0.65 + dust * 0.35 + 0.01);
	// Falhas finas do giz, na direcao do risco.
	COLOR.rgb *= mix(0.84, 1.0, smoothstep(0.22, 0.40, vnoise(vec2(at.x + at.y, (at.x - at.y) * 6.0) * 0.07 + 3.0)));
}
