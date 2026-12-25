shader_type spatial;
// Borda rabiscada de uma carta. UV.x = ordem em que o traco e feito, UV.y = lado do traco (-1 a 1),
// COLOR.r = brilho dele. drawn: quanto ja foi rabiscado.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float drawn = 1.0;
uniform float front = 0.0;
uniform float seed = 0.0;
varying float glint;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float px = 1.0 / max(fwidth(UV.y), 1e-6);
	float a = smoothstep(0.0, 1.0, (1.0 - abs(UV.y)) * px);
	// O giz falha um pouco no meio do traco.
	a *= mix(0.62, 1.0, step(0.26, vnoise(vec2(UV.x * 260.0 + seed, UV.y * 2.0 + COLOR.r * 9.0))));
	a *= step(UV.x, drawn);
	// A ponta de quem rabisca vai mais clara.
	float tip = smoothstep(0.10, 0.0, drawn - UV.x) * step(drawn, 0.999);
	ALBEDO = mix(ink.rgb * COLOR.r, vec3(1.0), tip);
	ALPHA = a;
}
