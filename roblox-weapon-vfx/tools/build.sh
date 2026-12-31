#!/usr/bin/env bash
# Genera dist/. Requiere rojo en PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
rojo build build/place.project.json -o dist/CombatVFX_Prueba.rbxl
rojo build build/shared.project.json -o "dist/1_ReplicatedStorage_CombatVFX.rbxm"
rojo build build/assets.project.json -o "dist/2_ReplicatedStorage_CombatVFXAssets.rbxm"
rojo build build/client.project.json -o "dist/3_StarterPlayerScripts_CombatVFXClient.rbxm"
rojo build build/server.project.json -o "dist/4_ServerScriptService_CombatVFXServer.rbxm"
