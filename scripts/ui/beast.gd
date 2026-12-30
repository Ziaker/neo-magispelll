class_name Beast
extends DrawnFoe
## A Besta "Mandibulas": um olho dentro de uma boca, com as arcadas como palpebras. Os quinze gestos foram animados no
## Blender e conferidos no Motion Lens (prototypes/visual_base/tools/besta_mandibulas).

const MODEL := preload("res://assets/models/mandibulas.glb")
const SHARDS := [7, 7, 5, 2]           ## em quantos cacos se parte cada peca: arcadas, olho e pupila
const LETS_GO := [0.676, 0.71, 0.76]  ## quando ela solta a carta em cada lancamento
const THRUST := [2400.0, 3200.0, 5000.0]  ## e quanto do embalo do gesto o voo aproveita: a chicotada do Giro sai com quase todo


func _scene() -> PackedScene:
	return MODEL


func _icon() -> void:
	var data := _data()
	_cut_pieces(data.pecas, _draw_body(data, "besta", {}), int(data.filas) * 4)


func _span(view: Transform3D) -> Rect2:
	return _rest_span(view)


## Seis formas de cada peca, na ordem de exporta.py.
func _shape(aid: PackedVector3Array) -> void:
	var looks := PackedVector4Array()
	for i in range(0, 24, 4):
		looks.append(Vector4(aid[i / 3][i % 3], aid[(i + 1) / 3][(i + 1) % 3], aid[(i + 2) / 3][(i + 2) % 3], aid[(i + 3) / 3][(i + 3) % 3]))
	_param("looks", looks)


func _release(version: int) -> float:
	return LETS_GO[version]


## A carta fica entre os dentes: na mesma camada do rosto, quem esta na frente e a profundidade que diz.
func wind_up(card: Card, version: int) -> void:
	card.front = Throws.OVER_ALL
	card.thrust = THRUST[version]
	card.leads = version != 1  # no Rasante e no Cometa ela sai por cima da boca, que se abre ou estala atras dela
	if card.leads:
		get_tree().create_timer(LETS_GO[version] - 0.05, false).timeout.connect(func() -> void: card.front = Throws.OVER_ALL + 1.0)
	await super(card, version)
	await get_tree().process_frame  # o ultimo passo do gesto aparece antes do primeiro do voo
	if version == 1:
		card.twirl *= 2.0     # e continua o giro dele
	if not card.leads:
		card.front = Card.FLYING


## Ela vira e tomba junto com a boca; de frente para a camera, um canto dela atravessaria os dentes.
func _place_held(delta: float) -> void:
	super(delta)
	var at := _skeleton.get_bone_global_pose(_carta).basis
	var size := _held.global_transform.basis.get_scale().x
	_held.global_transform.basis = (_model.global_transform.basis.orthonormalized() * at.orthonormalized() * Basis(Vector3.UP, PI)).scaled_local(Vector3.ONE * size)


func shards(part: PackedVector2Array) -> int:
	return SHARDS[_parts.find(part)]
