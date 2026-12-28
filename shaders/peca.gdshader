shader_type spatial;
// Pecas que contam os usos do Coringa em cima da carta. kind: 0 = ficha, 1 = vela, 2 = numero, 3 = chama, 4 = fumaca, 5 = prato da vela.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform int kind = 0;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float radius = 0.36;
uniform float height = 0.13;
uniform float seed = 0.0;
uniform float slide = 0.0;          // o numero escorrega para baixo, dentro da moldura da carta
uniform float edge = 0.60;
uniform float gone = 0.0;           // 0 a 1: desfaz-se em giz
uniform float life = 1.0;           // tamanho da chama, ou quanto da fumaca ja subiu
// Os mesmos da carta.
uniform float reveal = 1.0;
uniform float burn = 0.0;
uniform float dim = 0.0;
uniform float flash = 0.0;
uniform float front = 0.0;
uniform float lift = 0.0;

varying vec3 at;
varying vec3 face;

void vertex() {
	if (kind == 2)
		VERTEX.y += slide;
	at = VERTEX;
	face = NORMAL;
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	if (kind == 3 || kind == 4) {  // sempre de frente para quem olha, de pe na tela
		vec3 mid = MODEL_MATRIX[3].xyz;
		float s = length(MODEL_MATRIX[0].xyz);
		p = vec4(mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s, 1.0);
	}
	p.y += lift;
	POSITION = in_front(PROJECTION_MATRIX, VIEW_MATRIX * p, front + step(0.001, front) * 0.05);
}

void fragment() {
	float b = boil(TIME);
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float mark = 0.0;
	float alpha = 1.0;
	vec3 tone = ink.rgb;
	vec3 wob = (vec3(vnoise(at.xy * 9.0 + b * 3.1 + seed), vnoise(at.yz * 9.0 + 40.0 + b * 2.3), vnoise(at.zx * 9.0 + 80.0 + b * 1.7)) - 0.5) * 0.014;
	vec3 p = at + wob;
	if (kind == 2) {
		mark = 1.0;
		alpha = step(abs(at.y) + (vnoise(at.xy * 14.0 + b) - 0.5) * 0.10, edge);
		tone = mix(ink.rgb, vec3(1.0), 0.12 + 0.18 * vnoise(at.xy * vec2(26.0, 9.0) + b));  // falhas do giz
	} else if (kind == 3) {
		vec2 q = at.xy / max(life, 0.001);
		q.x += sin(q.y * 9.0 - TIME * 9.0) * 0.022 * smoothstep(-0.10, 0.25, q.y);
		float y = clamp((q.y + 0.15) / 0.42, 0.0, 1.0);
		float d = abs(q.x) - 0.115 * sqrt(y * 5.0) * pow(1.0 - y, 1.15);
		float inside = step(d, 0.0) * step(-0.15, q.y) * step(q.y, 0.27);
		mark = max(stroke(d, 2.0 * k) * step(-0.16, q.y) * step(q.y, 0.26), inside * step(length((q + vec2(0.0, 0.06)) * vec2(1.6, 1.0)), 0.075));
		tone = mix(ink.rgb, vec3(1.0), 0.75);
		alpha = max(mark, inside) * step(0.02, life);
	} else if (kind == 4) {
		float y = (at.y + 0.3) / 0.6;
		float x = at.x - sin(y * 7.0 + life * 5.0) * 0.05 * y;
		mark = stroke(x, 2.6 * k) * step(y, life * 2.0) * step(life * 1.7 - 0.7, y) * step(0.02, life);
		alpha = mark;
		tone = mix(ink.rgb, vec3(1.0), 0.4);
	} else {
		float r = length(p.xz);
		float a = atan(p.z, p.x) + seed;
		if (abs(face.y) > 0.5) {
			mark = stroke(r - radius * 0.975, 2.2 * k);
			if (kind == 0) {
				float block = step(0.5, fract(a / TAU * 6.0));
				mark = max(mark, stroke(r - radius * 0.66, 1.6 * k));
				mark = max(mark, block * step(radius * 0.66, r));
				vec2 s = vec2(cos(seed) * p.x - sin(seed) * p.z, sin(seed) * p.x + cos(seed) * p.z) / (radius * 0.50);
				mark = max(mark, step(pow(abs(s.x), 0.62) + pow(abs(s.y), 0.62), 1.0));
			} else if (kind == 1)
				mark = max(mark, stroke(r - radius * 0.45, 1.4 * k));
		} else {
			float side = abs(dot(normalize(NORMAL), normalize(VIEW)));
			mark = max(stroke(abs(p.y) - height * 0.5, 2.0 * k), stroke(side, 1.6 * k));
			if (kind == 0)
				mark = max(mark, step(0.5, fract(a / TAU * 6.0)) * step(abs(p.y), height * 0.27));  // o vao de cima e o de baixo separam uma ficha da outra
			if (kind == 1) {  // cera escorrida, e um pouco de sombra de um lado
				float run = height * 0.5 - 0.05 - 0.17 * pow(vnoise(vec2(a * 2.6 + 20.0, 3.0)), 2.0);
				mark = max(mark, stroke(p.y - run, 1.6 * k));
				mark = max(mark, 0.8 * step(0.10, normalize(NORMAL).x) * step(p.y, run) * hatch(vec2(a * radius, p.y), 0.75, 0.045, 1.5, 5.0, 2.0, b, k));
			}
		}
	}
	vec3 col = mix(paper.rgb, mix(tone, vec3(1.0), flash), mark);
	ALBEDO = mix(col, col * 0.30, dim);
	ALPHA = alpha * step(0.6, reveal) * step(max(burn, gone * 1.02), vnoise(at.xy * 11.0 + at.z * 9.0 + 9.0) * 0.98 + 0.01);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
