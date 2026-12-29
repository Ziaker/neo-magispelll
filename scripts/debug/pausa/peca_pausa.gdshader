shader_type spatial;
// Uma peca grossa da pausa: na frente (COLOR.r = 0) o desenho da folha; nas laterais, hachura. So se ve de frente.
render_mode cull_back, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);  // que pedaco da folha aparece
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float now = 0.0;
uniform float front = 30.0;    // veja in_front
uniform float frame = 0.0;     // moldura de giz em volta da folha, em fracao da largura
uniform float aspect = 1.0;    // altura / largura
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
		vec3 col = texture(face, region.xy + UV * region.zw).rgb;
		if (frame > 0.0) {
			vec2 e = min(UV, 1.0 - UV) * vec2(1.0, aspect);
			float d = min(e.x, e.y) + (vnoise(UV * 14.0 + b * 2.7) - 0.5) * 0.010;
			col = mix(col, paper.rgb, step(d, frame * 1.6));
			col = mix(col, ink.rgb, step(d, frame) * step(frame * 0.35, d));
		}
		ALBEDO = col;
	}
}
