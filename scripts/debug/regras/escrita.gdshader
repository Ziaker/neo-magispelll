shader_type spatial;
// Letra ou risco de giz deitado na mesa: escreve-se da esquerda para a direita e some em graos.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);  // canto e tamanho, em unidades da malha
uniform float drawn = 1.0;
uniform float gone = 0.0;
uniform float dim = 0.0;
uniform float front = 0.04;
uniform float grit = 9.0;       // graos por altura de letra
varying vec2 at;
void vertex() {
	at = VERTEX.xy;
	float b = boil(TIME);
	vec2 g = VERTEX.xy / box.w * 2.2;
	VERTEX.xy += (vec2(vnoise(g + b * 3.1), vnoise(g + 40.0 + b * 2.3)) - 0.5) * box.w * 0.035;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	vec2 u = (at - box.xy) / box.zw;
	vec2 g = at / box.w * grit;
	float grain = vnoise(g) * 0.65 + vnoise(g * 3.7 + 9.0) * 0.35;
	if (u.x + (grain - 0.5) * 0.06 > drawn * 1.10 - 0.04 || grain + 0.01 < gone * 1.02)
		discard;
	vec3 col = ink.rgb * mix(0.84, 1.0, smoothstep(0.22, 0.40, vnoise(vec2(g.x + g.y, (g.x - g.y) * 6.0) * 0.9 + 3.0)));
	ALBEDO = mix(col, col * 0.30, dim);
}
