shader_type spatial;
// Maquete: massa de modelar com o desenho do jogo em cima (ou riscado dentro).
uniform sampler2D massa_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D massa_x : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_m : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 cor : source_color = vec3(.8);
uniform vec3 cor_la : source_color = vec3(.8);   // mesa: metade do oponente
uniform vec3 traco : source_color = vec3(.1);
uniform vec3 traco_la : source_color = vec3(.1);
uniform vec3 meia = vec3(.5);
uniform vec2 casa = vec2(0.0, 1.0);              // inicio e largura na folha da frente
uniform vec2 verso = vec2(0.0, 1.0);
uniform float com_face = 0.0;
uniform float mesa = 0.0;
uniform float relevo = .03;
uniform float escala = .27;
uniform float caroco = .03;
uniform float marca = 1.9;
uniform float semente = 0.0;
uniform vec3 longe : source_color = vec3(0.0);
uniform float some = 0.0;       // o chao se perde no fundo
uniform float cova = 0.0;
varying vec3 op; varying vec3 on;
float rn(vec2 p) { return textureLod(massa_x, p, 0.0).a - .5; }
vec2 uvde(vec3 p, out bool frente) {
	if (mesa > .5) { frente = true; return p.xz / meia.xz * .5 + .5; }
	frente = p.z > 0.0; vec2 u = p.xy / meia.xy * vec2(.5, -.5) + .5; if (!frente) u.x = 1.0 - u.x;
	u = clamp(u, vec2(.004), vec2(.996)); vec2 c = frente ? casa : verso; return vec2(c.x + u.x * c.y, u.y);
}
float lugar(vec2 p) { vec2 q = abs(vec2(p.x - clamp(round(p.x / 1.42), -1.0, 1.0) * 1.42, abs(p.y) - .94)) - vec2(.56, .76) + .1; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - .1; }
void vertex() {
	op = VERTEX; on = NORMAL; vec2 sd = vec2(semente * .137, semente * .271);
	vec3 w = vec3(rn(op.yz * .23 + sd), rn(op.zx * .23 + sd + .3), rn(op.xy * .23 + sd + .6)) + vec3(rn(op.yz * .7 + sd), rn(op.zx * .7 + sd), rn(op.xy * .7 + sd)) * .5;
	VERTEX += w * caroco * 2.0 * (mesa > .5 ? vec3(1.0, .25, 1.0) : vec3(1.0, 1.0, .3));
	if (com_face > .5 && abs(mesa > .5 ? NORMAL.y : NORMAL.z) > .7) { bool f; vec2 u = uvde(op, f); if (mesa < .5 || NORMAL.y > 0.0) VERTEX += NORMAL * textureLod(face_m, u, 1.0).r * relevo; }
	if (mesa > .5 && NORMAL.y > .7) VERTEX.y -= cova * smoothstep(.04, -.04, lugar(op.xz));
}
void fragment() {
	vec3 a = pow(abs(normalize(on)), vec3(5.0)); a /= a.x + a.y + a.z;
	vec2 sd = vec2(semente * .371, semente * .153); vec3 p = op * escala;
	vec3 tx = texture(massa_n, p.zy + sd).xyz, ty = texture(massa_n, p.xz + sd + .37).xyz, tz = texture(massa_n, p.xy + sd + .71).xyz;
	vec4 x = texture(massa_x, p.zy + sd) * a.x + texture(massa_x, p.xz + sd + .37) * a.y + texture(massa_x, p.xy + sd + .71) * a.z;
	float oco = tx.z * a.x + ty.z * a.y + tz.z * a.z;
	tx = (tx * 2.0 - 1.0) * marca; ty = (ty * 2.0 - 1.0) * marca; tz = (tz * 2.0 - 1.0) * marca;
	vec3 d = vec3(0.0, tx.y, tx.x) * a.x + vec3(ty.x, 0.0, -ty.y) * a.y + vec3(tz.x, tz.y, 0.0) * a.z;
	vec3 n = normalize(on); vec3 c = cor; vec3 t = traco; float ao = 1.0;
	if (mesa > .5) { float z = op.z + rn(op.xz * .11) * .05; float k = smoothstep(-.012, .012, z); c = mix(cor_la, cor, k); t = mix(traco_la, traco, k); 
		if (on.y > .5 && cova > 0.0) { float l = lugar(op.xz); ao *= mix(1.0, .74, smoothstep(.03, -.03, l)); } }
	if (com_face > .5 && abs(mesa > .5 ? on.y : on.z) > .5) {
		bool f; vec2 u = uvde(op, f); vec3 fn = texture(face_n, u).xyz; float g = texture(face_m, u).g;
		c = mix(c, t, g); ao *= fn.z; vec2 k = fn.xy * 2.0 - 1.0;
		d += (mesa > .5 ? vec3(k.x, 0.0, -k.y) : vec3(f ? k.x : -k.x, k.y, 0.0)) * 1.5;
	}
	n = normalize(n + d);
	c *= mix(.80, 1.18, x.r) * mix(.62, 1.12, oco); c = mix(c, c * .35 + vec3(.05, .035, .02), x.b * .4);
	ALBEDO = c * mix(.45, 1.0, ao); ROUGHNESS = mix(.58, .36, x.g);
	if (some > 0.0) { float k = smoothstep(6.0, 20.0, length(VERTEX) - 4.0); ALBEDO *= 1.0 - k; EMISSION = longe * k; }
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz); if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() {
	float l = dot(NORMAL, LIGHT); float w = clamp((l + .28) / 1.28, 0.0, 1.0);
	vec3 dentro = mix(vec3(1.0), normalize(ALBEDO + .05) * 1.5, smoothstep(.55, .0, l) * .55);
	DIFFUSE_LIGHT += w * w * ATTENUATION * LIGHT_COLOR * dentro * .33;
	vec3 h = normalize(LIGHT + VIEW); float e = mix(70.0, 22.0, ROUGHNESS);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), e) * step(0.0, l) * ATTENUATION * LIGHT_COLOR * mix(.085, .018, ROUGHNESS);
}
