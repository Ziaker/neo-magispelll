// Oponente desenhado: cada linha de giz e uma fita que se abre ja na tela, em volta de pontos presos aos ossos. Assim ela
// nunca engorda nem afina quando a peca estica. Os pontos e os pesos vem do Blender, numa textura (scripts/ui/drawn_foe.gd).
// Quem inclui traz antes: shaped(lugar, numero) = o ponto que muda de forma; swell(numero) = a grossura do traco;
// stowed(ponto, numero) = a peca guardada, que nao aparece.
// Um ponto no lugar em que os ossos o deixam, ja com o tremor do giz.
vec3 dot_at(int i, float w) {
	vec4 rest = texelFetch(dots, ivec2(i, 0), 0);
	vec4 much = texelFetch(dots, ivec2(i, 1), 0);
	vec4 bone = texelFetch(dots, ivec2(i, 2), 0);
	vec4 more = texelFetch(dots, ivec2(i, 3), 0);
	vec4 at = vec4(more.z > 0.0 ? shaped(rest.xyz, more.z) : rest.xyz, 1.0);
	vec3 out_at = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		int b = int(bone[k] + 0.5) * 3;
		out_at += much[k] * vec3(dot(pose[b], at), dot(pose[b + 1], at), dot(pose[b + 2], at));
	}
	vec2 n = (rest.xy + rest.z * vec2(0.71, 1.37)) * 5.2 + more.y * vec2(1.7, 3.1) + w * vec2(5.3, 9.1);
	out_at.xy += (vec2(vnoise(n), vnoise(n + 57.3)) - 0.5) * more.x * 1.5;
	return out_at;
}

void vertex() {
	int i = int(UV.x + 0.5);
	float w = mod(boil(TIME), 3.0);
	vec4 rest = texelFetch(dots, ivec2(i, 0), 0);
	vec4 more = texelFetch(dots, ivec2(i, 3), 0);
	// CUSTOM0: folga do vazio, recuo, giz ou vazio.
	vec3 push = vec3(0.0, 0.0, -CUSTOM0.y);
	vec3 here = (MODELVIEW_MATRIX * vec4(dot_at(i, w) + push, 1.0)).xyz;
	if (UV.y != 0.0) {
		vec3 back = (MODELVIEW_MATRIX * vec4(dot_at(int(UV2.x + 0.5), w) + push, 1.0)).xyz;
		vec3 next = (MODELVIEW_MATRIX * vec4(dot_at(int(UV2.y + 0.5), w) + push, 1.0)).xyz;
		// Na tela, e nao no espaco: o que vem na direcao da camera tambem tem de ter largura.
		vec2 c = here.xy / -here.z;
		vec2 a = c - back.xy / -back.z;
		vec2 b = next.xy / -next.z - c;
		a = length(a) < 1e-6 ? b : a;
		b = length(b) < 1e-6 ? a : b;
		vec2 na = normalize(vec2(-a.y, a.x) + vec2(1e-9, 0.0));
		vec2 nb = normalize(vec2(-b.y, b.x) + vec2(1e-9, 0.0));
		vec2 n = na + nb;
		n = length(n) < 1e-3 ? na : normalize(n);
		float thick = rest.w * (1.0 + (vnoise((rest.xy + rest.z) * 3.6 + more.y * 2.3 + w * 7.7 + 41.0) - 0.5) * 0.55);
		thick *= swell(more.w);
		here.xy += n / max(dot(n, na), 0.72) * UV.y * (thick + CUSTOM0.x) * unit;
	}
	p = vec2(rest.x, -rest.y);
	drawn = CUSTOM0.z;
	POSITION = stowed(i, more.w) ? vec4(2.0, 2.0, 2.0, 1.0) : in_front(PROJECTION_MATRIX, vec4(here, 1.0), front);
}

void fragment() {
	if (vnoise(p * 5.0 + 11.0) * 0.22 + (p.y + 0.9) * 0.52 > reveal) {
		discard;
	}
	ALBEDO = mix(paper.rgb, mix(ink.rgb, vec3(1.0), flash), drawn);
}
