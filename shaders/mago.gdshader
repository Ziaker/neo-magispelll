shader_type spatial;
// O Mago desenhado, quadro a quadro (scripts/ui/mage.gd e wizard.gd): a tinta em R, o corpo em G e, nas cartas que ele mostra, o creme em B.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D quadro : filter_linear, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec4 cream : source_color = vec4(0.937, 0.906, 0.839, 1.0);
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);  // que pedaco do quadro inteiro esta folha mostra: canto e tamanho
uniform float flash = 0.0;
uniform float reveal = 1.25;
uniform float front = 99.0;
uniform float fade = 1.0;

void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	vec3 c = texture(quadro, UV).rgb;
	vec2 p = (part.xy + UV * part.zw - 0.5) * 2.6;
	p.y = clamp(p.y, -0.85, 1.0);  // os gestos sobem e descem alem do corpo parado
	if (vnoise(p * 5.0 + 11.0) * 0.22 + (p.y + 0.9) * 0.52 > reveal) {
		discard;
	}
	float body = max(c.g, 0.01);
	ALBEDO = mix(paper.rgb, mix(ink.rgb, vec3(1.0), flash), smoothstep(0.02, 0.92, c.r / body));
	ALBEDO = mix(ALBEDO, cream.rgb, smoothstep(0.02, 0.92, c.b / body));
	ALPHA = c.g * fade;
}
