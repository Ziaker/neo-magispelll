shader_type spatial;
// O campo riscado a giz: moldura, hachura leve e casas tracejadas. O desenho mora nas coordenadas do tampo
// (UV = x, z), entao acompanha a perspectiva e viaja com cada caco quando a mesa quebra.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

const int WIPES = 8;
const int WAVES = 3;
const int ZONES = 10;              // 0-2 suas, 3-5 da Besta, 6 seu Monstro, 7 o dela, 8 baralho, 9 Cemiterio

uniform vec4 ink_near : source_color = vec4(0.29, 0.56, 0.89, 1.0);
uniform vec4 ink_far : source_color = vec4(0.89, 0.29, 0.29, 1.0);
uniform vec4 ink_mid : source_color = vec4(0.94, 0.90, 0.84, 1.0);   // o que nao e de ninguem
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec4 zone[ZONES];          // centro x e z, metade da largura e da altura
uniform float mark[ZONES];         // 1 = casa acesa; menos que 0.75 so contorna
uniform float focus = 1.0;         // menos que 1: a mesa recua para o golpe aparecer
uniform bool busy = false;         // ha onda, golpe ou slot aceso: so ai a hachura densa e calculada
uniform vec4 wipe_line[WIPES];     // giz apagado: x0, z0, x1, z1
uniform vec2 wipe_data[WIPES];     // largura e forca
uniform vec4 wave[WAVES];          // x, z, raio e altura
uniform float hit_time = 99.0;     // segundos desde o golpe
uniform float hit_power = 0.0;     // 0 a 1

uniform sampler2D digits : filter_linear_mipmap, repeat_disable;
uniform vec4 good : source_color;
uniform vec4 bad : source_color;
uniform vec2 field;                // metade dos dois campos juntos: baralho e Cemiterio ficam fora
uniform float vao = 0.77;          // do meio ate o comeco de cada campo
uniform float empty[ZONES];        // 1 = casa sem carta
uniform vec4 reel[3];              // roleta: lugar em x, numero que passa, o quanto ja parou e se existe
uniform bool reel_good[3];         // vale o triplo, ou vale 1

const vec2 CHIP = vec2(0.49, 0.25);

varying vec2 tp;
varying vec3 shard;
varying float wall;
varying float heave;

// Distancia ate a borda da casa: negativa dentro.
float zone_edge(vec2 p, int i) {
	vec2 e = abs(p - zone[i].xy) - zone[i].zw;
	return length(max(e, vec2(0.0))) + min(max(e.x, e.y), 0.0);
}

int nearest_zone(vec2 p) {
	int best = 0;
	float d = 1e6;
	for (int i = 0; i < ZONES; i++) {
		float e = zone_edge(p, i);
		if (e < d) {
			d = e;
			best = i;
		}
	}
	return best;
}

vec3 zone_ink(int i) {
	return i > 7 ? ink_mid.rgb : (i < 3 || i == 6) ? ink_near.rgb : ink_far.rgb;
}

float dash(float v) {
	return step(fract(v), 0.62);
}

// Tremor da mao de quem desenha: some isto ao ponto antes de tracar, com um "f" diferente por passada.
vec2 wobble(vec2 p, float f, float b) {
	return (vec2(vnoise(p * 2.7 + f + b * 1.7), vnoise(p * 2.7 + f + 40.0 + b * 1.3)) - 0.5) * 0.060;
}

// Uma casa do atlas de numeros. "at" vai de 0 a 1 dentro dela.
float glyph(float id, vec2 at, float lod) {
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	vec2 uv = (vec2(mod(id, 5.0), floor(id / 5.0 + 0.001)) + clamp(at, 0.01, 0.99)) / 5.0;
	return smoothstep(0.30, 0.62, textureLod(digits, uv, lod).r) * inside.x * inside.y;
}

// Distancia ate a borda do campo de cada um: negativa dentro.
float field_edge(vec2 p) {
	return max(abs(p.x) - field.x, abs(abs(p.y) - (vao + field.y) * 0.5) - (field.y - vao) * 0.5);
}

// Casa vazia, tracejada.
float dashes(vec2 q, float k) {
	int i = nearest_zone(q);
	vec2 c = q - zone[i].xy;
	vec2 e = abs(c) - zone[i].zw;
	return stroke(zone_edge(q, i), 1.5 * k) * dash((e.x > e.y ? c.y : c.x) / 0.20 + 0.2) * empty[i] * 0.7;
}

