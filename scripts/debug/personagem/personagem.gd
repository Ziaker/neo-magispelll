extends Node3D
## Prototipo da tela de escolha de personagem, em tres opcoes. Abre direto nela, sem partida nenhuma:
##   CENA=res://scripts/debug/personagem/personagem.tscn bash tools/nuvem/filma.sh NOME opcao=1 roteiro=fixo
## opcao=1 Frente a frente, 2 Cartas na mao, 3 Tabuleiro. roteiro=fixo (oponente escolhido) ou sorteio (aleatorio); sem roteiro, joga-se.
## O Mago precisa dos quadros dele, feitos uma vez: gestos ri, susto e repouso de
## prototypes/visual_base/tools/mago_volume/quadros_jogo.py.

const OPCOES := [preload("frente.gd"), preload("cartas.gd"), preload("tabuleiro.gd")]


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not preload("mago.gd").ha():
		push_error("faltam os quadros do Mago: rode quadros_jogo.py com repouso, ri e susto")
		get_tree().quit(1)
		return
	add_child(OPCOES[clampi(int(args.get("opcao", 1)) - 1, 0, 2)].new().setup(args))
