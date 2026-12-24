shader_type spatial;
// Rasura: o rabisco se desenha na ordem gravada no tom de cinza da mascara.
render_mode unshaded, cull_disabled, blend_mix;

#include "res://shaders/chalk.gdshaderinc"

uniform sampler2D mask : filter_linear_mipmap;
uniform vec4 ink : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float front = 0.0;    // a mesma da carta riscada

void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}

void fragment() {
	float b = boil(TIME);
	vec2 uv = UV + vec2(sin(UV.y * 30.0 + b), cos(UV.x * 27.0 + b * 2.0)) * 0.004;
	vec4 t = texture(mask, uv);
	ALBEDO = ink.rgb;
	ALPHA = t.a * step(t.r / max(t.a, 0.01), progress * 1.15) * fade;
}
