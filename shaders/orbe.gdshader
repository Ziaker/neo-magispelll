shader_type spatial;
// Nucleo do missil magico: miolo branco, coroa na cor de quem lanca e pontas de luz tremidas.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float front = 6.0;
uniform float seed = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float fast = floor(mod(TIME, 60.0) * 14.0);
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float ragged = vnoise(d * 2.6 + fast * 1.7 + seed) * 0.5 + vnoise(d * 6.0 + fast * 2.3 + seed) * 0.5;
	float edge = 0.44 + 0.52 * pow(ragged, 2.2);
	if (r > edge) {
		discard;
	}
	float core = step(r, 0.36 + 0.10 * ragged);
	ALBEDO = mix(mix(ink.rgb, vec3(1.0), 0.18), vec3(1.0), core);
}
