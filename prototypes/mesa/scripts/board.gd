class_name Board
extends RefCounted
## A roleta do Spotlight: de 1 a 3 numeros que giram e param no vao entre as duas fileiras. Quem desenha
## e o shader da mesa.

const GOOD := Color("6CC47A")          ## vale o triplo
const BAD := Color("D45D4A")           ## vale 1
const ROLL := 1.10                     ## quanto o primeiro numero gira
const STAGGER := 0.28                  ## e quanto cada um dura a mais que o anterior
const FIRST := 2                       ## numeros da roleta: 2 a 10
const NUMBERS := 9

signal settled                         ## o ultimo numero parou

var mat: ShaderMaterial
## "at" e a posicao em casas (inteiro = parado naquele numero, a partir de 2), "good" se vale o triplo ou 1,
## e "rest" o quanto ele ja parou, de 0 a 1.
var reels: Array[Dictionary] = []
var _time := 0.0


func _init(table: ShaderMaterial) -> void:
	mat = table
	for p in [["good", GOOD], ["bad", BAD], ["digits", Kit.FIELD]]:
		mat.set_shader_parameter(p[0], p[1])
	_show()


## Gira e para nos numeros dados: [[7, true], [4, false]] = 7 vale o triplo e 4 vale 1. De 1 a 3.
func spin(numbers: Array) -> void:
	_time = 0.0
	var before := reels
	reels = []
	for i in numbers.size():
		var from: float = before[i]["at"] if i < before.size() else float(randi() % NUMBERS)
		var stop := float(numbers[i][0] - FIRST)
		# Sempre para a frente, varias voltas inteiras e a parada no numero certo.
		var turns := (2.0 + i) * NUMBERS + fposmod(stop - from, NUMBERS)
		reels.append({"from": from, "turns": turns, "at": from, "good": numbers[i][1], "rest": 0.0})


func step(delta: float) -> void:
	if reels.is_empty() or reels.back()["rest"] >= 1.0:
		return
	_time += delta
	for i in reels.size():
		var r := reels[i]
		var span := ROLL + STAGGER * i
		var t := clampf(_time / span, 0.0, 1.0)
		r["at"] = fposmod(r["from"] + r["turns"] * (1.0 - pow(1.0 - t, 3.0)), NUMBERS)
		r["rest"] = clampf((_time - span) / 0.16, 0.0, 1.0)
	_show()
	if reels.back()["rest"] >= 1.0:
		settled.emit()


func _show() -> void:
	var data := PackedVector4Array()
	var good := []
	for i in 3:
		var here := i < reels.size()
		var x := (i - (reels.size() - 1) * 0.5) * Arena.SLOT_X
		data.append(Vector4(x, reels[i]["at"], reels[i]["rest"], 1.0) if here else Vector4.ZERO)
		good.append(here and reels[i]["good"])
	mat.set_shader_parameter("reel", data)
	mat.set_shader_parameter("reel_good", good)
