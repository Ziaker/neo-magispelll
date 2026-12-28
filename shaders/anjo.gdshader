shader_type spatial;
// O Anjo: a aureola muda de forma e cada traco do rosto muda de grossura (scripts/ui/angel.gd).
render_mode cull_disabled, unshaded, shadows_disabled;

#include "res://shaders/drawn_foe_base.gdshaderinc"

uniform vec4 ring;            // raio e inclinacao da aureola, e a altura do centro
uniform vec3 smile;           // sorriso na altura, sorriso na profundidade, arco
uniform vec3 bend;            // cuia, onda, bico
uniform vec3 fat = vec3(1.0); // grossura de cada traco

vec3 halo(float a) {
	float s = sin(a);
	float x = cos(a) * ring.x;
	float y = s * ring.x;
	float q = cos(a) * cos(a) - 0.5;
	vec3 at = vec3(x, y, 0.0);
	at.z += smile.x * q * 0.42 + bend.y * sin(a * 3.0) * 0.10;
	at.y += smile.y * q * 0.42 + smile.z * (s < 0.0 ? -y * 1.93 : 0.0) + bend.x * (s > 0.0 ? -y * 1.93 : 0.0) + bend.z * y * 0.15;
	at.x -= bend.z * x * 0.55 * clamp(s, 0.0, 1.0);
	float c = cos(ring.y);
	float k = sin(ring.y);
	return vec3(at.x, at.y * k + at.z * c + ring.z, -(at.y * c - at.z * k));
}

vec3 shaped(vec3 rest, float n) {
	return halo(n - 1.0);
}

float swell(float n) {
	return n < 0.5 ? 1.0 : fat[int(n - 0.5)];
}

bool stowed(int i, float n) {
	return false;
}

#include "res://shaders/drawn_foe.gdshaderinc"
