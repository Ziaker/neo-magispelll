# Prompt: círculo arcano rotatório

Efeito criado em 23/12/2026 como opção A do anúncio de magias. Ele não foi escolhido para o anúncio, mas fica guardado aqui para uso futuro. Copie tudo abaixo da linha e troque só o que estiver entre colchetes.

![Referência: o círculo aberto atrás da carta, dos dois lados](circulo-arcano.jpg)

---

## Pedido

Crie no Neo Magispelll (Godot 4.7, 3D, tela de 1080 × 1920) uma réplica exata do **círculo arcano rotatório** e use-a em **[onde e quando o círculo aparece]**. Use os códigos e valores deste documento sem reinterpretar forma, cor, espessura, tempo ou velocidade. Compare o resultado com a imagem `docs/prompts/circulo-arcano.jpg`.

## Aparência

- Desenho plano, de frente para a câmera, só com traço de giz e fundo transparente. Sem brilho, desfoque, preenchimento ou partículas.
- O traço treme como o resto do jogo: o desenho é refeito 7 vezes por segundo.
- Medidas em fração do raio (1 = borda do quadrado que contém o círculo):

| Parte | Lugar | Espessura | Giro |
|---|---|---|---|
| Anel externo | 0,955 | 1,3 × a linha | parado |
| Segundo anel | 0,905 | 0,6 × a linha | parado |
| 8 runas, a cada 45° | centro em 0,785, quadro de 0,24 | a do próprio desenho | 1 × o giro |
| Anel do meio | 0,665 | 1 × a linha | parado |
| Estrela de oito pontas: 2 quadrados cruzados a 45° | meio lado de 0,47, cortados no anel de 0,665 | 1 × a linha | 0,8 × o giro, um para cada lado |
| Anel interno | 0,30 | 1 × a linha | parado |
| Quadrado central | meio lado de 0,21 | 0,8 × a linha | 2 × o giro, no sentido contrário ao das runas |

- As runas são ᚱ ᛟ ᚻ ᛗ, repetidas duas vezes, com o pé voltado para o centro. Elas não são uma fonte: o shader as lê nos quatro cantos do verso da carta do Mago, na célula (7, 5) da folha `assets/cards/cards.png`, de 9 × 7 células.

## Cores

| Quem usa | Base | Cor do traço (35% em direção ao branco) |
|---|---|---|
| Você | `#6BB6FF` | `Kit.hot(0, 0.35)` |
| Oponente | `#FF6B6B` | `Kit.hot(1, 0.35)` |

## Movimento

| Momento | O que muda | Tempo | Curva |
|---|---|---|---|
| Entrada | `draw` de 0 a 1: o traço é riscado em volta do centro, a partir do alto | 0,45 s | linear |
| Enquanto existe | `spin` = tempo × 0,9 rad/s para você e × −0,9 para o oponente | contínuo, cerca de 7 s por volta | linear |
| Recolher (opcional) | raio de 340 para 165 px, linha de 1,5 para 1,2, novo centro | 0,36 s | seno, entrada e saída |
| Saída | `gone` de 0 a 1: o traço se desfaz em grãos de giz | 0,22 s; 0,30 s se a magia foi anulada | linear |

O giro não para nem recomeça na entrada, ao recolher ou na saída.

## Lugar

- Aberto: centro em (540, 800) e raio de 340 px, com uma carta de 270 px de largura no mesmo centro.
- Recolhido: raio de 165 px e carta de 190 px, com centro em (540, 1050) para você e (540, 930) para o oponente.
- O círculo fica a 3,05 m da câmera e a carta a 3,00 m, então a carta sempre tapa o meio dele.
- `front = 99` faz o círculo passar por cima da mesa e das mãos. A carta sobre ele também precisa de `front = 99`.

## Código

### 1. `shaders/sigil.gdshader`

