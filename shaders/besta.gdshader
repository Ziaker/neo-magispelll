shader_type spatial;
// A Besta Mandibulas: as duas arcadas, o olho e a pupila mudam de forma ponto a ponto (scripts/ui/beast.gd).
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/drawn_foe_base.gdshaderinc"

const float CURVE = 0.1108;   // o rosto e um pouco curvo: as pontas ficam mais longe
const int GONE = 17;          // o numero que diz que o olho e a pupila sumiram

uniform vec4 looks[6];        // seis formas de cada peca: arcada de cima, de baixo, olho e pupila

float look(int k) {
	return looks[k / 4][k % 4];
}

// Quanto cada forma leva este ponto esta nas tres filas de baixo da textura. n = numero do ponto + 1.
vec3 shaped(vec3 rest, float n) {
	int i = int(n + 0.5) - 1;
	int k = (int(texelFetch(dots, ivec2(i, 3), 0).w + 0.5) - 1) * 6;
	vec2 to = rest.xy;
	for (int row = 0; row < 3; row++) {
		vec4 way = texelFetch(dots, ivec2(i, 4 + row), 0);
		to += way.xy * look(k + row * 2) + way.zw * look(k + row * 2 + 1);
	}
	return vec3(to, rest.z - CURVE * (to.x * to.x - rest.x * rest.x));
}

float swell(float n) {
	return 1.0;
}

// O olho e a pupila somem atras dos dentes fechados e no riso.
bool stowed(int i, float n) {
	return n > 2.5 && look(GONE) > 0.5;
}

#include "res://shaders/drawn_foe.gdshaderinc"
