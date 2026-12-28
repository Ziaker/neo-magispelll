shader_type spatial;
// Uma carta que se enrola num tubo, como o cartucho de papel de um mosquete. roll: 0 = aberta, 1 = enrolada.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
const vec2 GRID = vec2(9.0, 8.0);
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float roll = 0.0;
uniform float glow = 0.0;
uniform float front = 6.0;
varying vec2 face;
varying float lit;

void vertex() {
	face = vec2(UV.x, 1.0 - UV.y);
	float turn = TAU * 1.7 * roll;
	if (turn > 0.01) {
		float a = VERTEX.x * turn;
		float r = 1.0 / turn * (1.0 + 0.16 * roll * UV.x);  // cada volta passa por fora da anterior
		VERTEX = vec3(sin(a) * r, VERTEX.y, (cos(a) - 1.0) * r + r * roll);
		NORMAL = vec3(sin(a), 0.0, cos(a));
	}
	lit = NORMAL.x;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	float b = boil(TIME);
	vec2 uv = face + (vec2(vnoise(face * 9.0 + b * 3.1), vnoise(face * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	float mark = smoothstep(0.30, 0.62, texture(atlas, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / GRID).r);
	vec2 m = min(face, 1.0 - face) * vec2(1.0, 1.43);
	float rim = step(min(m.x, m.y) + (vnoise(face * 11.0 + b * 2.7) - 0.5) * 0.02, 0.030);
	// Enrolada, um lado do tubo ganha riscos de sombra.
	float shade = roll * step(0.35, -lit) * step(0.55, vnoise(vec2(face.y * 60.0 + b, lit * 3.0)));
	vec3 col = mix(paper.rgb, ink.rgb, max(max(mark, rim), shade * 0.7));
	ALBEDO = mix(col, vec3(1.0), glow * max(mark, rim));
}
