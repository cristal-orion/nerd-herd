#!/usr/bin/env bash
# Nerd Herd — lanciatore Linux
# Tutto (PATH, config, cache, temporanei, token) punta alla chiavetta: sul PC del
# cliente non resta niente nel profilo utente.
set -uo pipefail

USB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Node.js portabile (versione trovata da sola) ──
NODE_DIR=$(find "$USB/bin/linux" -maxdepth 1 -name "node-v*-linux-x64" -type d 2>/dev/null | head -1)
if [ -z "$NODE_DIR" ]; then
    echo "ERRORE: Node.js non trovato in bin/linux/"
    echo "Prepara la chiavetta con:  bash setup.sh /percorso/chiavetta"
    exit 1
fi
export PATH="$NODE_DIR/bin:$PATH"

# ── gli agenti sul PATH ──
export PATH="$USB/tools/linux/claude-code/node_modules/.bin:$PATH"
export PATH="$USB/tools/linux/codex/node_modules/.bin:$PATH"

# ── chiavi API (facoltative: con OAuth non servono) ──
if [ -f "$USB/config/env.sh" ]; then
    # shellcheck disable=SC1090
    source "$USB/config/env.sh"
fi

# ── configurazione e credenziali sulla chiavetta ──
export CLAUDE_CONFIG_DIR="$USB/config/.claude"
export CODEX_HOME="$USB/config/.codex"     # senza questo il token di codex
                                           # finisce in ~/.codex del cliente
export XDG_CONFIG_HOME="$USB/config"
export XDG_CACHE_HOME="$USB/temp/cache"
export XDG_DATA_HOME="$USB/temp/data"

# ── temporanei e cache sulla chiavetta ──
export TMPDIR="$USB/temp"
export NPM_CONFIG_CACHE="$USB/temp/npm-cache"
export NODE_COMPILE_CACHE="$USB/temp/node-cache"

mkdir -p "$USB/temp/npm-cache" "$USB/temp/node-cache" "$USB/temp/cache" \
         "$USB/temp/data" "$USB/temp/rapporti" "$USB/config/.codex" 2>/dev/null

# ── avviso se la chiavetta è in sola lettura ──
if ! touch "$USB/temp/.prova" 2>/dev/null; then
    echo "ATTENZIONE: la chiavetta sembra in sola lettura."
    echo "Le credenziali e i rapporti non potranno essere salvati."
    echo
else
    rm -f "$USB/temp/.prova"
fi

CHIAVI_OK=1
if [ "${ANTHROPIC_API_KEY:-}" = "YOUR_KEY_HERE" ] || [ -z "${ANTHROPIC_API_KEY:-}" ]; then
    CHIAVI_OK=0
fi

banner() {
    clear 2>/dev/null || true
    # Il disegno grande e' 75 colonne x 39 righe: si mostra solo se ci sta,
    # altrimenti il menu finirebbe fuori schermo. Fallback a due gradini.
    local cols righe
    cols=$(tput cols 2>/dev/null || echo 80)
    righe=$(tput lines 2>/dev/null || echo 24)
    if [ "$cols" -ge 76 ] && [ "$righe" -ge 46 ] && [ -f "$USB/banner.txt" ]; then
        cat "$USB/banner.txt"
    elif [ "$cols" -ge 62 ] && [ -f "$USB/banner-small.txt" ]; then
        cat "$USB/banner-small.txt"
    else
        printf '\n  == NERD HERD ==  assistenza PC su chiavetta\n\n'
    fi
    echo "  Sistema:  $(uname -srm)"
    if [ -r /etc/os-release ]; then
        echo "  Distro:   $(grep -m1 PRETTY_NAME /etc/os-release | cut -d'"' -f2)"
    fi
    echo "  Chiavetta: $USB"
    if [ "$CHIAVI_OK" -eq 0 ]; then
        echo "  Nessuna chiave API: al primo avvio si fa il login dal browser."
    fi
    echo
}

menu() {
    cat <<'FINE'
  1) Diagnosi guidata      parte dalla scheda della macchina e smista
  2) Chat libera           l'agente, senza istruzioni iniziali
  3) Rapporto per il cliente
  4) Codex (abbonamento ChatGPT)
  5) Shell nuda            per chi sa già cosa vuole
  6) Cosa sa fare          elenco delle procedure
  0) Esci

FINE
}

procedure() {
    echo
    echo "  Procedure disponibili (config/.claude/skills/):"
    for d in "$USB"/config/.claude/skills/*/; do
        [ -d "$d" ] || continue
        nome=$(basename "$d")
        desc=$(grep -m1 '^description:' "$d/SKILL.md" 2>/dev/null | cut -c14- | cut -c1-90)
        printf "    %-18s %s\n" "$nome" "$desc"
    done
    echo
    echo "  Sono file di testo: leggili e correggili come vuoi."
    echo
    read -r -p "  Invio per tornare al menu... " _
}

banner
while true; do
    menu
    read -r -p "  scelta> " scelta
    case "$scelta" in
        1) claude "Usa la skill diagnosi: sono al PC di un cliente, fai la scheda della macchina e dimmi da dove partire." ;;
        2) claude ;;
        3) claude "Usa la skill rapporto e prepara il documento per il cliente con quello che abbiamo trovato e fatto." ;;
        4) codex ;;
        5) echo "  (scrivi 'exit' per tornare qui)"; bash --norc --noprofile ;;
        6) procedure ;;
        0|q|exit) break ;;
        *) echo "  scelta non valida" ;;
    esac
    echo
done

echo
echo "  Riprendi la chiavetta prima di andare via."
echo
