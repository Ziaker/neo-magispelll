#!/bin/bash
# Instala o Command Code na nuvem e cria o comando deepseek-cmd (DeepSeek V4.1 Flash, esforço high).
# Em prepara.sh, roda sozinho quando COMMAND_CODE_API_KEY está definido no ambiente da nuvem.
# Nunca coloque a chave no repositório: defina COMMAND_CODE_API_KEY e libere api.commandcode.ai em claude.ai/code.
# Uso: bash tools/nuvem/deepseek.sh && deepseek-cmd -p "sua tarefa"
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
LOG=/tmp/deepseek-nuvem.log
SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
rm -f "$LOG"
falha() { echo "DEEPSEEK: falhou em \"$1\". Últimas linhas de $LOG:"; tail -8 "$LOG"; exit 1; }

if [ "$(uname -s)" != "Linux" ]; then
	echo "DEEPSEEK: este script é para a nuvem Linux."
	exit 0
fi

# command-code exige Node >= 22
NODE_OK=0
if command -v node >/dev/null 2>&1; then
	MAIOR=$(node -p "process.versions.node.split('.')[0]" 2>/dev/null || echo 0)
	[ "$MAIOR" -ge 22 ] && NODE_OK=1
fi
if [ "$NODE_OK" -eq 0 ]; then
	{
		curl -fsSL https://deb.nodesource.com/setup_22.x | $SUDO -E bash -
		$SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends nodejs
	} >> "$LOG" 2>&1 || falha "instalar o Node 22"
fi

# CLI do Command Code
if ! command -v command-code >/dev/null 2>&1; then
	PREFIXO=$(npm prefix -g 2>/dev/null || echo "")
	if [ -n "$PREFIXO" ] && [ -w "$PREFIXO" ] && { [ ! -d "$PREFIXO/lib/node_modules" ] || [ -w "$PREFIXO/lib/node_modules" ]; }; then
		npm install -g --no-audit --no-fund command-code >> "$LOG" 2>&1 || falha "instalar o command-code"
	else
		$SUDO npm install -g --no-audit --no-fund command-code >> "$LOG" 2>&1 || falha "instalar o command-code"
	fi
fi

# wrapper padrão: DeepSeek V4.1 Flash com esforço high (pode trocar por DEEPSEEK_MODEL e DEEPSEEK_EFFORT)
$SUDO tee /usr/local/bin/deepseek-cmd >/dev/null << 'EOF'
#!/bin/bash
MODELO="${DEEPSEEK_MODEL:-deepseek/deepseek-v4.1-flash}"
ESFORCO="${DEEPSEEK_EFFORT:-high}"
if [ -z "$COMMAND_CODE_API_KEY" ]; then
	echo "DEEPSEEK: defina COMMAND_CODE_API_KEY no ambiente da nuvem (claude.ai/code) antes de usar." >&2
	exit 1
fi
exec command-code \
	--model "$MODELO" \
	--effort "$ESFORCO" \
	--no-session \
	--skip-onboarding \
	--no-auto-update \
	"$@"
EOF
$SUDO chmod 755 /usr/local/bin/deepseek-cmd

VERSAO=$(command-code --version 2>> "$LOG" || echo "desconhecida")
if [ -z "$COMMAND_CODE_API_KEY" ]; then
	echo "DEEPSEEK: command-code $VERSAO instalado, mas falta definir COMMAND_CODE_API_KEY e liberar api.commandcode.ai em claude.ai/code."
	exit 0
fi

if timeout 30 command-code --no-auto-update status >> "$LOG" 2>&1; then
	echo "DEEPSEEK: pronto (command-code $VERSAO), modelo ${DEEPSEEK_MODEL:-deepseek/deepseek-v4.1-flash} (${DEEPSEEK_EFFORT:-high})."
else
	echo "DEEPSEEK: command-code $VERSAO instalado, mas a conexão/chave falhou (confira COMMAND_CODE_API_KEY e a liberação de api.commandcode.ai). Últimas linhas de $LOG:"
	tail -8 "$LOG"
	exit 1
fi
