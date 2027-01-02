shader_type spatial;
// Mesa riscada a giz. O desenho mora nas coordenadas do tampo (UV = x, z), entao acompanha a
// perspectiva e viaja com cada caco quando a mesa quebra.
//
// Duas malhas usam este material: a lisa (CUSTOM0.w = 0) e a quebrada, com um caco por celula:
// CUSTOM0 = centro x, centro z, sorteio, 1; UV2 = 0 na rachadura e 1 no centro, altura do triangulo.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

const int WIPES = 8;
const int WAVES = 3;

uniform vec4 ink_near : source_color = vec4(0.29, 0.56, 0.89, 1.0);
uniform vec4 ink_far : source_color = vec4(0.89, 0.29, 0.29, 1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 half_size = vec2(2.42, 3.55);
uniform float slot_x = 1.42;
uniform float row_z = 0.94;
uniform vec2 slot_half = vec2(0.60, 0.80);
uniform float focus = 1.0;         // menos que 1: a mesa recua para o golpe aparecer
uniform float mark[6];             // slots acesos: 3 do lado de ca, 3 do lado de la
uniform bool busy = false;         // ha onda, golpe ou slot aceso: so ai a hachura densa e calculada
uniform vec4 wipe_line[WIPES];     // giz apagado: x0, z0, x1, z1
uniform vec2 wipe_data[WIPES];     // largura e forca
uniform vec4 wave[WAVES];          // x, z, raio e altura
uniform float hit_time = 99.0;     // segundos desde o golpe
uniform float hit_power = 0.0;     // 0 a 1

varying vec2 tp;
varying vec3 shard;
varying float wall;
varying float heave;

float reach_of(float power) {
	return mix(0.95, 5.0, pow(power, 1.15));
}

vec3 spin(vec3 v, vec3 axis, float a) {
	return v * cos(a) + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - cos(a));
}

void vertex() {
	tp = UV;
	shard = vec3(UV2, CUSTOM0.w);
	wall = 1.0 - abs(NORMAL.y);
	heave = 0.0;
	for (int i = 0; i < WAVES; i++) {
		float d = (distance(UV, wave[i].xy) - wave[i].z) / 0.40;
		heave += wave[i].w * exp(-d * d);
	}
	VERTEX.y += heave;
	if (CUSTOM0.w > 0.5) {
		vec3 c = vec3(CUSTOM0.x, 0.0, CUSTOM0.y);
		float n1 = CUSTOM0.z;
		float n2 = fract(n1 * 17.31);
		float n3 = fract(n1 * 41.77);
		float r = length(c);
		float grip = pow(clamp(1.0 - r / reach_of(hit_power), 0.0, 1.0), 0.65);
		float t = max(hit_time - r * 0.026, 0.0);
		// Voo balistico do caco, com um quique curto ao voltar para o lugar.
		float air = mix(0.30, 1.05, hit_power) * mix(0.72, 1.08, n1);
		float s = min(t / air, 1.0);
		float s2 = clamp((t - air) / (air * 0.30), 0.0, 1.0);
		float up = 4.0 * s * (1.0 - s);
		float loose = smoothstep(0.05, 0.75, r);  // o caco debaixo da carta esmagada nao voa
		float high = mix(0.06, 2.9, pow(hit_power, 1.45)) * grip * mix(0.35, 1.0, n2) * loose;
		vec3 away = r > 0.01 ? c / r : vec3(0.0, 0.0, 1.0);
		vec3 axis = normalize(vec3(away.z, (n3 - 0.5) * 0.9, -away.x));
		float turn = up * grip * loose * mix(0.25, 2.5, hit_power) * mix(0.35, 1.15, n3);
		VERTEX = spin(VERTEX - c, axis, turn) + c;
		VERTEX += away * up * high * 0.30;
		VERTEX.y += (up + 0.14 * 4.0 * s2 * (1.0 - s2)) * high;
		// O miolo afunda debaixo da carta esmagada e volta no fim.
		float sink = smoothstep(0.0, 0.03, hit_time) * (1.0 - smoothstep(air * 0.75, air * 1.05, hit_time));
		VERTEX.y -= sink * mix(0.10, 0.75, hit_power) * (1.0 - smoothstep(0.0, mix(0.5, 1.1, hit_power), r));
	}
}

float dash(float v) {
	return step(fract(v), 0.62);
}

// Moldura, linha central e slots tracejados, vistos da metade da mesa em que o ponto esta.
float drawing(vec2 q, float k) {
	float ax = abs(q.x);
	float z = abs(q.y);
	float m = 0.0;
	m = max(m, stroke(ax - half_size.x + 0.05, 1.9 * k) * step(z, half_size.y));
	m = max(m, stroke(z - half_size.y + 0.05, 1.9 * k) * step(ax, half_size.x));
	m = max(m, stroke(z - 0.045, 1.7 * k) * step(ax, half_size.x));
	m = max(m, stroke(ax - half_size.x + 0.17, 1.1 * k) * step(z, half_size.y - 0.15) * step(0.14, z));
	m = max(m, stroke(z - half_size.y + 0.17, 1.1 * k) * step(ax, half_size.x - 0.15));
	vec2 c = vec2(q.x - clamp(round(q.x / slot_x), -1.0, 1.0) * slot_x, z - row_z);
	vec2 e = abs(c);
	m = max(m, stroke(e.x - slot_half.x, 1.8 * k) * step(e.y, slot_half.y) * dash(c.y / 0.23));
	m = max(m, stroke(e.y - slot_half.y, 1.8 * k) * step(e.x, slot_half.x) * dash(c.x / 0.23 + 0.2));
	return m;
}

