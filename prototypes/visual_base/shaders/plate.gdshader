shader_type canvas_item;
// O painel e 2D e a carta que voce arrasta e 3D. Para ela passar por cima, ele se abre no contorno dela.

uniform bool open = false;
uniform vec2 corner[4];

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (open) {
		float side = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 a = corner[i];
			vec2 d = corner[(i + 1) % 4] - a;
			side += sign(d.x * (at.y - a.y) - d.y * (at.x - a.x));
		}
		if (abs(side) > 3.5) {
			discard;
		}
	}
}
