shader_type spatial;
// Botao riscado na mesa, na mesma linguagem dos slots. UV = lugar no tampo a partir do centro dele.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"
uniform vec2 half_size = vec2(2.02, 0.46);
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float drawn = 1.0;   // quanto do contorno ja foi riscado
uniform float hit = 0.0;     // 1 a 0 depois do toque
varying vec2 tp;
void vertex() {
	tp = UV;
}
float border(vec2 q, float k) {
	vec2 e = abs(q);
	float m = stroke(e.x - half_size.x, 2.3 * k) * step(e.y, half_size.y) * step(fract(q.y / 0.23), 0.62);
	m = max(m, stroke(e.y - half_size.y, 2.3 * k) * step(e.x, half_size.x) * step(fract(q.x / 0.23 + 0.2), 0.62));
	// Um segundo contorno, fino e continuo, por dentro.
	vec2 i = half_size - 0.075;
	m = max(m, 0.75 * stroke(e.x - i.x, 1.3 * k) * step(e.y, i.y));
	return max(m, 0.75 * stroke(e.y - i.y, 1.3 * k) * step(e.x, i.x));
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i) * 13.0;
		vec2 j = vec2(vnoise(tp * 2.7 + f + b * 1.7), vnoise(tp * 2.7 + f + 40.0 + b * 1.3)) - 0.5;
		line = max(line, border(tp + j * 0.050, k));
	}
	vec2 far = half_size - abs(tp + (vnoise(tp * 5.0 + b) - 0.5) * 0.06);
	float inside = smoothstep(-0.01, 0.03, min(far.x, far.y));
	// Hachura nas duas pontas; o meio fica limpo para o nome.
	float ends = smoothstep(1.15, 1.75, abs(tp.x) + (vnoise(tp * 4.0 + 9.0) - 0.5) * 0.25);
	float breath = 0.55 + 0.25 * sin(TIME * 3.4);
	float shade = max(hatch(tp, 0.80, 0.085, 1.5, 13.0, 8.0, b, k), hatch(tp, -0.75, 0.085, 1.5, 13.0, 9.0, b, k)) * max(ends * breath, hit);
	// Riscado da esquerda para a direita.
	float on = step((tp.x + half_size.x) / (2.0 * half_size.x) + (vnoise(tp * 6.0) - 0.5) * 0.12, drawn * 1.14 - 0.07);
	vec3 col = mix(paper.rgb, ink.rgb, max(line, shade * 0.75 * inside));
	col = mix(col, ink.rgb, hit * 0.55 * inside);
	ALBEDO = col;
	ALPHA = max(inside, line) * on;
}
