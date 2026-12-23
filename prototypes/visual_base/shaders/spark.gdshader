shader_type spatial;
// Lascas de giz. Uma malha so: cada quad calcula a propria trajetoria a partir de 8 sorteios
// (CUSTOM0 e CUSTOM1) e do tempo desde o disparo, e se estica na direcao em que voa.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink_b : source_color = vec4(1.0);  // parte das lascas pode ter a outra cor
uniform float mixed = 0.0;
uniform float time = 0.0;
uniform float life = 0.6;
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(0.0);
uniform float sweep = 0.0;      // tempo que a origem leva de "from" a "to"
uniform vec3 aim = vec3(0.0, 1.0, 0.0);
uniform float spread = 1.0;     // 0 = todas em "aim", 1 = para todo lado
uniform float flat_disc = 0.0;  // 1 = espalha rente a mesa, em volta de "aim"
uniform float radius = 0.0;     // nascem num anel deste raio
uniform float speed = 3.0;
uniform float gravity = 9.0;
uniform float drag = 2.0;
uniform vec2 size = vec2(0.030, 0.10); // meia largura e tempo de rastro do risco
uniform float floor_y = 0.05;
uniform float front = 0.0;      // veja in_front

varying vec3 tint;
varying vec2 q;

vec3 at(vec3 o, vec3 v, float t) {
	vec3 p = o + v * (1.0 - exp(-drag * t)) / max(drag, 0.001) - vec3(0.0, 0.5 * gravity * t * t, 0.0);
	p.y = max(p.y, floor_y);
	return p;
}

void vertex() {
	vec4 a = CUSTOM0;
	vec4 c = CUSTOM1;
	float t = time - a.w * sweep;
	float span = life * mix(0.45, 1.0, c.x);
	float ang = a.x * TAU;
	float up = a.y * 2.0 - 1.0;
	vec3 ball = vec3(sqrt(max(1.0 - up * up, 0.0)) * vec2(cos(ang), sin(ang)), up).xzy;
	vec3 disc = vec3(cos(ang), 0.0, sin(ang));
	vec3 dir = normalize(mix(aim, mix(ball, disc + aim * a.y, flat_disc), spread) + vec3(0.0, 0.0001, 0.0));
	vec3 v = dir * speed * mix(0.30, 1.0, c.y);
	vec3 o = mix(from, to, a.w) + disc * radius;
	float on = step(0.0, t) * step(t, span);
	vec3 p0 = (VIEW_MATRIX * vec4(at(o, v, max(t - size.y * mix(0.5, 1.3, c.z), 0.0)), 1.0)).xyz;
	vec3 p1 = (VIEW_MATRIX * vec4(at(o, v, max(t, 0.0)), 1.0)).xyz;
	vec2 d = p1.xy - p0.xy;
	float far = length(d);
	d = far > 0.0001 ? d / far : vec2(0.0, 1.0);
	float w = min(size.x * mix(0.5, 1.4, c.w), far * 0.13 + 0.006) * (1.0 - pow(clamp(t / span, 0.0, 1.0), 3.0)) * on;
	vec3 p = mix(p0, p1, VERTEX.y) + vec3(d * (VERTEX.y * 2.0 - 1.0) * w, 0.0) + vec3(vec2(-d.y, d.x) * VERTEX.x * w, 0.0);
	POSITION = in_front(PROJECTION_MATRIX, vec4(p, 1.0), front);
	q = VERTEX.xy;
	tint = mix(c.w > mixed ? ink.rgb : ink_b.rgb, vec3(1.0), step(0.72, a.z) * 0.55);
}

void fragment() {
	// Risco que afina nas duas pontas.
	if (abs(q.x) > sqrt(max(4.0 * q.y * (1.0 - q.y), 0.0))) {
		discard;
	}
	ALBEDO = tint;
}
