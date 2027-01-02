// Giz: ruido, traco de espessura constante na tela e hachura presa a superficie.
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

global uniform sampler2D chalk_noise : filter_linear, repeat_enable;

// Uma leitura de textura no lugar de quatro sorteios: o celular agradece.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(chalk_noise, (i + f + 0.5) / 256.0, 0.0).r;
}

// Mesmo lugar na tela, mas com a profundidade de quem esta "front" metros mais perto da camera.
// E o que mantem a carta por cima da onda da mesa, dos cacos e dos rastros.
vec4 in_front(mat4 projection, vec4 view, float front) {
	vec4 clip = projection * view;
	if (front > 0.0 && view.z < -0.5) {
		// Quem passa por cima de tudo (99) ganha ate da sua mao, por mais que ja tenha se afastado.
		float far = -view.z;
		vec4 near = projection * vec4(view.xyz * max(far - front, (front > 50.0 ? 0.42 - (front - 99.0) * 0.04 : 0.45) + far * 0.01) / far, 1.0);
		clip.z = near.z / near.w * clip.w;
	}
	return clip;
}

// O desenho e refeito 7 vezes por segundo.
float boil(float t) {
	return floor(mod(t, 60.0) * 7.0);
}

// Cobertura de um traco. d = distancia com sinal ate a linha; px = meia espessura em pixels.
float stroke(float d, float px) {
	return 1.0 - smoothstep(px - 0.9, px + 0.9, abs(d) / max(fwidth(d), 1e-6));
}

// Riscos paralelos em coordenadas da superficie. A espessura e constante na tela, e os riscos
// impares somem aos poucos quando a distancia os deixaria a menos de "room" pixels.
// k = largura da tela / 1080.
// Em duas partes, para pular o risco onde ele nao aparece: a primeira (o lugar e, em z, quanto ele muda de um ponto da tela ao
// outro) tem derivada, e por isso roda sempre; a segunda pode ficar dentro de um if.
vec3 hatch_pos(vec2 p, float angle, float gap, float seed, float b) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = vec2(c * p.x + s * p.y, c * p.y - s * p.x) / gap;
	q.y += (vnoise(q * vec2(0.09, 0.13) + seed * 7.1) - 0.5) * 1.5;
	q.y += (vnoise(q * vec2(0.30, 0.20) + b * 3.1) - 0.5) * 0.16;
	return vec3(q, max(fwidth(q.y), 1e-6));
}

float hatch_ink(vec3 q, float px, float room, float seed, float k) {
	float du = q.z;
	float lod = max(log2(du * room * k), 0.0);
	float z = exp2(floor(lod));
	float row = floor(q.y / z + 0.5);
	float id = row * z;
	float thin = 1.0 - smoothstep(0.25, 1.0, fract(lod)) * mod(row, 2.0);
	// Cada risco tem comeco e fim, afinando nas pontas.
	float ends = smoothstep(0.24, 0.46, vnoise(vec2(q.x * 0.13 + id * 5.3, id * 1.9 + seed * 3.0))) * thin;
	float w = px * k * (0.65 + 0.75 * vnoise(vec2(q.x * 0.24, id * 3.7 + seed))) * ends;
	return (1.0 - smoothstep(w - 0.9, w + 0.9, abs(q.y - id) / du)) * smoothstep(0.0, 0.3, ends);
}

float hatch(vec2 p, float angle, float gap, float px, float room, float seed, float b, float k) {
	return hatch_ink(hatch_pos(p, angle, gap, seed, b), px, room, seed, k);
}
