#!/usr/bin/env bash
# Tipos + pruebas. Requiere rojo, luau-lsp y lune en PATH, y GLOBAL_TYPES apuntando a
# globalTypes.d.luau (github.com/JohnnyMorganz/luau-lsp/tree/main/scripts).
set -euo pipefail
cd "$(dirname "$0")/.."
map="$(mktemp)"
rojo sourcemap default.project.json -o "$map" >/dev/null
luau-lsp analyze --definitions="$GLOBAL_TYPES" --sourcemap="$map" src
echo "tipos: OK"
# Las baterías no comparten nada: van a la vez. Las ultis, en R6 y en R15, por mitades.
log="$(mktemp -d)"
pids=()
for rig in R6 R15; do for half in 1 2; do
  lune run tests/ultis "$rig" "$half" >"$log/$rig.$half" 2>&1 & pids+=($!)
done; done
for rig in R6 R15; do
  lune run tests/natural "$rig" Espada Hacha Daga Lanza >"$log/natural1.$rig" 2>&1 & pids+=($!)
  lune run tests/natural "$rig" Guantes Guadaña Bate >"$log/natural2.$rig" 2>&1 & pids+=($!)
done
for rig in R6 R15; do for arma in Espada Hacha Daga Lanza Guantes Guadaña Bate; do lune run tests/arma "$rig" $arma >"$log/$arma.$rig" 2>&1 & pids+=($!); done; done
for rig in R6 R15; do lune run tests/fluid "$rig" >"$log/fluid.$rig" 2>&1 & pids+=($!); done
for rig in R6 R15; do lune run tests/anatomia "$rig" >"$log/anatomia.$rig" 2>&1 & pids+=($!); done
for rig in R6 R15; do lune run tests/latigo "$rig" >"$log/latigo.$rig" 2>&1 & pids+=($!); done
for rig in R6 R15; do lune run tests/contacto "$rig" >"$log/contacto.$rig" 2>&1 & pids+=($!); done
for rig in R6 R15; do for t in tiempos pies rotacion; do lune run tests/$t "$rig" >"$log/$t.$rig" 2>&1 & pids+=($!); done; done
lune run tests/combo >"$log/combo" 2>&1 & pids+=($!)
lune run tests/articulaciones >"$log/articulaciones" 2>&1 & pids+=($!)
lune run tests/battlegrounds15 >"$log/battlegrounds15" 2>&1 & pids+=($!)
lune run tests/ragdoll >"$log/ragdoll" 2>&1 & pids+=($!)
lune run tests/markers >"$log/markers" 2>&1 & pids+=($!)
code=0
lune run tests/run || code=1
for pid in "${pids[@]}"; do wait "$pid" || code=1; done
cat "$log"/*
exit "$code"
