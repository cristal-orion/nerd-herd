#!/usr/bin/env bash
# Node e Codex vengono sempre dalla chiavetta, mai dal PATH del cliente.
set -euo pipefail
USB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
shopt -s nullglob
nodes=("$USB"/bin/linux/node-v*-linux-x64/bin/node)
if [ "${#nodes[@]}" -ne 1 ]; then
    echo "ERRORE: serve una sola versione di Node portabile in bin/linux/."
    echo "Prepara il drive con: bash setup.sh --prova ./prova-drive"
    exit 1
fi
if [ ! -x "${nodes[0]}" ]; then
    echo "ERRORE: Node non e' eseguibile. Controlla i permessi e il mount USB (noexec)."
    exit 1
fi
exec "${nodes[0]}" "$USB/app/launcher.mjs" "$@"
