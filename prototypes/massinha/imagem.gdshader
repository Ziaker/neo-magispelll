shader_type canvas_item;
// O velho dos anos 90: poucas cores com pontilhado, cor escorrida para o lado e grao.
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float pose = 0.0;
uniform float forca = 1.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float bayer(ivec2 p) {
	int x = p.x & 3, y = p.y & 3; int a = x ^ y;
	return (float(((a & 1) << 3) | ((y & 1) << 2) | (a & 2) | ((y & 2) >> 1)) + .5) / 16.0 - .5;
}
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE; vec3 c = texture(tela, SCREEN_UV).rgb;
	vec3 m = vec3(0.0);
	for (int i = -3; i <= 3; i++) m += texture(tela, SCREEN_UV + vec2(float(i) * px.x, 0.0)).rgb / 7.0;
	vec3 W = vec3(.299, .587, .114);
	vec3 borr = m - dot(m, W) + dot(c, W);
	vec3 o = mix(c, borr, .45 * forca);
	vec2 d = SCREEN_UV - .5; o *= 1.0 - dot(d, d) * .55 * forca;
	vec2 q = floor(FRAGCOORD.xy);
	float g = h(q * .731 + pose * 17.3) + h(q * .417 + pose * 5.1) - 1.0;
	float gg = h(floor(q / 2.0) * .913 + pose * 9.7) - .5;
	o += (g * .045 + gg * .032) * forca;
	float n = 15.0;
	COLOR = vec4(mix(o, floor(o * n + .5 + bayer(ivec2(q)) * .85) / n, forca), 1.0);
}
