extends RefCounted
## Os quadros do Mago (wizard.gd e mage.gd) sao imagens sem perda, caras de abrir: as proximas de um gesto se abrem em segundo
## plano, e a que nao chegou a tempo se abre na hora. Quem pede recebe sempre o quadro pedido.

const MESA := "res://assets/models/mago_mesa.res"    ## os gestos dele como oponente
const FILM := "res://assets/models/mago_quadros.res"  ## o icone parado, a Gargalha e o Susto

static var _asked := {}          ## arquivos pedidos em segundo plano que ninguem buscou ainda

var _jobs := {}                  ## gesto e indice -> tarefa e a imagem que ela preenche
var _clip := ""
var _at := 0
var _step := 1                   ## de quantos em quantos quadros o gesto anda


## Comeca a ler um arquivo sem parar o jogo.
static func request(path: String) -> void:
	if not _asked.has(path) and not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path) == OK:
		_asked[path] = true


static func fetch(path: String) -> Resource:
	if _asked.erase(path):
		return ResourceLoader.load_threaded_get(path)
	return load(path)


## Solta um arquivo pedido que nao vai mais ser usado.
static func forget(path: String) -> void:
	if _asked.erase(path):
		ResourceLoader.load_threaded_get(path)


## Sempre no mesmo formato: a textura so aceita trocar de imagem assim.
static func decode(frame: PackedByteArray) -> Image:
	var image := Image.new()
	_open(image, frame)
	return image


static func _open(image: Image, frame: PackedByteArray) -> void:
	image.load_webp_from_buffer(frame)
	image.convert(Image.FORMAT_RGBA8)


static func _key(clip: String, at: int) -> String:
	return "%s %d" % [clip, at]


func take(clip: String, at: int, frame: PackedByteArray) -> Image:
	if clip == _clip and at > _at:
		_step = clampi(at - _at, 1, 4)
	_clip = clip
	_at = at
	var key := _key(clip, at)
	if _jobs.has(key):
		var job: Array = _jobs[key]
		if WorkerThreadPool.is_task_completed(job[0]):
			_jobs.erase(key)
			WorkerThreadPool.wait_for_task_completion(job[0])
			return job[1]
	return decode(frame)


## Quantos quadros a frente vale a pena abrir, no passo em que o gesto anda.
func next() -> Array[int]:
	return [_step, _step + 1, maxi(_step * 2, 3)]


## Abre em segundo plano cada [gesto, indice, quadro] da lista e larga o que sobrou de antes.
func ask(wanted: Array) -> void:
	var keep := {}
	for one: Array in wanted:
		var key := _key(one[0], one[1])
		keep[key] = true
		if not _jobs.has(key):
			var image := Image.new()
			_jobs[key] = [WorkerThreadPool.add_task(_open.bind(image, one[2]), true), image]
	for key: String in _jobs.keys():
		if not keep.has(key) and WorkerThreadPool.is_task_completed(_jobs[key][0]):
			WorkerThreadPool.wait_for_task_completion(_jobs[key][0])
			_jobs.erase(key)


## Espera tudo o que esta aberto. Obrigatorio antes de sair da arvore.
func drop() -> void:
	for job: Array in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job[0])
	_jobs.clear()
