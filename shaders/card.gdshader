shader_type spatial;
// Face ou verso de uma carta. O atlas guarda o traco em R e a ordem em que ele e feito em G.
render_mode cull_back, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec2 GRID = vec2(9.0, 8.0);   // casas da folha: outra, para uma carta com folha propria

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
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

// O As que copiou um valor: base = lugar dele na folha (-1 = carta comum), to_rank = o numero copiado
// (1 = 2 ... 9 = 10) e copy = quanto do numero e do A pequeno ja tomou o lugar do A.
uniform vec4 prey = vec4(0.0);      // carta alvo: contorno firme na cor de quem lanca (a = ligado)
uniform vec4 cut_a = vec4(0.0);     // corte: normal, distancia ao centro e se esta ligado
uniform vec4 shot = vec4(0.0);      // furo de bala: centro e raio (z), que cresce ate comer a carta
uniform vec4 cuts[4];               // caco: os cortes, no mesmo formato, que o separam dos outros quatro
uniform float pale = 0.0;            // o numero fica quase branco
uniform float base = -1.0;
uniform float to_rank = 0.0;
uniform float copy = 1.0;
uniform float blank = 0.0;           // o desenho some e fica so a moldura

varying vec2 at;              // lugar na carta, de 0 a 1, o mesmo na frente, no verso e na borda
varying float high;           // altura acima da mesa

void vertex() {
	float y = VERTEX.y / 0.715;
	at = VERTEX.xy / vec2(1.0, 1.43) + 0.5;
	VERTEX.z += bend * (y * y - 0.33);
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	p.y += lift;
	high = p.y;
	POSITION = in_front(PROJECTION_MATRIX, VIEW_MATRIX * p, front);
}

float sheet(float index, vec2 uv, vec2 dx, vec2 dy) {
	return textureGrad(atlas, (vec2(mod(index, 9.0), floor(index / 9.0)) + uv) / GRID, dx, dy).r;
}

float copied(vec2 uv, float mark, vec2 dx, vec2 dy) {
	float on = step(vnoise(uv * vec2(40.0, 30.0)), copy * 1.01);
	if (uv.x > 0.055 && uv.x < 0.515 && uv.y > 0.045 && uv.y < 0.315)
		mark = mix(mark, sheet(base + to_rank, uv, dx, dy), on);
	vec2 s = (uv - vec2(0.055, 0.585)) / vec2(0.22, 0.131);
	if (s.x > 0.0 && s.x < 1.0 && s.y > 0.0 && s.y < 1.0)
		mark = max(mark, sheet(base, vec2(0.06 + s.x * 0.44, 0.045 + s.y * 0.27), dx * 2.0, dy * 2.0) * on);
	return mark;
}

void fragment() {
	float b = boil(TIME);
	vec2 uv = UV + (vec2(vnoise(UV * 9.0 + b * 3.1), vnoise(UV * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	vec2 t = texture(atlas, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / GRID).rg;
	vec2 dx = dFdx(UV) / GRID;
	vec2 dy = dFdy(UV) / GRID;
	if (base >= 0.0)
		t.r = copied(uv, t.r, dx, dy);
	float mark = smoothstep(0.30, 0.62, t.r) * step(t.g, reveal * 1.02);
	if (blank > 0.0)
		mark *= 1.0 - step(0.075, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y) * 1.43)) * step(vnoise(UV * vec2(9.0, 13.0)), blank * 1.01);
	float side = solid * step(0.30, reveal);
	vec3 hot = mix(ink.rgb, vec3(1.0), 0.55 * glow);
	if (pale > 0.0 && UV.x > 0.068 && UV.x < 0.515 && UV.y > 0.045 && UV.y < 0.315)
		hot = mix(hot, vec3(1.0), 0.88 * pale);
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
	if (prey.a > 0.0) {
		vec2 far = min(UV, 1.0 - UV) * vec2(1.0, 1.43);
		float line = step(min(far.x, far.y) + (vnoise(UV * 11.0 + b * 2.7) - 0.5) * 0.022, 0.052);
		col = mix(col, prey.rgb, max(line, solid) * prey.a);
	}
	vec2 place = (at - 0.5) * vec2(1.0, 1.43);
	float torn = 0.0;
	if (cut_a.w > 0.0 || shot.z > 0.0 || cuts[0].w > 0.0 || cuts[1].w > 0.0 || cuts[2].w > 0.0 || cuts[3].w > 0.0)
		torn = (vnoise(at * 24.0) - 0.5) * 0.03;
	float whole = 1.0;
	if (cut_a.w > 0.0) {
		float d = dot(place, cut_a.xy) - cut_a.z + torn;
		whole *= step(0.0, d);
		col = mix(col, vec3(1.0), step(d, 0.022));
	}
	for (int i = 0; i < 4; i++) {
		if (cuts[i].w > 0.0) {
			float d = dot(place, cuts[i].xy) - cuts[i].z + torn;
			whole *= step(0.0, d);
			col = mix(col, mix(ink.rgb, vec3(1.0), 0.6), step(d, 0.024));
		}
	}
	if (shot.z > 0.0) {
		vec2 off = place - shot.xy;
		float ang = atan(off.y, off.x);
		float d = length(off) - shot.z * (1.0 + 0.16 * sin(ang * 5.0 + 1.0) + 0.09 * sin(ang * 11.0)) + torn;
		whole *= step(0.0, d);
		col = mix(col, mix(ink.rgb, vec3(1.0), 0.75), step(d, 0.034));
	}
	ALBEDO = mix(col, col * 0.30, dim);
	// O papel vem depois do traco, aos poucos: carta que ainda nao foi desenhada nao tapa nada.
	// Carta inteira (reveal 1, burn 0) nao le o ruido: o resultado seria sempre 1.
	float body = 1.0;
	if (reveal < 0.95)
		body = step(vnoise(at * 6.0 + 3.0), smoothstep(0.30, 0.95, reveal) * 1.01);
	float left = 1.0;
	if (burn > 0.0)
		left = step(burn, vnoise(at * vec2(9.0, 13.0)) * 0.7 + vnoise(at * 31.0) * 0.3 + 0.001);
	ALPHA = step(0.002, reveal) * max(body, step(0.5, max(mark, side)))
			* left
			* (1.0 - sunk * step(high, 0.0)) * whole;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
