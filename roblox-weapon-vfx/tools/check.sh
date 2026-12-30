#!/usr/bin/env bash
# Tipos + pruebas. Requiere rojo, luau-lsp y lune en PATH, y GLOBAL_TYPES apuntando a
# globalTypes.d.luau (github.com/JohnnyMorganz/luau-lsp/tree/main/scripts).
set -euo pipefail
cd "$(dirname "$0")/.."
map="$(mktemp)"
rojo sourcemap default.project.json -o "$map" >/dev/null
luau-lsp analyze --definitions="$GLOBAL_TYPES" --sourcemap="$map" src
echo "tipos: OK"
lune run tests/run
