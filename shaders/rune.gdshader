shader_type spatial;
// Uma runa de giz no seu circulo: o desenho vem do verso das cartas do Mago.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec2 center = vec2(0.2, 0.16);
uniform float front = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	vec2 q = UV - 0.5;
	float mark = smoothstep(0.30, 0.55, texture(atlas, (vec2(7.0, 5.0) + center + q * vec2(0.17, 0.12)) / vec2(9.0, 8.0)).r) * step(length(q), 0.5);
	float ring = step(abs(length(q) - 0.46), 0.03);
	ALBEDO = mix(vec3(0.012, 0.016, 0.03), ink.rgb, max(mark, ring));
	ALPHA = step(length(q), 0.49);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
