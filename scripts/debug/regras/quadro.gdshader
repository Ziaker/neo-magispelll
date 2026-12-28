shader_type spatial;
// O tampo da tela de regras: moldura e hachura como na mesa da partida, sem slots nem linha do meio.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 half_size = vec2(2.42, 3.55);
uniform float drawn = 1.0;     // 0 a 1: a mesa se risca do fundo para perto
varying vec2 tp;
varying float wall;
void vertex() {
	tp = UV;
	wall = 1.0 - abs(NORMAL.y);
}
float frame(vec2 q, float k) {
	vec2 far = half_size - abs(q);
	float edge = min(far.x, far.y);
	return max(stroke(edge - 0.06, 2.1 * k), stroke(edge - 0.20, 1.2 * k));
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec2 far = half_size - abs(tp);
	float rim = min(far.x, far.y);
	float shade = hatch(tp, 0.80, 0.13, 1.1, 17.0, 1.0, b, k) * smoothstep(0.62, 0.20, rim + (vnoise(tp * 2.0) - 0.5) * 0.4) * step(0.2, rim);
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i) * 13.0;
		vec2 j = vec2(vnoise(tp * 2.7 + f + b * 1.7), vnoise(tp * 2.7 + f + 40.0 + b * 1.3)) - 0.5;
		line = max(line, frame(tp + j * 0.060, k));
	}
	float on = step((tp.y + half_size.y) / (2.0 * half_size.y) + (vnoise(tp * 3.0) - 0.5) * 0.12, drawn * 1.14 - 0.07);
	vec3 col = mix(paper.rgb, ink.rgb * 0.42, shade * on);
	col = mix(col, mix(ink.rgb, vec3(1.0), 0.12), line * on);
	ALBEDO = mix(col, paper.rgb + ink.rgb * (0.10 + 0.35 * shade) * on, wall * 0.85);
}
