shader_type spatial;
// O Mago aprovado, quadro a quadro (prototypes/visual_base/tools/mago_volume/quadros_jogo.py), so para o prototipo da escolha.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D quadro : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float reveal = 1.25;
uniform float front = 99.0;

void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	vec4 c = texture(quadro, UV);
	vec2 p = (UV - 0.5) * 2.6;
	if (vnoise(p * 5.0 + 11.0) * 0.22 + (p.y + 0.9) * 0.52 > reveal) {
		discard;
	}
	ALBEDO = mix(paper.rgb, ink.rgb, smoothstep(0.06, 0.92, c.b / max(c.a, 0.01)));
	ALPHA = c.a;
}
