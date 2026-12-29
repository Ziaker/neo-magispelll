shader_type spatial;
// Letra e numero a giz, presos ao mundo: na mesa ou numa peca em pe.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float shown = 1.0;
uniform float front = 0.3;
varying vec2 at;
void vertex() {
	float b = boil(TIME);
	at = VERTEX.xy;
	VERTEX.xy += (vec2(vnoise(at * 7.0 + b * 3.1), vnoise(at * 7.0 + 40.0 + b * 2.3)) - 0.5) * 0.022;
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float grain = vnoise(at * vec2(30.0, 12.0) + 5.0);
	ALBEDO = ink.rgb * mix(0.80, 1.0, smoothstep(0.20, 0.42, grain));
	ALPHA = step(vnoise(at * 9.0) * 0.98 + 0.01, shown) * ink.a;
}
