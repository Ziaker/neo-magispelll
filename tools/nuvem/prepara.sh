#!/bin/bash
# Prepara a máquina da nuvem (Claude Code na web). Roda sozinho no começo de cada sessão, por .claude/settings.json.
# No PC não faz nada. Pode ser chamado de novo à vontade: só instala o que falta.
[ "$CLAUDE_CODE_REMOTE" = "true" ] || [ "$1" = "--forca" ] || exit 0

VERSAO=4.7.2-stable
SOMA=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
LOG=/tmp/prepara-nuvem.log
SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
rm -f "$LOG"
falha() { echo "NUVEM: falhou em \"$1\". Últimas linhas de $LOG:"; tail -5 "$LOG"; exit 0; }

# tela virtual, Vulkan por software e vídeo
PACOTES="xvfb xauth mesa-vulkan-drivers libgl1-mesa-dri libvulkan1 libx11-6 libxext6 libxrender1 libxcursor1 libxinerama1 libxrandr2 libxi6 libxkbcommon0 libfontconfig1 ffmpeg unzip"
if ! dpkg -s $PACOTES >/dev/null 2>&1; then
	{ $SUDO apt-get update; $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $PACOTES; } >> "$LOG" 2>&1
	dpkg -s $PACOTES >/dev/null 2>&1 || falha "pacotes do Ubuntu"
fi

# Godot, com a soma oficial conferida
if ! godot --version 2>/dev/null | grep -q "^4\.7\.2\.stable"; then
	T=$(mktemp -d)
	curl -fsSL --retry 3 -o "$T/godot.zip" "https://github.com/godotengine/godot/releases/download/$VERSAO/Godot_v${VERSAO}_linux.x86_64.zip" >> "$LOG" 2>&1 || falha "baixar o Godot"
	echo "$SOMA  $T/godot.zip" | sha512sum --check --status || falha "conferir o Godot baixado"
	unzip -q -o "$T/godot.zip" -d "$T" >> "$LOG" 2>&1 && $SUDO install -m 755 "$T/Godot_v${VERSAO}_linux.x86_64" /usr/local/bin/godot || falha "instalar o Godot"
	rm -rf "$T"
fi

# Python das folhas de quadros e dos geradores de desenho
python3 -c "import cv2, numpy, PIL" 2>/dev/null || python3 -m pip install --quiet --break-system-packages opencv-python-headless numpy pillow >> "$LOG" 2>&1 || falha "pacotes do Python"

# DeepSeek Flash (Command Code), só quando a chave foi configurada no ambiente da nuvem
if [ -n "$COMMAND_CODE_API_KEY" ]; then
	bash "$RAIZ/tools/nuvem/deepseek.sh" || true
fi

# a primeira importação do projeto
if [ ! -f "$RAIZ/.godot/global_script_class_cache.cfg" ]; then
	timeout 400 godot --headless --path "$RAIZ" --import >> "$LOG" 2>&1
	[ -f "$RAIZ/.godot/global_script_class_cache.cfg" ] || falha "importar o projeto"
fi
echo "NUVEM: pronta. Godot $(godot --version), projeto importado. Testes: godot --headless --path . -s res://tests/run_tests.gd. Vídeo: bash tools/nuvem/filma.sh NOME demo=... (ver README.md)."
