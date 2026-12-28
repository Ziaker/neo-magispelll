shader_type spatial;
// Traco de giz solto no espaco, montado a cada quadro. COLOR.a = forca, UV = comprimento em pixels e lado (-1 a 1),
// UV2.x = quanto ele vence em profundidade (veja in_front), UV2.y = tom * 2 + quanto dele ainda resta (1 a 0: o giz se apaga
// em falhas). Tom: 0 a 50 vai da cor do personagem ao branco; 51 e o vazio. A cor vem pelos uniforms, e nao pelo vertice,
// porque o vertice nao e tratado igual em todos os modos de desenho.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
varying vec2 more;

void vertex() {
	more = UV2;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), UV2.x);
}

void fragment() {
	float tone = floor(more.y * 0.5 + 0.0001);
	float left = more.y - tone * 2.0;
	float rub = vnoise(vec2(UV.x * 0.055 + 3.0, UV.y * 0.9 + boil(TIME) * 1.7)) * 0.75 + vnoise(vec2(UV.x * 0.21, UV.y * 1.6)) * 0.25;
	float miss = mix(0.70, 1.0, step(0.22, vnoise(vec2(UV.x * 0.16 + 9.0, UV.y * 1.9))));
	ALBEDO = tone > 50.5 ? paper.rgb : mix(ink.rgb, vec3(1.0), pow(tone / 50.0, 1.6));
	ALPHA = COLOR.a * (tone > 50.5 ? 1.0 : miss) * step(rub, left * 1.04);
}
