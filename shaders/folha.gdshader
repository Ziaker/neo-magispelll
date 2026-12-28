shader_type canvas_item;
// Um desenho da folha de cartas na interface: so o traco, com hachura quando equipado.
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float on = 0.0;
uniform vec2 cell = vec2(0.0);
uniform vec2 grid = vec2(9.0, 8.0);  // quantos desenhos a folha tem
void fragment() {
	vec2 uv = UV * grid - cell;
	float b = floor(mod(TIME, 60.0) * 7.0);
	uv += vec2(sin(uv.y * 23.0 + b * 2.1), sin(uv.x * 19.0 + b * 1.7)) * 0.0035;
	float mark = smoothstep(0.30, 0.62, texture(TEXTURE, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / grid).r);
	vec2 e = min(uv, 1.0 - uv);
	float h = fract((uv.x * 0.7 + uv.y) * 13.0 + sin(uv.x * 9.0 + b) * 0.05);
	float lines = smoothstep(0.10, 0.05, abs(h - 0.5)) * step(0.05, e.x) * step(0.05, e.y) * 0.40 * on;
	vec3 c = mix(ink.rgb * 0.62, mix(ink.rgb, vec3(1.0), 0.35), on);
	COLOR = vec4(mix(paper.rgb, c, max(mark, lines * (1.0 - mark))), 1.0);
	COLOR.a = step(0.012, e.x) * step(0.012, e.y);
}
