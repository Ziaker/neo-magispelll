class_name Glossary
extends Plate
## Glossario das palavras-chave, no lugar da sua mao, para a mesa continuar a vista. As que o jogador nao ve em
## nenhuma carta, das maos ou dos campos, ficam escurecidas ou, se ele preferir, ocultas.

signal filtered(on: bool)

const ROWS := 4
const LINE := 116.0
const FOOT := 84.0             ## a faixa do botao
const DARK := 0.42

var keywords: Keywords
var only_seen := false         ## so as que estao a vista
var b_filter: Plate
var _cells: Array[Control] = []
var _labels: Array[Label] = []
var _lit: Array[float] = []
var _shown: Array[int] = []
var _none: Label
var _floor := Rect2()          ## o lugar do glossario inteiro: com menos palavras ele encolhe para baixo


func build(source: Keywords) -> Glossary:
	setup(Rect2())
	keywords = source
	mouse_filter = Control.MOUSE_FILTER_STOP
	paper = 1.0
	for i in Keywords.WORDS.size():
		var word: Array = Keywords.WORDS[i]
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cell)
		cell.add_child(Keywords.icon(i, 88))
		_labels.append(Keywords.line(cell, word[0], 34, Rect2(102, -4, 400, 44), word[2]))
		_labels.append(Keywords.line(cell, word[1], 27, Rect2(102, 36, 392, 70), Color(Kit.CREAM, 0.85)))
		_cells.append(cell)
		_lit.append(DARK)
	_none = Keywords.line(self, "Nenhuma palavra-chave à vista", 34, Rect2(), Color(Kit.CREAM, 0.85))
	_none.autowrap_mode = TextServer.AUTOWRAP_OFF
	_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_labels.append(_none)
	b_filter = Plate.new().setup(Rect2(), "", 32, true)
	b_filter.pressed.connect(_toggle)
	add_child(b_filter)
	return self


func wear_font() -> void:
	for l in _labels:
		l.add_theme_font_override("font", Kit.FONT)


func tall() -> float:
	return 24.0 + LINE * ROWS + FOOT


func place(rect: Rect2) -> void:
	_floor = rect
	if b_filter != null:
		_arrange()


func open() -> void:
	visible = true
	_light(1.0)
	pop(0.96)


func _toggle() -> void:
	only_seen = not only_seen
	_light(1.0)
	pop(0.97)
	filtered.emit(only_seen)


## Se um selo entra ou sai com ele aberto, a palavra acende ou apaga.
func _process(delta: float) -> void:
	super(delta)
	if visible:
		_light(delta * 5.0)


func _light(step: float) -> void:
	var seen := keywords.in_sight()
	var now: Array[int] = []
	for i in _cells.size():
		_lit[i] = move_toward(_lit[i], 1.0 if i in seen else DARK, step)
		_cells[i].modulate = Color(_lit[i], _lit[i], _lit[i])
		if not i in Keywords.WAITING and (not only_seen or _lit[i] > DARK):  # a que sai de cena apaga antes de sumir
			now.append(i)
	if now != _shown or b_filter.text == "":
		_shown = now
		_arrange()


## Duas colunas, a primeira cheia antes da segunda. Com a lista inteira e em numero impar, a ultima fica no meio da linha dela.
func _arrange() -> void:
	var rows := maxi(1, ceili(_shown.size() / 2.0))
	var high := 24.0 + LINE * rows + FOOT
	super.place(Rect2(_floor.position + Vector2(0, _floor.size.y - high), Vector2(_floor.size.x, high)))
	var wide := (size.x - 24.0) / 2.0
	var last := _shown.size() - 1
	var alone := last > 0 and last % 2 == 0 and _shown.size() == _cells.size() - Keywords.WAITING.size()
	var deep := rows - 1 if alone else rows
	for i in _cells.size():
		var k := _shown.find(i)
		_cells[i].visible = k >= 0
		_cells[i].position = Vector2(22.0 + wide * (k / deep), 18.0 + LINE * (k % deep))
		if alone and k == last:
			_cells[i].position = Vector2(22.0 + wide * 0.5, 18.0 + LINE * deep)
	_none.visible = _shown.is_empty()
	_none.position = Vector2(0, 12)
	_none.size = Vector2(size.x, LINE)
	b_filter.text = "Mostrar todas" if only_seen else "Ocultar as que não estão à vista"
	b_filter.place(Rect2(size.x * 0.5 - 290.0, high - FOOT - 4.0, 580, 68))
