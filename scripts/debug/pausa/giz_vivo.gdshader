shader_type canvas_item;
// O mesmo giz de giz2d, com relogio proprio: a partida esta parada, e o desenho da pausa continua vivo.
#include "res://shaders/chalk.gdshaderinc"
uniform float now = 0.0;
uniform float drawn = 1.0;     // quanto ja foi escrito, da esquerda para a direita
uniform vec2 box = vec2(1.0);
varying vec2 at;
void vertex() {
	float b = boil(now);
	at = VERTEX;
	VERTEX += (vec2(vnoise(VERTEX * 0.021 + b * 3.1), vnoise(VERTEX * 0.021 + 40.0 + b * 2.3)) - 0.5) * 6.0;
}
void fragment() {
	vec2 u = at / box;
	COLOR.a *= step(u.x + (u.y - 0.5) * 0.06 + (vnoise(at * 0.055) - 0.5) * 0.05, drawn * 1.12 - 0.05);
	COLOR.rgb *= mix(0.84, 1.0, smoothstep(0.22, 0.40, vnoise(vec2(at.x + at.y, (at.x - at.y) * 6.0) * 0.07 + 3.0)));
}