// Dois campos simples, um de cada jogador, e a roleta do Spotlight no vao entre eles.
vec3 draw_board(vec2 p, float kept, float k, float b) {
	vec3 ink = abs(p.x) > field.x ? ink_mid.rgb * 0.75 : p.y < 0.0 ? ink_far.rgb : ink_near.rgb;
	float shade = hatch(p, 0.80, 0.30, 0.8, 14.0, 1.0, b, k) * kept * step(field_edge(p), -0.06);
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p + wobble(p, float(i) * 13.0, b);
		line = max(line, max(stroke(field_edge(q) + 0.05, 1.9 * k), dashes(q, k)));
	}
	vec3 col = mix(paper.rgb, ink * 0.075 * focus, shade);
	col = mix(col, ink * mix(0.55, 1.0, focus), line);

	vec2 shake = wobble(p, 5.0, b) * 0.5;
	float lod = log2(max(fwidth(p.y) * 288.0 / 0.50, 1.0)) * 0.7;
	for (int i = 0; i < 3; i++) {
		vec2 c = p - vec2(reel[i].x, 0.0);
		vec2 e = abs(c + shake) - CHIP;
		float edge = length(max(e, vec2(0.0))) + min(max(e.x, e.y), 0.0);
		float rest = clamp(reel[i].z, 0.0, 1.0);
		vec3 worth = mix(ink_mid.rgb, reel_good[i] ? good.rgb : bad.rgb, rest);
		// Girando, os numeros passam pela janela; parado, ele abre lugar para o quanto vale.
		vec2 at = (c + vec2(0.19 * rest, 0.0)) / vec2(0.35, 0.52) + 0.5;
		float pos = reel[i].y + (at.y - 0.5) * 0.80;
		float n = rest > 0.0 ? reel[i].y : floor(pos + 0.5);
		float number = glyph(mod(floor(n + 0.5), 9.0) + 1.0, vec2(at.x, (pos - n) / 0.80 + 0.5), lod);
		float tag = glyph(reel_good[i] ? 17.0 : 18.0, (c - vec2(0.19, 0.0)) / vec2(0.35, 0.52) + 0.5, lod) * step(0.9, rest);
		vec3 body = mix(paper.rgb, worth, max(number, tag));
		col = mix(col, body, reel[i].w * (1.0 - smoothstep(-0.01, 0.01, edge)));
		col = mix(col, worth, reel[i].w * stroke(edge, 2.2 * k));
	}
	return col;
}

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

void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	// Giz apagado pela passagem das cartas. Volta aos pedacos, como quem redesenha.
	float erased = 0.0;
	float ridge = 0.0;
	for (int i = 0; i < WIPES; i++) {
		if (wipe_data[i].y > 0.0) {
			vec2 a = wipe_line[i].xy;
			vec2 d = wipe_line[i].zw - a;
			float h = clamp(dot(tp - a, d) / max(dot(d, d), 1e-5), 0.0, 1.0);
			float w = distance(tp, a + d * h) + (vnoise(tp * 7.0 + b) - 0.5) * 0.15;
			erased = max(erased, wipe_data[i].y * (1.0 - smoothstep(wipe_data[i].x - 0.05, wipe_data[i].x + 0.05, w)));
			ridge = max(ridge, stroke(w - wipe_data[i].x, 2.3 * k) * smoothstep(0.45, 0.8, wipe_data[i].y));
		}
	}
	float grain = vnoise(tp * 6.5 + 3.0) * 0.8 + 0.1;
	float kept = smoothstep(erased - 0.08, erased + 0.08, grain + step(erased, 0.001));
	float cross_hatch = 0.0;
	if (busy) {
		cross_hatch = max(hatch(tp, 0.80, 0.085, 1.7, 13.0, 8.0, b, k), hatch(tp, -0.75, 0.085, 1.7, 13.0, 9.0, b, k));
	}
	vec3 ink = tp.y < 0.0 ? ink_far.rgb : ink_near.rgb;
	vec3 col = draw_board(tp, kept, k, b);

	// Casa acesa: hachura densa que pulsa e contorno forte.
	int here = nearest_zone(tp);
	float edge = zone_edge(tp + wobble(tp, 5.0, b), here);
	float lit = step(0.75, mark[here]) * (1.0 - smoothstep(-0.02, 0.02, edge)) * (0.65 + 0.35 * sin(TIME * 7.0));
	col = mix(col, zone_ink(here) * 0.75, cross_hatch * lit);
	col = mix(col, mix(zone_ink(here), vec3(1.0), 0.25), stroke(edge, 2.8 * k) * min(mark[here], 1.0));
	col = mix(col, mix(ink, vec3(1.0), 0.45), ridge);

	// Crista da onda: o giz fica denso e claro onde a mesa sobe.
	col = mix(col, mix(ink, vec3(1.0), 0.40), clamp(heave * 6.0, 0.0, 1.0) * cross_hatch);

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
	// O baralho e o Cemiterio nao tem laje: so o lugar deles.
	ALBEDO = mix(col, abs(tp.x) > field.x + 0.01 ? paper.rgb : paper.rgb + ink * (0.10 + 0.45 * hatch(tp, 0.80, 0.105, 1.15, 17.0, 1.0, b, k)), wall * 0.85);
}
