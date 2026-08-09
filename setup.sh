#!/usr/bin/env bash
# Nerd Herd — prepara la chiavetta di assistenza.
#
#   bash setup.sh /media/$USER/NERDHERD     scrive sulla chiavetta (exFAT)
#   bash setup.sh --prova ./prova-drive     costruisce in una cartella locale
#                                           (per provare senza chiavetta)
#
# Da eseguire su una macchina LINUX con curl e unzip: la tua, non quella del
# cliente. Scarica Node.js per Linux e per Windows e installa gli agenti.
set -euo pipefail

NODE_VERSION="22.14.0"
STAGING="/tmp/nerd-herd-staging"
PROVA=0

if [ "${1:-}" = "--prova" ]; then
    PROVA=1
    shift
fi
USB="${1:-}"
if [ -z "$USB" ]; then
    echo "Uso: bash setup.sh /percorso/chiavetta"
    echo "     bash setup.sh --prova ./cartella-di-prova"
    exit 1
fi

if [ "$PROVA" -eq 1 ]; then
    mkdir -p "$USB"
    USB="$(cd "$USB" && pwd)"
    echo "==> MODALITA' PROVA: costruisco in una cartella locale, non su chiavetta"
elif [ ! -d "$USB" ]; then
    echo "Errore: $USB non e' una cartella. Monta prima la chiavetta."
    echo "(per provare senza chiavetta: bash setup.sh --prova ./prova-drive)"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Nerd Herd — preparazione in: $USB"
echo "    Node.js: $NODE_VERSION      staging: $STAGING"
echo ""

# ── copia risolvendo i symlink (exFAT non li supporta) ───────────────
copy_resolved() {
    rm -rf "$2"
    cp -rL "$1" "$2"
}

# ── struttura delle cartelle ─────────────────────────────────────────
echo "==> Creo la struttura..."
mkdir -p "$USB"/{bin/{win,linux},tools/{win/{claude-code,codex},linux/{claude-code,codex}},config/.claude/skills,config/.codex,temp/rapporti}

# residui di configurazione corrotta da esecuzioni precedenti
rm -f "$USB/config/.claude/.claude.json" "$USB/config/.claude/.credentials.json" 2>/dev/null || true
mkdir -p "$STAGING"/{node-linux,tools-linux/{claude-code,codex},tools-win/{claude-code,codex}}

# ── Node.js per Linux ────────────────────────────────────────────────
if [ ! -d "$USB/bin/linux/node-v${NODE_VERSION}-linux-x64" ]; then
    echo "==> Scarico Node.js $NODE_VERSION per Linux..."
    curl -fSL --progress-bar \
        "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
        | tar -xJ -C "$STAGING/node-linux/"
    echo "==> Copio Node.js Linux (risolvo i symlink)..."
    copy_resolved "$STAGING/node-linux/node-v${NODE_VERSION}-linux-x64" \
                  "$USB/bin/linux/node-v${NODE_VERSION}-linux-x64"
else
    echo "==> Node.js Linux gia' presente, salto."
fi

# ── Node.js per Windows ──────────────────────────────────────────────
if [ ! -d "$USB/bin/win/node-v${NODE_VERSION}-win-x64" ]; then
    echo "==> Scarico Node.js $NODE_VERSION per Windows..."
    TMP_ZIP=$(mktemp /tmp/node-win-XXXXXX.zip)
    curl -fSL --progress-bar \
        "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-win-x64.zip" \
        -o "$TMP_ZIP"
    unzip -q "$TMP_ZIP" -d "$USB/bin/win/"
    rm "$TMP_ZIP"
else
    echo "==> Node.js Windows gia' presente, salto."
fi

LINUX_NPM="$STAGING/node-linux/node-v${NODE_VERSION}-linux-x64/bin/npm"
if [ ! -x "$LINUX_NPM" ]; then
    # Node era gia' sulla chiavetta: uso quello per gli npm install
    LINUX_NPM="$USB/bin/linux/node-v${NODE_VERSION}-linux-x64/bin/npm"
    export PATH="$USB/bin/linux/node-v${NODE_VERSION}-linux-x64/bin:$PATH"
else
    export PATH="$STAGING/node-linux/node-v${NODE_VERSION}-linux-x64/bin:$PATH"
fi

# ── agenti per Linux ─────────────────────────────────────────────────
installa() {   # $1=staging $2=destinazione $3=pacchetto $4=etichetta $5=extra npm
    if [ -d "$2/node_modules" ]; then
        echo "==> $4 gia' installato, salto."
        return
    fi
    echo "==> Installo $4..."
    # shellcheck disable=SC2086
    (cd "$1" && "$LINUX_NPM" init -y --silent >/dev/null 2>&1 && "$LINUX_NPM" install $5 "$3")
    echo "    copio sulla destinazione (risolvo i symlink)..."
    copy_resolved "$1" "$2"
}

installa "$STAGING/tools-linux/claude-code" "$USB/tools/linux/claude-code" \
         "@anthropic-ai/claude-code" "Claude Code (Linux)" ""
installa "$STAGING/tools-linux/codex" "$USB/tools/linux/codex" \
         "@openai/codex" "Codex CLI (Linux)" ""
installa "$STAGING/tools-win/claude-code" "$USB/tools/win/claude-code" \
         "@anthropic-ai/claude-code" "Claude Code (Windows)" "--os=win32 --cpu=x64"
