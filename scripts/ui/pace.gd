class_name Pace
extends Control
## O ritmo do combate: tres palavras acima do "Lutar", que so aparecem na hora em que ele decide alguma coisa, com uma carta
## sua ou nenhuma no campo. Com duas ou mais, voce sempre escolhe o slot. Tambem se troca na tela de opcoes principal.

signal changed(mode: int)

enum { WAIT, SKIP, CHOOSE }      ## espera o "Lutar", luta sozinha, ou voce escolhe o slot

const NAMES := ["Esperar", "Pular", "Escolher"]
const TALL := 80.0
const FADE := 0.18

var mode := WAIT
var due := false                 ## e a hora
var words: Array[Plate] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	for i in 3:
		var b := Plate.new().setup(Rect2(), NAMES[i], 38, true)
		b.pressed.connect(touch.bind(i))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE  # ate a hora delas chegar, o toque passa
		add_child(b)
		words.append(b)
	start(mode)


func place(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	var wide := (rect.size.x - 28.0) / 3.0
	for i in 3:
		words[i].place(Rect2((wide + 14.0) * i, 0, wide, rect.size.y))


## Sem toque: o modo guardado da ultima vez.
func start(which: int) -> void:
	mode = clampi(which, 0, 2)
	_mark()


func touch(i: int) -> void:
	if i != mode:
		start(i)
		changed.emit(mode)


func _mark() -> void:
	for i in 3:
		words[i].chosen = i == mode
		words[i].queue_redraw()


## "now" = a luta comecou, e a mesa precisa ficar livre ja.
func show_when(on: bool, now := false) -> void:
	if due != on or now:
		due = on
		for b in words:
			b.color = Kit.ACCENT[0]
			b.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	if now:
		modulate.a = 0.0


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if due else 0.0, delta / FADE)
