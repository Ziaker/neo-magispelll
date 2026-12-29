class_name Options
extends Plate
## As opcoes da partida, dentro da pausa: uma linha por assunto, e a escolhida acesa.

signal picked(row: int, choice: int)       ## o numero dado a linha em build()

const LABEL := 250.0

var _choices := []             ## uma lista de botoes por linha
var _rows := []                ## e o numero de cada linha
var _labels: Array[Label] = []


## Cada linha: numero, nome e escolhas.
func build(rows: Array) -> Options:
	setup(Rect2())
	mouse_filter = Control.MOUSE_FILTER_STOP
	paper = 1.0
	for row in rows:
		var r: int = row[0]
		_rows.append(r)
		_name(row[1])
		var line: Array[Plate] = []
		for i in row[2].size():
			var b := Plate.new().setup(Rect2(), row[2][i], 32, true)
			b.pressed.connect(func(): picked.emit(r, i))
			add_child(b)
			line.append(b)
		_choices.append(line)
	return self


func _name(t: String) -> void:
	var p := Label.new()
	p.text = t
	p.add_theme_font_override("font", Kit.FONT)
	p.add_theme_font_size_override("font_size", 34)
	p.add_theme_color_override("font_color", Kit.CREAM)
	p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	_labels.append(p)


func wear_font() -> void:
	for p in _labels:
		p.add_theme_font_override("font", Kit.FONT)


func place(rect: Rect2) -> void:
	super(rect)
	var step := (rect.size.y - 24.0) / maxf(_labels.size(), 1.0)
	var wide := rect.size.x - LABEL - 24.0
	for i in _labels.size():
		_labels[i].position = Vector2(28, 12.0 + step * i)
		_labels[i].size = Vector2(LABEL - 28.0, step)
	var y := 12.0
	for line in _choices:
		for k in line.size():
			line[k].place(Rect2(LABEL + wide / line.size() * k, y + 7.0, wide / line.size() - 14.0, step - 14.0))
		y += step


## Mostra o que vale agora: numero da linha -> escolha.
func show_values(chosen: Dictionary) -> void:
	for r in _choices.size():
		for i in _choices[r].size():
			_choices[r][i].chosen = i == chosen[_rows[r]]
			_choices[r][i].queue_redraw()
