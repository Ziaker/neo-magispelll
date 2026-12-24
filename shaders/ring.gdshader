shader_type spatial;
// Formas de impacto num quad: anel de choque (star = 0) ou clarao em estrela (star = pontas).
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
uniform float radius = 0.5;   // 0 a 1, dentro do quad
uniform float width = 0.10;
uniform float life = 1.0;     // ao cair, o traco vai falhando
uniform float star = 0.0;
uniform float boxy = 0.0;     // 1 = o anel vira o contorno de uma carta
uniform float seed = 0.0;
uniform float front = 0.0;    // veja in_front
uniform vec2 border = vec2(0.0); // meia mesa: o anel riscado nela acaba na borda (0 = sem limite)

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	if (border.x > 0.0 && (abs(world.x) > border.x || abs(world.z) > border.y)) {
		discard;
	}
	vec2 p = UV * 2.0 - 1.0;
	float r = mix(length(p), max(abs(p.x) * 1.43, abs(p.y)), boxy);
	vec2 dir = p / max(r, 0.0001);
	float b = floor(mod(TIME, 60.0) * 14.0);
	float n = vnoise(dir * 4.0 + seed + b * 1.7);
	float keep;
	if (star > 0.5) {
		// Pontas desiguais: a forma dos quadros de impacto desenhados a mao.
		float a = atan(p.y, p.x) / TAU * star + seed;
		float tooth = abs(fract(a) - 0.5) * 2.0;
		float tall = mix(0.55, 1.0, hash21(vec2(floor(a), seed + b)));
		float limit = radius * mix(0.30, tall, pow(tooth, 2.2));
		keep = step(r, limit) * (1.0 - step(r, limit * (1.0 - life)));
	} else {
		float w = width * mix(0.35, 1.0, n) * life;
		keep = step(abs(r - radius - (vnoise(dir * 3.0 + seed) - 0.5) * 0.05), w) * step(vnoise(dir * 9.0 + seed * 2.0 + b), life * 1.1 + 0.15);
	}
	if (keep < 0.5) {
		discard;
	}
	ALBEDO = ink.rgb;
}
