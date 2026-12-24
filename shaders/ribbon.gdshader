shader_type spatial;
// Fita de giz: UV.x = comprimento, UV.y = -1 a 1 na largura, COLOR.a = quanto ainda resta.
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/chalk.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);

uniform float front = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	float grain = vnoise(vec2(UV.x * 13.0, UV.y * 2.6 + boil(TIME) * 3.0));
	if (COLOR.a * 1.45 - grain * 0.55 - smoothstep(0.35, 1.0, abs(UV.y)) * 0.60 < 0.12) {
		discard;
	}
	ALBEDO = ink.rgb;
}
