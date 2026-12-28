shader_type spatial;
// O Mosqueteiro: os olhos mudam de forma, e a coronha e o clarao somem quando guardados (scripts/ui/musketeer.gd).
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/drawn_foe_base.gdshaderinc"

uniform vec3 eye;             // lugar do olho direito, e o tamanho do desenho
uniform vec4 looks[2];        // de cada olho: fecha, feliz, arregala, triste

// As mesmas contas de formas_do_olho(), em corpo.py. n: 1 = olho esquerdo, 2 = direito.
vec3 shaped(vec3 rest, float n) {
	float side = n < 1.5 ? -1.0 : 1.0;
	float x = (eye.x * side - rest.x) * side / eye.z;
	float y = (eye.y - rest.y) / eye.z - 0.03;
	vec4 much = looks[int(n - 0.5)];
	vec2 to = vec2(0.0, 0.0);
	to.y += much.x * (0.06 * y + 0.10 - 0.9 * x * x - y);
	to.y += much.y * (0.06 * y - 0.12 + 1.1 * x * x - y);
	to += much.z * vec2(-0.08 * x, (y - 0.165 * x) * 1.75 - y);
	to.y += much.w * (-0.75 * x);
	return rest + vec3(-to.x * side, -to.y, 0.0) * eye.z;
}

float swell(float n) {
	return 1.0;
}

// Um ponto dessas pecas e de um osso so, e o tamanho dele diz se ela aparece.
bool stowed(int i, float n) {
	int b = int(texelFetch(dots, ivec2(i, 2), 0).x + 0.5) * 3;
	return n > 0.0 && length(vec3(pose[b].y, pose[b + 1].y, pose[b + 2].y)) < n;
}

#include "res://shaders/drawn_foe.gdshaderinc"
