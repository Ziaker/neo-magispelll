shader_type canvas_item;
// Quadro de impacto: por um instante o vazio vira cor e o desenho vira preto.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = smoothstep(0.12, 0.42, max(c.r, max(c.g, c.b)));
	COLOR = vec4(mix(ink.rgb, vec3(0.012, 0.014, 0.018), l), 1.0);
}