```glsl
shader_type spatial;
// Circulo arcano de giz: aneis, uma estrela de oito pontas e oito runas do Mago na borda.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform float draw = 1.0;    // quanto do circulo ja foi riscado
uniform float gone = 0.0;    // 0 a 1: ele se desfaz em giz
uniform float spin = 0.0;
uniform float line = 2.0;    // meia espessura do traco, em pixels de uma tela de 1080
uniform float front = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
float square(vec2 p, float a, float s) {
	vec2 q = abs(vec2(cos(a) * p.x + sin(a) * p.y, cos(a) * p.y - sin(a) * p.x));
	return max(q.x, q.y) - s;
}
void fragment() {
	float b = boil(TIME);
	float k = min(VIEWPORT_SIZE.x / 1080.0, VIEWPORT_SIZE.y / 1920.0) * line;
	vec2 p = UV * 2.0 - 1.0;
	float grain = vnoise(p * 9.0 + 7.0);
	vec2 w = p + (vec2(vnoise(p * 7.0 + b * 3.1), vnoise(p * 7.0 + 30.0 + b * 2.3)) - 0.5) * 0.014;
	float r = length(w);
	float mark = max(stroke(r - 0.955, k * 1.3), stroke(r - 0.905, k * 0.6));
	mark = max(mark, max(stroke(r - 0.665, k), stroke(r - 0.30, k)));
	mark = max(mark, max(stroke(square(w, spin * 0.8, 0.47), k), stroke(square(w, 0.785398 - spin * 0.8, 0.47), k)) * step(r, 0.665));
	mark = max(mark, stroke(square(w, -spin * 2.0, 0.21), k * 0.8));
	float turn = atan(p.y, p.x) - spin;
	float id = floor(turn / TAU * 8.0 + 0.5);
	float mid = id / 8.0 * TAU + spin;
	vec2 q = vec2(dot(p, vec2(-sin(mid), cos(mid))), 0.785 - dot(p, vec2(cos(mid), sin(mid)))) / 0.24;
	vec2 pick = vec2(mod(id, 2.0) < 0.5 ? 0.205 : 0.80, mod(id, 4.0) < 1.5 ? 0.162 : 0.837);
	float rune = smoothstep(0.30, 0.55, textureLod(atlas, (vec2(7.0, 5.0) + pick + q * vec2(0.17, 0.12)) / vec2(9.0, 7.0), 1.0).r);
	mark = max(mark, rune * step(max(abs(q.x), abs(q.y)), 0.5));
	float order = fract(atan(p.y, p.x) / TAU + 0.25) * 0.8 + (1.0 - r) * 0.2;
	mark *= step(order + grain * 0.05, draw * 1.08) * step(gone * 1.02, grain * 0.75 + vnoise(p * 23.0) * 0.25 + 0.01);
	ALBEDO = ink.rgb;
	ALPHA = step(length(p), 1.0) * step(0.5, mark);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
```

### 2. `shaders/chalk.gdshaderinc`

Já existe no projeto e não deve ser alterado. Esta é a versão com que o efeito foi feito, para conferir ou recriar. Ela lê a textura global `chalk_noise`, que aponta para `res://assets/noise.png`.

```glsl
// Giz: ruido, traco de espessura constante na tela e hachura presa a superficie.
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

global uniform sampler2D chalk_noise : filter_linear, repeat_enable;

// Uma leitura de textura no lugar de quatro sorteios: o celular agradece.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(chalk_noise, (i + f + 0.5) / 256.0, 0.0).r;
}

// Mesmo lugar na tela, mas com a profundidade de quem esta "front" metros mais perto da camera.
// E o que mantem a carta por cima da onda da mesa, dos cacos e dos rastros.
vec4 in_front(mat4 projection, vec4 view, float front) {
	vec4 clip = projection * view;
	if (front > 0.0 && view.z < -0.5) {
		// Quem passa por cima de tudo (99) ganha ate da sua mao, por mais que ja tenha se afastado.
		float far = -view.z;
		vec4 near = projection * vec4(view.xyz * max(far - front, (front > 50.0 ? 0.38 : 0.45) + far * 0.01) / far, 1.0);
		clip.z = near.z / near.w * clip.w;
	}
	return clip;
}

// O desenho e refeito 7 vezes por segundo.
float boil(float t) {
	return floor(mod(t, 60.0) * 7.0);
}

// Cobertura de um traco. d = distancia com sinal ate a linha; px = meia espessura em pixels.
float stroke(float d, float px) {
	return 1.0 - smoothstep(px - 0.9, px + 0.9, abs(d) / max(fwidth(d), 1e-6));
}

// Riscos paralelos em coordenadas da superficie. A espessura e constante na tela, e os riscos
// impares somem aos poucos quando a distancia os deixaria a menos de "room" pixels.
// k = largura da tela / 1080.
float hatch(vec2 p, float angle, float gap, float px, float room, float seed, float b, float k) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = vec2(c * p.x + s * p.y, c * p.y - s * p.x) / gap;
	q.y += (vnoise(q * vec2(0.09, 0.13) + seed * 7.1) - 0.5) * 1.5;
	q.y += (vnoise(q * vec2(0.30, 0.20) + b * 3.1) - 0.5) * 0.16;
	float du = max(fwidth(q.y), 1e-6);
	float lod = max(log2(du * room * k), 0.0);
	float z = exp2(floor(lod));
	float row = floor(q.y / z + 0.5);
	float id = row * z;
	float thin = 1.0 - smoothstep(0.25, 1.0, fract(lod)) * mod(row, 2.0);
	// Cada risco tem comeco e fim, afinando nas pontas.
	float ends = smoothstep(0.24, 0.46, vnoise(vec2(q.x * 0.13 + id * 5.3, id * 1.9 + seed * 3.0))) * thin;
	float w = px * k * (0.65 + 0.75 * vnoise(vec2(q.x * 0.24, id * 3.7 + seed))) * ends;
	return (1.0 - smoothstep(w - 0.9, w + 0.9, abs(q.y - id) / du)) * smoothstep(0.0, 0.3, ends);
}
```

