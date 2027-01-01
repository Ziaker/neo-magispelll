shader_type spatial;
// Massa de modelar: uma peca arredondada com relevo proprio, digitais, pigmento mal misturado e luz macia.
render_mode cull_back, diffuse_lambert;
uniform sampler2D massa_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D massa_x : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_c : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D verso_c : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 cor : source_color = vec3(0.8);
uniform vec3 cor2 : source_color = vec3(0.0);  // segunda cor: mesa dividida ou veios da bola
uniform vec3 meia = vec3(0.5);       // meia medida da peca
uniform vec4 casa = vec4(0.0);       // recorte na folha: x, y, largura, altura (0 = sem relevo)
uniform vec4 casa_v = vec4(0.0);     // verso
uniform float relevo = 0.035;
uniform float escala = 0.30;         // quantas digitais por metro
uniform float marca = 1.9;          // profundidade das digitais
uniform float fosco = 0.0;
uniform float caroco = 0.02;         // quanto a forma foge do reto
uniform float semente = 0.0;
uniform float pose = 0.0;            // muda quando alguem mexe na peca
uniform float bola = 0.0;            // 0 = carta, 1 = bolinha
uniform float raio = 0.3;
uniform float divide = 0.0;          // 1 = metade de cada cor, pelo z
uniform float cova = 0.0;            // 1 = os seis lugares afundados no campo
uniform vec3 tinge = vec3(1.0);       // vida perdida: a massa seca e perde a cor
uniform float amassa = 0.0;          // rugas de carta esmagada
varying vec3 op; varying vec3 on; varying vec3 ot; varying float face;

float rn(vec2 p) { return textureLod(massa_x, p, 0.0).a - 0.5; }
float lugar(vec2 p, float s) {       // distancia ate a borda do lugar mais perto
	vec2 c = vec2(p.x - clamp(round(p.x / 1.42), -1.0, 1.0) * 1.42, abs(p.y) - 0.94);
	c += vec2(rn(p * .9 + s), rn(p * .9 + s + .4)) * .09;
	vec2 q = abs(c) - vec2(0.60, 0.80) + 0.16;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.16;
}
float fundo(vec2 p) { float d = lugar(p, 0.0); return -0.085 * smoothstep(0.05, -0.05, d) + 0.065 * exp(-(d - 0.055) * (d - 0.055) / 0.0016); }

