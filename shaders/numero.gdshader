shader_type spatial;
// O numero da Ilusao Arcana, no vidro do Espelho e no verso de uma carta oculta: uma carta em branco na cor de quem usa, com um numero do tamanho e no lugar que se quiser.
// Nas costas, so a estrela de quatro pontas do verso.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"

const vec2 GRID = vec2(9.0, 8.0);

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float number = 1.0;          // lugar do numero na folha de desenhos
uniform vec3 spot = vec3(0.5, 0.48, 2.4);  // centro do numero na carta e quantas vezes maior que o da carta
uniform float pale = 0.0;            // o numero quase branco
uniform float burn = 0.0;            // a folha se desfaz em giz; o numero e o ultimo a sair
uniform float empty = 0.0;           // 1 = sem papel, so o traco
uniform float line = 1.0;            // 0 = sem a borda e sem a estrela
uniform float front = 0.0;
uniform float bend = 0.0;            // enverga no voo
uniform float aura = 1.0;            // o vazio em volta do numero, com o papel desfeito

void vertex() {
	float y = VERTEX.y / 0.715;
	VERTEX.z += bend * (y * y - 0.33);
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

float number_at(vec2 uv) {
	vec2 home = vec2(mod(number, 13.0) > 8.5 ? 0.290 : 0.268, 0.184);
	vec2 p = home + (uv - spot.xy) / max(spot.z, 0.05);
	vec2 in_box = step(vec2(0.066, 0.048), p) * step(p, vec2(0.515, 0.315));
	vec2 cell = vec2(mod(number, 9.0), floor(number / 9.0));
	return textureLod(atlas, (cell + clamp(p, vec2(0.0), vec2(1.0))) / GRID, 0.0).r * in_box.x * in_box.y;
}

void fragment() {
	float b = boil(TIME);
	vec2 at = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y);
	vec2 shake = (vec2(vnoise(at * 9.0 + b * 3.1), vnoise(at * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	vec2 uv = at + shake;
	vec2 far = min(uv, 1.0 - uv) * vec2(1.0, 1.43);
	float edge = min(far.x, far.y) + (vnoise(at * 13.0 + b) - 0.5) * 0.010;
	float mark = max(1.0 - smoothstep(0.013, 0.020, abs(edge - 0.028)), 1.0 - smoothstep(0.006, 0.012, abs(edge - 0.082)));  // linha dupla
	float digit = 0.0;
	float halo = 0.0;                // com o papel desfeito, o vazio em volta separa o numero do desenho da carta
	if (FRONT_FACING) {
		digit = smoothstep(0.32, 0.60, number_at(uv));
		if (burn > 0.0 && aura > 0.02)
			for (int i = 0; i < 8; i++)
				halo = max(halo, number_at(uv + vec2(cos(float(i) * 0.785), sin(float(i) * 0.785) * 0.7) * 0.05 * aura));
	} else {
		vec2 q = pow(abs(uv - 0.5) / vec2(0.33, 0.31), vec2(0.62));
		mark = max(mark, 1.0 - smoothstep(0.045, 0.075, abs(q.x + q.y - 1.0)));
	}
	float gone = vnoise(at * vec2(9.0, 13.0)) * 0.7 + vnoise(at * 31.0) * 0.3 + 0.001;
	mark *= line * step(burn * 1.12, gone);  // onde o papel ja saiu nao sobra pedaco da borda
	ALBEDO = mix(mix(paper.rgb, ink.rgb, mark), mix(ink.rgb, vec3(1.0), 0.88 * pale), digit);
	float stays = step((burn - 0.92) * 12.5, gone);  // o numero e o ultimo a sair, e de uma vez
	ALPHA = max(max(1.0 - empty, step(0.5, mark)) * step(burn * 1.12, gone), step(0.5, max(digit, smoothstep(0.32, 0.60, halo))) * stays);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
