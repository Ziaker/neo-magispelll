class_name Pace
extends Plate
## Icone flutuante do ritmo do combate, em leque: um toque abre os outros dois modos, outro escolhe.
## So muda alguma coisa quando voce tem uma carta ou nenhuma no campo; com duas ou mais, voce sempre escolhe o slot.

signal changed(mode: int)

enum { WAIT, SKIP, CHOOSE }      ## espera o "Lutar", luta sozinha, ou voce escolhe o slot

const NAMES := ["Pausar", "Pular", "Escolher slot"]
const OUT: Array[Vector2] = [Vector2(112, -88), Vector2(112, 40)]  ## onde os outros dois se abrem

var mode := WAIT
var open := false
var icons: Array[PaceIcon] = []
var tags: Array[Plate] = []
var _hushed := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var icon := PaceIcon.new().make(i, 56.0)
		icon.pressed.connect(touch.bind(i))
		add_child(icon)
		icons.append(icon)
	for i in 3:
		var tag := Plate.new().setup(Rect2(0, 0, 124 if i < 2 else 222, 58), NAMES[i], 34, true)
		tag.pressed.connect(touch.bind(i))  # o nome vale como o icone
		add_child(tag)
		tags.append(tag)
	_settle(0.0)


## Sem toque: o modo guardado da ultima vez.
func start(which: int) -> void:
	mode = clampi(which, 0, 2)
	_settle(0.0)


func touch(i: int) -> void:
	if not open:
		open = true
	else:
		open = false
		if i != mode:
			mode = i
			changed.emit(mode)
	_settle(0.22)


func close() -> void:
	if open:
		open = false
		_settle(0.22)


## No golpe ele some com os outros botoes.
func hush(on: bool) -> void:
	_hushed = on
	open = false
	_settle(0.0)


## O escolhido fica no lugar; os outros saem de tras dele, com o nome.
func _settle(time: float) -> void:
	var k := 0
	move_child(icons[mode], -1)
	for i in 3:
		var icon := icons[i]
		var tag := tags[i]
		var mine := i == mode
		var to := Vector2.ZERO if mine or not open else OUT[k]
		var big := 1.0 if mine else (0.82 if open else 0.3)
		if not mine:
			k += 1
		icon.mouse_filter = Control.MOUSE_FILTER_STOP if (mine or open) and not _hushed else Control.MOUSE_FILTER_IGNORE
		icon.move(to, big, time)
		icon.fade(1.0 if mine else 0.6, time)
		icon.visible = mine or time > 0.0
		tag.visible = false
		tag.position = to + Vector2(58, -29)
	if time > 0.0:
		_name_them(open)


## Com o leque aberto, os nomes; fechado, os outros dois somem.
func _name_them(was: bool) -> void:
	await get_tree().create_timer(0.22).timeout
	if was != open:
		return
	for i in 3:
		if i != mode:
			icons[i].visible = open
			tags[i].visible = open
			if open:
				tags[i].pop(0.8)


func _draw() -> void:
	pass