### 3. Registro em `scripts/ui/kit.gd`

Dentro de `SHADERS`:

```gdscript
"sigil": preload("res://shaders/sigil.gdshader"),
```

### 4. `scripts/ui/sigil_circle.gd`

```gdscript
class_name SigilCircle
extends MeshInstance3D
## Circulo arcano de giz que gira atras de uma carta. "px" e "radius" sao pixels de uma tela de 1080 x 1920.

const DEPTH := 3.05          ## metros da camera; a carta fica em 3.0, na frente dele

var rig: Rig
var side := 0                ## 0 = voce (azul), 1 = oponente (vermelho)
var px := Vector2(540, 800)
var radius := 340.0
var time := 0.0


func setup(camera: Rig, who: int) -> SigilCircle:
	rig = camera
	side = who
	mesh = QuadMesh.new()
	mesh.size = Vector2.ONE * 2.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = Kit.material("sigil", {"atlas": Kit.ATLAS, "ink": Kit.hot(who, 0.35), "front": 99.0, "draw": 0.0})
	return self


func _ready() -> void:
	_tween("draw", 0.45)


func _process(delta: float) -> void:
	time += delta
	var size := radius * Rig.HALF / 540.0 * DEPTH
	global_transform = rig.goal * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), rig.at(px, DEPTH))
	material_override.set_shader_parameter("spin", time * (0.9 if side == 0 else -0.9))
	material_override.set_shader_parameter("line", remap(radius, 340.0, 165.0, 1.5, 1.2))


## Vai para outro lugar e tamanho enquanto gira.
func dock(to: Vector2, r: float, seconds := 0.36) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "px", to, seconds)
	tw.tween_property(self, "radius", r, seconds)


## Desfaz-se em giz e sai da cena.
func vanish(seconds := 0.22) -> void:
	_tween("gone", seconds).tween_callback(queue_free)


func _tween(what: String, seconds: float) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(v: float): material_override.set_shader_parameter(what, v), 0.0, 1.0, seconds)
	return tw
```

### 5. Uso

```gdscript
var circle := SigilCircle.new().setup(rig, side)   # side: 0 = você, 1 = oponente
add_child(circle)                                  # entra se desenhando
circle.dock(Vector2(540, 1050 if side == 0 else 930), 165.0)   # opcional
circle.vanish()                                    # sai
```

### 6. Relógio na borda (opcional)

Um arco por fora do círculo mostra o tempo que resta. Ele é desenhado em um `Control` de tela cheia (`page`), começa no alto e encolhe de volta para lá. `part` vai de 1 a 0, linear, e `t` é o tempo em segundos.

- Raio de 362 px com o círculo aberto e 184 px recolhido, espessura 9.
- Cor de quem está com o tempo correndo: `Kit.hot(lado, 0.2)`.
- Na reação, o número de segundos aparece acima do centro, a 425 px (aberto) ou 245 px (recolhido), com fonte de 84.

```gdscript
func arc(mid: Vector2, r: float, part: float, col: Color, w: float) -> void:
	if part <= 0.0:
		return
	var pts := PackedVector2Array()
	var n := maxi(3, int(90 * part))
	for i in n + 1:
		var a := -PI * 0.5 + TAU * part * i / n
		pts.append(mid + Vector2.from_angle(a) * (r + sin(i * 3.7 + floor(t * 7.0) * 2.0) * 2.5))
	page.draw_polyline(pts, col, w, true)
```

## Conferência

1. O círculo funciona nas duas direções: azul girando para um lado, vermelho para o outro.
2. As runas estão legíveis e giram com o pé voltado para o centro.
3. A estrela não passa do anel do meio, e o quadrado central gira contra as runas.
4. A carta tapa o centro, e nada da mesa aparece por cima do círculo.
5. Entrada, giro, recolhimento e saída foram gravados em vídeo e comparados com a imagem de referência. Quem aprova o visual é o criador.
