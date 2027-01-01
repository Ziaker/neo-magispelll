#!/bin/bash
# Gera o APK de teste, com o medidor de desempenho. Trabalha numa copia: o jogo nao muda.
#   bash tools/android/gera.sh [saida.apk]
# Precisa do Godot 4.7.2 com os modelos de exportacao do Android, do java e do apksigner (no Ubuntu: apt install apksigner adb).
# A assinatura e de teste, feita na hora em ~/.android: nao serve para a loja.
set -e
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
SAIDA=$(realpath -m "${1:-$RAIZ/debug/out/neo-magispelll-teste.apk}")
SDK=${ANDROID_HOME:-/usr/lib/android-sdk}
JAVA=$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")
CHAVE=$HOME/.android/debug.keystore
COPIA=$(mktemp -d); trap 'rm -rf "$COPIA"' EXIT
mkdir -p "$(dirname "$SAIDA")" "$HOME/.android" "$HOME/.config/godot"
[ -f "$CHAVE" ] || keytool -genkeypair -keyalg RSA -keysize 2048 -validity 10000 -alias androiddebugkey -storepass android -keypass android -dname "CN=Android Debug,O=Android,C=US" -keystore "$CHAVE" 2>/dev/null

cp -r "$RAIZ"/{assets,scripts,shaders,main.tscn,project.godot,.godot} "$COPIA/"
cp "$RAIZ/tools/android/medidor.gd" "$COPIA/medidor.gd"
printf '\n[autoload]\n\nMedidor="*res://medidor.gd"\n' >> "$COPIA/project.godot"
cat > "$COPIA/export_presets.cfg" <<P
[preset.0]

name="Teste"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""
script_export_mode=2

[preset.0.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=1
version/name="0.1.0-teste"
package/unique_name="org.exemplo.neomagispelll.teste"
package/name="Neo Magispelll (teste)"
package/signed=true
screen/immersive_mode=true
shader_baker/enabled=true
permissions/vibrate=true
P
CONF=$HOME/.config/godot/editor_settings-4.7.tres
[ -f "$CONF" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$CONF"
for par in "android_sdk_path=$SDK" "java_sdk_path=$JAVA" "debug_keystore=$CHAVE" "debug_keystore_user=androiddebugkey" "debug_keystore_pass=android"; do
	sed -i "\#^export/android/${par%%=*} = #d" "$CONF"
	printf 'export/android/%s = "%s"\n' "${par%%=*}" "${par#*=}" >> "$CONF"
done
# a versao final do motor e a que mede certo; a assinatura continua sendo a de teste
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$CHAVE GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
# com desenho: sem a placa (--headless) o Godot nao consegue deixar os efeitos prontos dentro do APK
xvfb-run -a -s "-screen 0 640x480x24" godot --path "$COPIA" --rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --export-release "Teste" "$SAIDA"
apksigner verify "$SAIDA" && ls -lh "$SAIDA"