void vertex() {
	op = VERTEX; on = NORMAL;
	vec3 n = NORMAL;
	vec2 sd = vec2(semente * .137 + pose * .311, semente * .271 + pose * .173);
	vec3 w = vec3(rn(op.yz * .23 + sd), rn(op.zx * .23 + sd + .3), rn(op.xy * .23 + sd + .6)) + vec3(rn(op.yz * .7 + sd), rn(op.zx * .7 + sd), rn(op.xy * .7 + sd)) * .5;
	vec3 v = VERTEX + w * caroco * 2.0;
	face = 0.0;
	if (casa.z > 0.0 && abs(n.z) > 0.7) {
		vec2 uv = op.xy / meia.xy * vec2(.5, -.5) + .5;
		vec4 c = n.z > 0.0 ? casa : casa_v;
		if (n.z < 0.0) uv.x = 1.0 - uv.x;
		if (c.z > 0.0) v += n * textureLod(face_c, c.xy + uv * c.zw, 1.0).a * relevo * (1.0 - bola);
	}
	if (cova > 0.5 && n.y > 0.7) {
		v.y += fundo(op.xz);
		float e = .02; 
		n = normalize(vec3(fundo(op.xz - vec2(e, 0)) - fundo(op.xz + vec2(e, 0)), 2.0 * e, fundo(op.xz - vec2(0, e)) - fundo(op.xz + vec2(0, e))));
	}
	v.z += amassa * (rn(op.xy * .55 + sd) * .55 + sin(op.y * 7.0 + op.x * 3.0 + semente) * .05);
	if (bola > 0.0) {
		vec3 s = normalize(op / meia + vec3(1e-4));
		vec3 b = s * raio * (1.0 + w.x * .35 * bola);
		v = mix(v, b, bola); n = normalize(mix(n, s, smoothstep(0.0, .8, bola)));
	}
	VERTEX = v; NORMAL = n; on = n;
	ot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(1.0);
	vec3 a = pow(abs(normalize(on)), vec3(5.0)); a /= a.x + a.y + a.z;
	vec2 sd = vec2(semente * .371 + pose * .237, semente * .153 + pose * .419);
	vec3 p = op * escala;
	vec3 tx = texture(massa_n, p.zy + sd).xyz, ty = texture(massa_n, p.xz + sd + .37).xyz, tz = texture(massa_n, p.xy + sd + .71).xyz;
	vec4 x = texture(massa_x, p.zy + sd) * a.x + texture(massa_x, p.xz + sd + .37) * a.y + texture(massa_x, p.xy + sd + .71) * a.z;
	float oco = tx.z * a.x + ty.z * a.y + tz.z * a.z;
	tx = tx * 2.0 - 1.0; ty = ty * 2.0 - 1.0; tz = tz * 2.0 - 1.0;
	vec3 n = normalize(on);
	tx.xy *= marca; ty.xy *= marca; tz.xy *= marca;
	vec3 d = vec3(0.0, tx.y, tx.x) * a.x + vec3(ty.x, 0.0, ty.y) * a.y + vec3(tz.x, tz.y, 0.0) * a.z;
	vec3 tinta = cor; float ao = 1.0;
	if (divide > 0.5) {
		float z = op.z + (texture(massa_x, op.xz * .11).a - .5) * .10;
		tinta = mix(cor2, cor, smoothstep(-.012, .012, z));
		ao *= 1.0 - .45 * exp(-abs(z) / .02);
		n = normalize(n + vec3(0, 0, sign(z)) * .5 * exp(-abs(z) / .025));
	} 
	if (casa.z > 0.0 && abs(NORMAL.z) >= 0.0 && abs(op.z) > meia.z * .8) {
		bool frente = op.z > 0.0;
		vec4 c = frente ? casa : casa_v;
		if (c.z > 0.0) {
			vec2 uv = clamp(op.xy / meia.xy * vec2(.5, -.5) + .5, vec2(.004), vec2(.996));
			if (!frente) uv.x = 1.0 - uv.x;
			vec2 q = c.xy + uv * c.zw;
			vec4 f = texture(face_c, q); vec3 fn = texture(face_n, q).xyz;
			vec3 fc = pow(f.rgb, vec3(2.2)); 
			float dono = smoothstep(.62, .95, min(fc.r, min(fc.g, fc.b)));
			float some = 1.0 - smoothstep(.15, .7, bola);
			tinta = mix(tinta, mix(fc * vec3(.84, .74, .60), cor, dono), some);
			ao *= mix(1.0, fn.z, some);
			vec2 k = (fn.xy * 2.0 - 1.0) * some;
			d += vec3(frente ? k.x : -k.x, k.y, 0.0) * 1.7;
		}
	}
	if (bola > 0.0 && cor2 != vec3(0.0)) tinta = mix(tinta, mix(cor, cor2, smoothstep(.42, .58, texture(massa_x, op.xy / meia.xy * .16 + op.z + sd).r)), smoothstep(.3, .9, bola));
	n = normalize(n + d * 1.0);
	if (tinge != vec3(1.0)) tinta = vec3(dot(tinta, vec3(.4, .4, .2))) * .9 + tinta * .12;
	tinta *= mix(.80, 1.18, x.r);                                   // pigmento mal misturado
	tinta = mix(tinta, tinta * .35 + vec3(.05, .035, .02), x.b * .5);   // cisco
	tinta *= mix(.62, 1.12, oco);                                    // sujeira no fundo dos sulcos
	if (cova > 0.5 && on.y > .5) { float l = lugar(op.xz, 0.0); ALBEDO *= mix(1.0, .55, smoothstep(.02, -.03, l)); ao *= mix(1.0, .72, smoothstep(.02, -.02, l)); ao *= 1.0 - .4 * exp(-(l + .01) * (l + .01) / .0009); }
	ALBEDO *= tinta * mix(.55, 1.0, ao);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(.58, .36, x.g); SPECULAR = .42 * (1.0 - fosco);
}

void light() {
	float l = dot(NORMAL, LIGHT);
	float w = clamp((l + .28) / 1.28, 0.0, 1.0);
	// a luz entra um pouco na massa: a virada da sombra fica mais viva que o resto
	vec3 dentro = mix(vec3(1.0), normalize(ALBEDO + .05) * 1.5, smoothstep(.55, .0, l) * .55);
	DIFFUSE_LIGHT += w * w * ATTENUATION * LIGHT_COLOR * dentro * .33;
	vec3 h = normalize(LIGHT + VIEW); float e = mix(70.0, 22.0, ROUGHNESS);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), e) * step(0.0, l) * ATTENUATION * LIGHT_COLOR * (1.0 - fosco) * mix(.085, .018, ROUGHNESS);
}