void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec3 ink = tp.y < 0.0 ? ink_far.rgb : ink_near.rgb;

	// Hachura de fundo, mais densa perto das bordas. Os slots ficam vazios.
	vec2 rough = (vec2(vnoise(tp * 5.0 + b), vnoise(tp * 5.0 + 31.0 + b)) - 0.5) * 0.10;
	// O tremor entra antes da dobra entre os slots: depois dela a distancia saltaria no meio do vao.
	vec2 q = tp + rough;
	vec2 e = abs(vec2(q.x - clamp(round(q.x / slot_x), -1.0, 1.0) * slot_x, abs(q.y) - row_z)) - slot_half + 0.03;
	float inside = 1.0 - smoothstep(-0.02, 0.02, max(e.x, e.y));
	vec3 wide = hatch_pos(tp, 0.80, 0.105, 1.0, b);
	vec3 cross_ = hatch_pos(tp, -0.75, 0.125, 4.0, b);
	float shade = 0.0;
	if (inside < 1.0) {
		shade = hatch_ink(wide, 1.15, 17.0, 1.0, k);
		float rim = min(half_size.x - abs(tp.x), half_size.y - abs(tp.y));
		float edge = smoothstep(0.55, 0.25, rim + (vnoise(tp * 2.0) - 0.5) * 0.4);
		if (edge > 0.0)
			shade = max(shade, hatch_ink(cross_, 1.1, 17.0, 4.0, k) * edge);
	}
	shade *= 1.0 - inside;

	// Giz apagado pela passagem das cartas. Volta aos pedacos, como quem redesenha.
	float erased = 0.0;
	float ridge = 0.0;
	float smear = -1.0;   // o ruido da borda, lido uma vez so, e so se houver faixa
	for (int i = 0; i < WIPES; i++) {
		if (wipe_data[i].y > 0.0) {
			if (smear < 0.0) smear = vnoise(tp * 7.0 + b);
			vec2 a = wipe_line[i].xy;
			vec2 d = wipe_line[i].zw - a;
			float h = clamp(dot(tp - a, d) / max(dot(d, d), 1e-5), 0.0, 1.0);
			float w = distance(tp, a + d * h) + (smear - 0.5) * 0.15;
			erased = max(erased, wipe_data[i].y * (1.0 - smoothstep(wipe_data[i].x - 0.05, wipe_data[i].x + 0.05, w)));
			ridge = max(ridge, stroke(w - wipe_data[i].x, 2.3 * k) * smoothstep(0.45, 0.8, wipe_data[i].y));
		}
	}
	if (erased > 0.0) {
		float grain = vnoise(tp * 6.5 + 3.0) * 0.8 + 0.1;
		shade *= smoothstep(erased - 0.08, erased + 0.08, grain + step(erased, 0.001));
	}

	// Slot aceso.
	int slot = int(clamp(round(tp.x / slot_x), -1.0, 1.0)) + 1 + (tp.y < 0.0 ? 3 : 0);
	float lit = step(0.75, mark[slot]) * inside * (0.65 + 0.35 * sin(TIME * 7.0));
	float cross_hatch = 0.0;
	if (busy) {
		vec3 dense_a = hatch_pos(tp, 0.80, 0.085, 8.0, b);
		vec3 dense_b = hatch_pos(tp, -0.75, 0.085, 9.0, b);
		// So no slot aceso, na onda e no clarao do golpe, que some antes de 0,9 s.
		if (lit > 0.0 || heave > 0.00001 || (shard.z > 0.5 && hit_time < 0.9))
			cross_hatch = max(hatch_ink(dense_a, 1.7, 13.0, 8.0, k), hatch_ink(dense_b, 1.7, 13.0, 9.0, k));
	}

	// Dois tracos sobrepostos para cada linha do desenho.
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i) * 13.0;
		vec2 j = vec2(vnoise(tp * 2.7 + f + b * 1.7), vnoise(tp * 2.7 + f + 40.0 + b * 1.3)) - 0.5;
		line = max(line, drawing(tp + j * 0.060, k));
	}

	vec3 col = paper.rgb;
	col = mix(col, ink * 0.40 * focus, shade);
	col = mix(col, ink * 0.75, cross_hatch * lit);
	col = mix(col, mix(ink, vec3(1.0), 0.12) * mix(0.55, 1.0, focus), max(line, stroke(max(e.x, e.y), 2.6 * k) * mark[slot]));
	col = mix(col, mix(ink, vec3(1.0), 0.45), ridge);

	// Crista da onda: o giz fica denso e claro onde a mesa sobe.
	col = mix(col, mix(ink, vec3(1.0), 0.40), clamp(heave * 6.0, 0.0, 1.0) * max(cross_hatch, shade));

	// Golpe: as rachaduras correm do centro para fora e depois sao redesenhadas.
	if (shard.z > 0.5) {
		float r = length(tp);
		float reach = reach_of(hit_power);
		float near = clamp(1.0 - r / reach, 0.0, 1.0);
		float heal = mix(0.60, 1.50, hit_power);
		float shown = step(r, min(hit_time * 34.0, reach)) * step(hit_time, heal + vnoise(tp * 3.0) * 0.35);
		float gap = shard.x * shard.y + (vnoise(tp * 11.0) - 0.5) * 0.012;
		float crack = stroke(gap, mix(1.5, 5.5, hit_power * near) * k) * shown;
		float blast = clamp(exp(-hit_time * 13.0) * near * 1.8, 0.0, 1.0);
		col = mix(col, mix(ink, vec3(1.0), 0.55), crack);
		col = mix(col, mix(ink, vec3(1.0), 0.55), cross_hatch * blast);
	}
	// Laterais: os riscos do topo escorrem pela parede do caco.
	ALBEDO = mix(col, paper.rgb + ink * (0.10 + 0.45 * shade), wall * 0.85);
}
