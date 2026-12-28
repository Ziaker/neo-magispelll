#!/bin/bash
# Instala o Blender 5.2 sem janela (o módulo oficial bpy) na nuvem e cria o comando blender-py.
# Só é preciso para os gestos dos personagens; por isso não roda no começo da sessão.
# Uso: bash tools/nuvem/blender.sh && blender-py meu_programa.py    (dentro dele: import bpy)
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
CASA=/opt/blender-py
LOG=/tmp/blender-nuvem.log
SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
rm -f "$LOG"
falha() { echo "BLENDER: falhou em \"$1\". Últimas linhas de $LOG:"; tail -8 "$LOG"; exit 1; }

PACOTES="xvfb xauth libegl1 libgl1 libgl1-mesa-dri mesa-vulkan-drivers libxi6 libxxf86vm1 libxfixes3 libxrender1 libsm6 libice6 libxkbcommon0 libgomp1"
if ! dpkg -s $PACOTES >/dev/null 2>&1; then
	{ $SUDO apt-get update; $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $PACOTES; } >> "$LOG" 2>&1
	dpkg -s $PACOTES >/dev/null 2>&1 || falha "pacotes do Ubuntu"
fi
if ! "$CASA/bin/python" -c "import bpy, cv2, PIL" >/dev/null 2>&1; then
	{ $SUDO mkdir -p "$CASA" && $SUDO chown "$(id -u)" "$CASA" && uv venv --clear --python 3.13 "$CASA"; } >> "$LOG" 2>&1 || falha "Python 3.13"
	uv pip install --python "$CASA/bin/python" bpy==5.2.2 opencv-python-headless pillow >> "$LOG" 2>&1 || falha "baixar o bpy"
fi
# NEO diz aos programas de prototypes/visual_base/tools onde está o projeto
printf '#!/bin/bash\nexport NEO="%s"\nexec xvfb-run -a "%s/bin/python" "$@"\n' "$RAIZ" "$CASA" | $SUDO tee /usr/local/bin/blender-py >/dev/null
$SUDO chmod 755 /usr/local/bin/blender-py
blender-py -c "import bpy; print('BLENDER: pronto,', bpy.app.version_string)" 2>> "$LOG" || falha "abrir o bpy"
