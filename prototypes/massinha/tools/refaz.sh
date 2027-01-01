#!/bin/bash
# Refaz as três maquetes de massinha do zero. Uso, na raiz do projeto: bash prototypes/massinha/tools/refaz.sh
# 1) tira a planta da tela do jogo; 2) gera as texturas; 3) desenha A, B e C em docs/art-previews/massinha-2027-01-01/
set -e
cd "$(dirname "${BASH_SOURCE[0]}")/../../.."
P=prototypes/massinha; S=docs/art-previews/massinha-2027-01-01; mkdir -p debug/out $S
[ -e override.cfg ] && { echo "já existe um override.cfg: tire-o antes"; exit 1; }
trap 'rm -f override.cfg' EXIT
tela() { timeout 110 xvfb-run -a -s "-screen 0 1080x1920x24" godot "$@" > debug/out/maquete.log 2>&1 || { tail -5 debug/out/maquete.log; exit 1; }; }
V="--rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --resolution 1080x1920 --position 0,0"
cp $P/tools/planta.gd debug/out/maq.gd
printf '[autoload]\nMaq="*res://debug/out/maq.gd"\n[display]\nwindow/size/window_width_override=1080\nwindow/size/window_height_override=1920\n' > override.cfg
tela --path . $V --fixed-fps 10 -- demo=mesa roteiro=video
rm -f override.cfg
[ -f $P/tex/massa_n.png ] || python3 $P/tools/gera.py
for o in A B C; do python3 $P/tools/maquete.py $o & done; wait
godot --headless --path $P --import > /dev/null 2>&1
for o in A B C; do tela --path $P $V maquete.tscn -- op=$o; ffmpeg -v error -y -i debug/out/maquete_$o.png -q:v 1 $S/opcao-$o.jpg; done
echo "prontas em $S"
