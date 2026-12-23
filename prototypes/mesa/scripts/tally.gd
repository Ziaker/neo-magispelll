class_name Tally
extends Label
## Total de um lado no golpe: numero grande que anda logo acima da carta e cresce com o valor.

const BOX := Vector2(520, 320)
const GAP := 14.0            ## folga entre o numero e a carta
const TOP := 186.0           ## nunca entra atras do painel da Besta

var rig: Rig
var target: Node3D           ## a carta, ou um ponto quando o slot estava vazio
var side := 0
var paired := false          ## cartas juntas: cada numero fica do seu lado do meio da tela
var nerve := 0.0             ## tremor, em pixels
var _style := LabelSettings.new()


func setup(camera: Rig, follow: Node3D, owner_side: int) -> Tally:
	rig = camera
	target = follow
	side = owner_side
	_style.font = Kit.FONT
	_style.font_color = Kit.hot(side, 0.15)
	_style.outline_color = Kit.VOID
	_style.outline_size = 34
	label_settings = _style
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BOX
	visible = false
	RenderingServer.frame_pre_draw.connect(_follow)
	return self


func show_value(value: int) -> void:
	var power := Combat.force(value)
	text = str(value)
	_style.font_size = int(lerpf(150.0, 280.0, power))
	nerve = 14.0 * power * power
	# Cresce para cima, a partir do pe do numero, sem descer sobre a carta.
	pivot_offset = BOX * 0.5 + Vector2(0, _style.font_size * 0.25)
	visible = true
	pop(1.9)


func pop(from: float, time := 0.16) -> void:
	scale = Vector2.ONE * from
	create_tween().tween_property(self, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## O numero de quem perdeu e jogado para fora, pelo lado do dono.
func fall() -> void:
	target = null
	var out := -1.0 if side == 0 else 1.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", position + Vector2(420.0 * out, 130.0), 0.24)
	tw.tween_property(self, "rotation", 1.1 * out, 0.24)
	tw.tween_property(self, "modulate:a", 0.0, 0.24)


func leave() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	tw.tween_callback(queue_free)


## Roda logo antes do desenho, para o numero nao ficar um quadro atras da carta.
func _follow() -> void:
	if not visible or not is_instance_valid(target):
		return
	var at := Vector2(0, INF)
	if target is Card:
		for p: Vector3 in Card.CORNERS:
			var px := rig.unproject_position(target.body.global_transform * p)
			at = Vector2(at.x + px.x * 0.25, minf(at.y, px.y))
	else:
		at = rig.unproject_position(target.global_position)
	var mid := get_viewport_rect().size.x * 0.5
	var half := Kit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _style.font_size).x * 0.5 + 18.0
	if paired:
		at.x = minf(at.x, mid - half) if side == 0 else maxf(at.x, mid + half)
	at.y = maxf(at.y - GAP - _style.font_size * 0.25, TOP + _style.font_size * 0.36)
	position = at - BOX * 0.5 + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * nerve
