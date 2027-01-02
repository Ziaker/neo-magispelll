shader_type spatial;
// O selo de uma palavra-chave, preso na carta: R = traco, B = papel. Acompanha tudo o que acontece com ela.
render_mode cull_back, unshaded, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cell = 0.0;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 mid = vec2(0.0);       // centro dele na carta
// Os mesmos da carta.
uniform float reveal = 1.0;
uniform float burn = 0.0;
uniform float dim = 0.0;
uniform float flash = 0.0;
uniform float bend = 0.0;
uniform float front = 0.0;
uniform float lift = 0.0;
uniform vec4 cut_a = vec4(0.0);

varying vec2 place;

void vertex() {
	place = VERTEX.xy + mid;
	float y = place.y / 0.715;
	VERTEX.z += bend * (y * y - 0.33);
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	p.y += lift;
	POSITION = in_front(PROJECTION_MATRIX, VIEW_MATRIX * p, front);
}

void fragment() {
	float b = boil(TIME);
	vec2 uv = UV + (vec2(vnoise(UV * 9.0 + b * 3.1), vnoise(UV * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.014;
	vec3 t = texture(sheet, vec2((cell + clamp(uv.x, 0.004, 0.996)) / 9.0, uv.y)).rgb;
	float mark = smoothstep(0.30, 0.62, t.r);
	vec3 col = mix(paper.rgb, mix(ink.rgb, vec3(1.0), flash), mark);
	float whole = cut_a.w > 0.0 ? step(0.0, dot(place, cut_a.xy) - cut_a.z) : 1.0;
	ALBEDO = mix(col, col * 0.30, dim);
	float left = 1.0;
	if (reveal < 1.0)
		left = step(vnoise(UV * 6.0 + 3.0), reveal * 1.01 - 0.005);
	if (burn > 0.0)
		left *= step(burn, vnoise(UV * 5.0) + 0.001);
	ALPHA = max(mark, step(0.3, t.b)) * whole * left;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
