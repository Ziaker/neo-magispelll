shader_type spatial;
// Uma peca grossa da pausa: na frente (COLOR.r = 0) o desenho da folha; nas laterais, hachura. So se ve de frente.
render_mode cull_back, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float now = 0.0;
uniform float front = 30.0;    // veja in_front
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(now);
	if (COLOR.r > 0.5) {
		float shade = hatch(UV, 0.80, 0.105, 1.5, 9.0, 3.0, b, k);
		vec2 e = min(UV2, 1.0 - UV2);
		float line = max(stroke(e.x, 2.0 * k), stroke(e.y, 2.0 * k));
		ALBEDO = mix(paper.rgb, ink.rgb, max(shade * 0.55, line));
	} else {
		ALBEDO = texture(face, UV).rgb;
	}
}
