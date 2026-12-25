shader_type spatial;
// Uma tira da carta que se acende e se recolhe num ponto de luz. gather: 0 = tira, 1 = ponto.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
const vec2 GRID = vec2(9.0, 8.0);
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 strip = vec2(0.0, 1.0);
uniform float gather = 0.0;
uniform float glow = 0.0;
uniform float front = 6.0;
varying vec2 face;
void vertex() {
	face = vec2(mix(strip.x, strip.y, UV.x), 1.0 - UV.y);
	// As pontas chegam primeiro ao centro e torcem no caminho.
	float far = length(VERTEX.xy);
	float g = smoothstep(0.0, 1.0, clamp(gather * 1.6 - (0.75 - far) * 0.6, 0.0, 1.0));
	float a = g * 3.6;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * (1.0 - g);
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float b = boil(TIME);
	vec2 uv = face + (vec2(vnoise(face * 9.0 + b * 3.1), vnoise(face * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	float mark = smoothstep(0.30, 0.62, texture(atlas, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / GRID).r);
	float fast = floor(mod(TIME, 60.0) * 14.0);
	// A luz entra em riscos pela borda, e o papel se rasga em giz de fora para dentro.
	vec2 m = min(face, 1.0 - face) * vec2(1.0, 1.43);
	float deep = min(m.x, m.y) * 2.0;
	float grain = vnoise(face * vec2(16.0, 22.0) + fast) * 0.6 + vnoise(face * vec2(5.0, 7.0) + fast * 0.7) * 0.4;
	if (grain + deep * 0.5 < gather * 1.7 - 0.10) {
		discard;
	}
	float lines = step(0.52, vnoise(vec2((face.x + face.y) * 34.0, (face.x - face.y) * 7.0 + fast)));
	float lit = lines * step(deep + grain * 0.35, glow * 1.5);
	vec3 white = mix(ink.rgb, vec3(1.0), 0.7);
	vec3 col = mix(paper.rgb, mix(ink.rgb, white, glow), mark);
	ALBEDO = mix(col, white, max(lit, step(0.55, gather + grain * 0.3)));
}
