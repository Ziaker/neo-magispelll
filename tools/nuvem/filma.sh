#!/bin/bash
# Grava uma cena de debug em vídeo na nuvem.
# Uso: bash tools/nuvem/filma.sh NOME demo=coringa rival=1 ...   ->  debug/out/NOME.mp4 e NOME.log
# Opções por variável: TAMANHO=1080x1920 (padrão; 540x960 grava mais rápido), LIMITE=900 (segundos), METODO=mobile ou gl_compatibility,
# CENA=res://... abre outra cena no lugar do jogo (protótipos)
[ $# -ge 2 ] || { sed -n 2,5p "$0"; exit 2; }
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
NOME=$1; shift
TAMANHO=${TAMANHO:-1080x1920}
METODO=${METODO:-mobile}
S="$RAIZ/debug/out"
mkdir -p "$S"; touch "$S/.gdignore"  # o Godot não importa o que sai daqui
rm -f "$S/$NOME.avi" "$S/$NOME.mp4" "$S/$NOME.log"
INICIO=$SECONDS
DRIVER=vulkan; [ "$METODO" = gl_compatibility ] && DRIVER=opengl3
# o gravador do Godot usa o tamanho do projeto, que só o override.cfg troca
trap 'rm -f "$RAIZ/override.cfg"' EXIT
printf '[display]\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\n' "${TAMANHO%x*}" "${TAMANHO#*x}" > "$RAIZ/override.cfg"
timeout "${LIMITE:-900}" xvfb-run -a -s "-screen 0 ${TAMANHO}x24" godot --path "$RAIZ" --rendering-method "$METODO" --rendering-driver $DRIVER \
	--audio-driver Dummy --resolution "$TAMANHO" --position 0,0 --fixed-fps 60 --write-movie "$S/$NOME.avi" ${CENA:+"$CENA"} -- "$@" >> "$S/$NOME.log" 2>&1
SAIU=$?
grep -E "ERROR|CONFERE" "$S/$NOME.log" | grep -v "still in use" | head -20
[ -s "$S/$NOME.avi" ] || { echo "sem vídeo (saída $SAIU):"; tail -15 "$S/$NOME.log"; exit 1; }
ffmpeg -v error -y -i "$S/$NOME.avi" -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac -movflags +faststart "$S/$NOME.mp4" && rm -f "$S/$NOME.avi"
echo "$S/$NOME.mp4: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$S/$NOME.mp4") s de vídeo, gravado em $((SECONDS - INICIO)) s (saída $SAIU)"
