shader_type spatial;
// A interface inteira num quadro colado na camera, com a mesma massa e a mesma luz; a sombra ja vem na figura.
render_mode depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D ui_c : source_color, filter_linear;
uniform sampler2D ui_n : filter_linear;
uniform sampler2D massa_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D massa_x : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec4 c = texture(ui_c, UV); vec4 n = texture(ui_n, UV); vec2 p = UV * vec2(1.0, 1.7778) * 1.45 + .2;
	vec3 m = texture(massa_n, p).xyz; vec4 x = texture(massa_x, p);
	vec2 d = (n.xy * 2.0 - 1.0) * 1.5 + (m.xy * 2.0 - 1.0) * 1.3;
	vec3 t = c.rgb * mix(.80, 1.18, x.r) * mix(.62, 1.12, m.z) * mix(.45, 1.0, n.z);
	ALBEDO = t * n.a; ALPHA = c.a; ROUGHNESS = mix(.58, .36, x.g);
	NORMAL = normalize(vec3(d, 1.0) + vec3(0.0, .55, 0.0));
}
void light() {
	float l = dot(NORMAL, LIGHT); float w = clamp((l + .28) / 1.28, 0.0, 1.0);
	DIFFUSE_LIGHT += w * w * LIGHT_COLOR * .33;
	vec3 h = normalize(LIGHT + vec3(0.0, 0.0, 1.0)); SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), mix(70.0, 22.0, ROUGHNESS)) * step(0.0, l) * LIGHT_COLOR * mix(.05, .012, ROUGHNESS) * step(.01, ALBEDO.r + ALBEDO.b);
}
