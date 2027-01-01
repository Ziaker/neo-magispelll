<img src="assets/icon.svg" width="64" height="64" alt="">

# Neo Magispelll

Refação do Magispelll em Godot 4.7 (GDScript), para celular. As regras estão em [docs/GDD.md](docs/GDD.md).

## Estrutura

| Pasta | O que tem |
|---|---|
| `scripts/core/` | Motor de regras, sem nada visual. `MatchEngine` é a única autoridade: valida (`check`), executa (`apply`) e avisa por eventos (`event_emitted`) |
| `scripts/characters/` | Um arquivo por personagem: Mago, Besta, Anjo e Mosqueteiro |
| `scripts/ai/` | IA, portada do original. Só usa o que um humano veria |
| `main.tscn` + `scripts/ui/` + `shaders/` | O jogo em si: mesa, cartas, lançamentos e efeitos |
| `scripts/debug/` + `tools/ai_lab.gd` | Laboratório de testes da IA |
| `tests/` | Testes das regras |
| `prototypes/` | Protótipos visuais, em projetos Godot separados |

A interface chama `check`, `apply` e `legal_actions`, e anima a partir dos eventos. Os eventos nunca mostram a face de uma carta oculta.

## Testes

Na primeira vez, e sempre que criar um arquivo com `class_name`, rode antes `godot --headless --path . --import`.

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

## Laboratório da IA

Lê [debug/ai_lab.json](debug/ai_lab.json). Qualquer opção pode ser trocada na linha de comando, depois de `--`:

```bash
# todos os confrontos, 100 partidas cada (configuração padrão)
godot --headless --path . --script res://tools/ai_lab.gd

# uma partida, mostrando cada decisão da IA
godot --headless --path . --script res://tools/ai_lab.gd -- --all_matchups=false --p1=mago --p2=anjo --games=1 --log=trace

# o que cada IA faria em uma situação montada
godot --headless --path . --script res://tools/ai_lab.gd -- --config=res://debug/scenarios/besta_combat.json

# rever uma partida salva
godot --headless --path . --script res://tools/ai_lab.gd -- --mode=replay --replay=res://debug/out/mago-besta-1.json
```

| Opção | Para que serve |
|---|---|
| `mode` | `matches` (partidas), `decision` (uma decisão) ou `replay` |
| `p1`, `p2`, `all_matchups` | Personagens, ou todos os confrontos |
| `games`, `seed` | Quantidade e semente. A mesma semente repete a mesma partida |
| `log` | `summary` (só números), `actions` (cada evento) ou `trace` (cada decisão e o que a IA descartou antes dela) |
| `match` | Opções da partida: `deck`, `monster_cards`, `discard_limit`, `draw_limit`, `auto_shuffle` |
| `profiles` | Ajustes da IA de cada jogador, ex.: `[{"counter_chance": 1.0}, {}]`. As opções estão em `AiPlayer.DEFAULT_PROFILE` |
| `scenario` | Situação inicial: fase, turno, mãos, campos, vidas. Formato em `scripts/debug/scenario.gd` |
| `max_actions` | Limite de ações antes de considerar a partida travada |
| `save_replays` | Salva todas as partidas em `debug/out/`. As que dão problema são salvas sempre |

O laboratório acusa partida travada, ação ilegal proposta pela IA e carta perdida ou duplicada, e termina com erro se achar alguma.

## Trabalhar na nuvem

O repositório abre direto no [Claude Code na web](https://claude.ai/code). No começo de cada sessão, `.claude/settings.json` chama [tools/nuvem/prepara.sh](tools/nuvem/prepara.sh), que instala o Godot 4.7.2 para Linux, a tela virtual, o Vulkan por software e o ffmpeg, e importa o projeto. No PC ele não faz nada.

```bash
# vídeo de uma cena de debug, em debug/out/coringa.mp4 (o registro fica em coringa.log)
bash tools/nuvem/filma.sh coringa demo=coringa rival=1

# folha de quadros do vídeo, para conferir
python3 tools/nuvem/folha.py debug/out/coringa.mp4 debug/out/coringa.jpg
```

Para mexer nos gestos dos personagens, que são feitos no Blender 5.2:

```bash
# instala o Blender sem janela (o módulo bpy) e cria o comando blender-py
bash tools/nuvem/blender.sh

# prova: abre os personagens, desenha um quadro e compara os gestos exportados com os do jogo
blender-py tools/nuvem/testa_blender.py
```

Para usar o DeepSeek Flash (Command Code) na nuvem, libere `api.commandcode.ai` na rede do ambiente em `claude.ai/code` e configure a chave da API como `COMMAND_CODE_API_KEY` (ou como Network Secret para `api.commandcode.ai`, com um valor não vazio em `COMMAND_CODE_API_KEY` — nunca coloque a chave no Git). Com a variável definida, `prepara.sh` já instala o CLI e cria o comando `deepseek-cmd`:

```bash
# instala (se ainda não rodou) e testa a chave e a conexão com api.commandcode.ai
bash tools/nuvem/deepseek.sh

# chama o DeepSeek V4.1 Flash com esforço high (padrão; sobrescreva com DEEPSEEK_MODEL e DEEPSEEK_EFFORT)
deepseek-cmd -p "escreva os testes para ..."
```

Para jogar de outro personagem, só por debug: `voce=0` (Mago), `1` (Besta), `2` (Anjo) ou `3` (Mosqueteiro), junto com `rival=`. Vale no jogo aberto e em qualquer cena, e não grava opções nem estatísticas:

```bash
godot --path . -- voce=2 rival=3
```

As cenas de debug e as opções delas estão no começo de [scripts/debug/demo.gd](scripts/debug/demo.gd). A pasta `debug/out/` não vai para o repositório.

## APK de teste para Android

`bash tools/android/gera.sh` gera `debug/out/neo-magispelll-teste.apk`, com um medidor de desempenho no alto da tela (um toque nele abre o resumo). Trabalha numa cópia: o jogo não ganha o medidor. Precisa dos modelos de exportação do Godot 4.7.2 e, no Ubuntu, de `apt install apksigner adb`. O nome do pacote e a assinatura são provisórios e não servem para a loja.
