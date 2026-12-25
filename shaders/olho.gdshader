shader_type spatial;
// O Olho da Visao Arcana, como nas gravuras de ocultismo: palpebras, iris riscada, pupila em estrela e raios.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float open = 0.0;    // 0 = fechado, 1 = aberto
uniform float draw = 1.0;    // quanto ja foi riscado, do meio para os cantos
uniform float rays = 0.0;    // comprimento dos raios
uniform float gone = 0.0;
uniform float wide = 1.0;    // dilatacao da pupila
uniform vec2 look = vec2(0.0);
uniform float front = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0);
	float b = boil(TIME);
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float grain = vnoise(p * 11.0 + 7.0);
	vec2 w = p + (vec2(vnoise(p * 7.0 + b * 3.1), vnoise(p * 7.0 + 30.0 + b * 2.3)) - 0.5) * 0.014;
	float u = w.x / 0.64;
	float arch = max(1.0 - u * u, 0.0);
	float low = -0.27 * pow(arch, 0.9) * mix(0.30, 1.0, open);
	float up = mix(low, 0.36 * pow(arch, 0.75), open);
	float in_x = step(abs(u), 1.0);
	float inside = in_x * step(low, w.y) * step(w.y, up);
	float mark = max(stroke(w.y - up, 3.4 * k), stroke(w.y - low, 2.4 * k)) * in_x;
	// Dobra da palpebra e as pontas dos cantos.
	mark = max(mark, stroke(w.y - up - 0.055 - 0.03 * arch, 1.5 * k) * step(abs(u), 0.86));
	mark = max(mark, stroke(w.y - low + 0.05, 1.1 * k) * step(abs(u), 0.60));
	mark = max(mark, stroke(w.y + 0.05 * (abs(u) - 1.0), 2.4 * k) * step(1.0, abs(u)) * step(abs(u), 1.16));
	// Sombra riscada na palpebra e no branco do olho.
	float lid = in_x * step(up, w.y) * step(w.y, up + 0.055 + 0.03 * arch);
	mark = max(mark, hatch(p, 1.25, 0.030, 1.0, 5.0, 2.0, b, k) * lid * step(abs(u), 0.86));
	float shade = inside * step(up - w.y, 0.075 * arch + 0.02);
	mark = max(mark, hatch(p, 0.9, 0.024, 1.1, 5.0, 5.0, b, k) * shade);
	// Iris: dois aneis, marcas de instrumento na borda e fibras que correm para a pupila.
	vec2 e = w - look * vec2(0.20, 0.10) - vec2(0.0, 0.035);
	float r = length(e);
	float a = atan(e.y, e.x);
	float eye = inside * step(r, 0.262);
	float iris = max(stroke(r - 0.250, 2.6 * k), stroke(r - 0.212, 1.3 * k));
	float tick = abs(fract(a / TAU * 36.0) - 0.5) / 36.0 * TAU * r;
	iris = max(iris, (1.0 - smoothstep(1.0 * k, 2.2 * k, tick / max(fwidth(r), 1e-6))) * step(0.212, r) * step(r, 0.250));
	float fid = floor(a / TAU * 54.0);
	float fiber = abs(fract(a / TAU * 54.0) - 0.5) / 54.0 * TAU * r;
	float reach = 0.105 + 0.055 * hash21(vec2(fid, 3.0));
	iris = max(iris, (1.0 - smoothstep(0.6 * k, 1.9 * k, fiber / max(fwidth(r), 1e-6))) * step(reach * mix(0.9, 1.15, wide - 0.5), r) * step(r, 0.205));
	float hole = 0.094 * wide;
	iris *= step(hole, r);
	iris = max(iris, stroke(r - hole, 1.8 * k));
	// A pupila e a estrela de quatro pontas do verso das cartas do Mago.
	vec2 s = abs(e) / (hole * 0.92);
	iris = max(iris, step(pow(s.x, 0.52) + pow(s.y * 0.92, 0.52), 1.0));
	mark = mix(mark, max(iris, shade * mark * step(0.212, r)), eye);
	// Raios em volta, compridos e curtos, de traco solto.
	vec2 q = vec2(p.x / 0.66, (p.y - 0.03) / mix(0.20, 0.44, open));
	float far = length(q);
	float turn = atan(q.y, q.x) / TAU * 44.0 + 0.5;
	float id = floor(turn);
	float size = (mod(id, 2.0) < 0.5 ? 0.42 : 0.20) * (0.8 + 0.4 * hash21(vec2(id, 9.0)));
	size *= mix(0.55, 1.0, smoothstep(-0.6, 0.1, q.y / max(far, 0.01)));  // para baixo, mais curtos: o nome fica ali
	float along = (far - 1.17) / max(size * rays, 0.001);
	float off = abs(fract(turn) - 0.5 + (vnoise(vec2(id * 3.0, b)) - 0.5) * 0.12) / 44.0 * TAU * length(p);
	float thick = 2.6 * k * (1.0 - along * 0.8);
	mark = max(mark, (1.0 - step(thick, off / max(fwidth(length(p)), 1e-6))) * step(0.0, along) * step(along, 1.0) * step(0.02, rays) * (1.0 - inside));
	float order = abs(p.x) * 0.9;
	float keep = step(order + grain * 0.08, draw * 1.1) * step(gone * 1.02, grain * 0.7 + vnoise(p * 29.0) * 0.3 + 0.01);
	mark *= keep;
	float body = max(inside, lid) * keep;
	ALBEDO = mix(vec3(0.012, 0.014, 0.022), ink.rgb, step(0.5, mark));
	ALPHA = max(step(0.5, mark), body);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
