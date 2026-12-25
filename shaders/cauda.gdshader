shader_type spatial;
// Cauda do missil magico: UV.x = 0 no nucleo e 1 na ponta, UV.y = -1 a 1. Labaredas que correm para tras e se soltam em fios.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float front = 6.0;
uniform float seed = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float x = UV.x;
	float fast = floor(mod(TIME, 60.0) * 18.0) / 18.0;
	float run = COLOR.r * 24.0 + fast * 9.0;       // distancia ate o nucleo: o desenho corre para a ponta
	float wave = (vnoise(vec2(run * 0.55, seed)) - 0.5) * 0.75 * smoothstep(0.05, 0.6, x);
	float y = UV.y - wave;
	float ragged = vnoise(vec2(run * 1.5, sign(y) * 3.0 + seed + 11.0));
	float wide = mix(0.72, 0.08, pow(x, 0.85)) * (0.60 + 0.80 * ragged);
	float d = abs(y);
	// fios que se separam do corpo
	float thread = 0.0;
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		float c = s * (0.20 + 0.55 * x) + (vnoise(vec2(run * 0.8, seed + 30.0 * float(i + 1))) - 0.5) * 0.5;
		thread = max(thread, step(abs(y - c), 0.075 * (1.0 - x)) * step(0.12, x));
	}
	float body = step(d, wide);
	float gap = step(0.66, vnoise(vec2(run * 0.7, y * 7.0 + seed))) * smoothstep(0.18, 0.45, x);
	body *= 1.0 - gap;
	if (max(body, thread) < 0.5) {
		discard;
	}
	float core = step(d, wide * mix(0.62, 0.10, smoothstep(0.0, 0.55, x))) * step(x, 0.62);
	vec3 col = mix(ink.rgb, vec3(1.0), 0.12);
	col = mix(col, ink.rgb * 0.62, step(0.52, x + (ragged - 0.5) * 0.5) * (1.0 - thread));
	ALBEDO = mix(col, vec3(1.0), core);
}
