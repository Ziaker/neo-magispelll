shader_type spatial;
// Face ou verso de uma carta. O atlas guarda o traco em R e a ordem em que ele e feito em G.
render_mode cull_back, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

const vec2 GRID = vec2(9.0, 7.0);

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform sampler2D digits : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float large = 0.0;    // 1 = em campo: o numero toma a carta
uniform float rank = 0.0;     // casas dele e do naipe no atlas de numeros
uniform float suit = 13.0;
uniform float peek = 0.0;     // 1 = numero no canto, para o leque fechado
uniform vec4 tint : source_color = vec4(0.0);  // cor do numero que o Spotlight mudou
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float reveal = 1.0;   // quanto da carta ja foi desenhado
uniform float burn = 0.0;     // 0 a 1: a carta se desfaz em giz
uniform float dim = 0.0;
uniform float glow = 0.0;     // carregada para o golpe
uniform float flash = 0.0;    // 1 a 0: rabiscada de branco por um instante
uniform float bend = 0.0;     // a carta enverga no voo
uniform float solid = 0.0;    // 1 = borda, sem desenho
uniform float rim = 1.0;      // brilho da borda
uniform float sunk = 0.0;     // 1 = cravada: o que passou para baixo da mesa some
uniform float front = 0.0;    // veja in_front
uniform float lift = 0.0;     // altura da onda da mesa debaixo dela

varying vec2 at;              // lugar na carta, de 0 a 1, o mesmo na frente, no verso e na borda
varying float slim;            // 1 = vista de lado; de frente, a borda seria um risco solto em volta dela
varying float high;           // altura acima da mesa

void vertex() {
	float y = VERTEX.y / 0.715;
	at = VERTEX.xy / vec2(1.0, 1.43) + 0.5;
	VERTEX.z += bend * (y * y - 0.33);
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	p.y += lift;
	high = p.y;
	slim = 1.0 - smoothstep(0.965, 0.99, abs(dot(normalize(MODEL_MATRIX[2].xyz), normalize(CAMERA_POSITION_WORLD - p.xyz))));
	POSITION = in_front(PROJECTION_MATRIX, VIEW_MATRIX * p, front);
}

float glyph(float id, vec2 p) {
	vec2 inside = step(vec2(0.0), p) * step(p, vec2(1.0));
	return texture(digits, (vec2(mod(id, 5.0), floor(id / 5.0 + 0.001)) + clamp(p, 0.01, 0.99)) / 5.0).r * inside.x * inside.y;
}

void fragment() {
	float b = boil(TIME);
	vec2 uv = UV + (vec2(vnoise(UV * 9.0 + b * 3.1), vnoise(UV * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	vec2 t = texture(atlas, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / GRID).rg;
	// Em campo e na mao da Besta: so a moldura, o numero no meio e o naipe pequeno embaixo. "peek" leva os
	// dois para o canto, que e o que aparece no leque fechado.
	float number = 0.0;
	float small = 0.0;
	if (large > 0.0) {
		vec2 rim_at = min(uv, 1.0 - uv) * vec2(1.0, 1.43);
		vec2 cell_size = vec2(0.62, 0.65) * mix(1.0, 0.60, peek);
		number = glyph(rank, (UV - mix(vec2(0.50, 0.446), vec2(0.21, 0.19), peek)) / cell_size + 0.5);
		small = glyph(suit, (UV - mix(vec2(0.50, 0.84), vec2(0.21, 0.42), peek)) / vec2(0.17, 0.178) + 0.5);
		t.r = mix(t.r, max(t.r * step(min(rim_at.x, rim_at.y), 0.069), max(number, small)), large);
		t.g = mix(t.g, uv.y * 0.9, step(0.1, max(number, small)));
	}
	float mark = smoothstep(0.30, 0.62, t.r) * step(t.g, reveal * 1.02);
	float side = solid * step(0.30, reveal) * slim;
	vec3 hot = mix(ink.rgb, vec3(1.0), 0.55 * glow);
	vec3 plain = rank > 18.5 ? ink.rgb * (rank < 19.5 ? 0.75 : 1.0) : mix(vec3(0.863, 0.800, 0.673), tint.rgb, tint.a);
	hot = mix(hot, plain, smoothstep(0.1, 0.3, number) * large);
	vec3 col = mix(paper.rgb, hot, max(mark, side * 0.75 * rim));
	// Quando a carta carrega, riscos nervosos avancam da borda para dentro, mais curtos no canto do
	// numero. No clarao eles tomam a carta inteira.
	if (glow > 0.0 || flash > 0.0) {
		float edge = min(min(UV.x, 1.0 - UV.x) * 0.7, min(UV.y, 1.0 - UV.y));
		float fast = floor(mod(TIME, 60.0) * 14.0);
		float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
		vec2 p = UV * vec2(1.0, 1.43);
		float lines = max(hatch(p, 0.80, 0.045, 2.4, 9.0, 3.0 + fast, fast, k), hatch(p, -0.70, 0.050, 2.2, 9.0, 7.0 + fast, fast, k));
		float reach = 0.19 * glow * mix(1.0, 0.40, step(UV.x, 0.46) * step(UV.y, 0.52));
		float on = max(step(edge + vnoise(UV * 9.0 + fast) * 0.09, reach), step(vnoise(UV * 7.0 + fast), flash));
		col = mix(col, mix(hot, vec3(1.0), 0.3 + 0.5 * flash), lines * on);
		col = mix(col, vec3(1.0), max(mark, side) * flash);
	}
	ALBEDO = mix(col, col * 0.30, dim);
	// O papel vem depois do traco, aos poucos: carta que ainda nao foi desenhada nao tapa nada.
	float body = step(vnoise(at * 6.0 + 3.0), smoothstep(0.30, 0.95, reveal) * 1.01);
	ALPHA = step(0.002, reveal) * max(body, step(0.5, max(mark, side)))
			* step(burn, vnoise(at * vec2(9.0, 13.0)) * 0.7 + vnoise(at * 31.0) * 0.3 + 0.001)
			* (1.0 - sunk * step(high, 0.0));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
