shader_type canvas_item;
// Linhas de foco: uma moldura de riscos que vem das bordas da tela e aponta para o golpe.
#include "res://shaders/chalk.gdshaderinc"

uniform vec2 center = vec2(0.5, 0.45);
uniform float aspect = 1.7778;
uniform float amount = 0.0;
uniform vec4 ink : source_color = vec4(1.0);

void fragment() {
	vec2 p = UV - center;
	vec2 room = mix(center, 1.0 - center, step(vec2(0.0), p));
	float t = max(abs(p.x) / room.x, abs(p.y) / room.y);  // 1 na borda da tela
	float a = atan(p.y * aspect, p.x) / TAU * 120.0;
	float n = hash21(vec2(floor(a), floor(mod(TIME, 60.0) * 15.0)));
	float w = clamp((t - 1.0 + 0.46 * amount * n) * 1.5, 0.0, 0.40) * step(0.30, n);
	COLOR = vec4(ink.rgb, (1.0 - smoothstep(w * 0.8, w + 0.03, abs(fract(a) - 0.5))) * step(0.001, w));
}