installa "$STAGING/tools-win/codex" "$USB/tools/win/codex" \
         "@openai/codex" "Codex CLI (Windows)" "--os=win32 --cpu=x64"

# ── lanciatori ───────────────────────────────────────────────────────
echo "==> Copio i lanciatori..."
cp "$SCRIPT_DIR/start.sh" "$USB/start.sh"
cp "$SCRIPT_DIR/start.bat" "$USB/start.bat"
cp "$SCRIPT_DIR/autorun.inf" "$USB/autorun.inf"
cp "$SCRIPT_DIR/banner.txt" "$USB/banner.txt"
cp "$SCRIPT_DIR/banner-small.txt" "$USB/banner-small.txt"
cp "$SCRIPT_DIR/setup-windows.bat" "$USB/setup-windows.bat"
cp "$SCRIPT_DIR/icon.ico" "$USB/icon.ico" 2>/dev/null || true

# ── procedure di diagnosi e regole di condotta ───────────────────────
# Le skill si aggiornano SEMPRE (sono la parte versionata del progetto).
echo "==> Copio le procedure di diagnosi..."
rm -rf "$USB/config/.claude/skills"
cp -rL "$SCRIPT_DIR/config/.claude/skills" "$USB/config/.claude/skills"
N_SKILL=$(find "$USB/config/.claude/skills" -name SKILL.md | wc -l)
echo "    $N_SKILL procedure installate"

# Le regole di condotta si copiano solo se mancano: se le hai adattate al tuo
# modo di lavorare, un nuovo setup non te le sovrascrive.
for coppia in ".claude/CLAUDE.md" ".codex/AGENTS.md"; do
    if [ ! -f "$USB/config/$coppia" ]; then
        cp "$SCRIPT_DIR/config/$coppia" "$USB/config/$coppia"
        echo "    installato config/$coppia"
    else
        echo "    config/$coppia esiste gia', non lo sovrascrivo"
    fi
done

# ── modelli per le chiavi API ────────────────────────────────────────
if [ ! -f "$USB/config/env.sh" ]; then
    echo "==> Creo i file per le chiavi API..."
    cat > "$USB/config/env.sh" << 'ENVEOF'
# Chiavi API (facoltative: con l'abbonamento OAuth non servono).
# Per l'uso professionale conviene la chiave a consumo: si revoca e si limita.
export ANTHROPIC_API_KEY="YOUR_KEY_HERE"
export OPENAI_API_KEY="YOUR_KEY_HERE"
ENVEOF
    cat > "$USB/config/env.bat" << 'ENVEOF'
REM Chiavi API (facoltative: con l'abbonamento OAuth non servono).
set "ANTHROPIC_API_KEY=YOUR_KEY_HERE"
set "OPENAI_API_KEY=YOUR_KEY_HERE"
ENVEOF
else
    echo "==> File delle chiavi gia' presenti, non li sovrascrivo."
fi

# ── scrittura su disco ───────────────────────────────────────────────
if [ "$PROVA" -eq 0 ]; then
    echo "==> Scarico i buffer sulla chiavetta..."
    sync
fi

# ── verifica ─────────────────────────────────────────────────────────
echo "==> Verifico..."
FAIL=0
controlla() {   # $1=descrizione $2=percorso
    if [ -s "$2" ]; then
        echo "    $1: OK ($(du -h "$2" | cut -f1))"
    else
        echo "    ERRORE: $1 manca o e' vuoto ($2)"
        FAIL=1
    fi
}

NODE_BIN="$USB/bin/linux/node-v${NODE_VERSION}-linux-x64/bin/node"
if file "$NODE_BIN" 2>/dev/null | grep -q "ELF 64-bit"; then
    echo "    Node.js Linux: OK"
else
    echo "    ERRORE: il binario Node.js Linux e' corrotto!"
    FAIL=1
fi
controlla "Node.js Windows" "$USB/bin/win/node-v${NODE_VERSION}-win-x64/node.exe"
controlla "Claude Code (Linux)" "$USB/tools/linux/claude-code/node_modules/.bin/claude"
controlla "Codex CLI (Linux)" "$USB/tools/linux/codex/node_modules/.bin/codex"
controlla "banner" "$USB/banner.txt"
controlla "regole Claude" "$USB/config/.claude/CLAUDE.md"
controlla "regole Codex" "$USB/config/.codex/AGENTS.md"
if [ "$N_SKILL" -lt 8 ]; then
    echo "    ERRORE: trovate solo $N_SKILL procedure (attese 8)"
    FAIL=1
else
    echo "    Procedure di diagnosi: OK ($N_SKILL)"
fi

if [ "$FAIL" -eq 1 ]; then
    echo ""
    echo "ERRORE: verifica fallita. Cancella il componente guasto e rilancia setup.sh."
    exit 1
fi

rm -rf "$STAGING"

cat <<FINE

=========================================
  Nerd Herd pronta in: $USB
=========================================

Prossimi passi:
  1. Accesso, una delle due:
     a) OAuth: avvia e fai login dal browser (abbonamento Claude o ChatGPT)
     b) chiave API: modifica config/env.sh e config/env.bat
  2. Adatta le regole in config/.claude/CLAUDE.md se vuoi
  3. Espelli la chiavetta in sicurezza

Uso:
  Windows: doppio clic su start.bat
  Linux:   bash $USB/start.sh
FINE
