shader_type spatial;
// A mesa do jogo (table.gdshader) repartida em quatro, uma parte na cor de cada personagem, com a roda do sorteio no meio.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 tons[4] : source_color;     // de la: esquerda, direita; de ca: esquerda, direita
uniform float lit[5];                    // 0 = apagada, 0.4 = a espera, 1 = escolhida; a ultima e a roda
uniform vec4 giz : source_color;
uniform vec4 paper : source_color;
uniform vec2 half_size;
uniform float roda = 0.8;
varying vec2 tp;

void vertex() {
	tp = UV;
}

void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	int me = (tp.x < 0.0 ? 0 : 1) + (tp.y < 0.0 ? 0 : 2);
	vec3 ink = tons[me].rgb;
	float on = lit[me];
	float shade = hatch(tp, tp.x * tp.y < 0.0 ? 0.80 : -0.75, 0.105, 1.15, 17.0, 1.0, b, k);
	float rim = min(half_size.x - abs(tp.x), half_size.y - abs(tp.y));
	float dense = max(hatch(tp, 0.80, 0.095, 1.5, 14.0, 8.0, b, k), hatch(tp, -0.75, 0.095, 1.5, 14.0, 9.0, b, k));
	float line = 0.0;
	float mid = 0.0;
	float wheel = 0.0;
	float r = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i) * 13.0;
		vec2 q = tp + (vec2(vnoise(tp * 2.7 + f + b * 1.7), vnoise(tp * 2.7 + f + 40.0 + b * 1.3)) - 0.5) * 0.060;
		vec2 a = abs(q);
		line = max(line, stroke(a.x - half_size.x + 0.05, 1.9 * k));
		line = max(line, stroke(a.y - half_size.y + 0.05, 1.9 * k));
		mid = max(mid, max(stroke(a.x - 0.05, 1.7 * k), stroke(a.y - 0.05, 1.7 * k)));
		r = length(q);
		wheel = max(wheel, stroke(r - roda, (2.0 + 1.6 * lit[4]) * k));
	}
	float hole = 1.0 - smoothstep(roda - 0.02, roda + 0.02, r);
	vec3 col = mix(paper.rgb, ink * (0.22 + 0.30 * on), shade);
	col = mix(col, ink * 0.46, dense * smoothstep(0.6, 1.0, on));
	col = mix(col, ink * (0.45 + 0.55 * on), max(line, mid));
	col = mix(col, paper.rgb, hole);
	col = mix(col, giz.rgb * 0.5, dense * hole * smoothstep(0.6, 1.0, lit[4]));
	col = mix(col, giz.rgb * (0.6 + 0.4 * lit[4]), wheel);
	ALBEDO = col;
}
