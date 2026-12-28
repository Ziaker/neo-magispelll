shader_type spatial;
// Lugar do baralho e do Cemiterio, fora do campo: so o tracejado, sem mesa debaixo.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color;
uniform vec4 paper : source_color;
uniform vec2 half_size;            // metade da casa
uniform vec2 quad;                 // tamanho da malha, um pouco maior
uniform float seed = 0.0;
uniform float focus = 1.0;
uniform float mark = 0.0;          // 1 = pode soltar aqui: a linha engrossa e clareia
uniform float awaits = 0.0;        // 1 = riscada, a espera do Coringa

float dash(float v) {
	return step(fract(v), 0.62);
}

void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec2 p = (UV - 0.5) * quad;
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i) * 13.0 + seed;
		vec2 q = p + (vec2(vnoise(p * 2.7 + f + b * 1.7), vnoise(p * 2.7 + f + 40.0 + b * 1.3)) - 0.5) * 0.060;
		vec2 e = abs(q) - half_size;
		line = max(line, max(stroke(e.x, (1.8 + 2.6 * mark) * k) * step(e.y, 0.0) * dash(q.y / 0.20), stroke(e.y, (1.8 + 2.6 * mark) * k) * step(e.x, 0.0) * dash(q.x / 0.20 + 0.2)));
	}
	vec3 col = mix(paper.rgb, mix(ink.rgb * mix(0.55, 1.0, focus), vec3(1.0), 0.6 * mark), line);
	if (awaits > 0.0) {
		vec2 e = abs(p) - half_size;
		float inside = 1.0 - smoothstep(-0.02, 0.02, max(e.x, e.y));
		float lines = max(hatch(p, 0.80, 0.085, 1.7, 13.0, 8.0, b, k), hatch(p, -0.75, 0.085, 1.7, 13.0, 9.0, b, k));
		col = mix(col, ink.rgb, lines * inside * awaits * (0.65 + 0.35 * sin(TIME * 7.0)));
		col = mix(col, mix(ink.rgb, vec3(1.0), 0.12), stroke(max(e.x, e.y), 2.6 * k) * awaits);
	}
	ALBEDO = col;
}
