#!/usr/bin/env bash
# Preparazione una tantum su Linux; nessun download durante l'avvio sul cliente.
set -euo pipefail
NODE_VERSION="22.22.0"
CODEX_VERSION="0.174.0"
PROVA=0
WITH_CLAUDE=0
USB=""
for arg in "$@"; do
    case "$arg" in
        --prova) PROVA=1 ;;
        --with-claude) WITH_CLAUDE=1 ;;
        --*) echo "Opzione sconosciuta: $arg"; exit 1 ;;
        *) if [ -n "$USB" ]; then echo "Specifica una sola destinazione."; exit 1; fi; USB="$arg" ;;
    esac
done
if [ -z "$USB" ]; then
    echo "Uso: bash setup.sh [--prova] [--with-claude] /percorso/drive"
    exit 1
fi
if [ "$(uname -sm)" != "Linux x86_64" ]; then
    echo "La preparazione richiede Linux x64."; exit 1
fi
for command in curl unzip tar sha256sum realpath; do
    command -v "$command" >/dev/null || { echo "Manca $command sul PC di preparazione."; exit 1; }
done
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USB="$(realpath -m -- "$USB")"
case "$SCRIPT_DIR/" in "$USB/"*) echo "Destinazione non valida: usa una sottocartella dedicata o la chiavetta."; exit 1 ;; esac
if [ "$USB" = "$HOME" ] || [ "$USB" = "/" ]; then echo "Destinazione troppo ampia."; exit 1; fi
if [ "$PROVA" -eq 1 ]; then
    mkdir -p "$USB"
elif [ ! -d "$USB" ]; then
    echo "Monta prima la chiavetta, oppure usa --prova per una cartella locale."; exit 1
fi
STAGING=$(mktemp -d /tmp/nerd-herd-build-XXXXXX)
trap 'rm -rf -- "$STAGING"' EXIT
echo "==> Nerd Herd in: $USB (Node $NODE_VERSION, Codex $CODEX_VERSION)"
mkdir -p "$USB"/{bin/{linux,win},tools/{linux,win},app,config/.codex,config/.claude/skills,temp/rapporti}

download_node() {
    local platform="$1" archive="$2" folder="$3"
    if [ -e "$USB/bin/$platform/$folder" ]; then
        echo "==> Node $platform gia presente, verifico a fine setup."
        return
    fi
    curl -fSL --retry 2 "https://nodejs.org/dist/v$NODE_VERSION/$archive" -o "$STAGING/$archive"
    curl -fsSL --retry 2 "https://nodejs.org/dist/v$NODE_VERSION/SHASUMS256.txt" -o "$STAGING/checksums"
    (cd "$STAGING" && awk -v name="$archive" '$2 == name { print; found=1 } END { if (!found) exit 1 }' checksums | sha256sum --check --status)
    if [ "$platform" = linux ]; then tar -xJf "$STAGING/$archive" -C "$STAGING";
    else unzip -q "$STAGING/$archive" -d "$STAGING"; fi
    cp -rL "$STAGING/$folder" "$USB/bin/$platform/$folder"
}
download_node linux "node-v$NODE_VERSION-linux-x64.tar.xz" "node-v$NODE_VERSION-linux-x64"
download_node win "node-v$NODE_VERSION-win-x64.zip" "node-v$NODE_VERSION-win-x64"
NODE_BIN="$USB/bin/linux/node-v$NODE_VERSION-linux-x64/bin/node"
NPM_CLI="$USB/bin/linux/node-v$NODE_VERSION-linux-x64/lib/node_modules/npm/bin/npm-cli.js"
export PATH="$(dirname "$NODE_BIN"):$PATH"
export NPM_CONFIG_CACHE="$STAGING/npm-cache"

install_agent() {
    local platform="$1" name="$2" package="$3" target="$4"
    local dest="$USB/tools/$platform/$name"
    if [ -d "$dest/node_modules" ]; then
        echo "==> $name $platform gia presente; non sovrascrivo."
        return
    fi
    local stage="$STAGING/$platform-$name"
    mkdir -p "$stage"
    echo "==> Preparo $name per $target..."
    "$NODE_BIN" "$NPM_CLI" install --prefix "$stage" --os="$target" --cpu=x64 \
        --include=optional --ignore-scripts --no-audit --no-fund "$package"
    mkdir -p "$dest"
    cp -rL "$stage/." "$dest/"
}
install_agent linux codex "@openai/codex@$CODEX_VERSION" linux
install_agent win codex "@openai/codex@$CODEX_VERSION" win32
if [ "$WITH_CLAUDE" -eq 1 ]; then
    install_agent linux claude-code "@anthropic-ai/claude-code" linux
    install_agent win claude-code "@anthropic-ai/claude-code" win32
fi

echo "==> Copio lanciatori e procedure; conservo credenziali e configurazioni."
for file in start.sh start.bat autorun.inf banner.txt banner-small.txt README.md; do
    cp "$SCRIPT_DIR/$file" "$USB/$file"
done
cp "$SCRIPT_DIR"/app/*.mjs "$USB/app/"
cp "$SCRIPT_DIR/app/package.json" "$SCRIPT_DIR/app/package-lock.json" "$USB/app/"
echo "==> Preparo il generatore QR sulla chiavetta..."
"$NODE_BIN" "$NPM_CLI" ci --prefix "$USB/app" --omit=dev --ignore-scripts --no-bin-links --no-audit --no-fund
cp -rL "$SCRIPT_DIR/config/.claude/skills/." "$USB/config/.claude/skills/"
for file in .claude/CLAUDE.md .codex/AGENTS.md .codex/config.toml; do
    if [ ! -f "$USB/config/$file" ]; then cp "$SCRIPT_DIR/config/$file" "$USB/config/$file"; fi
done

echo "==> Verifico i pacchetti per entrambi i sistemi..."
"$NODE_BIN" "$USB/app/verify-bundle.mjs" "$USB" "$CODEX_VERSION"
bash "$USB/start.sh" --check
if [ "$PROVA" -eq 0 ]; then sync; fi
echo
echo "Pronta in: $USB"
echo "1. Avvia start.sh e scegli A per accedere con ChatGPT dal telefono, oppure K per la chiave API."
echo "2. Espelli la chiavetta. Sul PC successivo: start.bat (Windows) o bash start.sh (Linux)."
echo "Accesso e sessioni restano sul drive. Il login effettivo richiede il tuo intervento."
