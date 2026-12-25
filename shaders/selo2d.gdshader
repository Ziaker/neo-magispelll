shader_type canvas_item;
// O mesmo selo na interface, so com o traco.
uniform vec4 ink : source_color = vec4(1.0);
varying vec4 tint;             // clareza e transparencia de quem o contem
void vertex() {
	tint = COLOR;
}
void fragment() {
	COLOR = vec4(ink.rgb * tint.rgb, smoothstep(0.30, 0.60, texture(TEXTURE, UV).r) * tint.a);
}
