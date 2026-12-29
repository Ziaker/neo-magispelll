shader_type spatial;
// Peca riscada: forma 0 = carta, 1 = lapide (arco em cima), 2 = ficha redonda.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 half_size = vec2(0.5, 0.4);
uniform vec2 quad = vec2(1.2, 1.0);
uniform int shape = 0;
uniform float shown = 1.0;
uniform float dashed = 0.0;
uniform float front = 0.2;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
float far(vec2 p) {
	if (shape == 2)
		return length(p) - half_size.x;
	if (shape == 1 && p.y > half_size.y - half_size.x)
		return length(p - vec2(0.0, half_size.y - half_size.x)) - half_size.x;
	vec2 e = abs(p) - half_size;
	return max(e.x, e.y);
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * quad;
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p + (vec2(vnoise(p * 5.0 + float(i) * 13.0 + b * 1.7), vnoise(p * 5.0 + 40.0 + float(i) * 13.0 + b * 1.3)) - 0.5) * 0.045;
		line = max(line, stroke(far(q), 2.0 * k));
		if (shape == 2)
			line = max(line, stroke(far(q) + half_size.x * 0.20, 1.5 * k) * step(0.42, fract(atan(q.y, q.x) / 6.2831853 * 10.0)));
	}
	line *= mix(1.0, step(fract((p.x + p.y) / 0.17), 0.62), dashed);
	float inside = 1.0 - smoothstep(-0.01, 0.01, far(p));
	ALBEDO = mix(paper.rgb, ink.rgb, line);
	ALPHA = max(line, inside * (1.0 - dashed)) * shown * ink.a;
}
