#!/usr/bin/env bash
# Tipos + pruebas. Requiere rojo, luau-lsp y lune en PATH, y GLOBAL_TYPES apuntando a
# globalTypes.d.luau (github.com/JohnnyMorganz/luau-lsp/tree/main/scripts).
set -euo pipefail
cd "$(dirname "$0")/.."
map="$(mktemp)"
rojo sourcemap default.project.json -o "$map" >/dev/null
luau-lsp analyze --definitions="$GLOBAL_TYPES" --sourcemap="$map" src
echo "tipos: OK"
# Las baterías no comparten nada: van a la vez. Las ultis se prueban en R6 y en R15.
log="$(mktemp)"
lune run tests/ultis >"$log" 2>&1 & ultis=$!
lune run tests/ultis R15 >"$log.r15" 2>&1 & r15=$!
code=0
lune run tests/run || code=1
wait "$ultis" || code=1
wait "$r15" || code=1
cat "$log" "$log.r15"
exit "$code"
