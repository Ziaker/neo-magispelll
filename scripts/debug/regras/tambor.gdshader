shader_type spatial;
// Tambor de oito lados. UV = lugar na face (ou x = 0 e y = distancia da quina, na tampa), UV2.x = numero da face, -1 na tampa.
render_mode cull_back, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 half_size = vec2(1.0, 0.4);
uniform float turn = 0.0;      // o valor que esta de frente
uniform float count = 9.0;     // quantos valores existem; as outras faces ficam riscadas
uniform float drawn = 1.0;
varying vec2 at;
varying float id;
void vertex() {
	at = UV;
	id = UV2.x;
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec3 col = paper.rgb;
	if (id < -0.5) {
		float m = max(stroke(at.y - 0.02, 1.8 * k), hatch(vec2(at.x, at.y), 0.8, 0.10, 1.2, 9.0, 2.0, b, k) * 0.45);
		col = mix(col, ink.rgb * 0.60, m);
	} else {
		float face = floor(id + 0.5);
		float index = face + 8.0 * floor((turn - face) / 8.0 + 0.5);
		float near = 1.0 - clamp(abs(index - turn), 0.0, 1.0);
		float empty = max(step(index, -0.5), step(count - 0.5, index));
		vec2 q = at + (vec2(vnoise(at * 4.0 + b * 1.7 + face), vnoise(at * 4.0 + 40.0 + b * 1.3)) - 0.5) * 0.035;
		vec2 far = half_size - abs(q);
		float line = stroke(min(far.x, far.y) - 0.025, mix(1.6, 3.4, near) * k);
		float inner = stroke(min(far.x, far.y) - 0.10, 1.5 * k) * near * (1.0 - empty);
		float shade = max(hatch(at + face, 0.80, 0.10, 1.4, 9.0, 3.0, b, k), hatch(at + face, -0.75, 0.10, 1.4, 9.0, 5.0, b, k)) * empty;
		col = mix(col, ink.rgb * 0.24, shade);
		col = mix(col, ink.rgb * mix(0.50, 1.0, near), max(line, inner));
	}
	ALBEDO = col;
	ALPHA = step(vnoise(at * 5.0 + id * 3.0) * 0.96 + 0.02, drawn);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
