class_name Musketeer
extends DrawnFoe
## O Mosqueteiro "Na mira": chapeu, dois olhos e o mosquete. Os quinze gestos foram animados no Blender e conferidos no
## Motion Lens (prototypes/visual_base/tools/mosqueteiro_blender).

const MODEL := preload("res://assets/models/mosqueteiro.glb")
const COVER := preload("res://assets/models/mosqueteiro_cover.glb")   ## so o gesto do reforco extra, no mesmo esqueleto
const SHARDS := [5, 7, 2, 2, 3, 5]     ## em quantos cacos se parte cada peca: copa, aba, olhos, cano e boca

const GROW := 1.3                      ## o criador escolheu 30% maior que na animacao
const FOOT := 103.0                    ## do centro ate a boca do mosquete, em pixels, no tamanho da animacao


func _scene() -> PackedScene:
	return MODEL


func _icon() -> void:
	var data := _data()
	var dots := _draw_body(data, "mosqueteiro", {"eye": Vector3(data.olho[0], data.olho[1], data.olho[2])})
	var more := COVER.instantiate()
	var clips: AnimationPlayer = more.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.get_animation_library("").add_animation("cover", clips.get_animation(clips.get_animation_list()[0]))
	more.free()
	_cut_pieces(data.pecas, dots)


## O lugar do rosto na tela e sempre o dele parado: o mosquete girando nao muda onde o golpe cai nem achata os cacos.
func _span(view: Transform3D) -> Rect2:
	return _rest_span(view)


## Fecha, feliz, arregala e triste de cada olho.
func _shape(aid: PackedVector3Array) -> void:
	_param("looks", PackedVector4Array([Vector4(aid[0].x, aid[0].y, aid[0].z, aid[1].x), Vector4(aid[1].y, aid[1].z, aid[2].x, aid[2].y)]))


## A carta fica na frente da boca do mosquete, e nao atras dela.
func wind_up(card: Card, version: int) -> void:
	card.front = 100.0
	await super(card, version)
	card.front = Card.FLYING


func _size() -> float:
	return GROW


## Cresce para cima: a boca do mosquete fica onde estava e nao cobre o leque. No titulo nao ha leque, e ele desce.
func seat(at: Vector2) -> Vector2:
	return AT - Vector2(0, FOOT * (GROW - 1.0)) if at.y < 600.0 else AT + Vector2(0, FOOT * (GROW - 1.0) + 45.0)


func shards(part: PackedVector2Array) -> int:
	return SHARDS[_parts.find(part)]
