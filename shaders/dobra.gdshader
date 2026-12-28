shader_type spatial;
// Uma carta que se dobra ou se amassa: o desenho da frente e o do verso na mesma folha, as facetas em tres tons e os vincos a giz.
// COLOR.rgb = distancia a cada lado do triangulo (1 em todos os cantos = lado sem vinco). CUSTOM0 = o lugar do ponto na bolinha e o atraso dele.
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

const vec2 GRID = vec2(9.0, 8.0);

uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform vec2 back = vec2(0.0);
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float crush = 0.0;      // 0 = carta lisa, 1 = bolinha
uniform float crease = 1.0;     // forca dos vincos e das facetas
uniform float front = 0.0;
uniform float glow = 0.0;
uniform float flash = 0.0;

varying float fold;
varying vec3 seen;

void vertex() {
	float k = 0.0;
	if (crush > 0.0) {
		k = clamp(crush * 1.45 - 0.45 * CUSTOM0.w, 0.0, 1.0);
		vec3 rough = vec3(CUSTOM0.w - 0.5, fract(CUSTOM0.w * 7.3) - 0.5, (fract(CUSTOM0.w * 3.7) - 0.5) * 3.0);
		VERTEX = mix(VERTEX, CUSTOM0.xyz, k * k * (3.0 - 2.0 * k)) + rough * 0.17 * sin(PI * min(k * 1.1, 1.0));
	}
	fold = clamp(max(k * 5.0, crush * 2.0), 0.0, 1.0);
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen = p.xyz;
	POSITION = in_front(PROJECTION_MATRIX, p, front);
}

void fragment() {
	float b = boil(TIME);
	vec2 at = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y);
	vec2 uv = at + (vec2(vnoise(at * 9.0 + b * 3.1), vnoise(at * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	vec2 dx = dFdx(at) / GRID;
	vec2 dy = dFdy(at) / GRID;
	float mark = smoothstep(0.30, 0.62, textureGrad(atlas, ((FRONT_FACING ? cell : back) + clamp(uv, vec2(0.004), vec2(0.996))) / GRID, dx, dy).r);
	float on = crease * max(fold, COLOR.a < 0.5 ? 1.0 : 0.0);
	vec3 n = normalize(cross(dFdx(seen), dFdy(seen)));
	n *= sign(n.z + 0.00001);
	float light = clamp(dot(n, normalize(vec3(-0.55, 0.62, 0.56))), 0.0, 1.0);
	float tone = (step(0.42, light) + step(0.70, light) + step(0.90, light)) / 3.0;
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	vec3 col = mix(paper.rgb, ink.rgb, (0.10 + 0.40 * tone) * on);
	col = mix(col, mix(ink.rgb, vec3(1.0), 0.55 * glow), mark);
	// O vinco tem espessura constante na tela, mas nunca toma a faceta: de longe ele afina com o papel.
	vec3 thin = max(fwidth(COLOR.rgb), vec3(1e-6));
	vec3 wide = min(thin * 2.6 * k, vec3(0.085));
	vec3 lines = (1.0 - smoothstep(wide, wide + thin, COLOR.rgb)) * step(COLOR.rgb, vec3(0.999));
	float line = max(lines.x, max(lines.y, lines.z));
	col = mix(col, mix(ink.rgb, vec3(1.0), 0.35), line * on);
	ALBEDO = mix(col, vec3(1.0), flash * max(0.35, mark));
}
