shader_type spatial;
// Icone que flutua no vazio. A hachura fica presa a peca, entao vira e estica com ela.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float solid = 0.0;    // 1 = contorno, sem hachura
uniform float reveal = 1.0;   // apagado e redesenhado na entrada e na saida do combate
uniform float flash = 0.0;
uniform float front = 99.0;   // veja in_front: nenhuma carta, rastro ou lasca corta o rosto dela

varying vec2 p;
varying float rim;

void vertex() {
	p = VERTEX.xz;
	rim = 1.0 - abs(NORMAL.y);
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	if (vnoise(p * 5.0 + 11.0) * 0.22 + (p.y + 0.9) * 0.52 > reveal) {
		discard;
	}
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	float m = max(hatch(p, 0.80, 0.075, 2.0, 11.0, 2.0, b, k), hatch(p, -0.70, 0.085, 2.0, 11.0, 5.0, b, k));
	vec3 col = mix(paper.rgb, ink.rgb, max(m, solid));
	// A espessura e vazio: o icone e um desenho flutuando no ar, nao um bloco.
	float side = step(0.5, rim);
	ALBEDO = mix(mix(col, vec3(1.0), flash * max(max(m, solid), 0.35)), paper.rgb, side);
}
